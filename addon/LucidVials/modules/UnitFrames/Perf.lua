-- Leistungsmessung der Raid-Kacheln: /vials perf raid [voll|lite|statisch] [sek] (Standard voll, 10 s).
--
-- Ablauf: erst eine Basis ohne Kacheln (BASE_SECS), dann 40 Testkacheln wie /vials test raid 40 (Optik voll/lite/statisch nur fuer die
-- Messung, das Profil bleibt unberuehrt; die simulierten Schaden-/Heilung-Wechsel kommen im schnellen Takt STEP_FEED aus dem
-- Test-Ticker der Kacheln). Gemessen werden NUR eigene Pfade, ausschliesslich ausserhalb des Kampfes (Abbruch bei Kampfbeginn):
--   * Lua-Zeit je Bild per debugprofilestop() um die eigenen Stepper des Treibers (Style.perf, Style.lua), um Physik, Schwappen,
--     Wellen, Effekte, die Roehren-Schritte (Liquid.Step) und die Werte-Zufuhr des Test-Tickers. Dazu die Zahl der Aufrufe.
--     Dafuer werden NUR eigene Funktionstabellen (Liquid, LiquidPhysics, LiquidWave, LiquidFx, LiquidFizz, die Kachelmenge) kurz
--     durch zeitnehmende Huellen ersetzt und danach zurueckgestellt - kein Blizzard-Frame, keine Widget-Methode wird ersetzt.
--   * Textur-/Frame-Aufrufe (SetTexCoord, SetAlpha, ...) werden ueber hooksecurefunc nur GEZAEHLT (zaehlen nur innerhalb der eigenen
--     Stepper); die Zeit dafuer ist eine Schaetzung aus einem Mikro-Benchmark (Mikrosekunden je Aufruf auf einer Wegwerf-Textur).
--     Die Haken lassen sich im Client nicht entfernen: sie bleiben bis /reload, tun aber ausserhalb der Messung nichts.
--   * FPS: Mittel und schlechtester Bildabstand aus dem OnUpdate-dt, dazu GetFramerate() (Mittel, Minimum) vorher (Basis) und waehrend.
--   * Speicher: mem() netto je s und Zuwachs-Summe (Anstiege von Bild zu Bild = Anhaltswert fuer die Allokation).
-- Ergebnis im Kopierfenster (ns.CopyBox.Show). Nichts an Blizzard-Frames.
local _, ns = ...
local L = ns.L
local Skin = ns.UnitFrameSkin

local Perf = {}
ns.Perf = Perf
Skin.Perf = Perf

Perf.TILES = 40
Perf.DEFAULT_SECS, Perf.MIN_SECS, Perf.MAX_SECS = 10, 3, 60
Perf.BASE_SECS = 3   -- s Basis ohne Kacheln
Perf.WARM = 0.5      -- s nach dem Aufbau der Kacheln, die nicht in die Statistik gehen
Perf.STEP_FEED = 0.4 -- s, Takt der simulierten Schaden-/Heilung-Wechsel (sonst Skin.TEST_STEP)
Perf.MODES = { voll = "full", full = "full", lite = "lite", statisch = "static", static = "static" }
Perf.MODE_KEY = { full = "PERF_MODE_FULL", lite = "PERF_MODE_LITE", static = "PERF_MODE_STATIC" }
-- gezaehlte Widget-Methoden (Textur-/Frame-Aufrufe) und ihre Probe-Argumente fuer den Mikro-Benchmark
Perf.TEX_CALLS = { "SetTexCoord", "SetAlpha", "SetVertexColor", "SetPoint", "ClearAllPoints", "SetSize", "SetWidth", "SetHeight",
    "SetShown", "Show", "Hide", "SetValue", "SetMinMaxValues", "SetStatusBarColor", "SetColorTexture", "SetTexture", "SetText" }
Perf.BENCH_ARGS = { SetTexCoord = { 0, 1, 0, 1 }, SetAlpha = { 1 }, SetVertexColor = { 1, 1, 1, 1 }, SetPoint = { "CENTER" },
    ClearAllPoints = {}, SetSize = { 10, 10 }, SetWidth = { 10 }, SetHeight = { 10 }, SetShown = { true }, Show = {}, Hide = {},
    SetValue = { 0.5 }, SetMinMaxValues = { 0, 1 }, SetStatusBarColor = { 1, 1, 1, 1 }, SetColorTexture = { 0, 0, 0, 1 },
    SetTexture = { "Interface\\Buttons\\WHITE8X8" }, SetText = { "x" } }
Perf.BENCH_N = 2000
-- Zeitnehmer-Huellen: Schluessel, Tabelle (Name in ns), Funktionsname; "count" = nur zaehlen (zu fein zum Zeitnehmen)
Perf.WRAPS = {
    { "step", "Liquid", "Step" }, { "slosh", "Liquid", "SetSlosh" }, { "physics", "LiquidPhysics", "Step" },
    { "wave", "LiquidWave", "Step" }, { "sample", "LiquidWave", "Sample", true }, { "fx", "LiquidFx", "Step" },
    { "fizz", "LiquidFizz", "Step" },
}

local run -- laufende Messung (nil = keine)
local hooked = false

local function prof() return debugprofilestop() end
--- Speicher in KB (collectgarbage("count"); fehlt/gesperrt: 0)
local function mem()
    local ok, v = pcall(collectgarbage, "count")
    return ok and type(v) == "number" and v or 0
end
local function inCombat() return type(InCombatLockdown) == "function" and InCombatLockdown() == true end
local function fmt(x, d) return (("%." .. (d or 2) .. "f"):format(x)) end

-- Mikro-Benchmark: Mikrosekunden je Aufruf auf Wegwerf-Objekten (Textur, Frame, Leiste, Schrift) ------------------------------
function Perf.Bench()
    local us = {}
    local ok = pcall(function()
        local host = CreateFrame("Frame")
        local objs = { host:CreateTexture(), host, CreateFrame("StatusBar", nil, host), host:CreateFontString() }
        for _, name in ipairs(Perf.TEX_CALLS) do
            local args = Perf.BENCH_ARGS[name] or {}
            for _, o in ipairs(objs) do
                local fn = o[name]
                if type(fn) == "function" and pcall(fn, o, unpack(args)) then
                    local p0 = prof()
                    for _ = 1, Perf.BENCH_N do fn(o, unpack(args)) end
                    us[name] = (prof() - p0) * 1000 / Perf.BENCH_N
                    break
                end
            end
        end
        host:Hide()
    end)
    return us, ok
end

--- Leerer Aufruf einer Zeitnehmer-Huelle in Mikrosekunden (Messaufwand je Huelle)
local function wrapOverhead()
    local sink = { 0 }
    local function noop() end
    local function wrapped(...)
        local p0 = prof()
        local a = noop(...)
        sink[1] = sink[1] + (prof() - p0)
        return a
    end
    local n = 2000
    local p0 = prof()
    for _ = 1, n do wrapped() end
    local t1 = prof() - p0
    p0 = prof()
    for _ = 1, n do noop() end
    local t2 = prof() - p0
    return math.max(0, (t1 - t2) * 1000 / n)
end

-- Huellen und Haken ----------------------------------------------------------------------------------------------------------
local function wrapFn(tbl, key, name, count)
    local orig = tbl[key]
    if type(orig) ~= "function" then return end
    run.wrapped[#run.wrapped + 1] = { tbl, key, orig }
    local acc, cnt = run.acc, run.cnt
    if count then
        tbl[key] = function(...)
            cnt[name] = cnt[name] + 1
            return orig(...)
        end
    else
        tbl[key] = function(...)
            local p0 = prof()
            local a, b, c, d, e = orig(...)
            -- Roehren-Schritte aus der Werte-Zufuhr (Optik "statisch" zeichnet nur dort) getrennt fuehren
            local k = (name == "step" and run.feedIn) and "stepF" or name
            acc[k] = acc[k] + (prof() - p0)
            cnt[k] = cnt[k] + 1
            return a, b, c, d, e
        end
    end
end

local function unwrap()
    if not run then return end
    for i = #run.wrapped, 1, -1 do
        local w = run.wrapped[i]
        w[1][w[2]] = w[3]
    end
    run.wrapped = {}
end

--- Zaehl-Haken (einmalig, bleiben bis /reload): zaehlen nur, solange eine Messung laeuft und eigene Stepper/Zufuhr rechnen
local function installHooks()
    if hooked or type(hooksecurefunc) ~= "function" then return end
    hooked = true
    local host = CreateFrame("Frame")
    host:Hide()
    local tables = {}
    for _, o in ipairs({ host:CreateTexture(), host, CreateFrame("StatusBar", nil, host), host:CreateFontString() }) do
        local mt = getmetatable(o)
        local idx = mt and mt.__index
        if type(idx) == "table" then tables[#tables + 1] = idx end
    end
    for _, name in ipairs(Perf.TEX_CALLS) do
        for _, tbl in ipairs(tables) do
            if type(tbl[name]) == "function" then
                pcall(hooksecurefunc, tbl, name, function()
                    local r = run
                    if r and r.counting and ((r.sty and r.sty.inside) or r.feedIn) then r.tex[name] = (r.tex[name] or 0) + 1 end
                end)
            end
        end
    end
end

-- Statistik ------------------------------------------------------------------------------------------------------------------
local KEYS = { "fast", "slow", "physics", "slosh", "step", "stepF", "wave", "fx", "fizz", "feed" }
local CNT_KEYS = { "fast", "slow", "physics", "slosh", "step", "stepF", "wave", "sample", "fx", "fizz", "feed" }

local function newStats()
    local s = { frames = 0, time = 0, maxDt = 0, gfSum = 0, gfN = 0, gfMin = nil, alloc = 0, sum = {}, max = {}, cnt = {},
        tex = {}, mem0 = mem(), t0 = nil }
    for _, k in ipairs(KEYS) do s.sum[k], s.max[k] = 0, 0 end
    for _, k in ipairs(CNT_KEYS) do s.cnt[k] = 0 end
    return s
end

--- Bezugsstand (ohne neue Tabellen je Bild, sonst verfaelscht die Messung den Speicher): aktuelle Zaehler in prev ablegen
local function newPrev() return { acc = {}, cnt = {}, tex = {} } end
local function sync(p)
    for _, k in ipairs(KEYS) do p.acc[k] = run.acc[k] end
    for _, k in ipairs(CNT_KEYS) do p.cnt[k] = run.cnt[k] end
    for _, k in ipairs(Perf.TEX_CALLS) do p.tex[k] = run.tex[k] end
end

--- ein Bild in die Statistik der Phase einrechnen (dt = Bildabstand, Differenzen zum letzten Stand)
local function account(s, dt)
    local prev = run.prev
    s.frames = s.frames + 1
    s.time = s.time + dt
    if dt > s.maxDt then s.maxDt = dt end
    if type(GetFramerate) == "function" then
        local g = GetFramerate()
        if type(g) == "number" then
            s.gfSum, s.gfN = s.gfSum + g, s.gfN + 1
            if not s.gfMin or g < s.gfMin then s.gfMin = g end
        end
    end
    for _, k in ipairs(KEYS) do
        local d = run.acc[k] - prev.acc[k]
        s.sum[k] = s.sum[k] + d
        if d > s.max[k] then s.max[k] = d end
    end
    for _, k in ipairs(CNT_KEYS) do s.cnt[k] = s.cnt[k] + (run.cnt[k] - prev.cnt[k]) end
    for _, k in ipairs(Perf.TEX_CALLS) do s.tex[k] = (s.tex[k] or 0) + (run.tex[k] - prev.tex[k]) end
    local m = mem()
    if m > run.lastMem then s.alloc = s.alloc + (m - run.lastMem) end
    s.memEnd = m
    sync(prev)
    run.lastMem = m
end

local function skip()
    -- Bild nicht werten, Bezugswerte aber nachziehen
    sync(run.prev)
    run.lastMem = mem()
end

-- Bericht --------------------------------------------------------------------------------------------------------------------
local function fpsLine(label, s)
    local fps = s.time > 0 and s.frames / s.time or 0
    local minFps = s.maxDt > 0 and 1 / s.maxDt or 0
    local gfm = s.gfN > 0 and s.gfSum / s.gfN or 0
    return L.PERF_FPS_LINE:format(label, fmt(fps, 1), fmt(minFps, 1), fmt(gfm, 1), fmt(s.gfMin or 0, 1), s.frames, fmt(s.time, 1))
end

local function row(label, s, key, extra)
    local f = math.max(1, s.frames)
    local avg, mx = s.sum[key] / f, s.max[key]
    local calls = s.cnt[key] / f
    return L.PERF_ROW:format(label, fmt(avg, 3), fmt(mx, 3), fmt(calls, 1)) .. (extra or "")
end

--- Bericht aus den Phasen (Tabelle von Zeilen)
local function report()
    local B, T = run.base, run.tiles
    local lines = {}
    local function add(x) lines[#lines + 1] = x end
    add(L.PERF_TITLE:format(Perf.TILES, L[Perf.MODE_KEY[run.mode]], run.secs))
    add(run.alt and L.PERF_IMPL_OLD or L.PERF_IMPL_NEW)
    add(L.PERF_CAP:format(run.capCount or 0))
    local rc = Skin.GetConfig().raid
    add(L.PERF_CADENCE:format(type(rc) == "table" and rc.animEvery or 1))
    add(L.PERF_BUILD:format(fmt(run.buildMs or 0, 1), fmt(run.buildKb or 0, 0)))
    add(fpsLine(L.PERF_BASE, B))
    add(fpsLine(L.PERF_TILES, T))
    local fb = B.time > 0 and B.frames / B.time or 0
    local ft = T.time > 0 and T.frames / T.time or 0
    add(L.PERF_FPS_DIFF:format(fmt(ft - fb, 1), fb > 0 and fmt((ft - fb) / fb * 100, 1) or "?"))
    add(L.PERF_LUA_HEAD)
    local f = math.max(1, T.frames)
    -- Teilsysteme: Welle/Physik = Physik + Schwappen + Welle; Blaeschen/FX = Fx (inkl. Fizz); Roehre = Liquid.Step ohne Welle/FX
    local wavePhys = (T.sum.physics + T.sum.slosh + T.sum.wave) / f
    local fxAvg = T.sum.fx / f
    local stepOwn = (T.sum.step - T.sum.wave - T.sum.fx) / f
    -- Textur-Setzen: Aufrufe x Mikro-Benchmark (Schaetzung, steckt zum Teil in den Zeilen darueber)
    local texMs, texN, texParts = 0, 0, {}
    for _, name in ipairs(Perf.TEX_CALLS) do
        local n = (T.tex[name] or 0) / f
        if n > 0 then
            texN = texN + n
            texMs = texMs + n * (run.us[name] or 0) / 1000
            texParts[#texParts + 1] = ("%s %s"):format(name, fmt(n, 1))
        end
    end
    local rest = math.max(0, (T.sum.fast - T.sum.physics - T.sum.slosh - T.sum.step) / f)
    add(row(L.PERF_R_FAST, T, "fast"))
    add(row("  " .. L.PERF_R_PHYSICS, T, "physics"))
    add(row("  " .. L.PERF_R_SLOSH, T, "slosh"))
    add(row("  " .. L.PERF_R_STEP, T, "step"))
    add(L.PERF_ROW:format("    " .. L.PERF_R_WAVE, fmt(T.sum.wave / f, 3), fmt(T.max.wave, 3), fmt(T.cnt.wave / f, 1))
        .. "  " .. L.PERF_SAMPLES:format(fmt(T.cnt.sample / f, 0)))
    add(L.PERF_ROW:format("    " .. L.PERF_R_FX, fmt(fxAvg, 3), fmt(T.max.fx, 3), fmt(T.cnt.fx / f, 1)))
    add(L.PERF_ROW:format("    " .. L.PERF_R_STEPOWN, fmt(stepOwn, 3), "-", fmt(T.cnt.step / f, 1)))
    add(L.PERF_ROW:format("  " .. L.PERF_R_REST, fmt(rest, 3), "-", "-"))
    add(row(L.PERF_R_SLOW, T, "slow"))
    add(row(L.PERF_R_FEED, T, "feed"))
    add(L.PERF_ROW:format("  " .. L.PERF_R_STEPF, fmt(T.sum.stepF / f, 3), fmt(T.max.stepF, 3), fmt(T.cnt.stepF / f, 1)))
    if run.profD and run.profD.n > 0 then
        local pd = run.profD
        local steps = pd.n / f -- Schritte je Bild
        local function brow(label, ms)
            add(L.PERF_B_ROW:format(label, fmt(ms, 3), fmt(steps > 0 and ms * 1000 / steps or 0, 1)))
        end
        add(L.PERF_BREAK_HEAD:format(fmt(steps, 1)))
        local wave, tail = T.sum.wave / f, pd.tail / f
        brow(L.PERF_B_FADE, pd.fade / f)
        brow(L.PERF_B_BODY, pd.body / f)
        brow(L.PERF_B_BUBBLES, pd.bubbles / f)
        brow(L.PERF_B_PISTON, math.max(0, pd.piston / f - wave - tail))
        brow(L.PERF_B_WAVE, wave)
        brow(L.PERF_B_TAIL, tail)
        brow("  " .. L.PERF_B_TCALC, pd.tcalc / f)
        brow("  " .. L.PERF_B_TAIR, pd.tair / f)
        brow("  " .. L.PERF_B_TGLOW, pd.tglow / f)
        brow("  " .. L.PERF_B_TWET, pd.twet / f)
        brow("  " .. L.PERF_B_TDROP, pd.tdrop / f)
        brow(L.PERF_B_REFLEX, pd.reflex / f)
        brow(L.PERF_B_FX, pd.fx / f)
        brow(L.PERF_B_TRAIL, pd.trail / f)
    end
    if run.animStats and run.animStats.supported == false then
        add(L.PERF_ANIM_NA)
    elseif run.animStats then
        local as, why = run.animStats, {}
        for k, v in pairs(as.fail) do why[#why + 1] = ("%s x%d"):format(k, v) end
        table.sort(why)
        add(L.PERF_ANIM:format(as.on, as.off, #why > 0 and table.concat(why, ", ") or "-"))
    end
    add(L.PERF_SUM:format(fmt(wavePhys, 3), fmt(fxAvg, 3), fmt(texMs, 3), fmt(texN, 0)))
    add(L.PERF_TEXCALLS:format(#texParts > 0 and table.concat(texParts, ", ") or "-"))
    local secs = math.max(0.001, T.time)
    local bsecs = math.max(0.001, B.time)
    local bNet = (B.memEnd or B.mem0) - B.mem0
    local tNet = (T.memEnd or T.mem0) - T.mem0
    add(L.PERF_MEM_BASE:format(fmt(bNet, 0), fmt(bNet / bsecs, 1), fmt(B.alloc / bsecs, 1)))
    add(L.PERF_MEM:format(fmt(tNet, 0), fmt(tNet / secs, 1), fmt(T.alloc / secs, 1)))
    add(L.PERF_MEM_DIFF:format(fmt(T.alloc / secs - B.alloc / bsecs, 1), fmt(tNet / secs - bNet / bsecs, 1)))
    local nWraps = 0
    for _, k in ipairs({ "physics", "slosh", "step", "wave", "fx", "fizz", "feed" }) do nWraps = nWraps + T.cnt[k] / f end
    add(L.PERF_OVERHEAD:format(fmt(run.wrapUs, 2), fmt(nWraps * run.wrapUs / 1000, 3)))
    add(L.PERF_NOTE)
    return table.concat(lines, "\n")
end

-- Ablauf ---------------------------------------------------------------------------------------------------------------------
local function restore()
    if not run then return end
    unwrap()
    local R = Skin.Raid
    if R then R.perfLook = nil end
    if run.refSaved ~= nil and ns.Liquid then ns.Liquid.refAll = run.refSaved end
    if ns.Liquid and run.sty and ns.Liquid.prof == run.liqProf then ns.Liquid.prof = nil end
    if run.stepSaved then Skin.TEST_STEP = run.stepSaved end
    local Style = ns.Style
    if Style and Style.perf == run.sty then Style.perf = nil end
    if run.frame then
        run.frame:SetScript("OnUpdate", nil)
        run.frame:Hide()
    end
    if run.started and R and R.IsTesting and R.IsTesting() then R.TestCommand("off") end
end

local PROF_KEYS = { "fade", "body", "bubbles", "piston", "tail", "tcalc", "tair", "tglow", "twet", "tdrop", "reflex", "fx", "trail", "n" }
local function profCopy(p)
    local c = {}
    for _, k in ipairs(PROF_KEYS) do c[k] = p[k] end
    return c
end

local function finish(abort)
    if not run then return end
    local r = run
    -- Teilbloecke von Liquid.Step im Messfenster und Zustand der C-Animationen, bevor alles zurueckgestellt wird
    local Liquid = ns.Liquid
    if not abort and Liquid and Liquid.prof and run.profStart then
        local d = {}
        for _, k in ipairs(PROF_KEYS) do d[k] = Liquid.prof[k] - run.profStart[k] end
        run.profD = d
    end
    if not abort and Liquid and Liquid.AnimStats then run.animStats = Liquid.AnimStats() end
    if not abort and Liquid and Liquid.CapCount then run.capCount = Liquid.CapCount() end
    restore()
    run = nil
    if abort then
        ns.Print(L.PERF_ABORT, abort)
        return
    end
    run = r -- report liest die Phasen
    local text = report()
    run = nil
    ns.Print(L.PERF_DONE)
    if ns.CopyBox and ns.CopyBox.Show then ns.CopyBox.Show(L.PERF_WINDOW:format(r.mode), text) end
end

local function startTiles()
    local R = Skin.Raid
    run.phase = "tiles"
    run.tiles = newStats()
    run.warm = Perf.WARM
    R.perfLook = run.mode
    if run.alt and ns.Liquid then
        run.refSaved = ns.Liquid.refAll == true
        ns.Liquid.refAll = true -- Messung mit dem Referenzpfad (Stand vor der Optimierung)
    end
    run.stepSaved = Skin.TEST_STEP
    Skin.TEST_STEP = Perf.STEP_FEED
    if R.IsTesting() then R.TestCommand("off") end
    local p0, m0 = prof(), mem()
    local res = R.TestCommand(tostring(Perf.TILES))
    if res ~= true then
        finish(L.PERF_NOT_POSSIBLE)
        return false
    end
    run.started = true
    run.buildMs, run.buildKb = prof() - p0, mem() - m0
    -- Werte-Zufuhr des Test-Tickers messen (die Huelle ersetzt nur die eigene Kachelmengen-Methode)
    local set = R.Get().test
    if set and type(set.Step) == "function" then
        local orig = set.Step
        run.wrapped[#run.wrapped + 1] = { set, "Step", orig }
        set.Step = function(...)
            local p1 = prof()
            run.feedIn = true
            local ok, err = pcall(orig, ...)
            run.feedIn = false
            run.acc.feed = run.acc.feed + (prof() - p1)
            run.cnt.feed = run.cnt.feed + 1
            if not ok then error(err, 0) end
        end
    end
    sync(run.prev)
    run.lastMem = mem()
    return true
end

local function onUpdate(_, dt)
    if not run then return end
    if inCombat() then
        finish(L.PERF_COMBAT)
        return
    end
    if type(dt) ~= "number" or dt <= 0 then return end
    local ph = run.phase
    run.elapsed = run.elapsed + dt
    if ph == "base" then
        account(run.base, dt)
        if run.elapsed >= run.baseSecs then
            run.elapsed = 0
            run.base.mem1 = mem()
            startTiles()
        end
    elseif ph == "tiles" then
        if run.warm > 0 then
            run.warm = run.warm - dt
            skip()
            run.tiles.mem0 = mem()
            run.elapsed = 0
        else
            if not run.profStart and ns.Liquid and ns.Liquid.prof then run.profStart = profCopy(ns.Liquid.prof) end
            account(run.tiles, dt)
            if run.elapsed >= run.secs then finish() end
        end
    end
end

--- Aufruf: /vials perf raid [voll|lite|statisch] [sek]
function Perf.Start(what, mode, secs, alt)
    local R = Skin.Raid
    if run then
        ns.Print(L.PERF_RUNNING)
        return false
    end
    if what ~= "raid" or not (R and R.TestCommand and R.Get) then
        ns.Print(L.PERF_USAGE)
        return false
    end
    if type(debugprofilestop) ~= "function" then
        ns.Print(L.PERF_NOT_POSSIBLE)
        return false
    end
    if inCombat() then
        ns.Print(L.PERF_COMBAT_START)
        return false
    end
    local Style = ns.Style
    if not (Style and Style.perf == nil) then
        ns.Print(L.PERF_NOT_POSSIBLE)
        return false
    end
    mode = Perf.MODES[mode or "voll"] or "full"
    secs = math.floor(math.max(Perf.MIN_SECS, math.min(Perf.MAX_SECS, tonumber(secs) or Perf.DEFAULT_SECS)))
    run = { mode = mode, secs = secs, alt = alt == true, phase = "base", elapsed = 0, baseSecs = math.min(Perf.BASE_SECS, secs), wrapped = {},
        acc = {}, cnt = {}, tex = {}, counting = true, feedIn = false }
    for _, k in ipairs(KEYS) do run.acc[k] = 0 end
    for _, k in ipairs(CNT_KEYS) do run.cnt[k] = 0 end
    run.us = Perf.Bench()
    run.wrapUs = wrapOverhead()
    run.sty = { fastMs = 0, fastN = 0, slowMs = 0, slowN = 0, inside = false, prof = prof }
    Style.perf = run.sty
    if ns.Liquid then
        run.liqProf = { now = prof, fade = 0, body = 0, bubbles = 0, piston = 0, tail = 0, tcalc = 0, tair = 0, tglow = 0, twet = 0,
            tdrop = 0, reflex = 0, fx = 0, trail = 0, n = 0 }
        ns.Liquid.prof = run.liqProf
    end
    installHooks()
    for _, w in ipairs(Perf.WRAPS) do wrapFn(ns[w[2]] or {}, w[3], w[1], w[4]) end
    -- fast/slow kommen aus dem Treiber (Style.perf); je Bild als Differenz in acc/cnt einspeisen
    run.base, run.tiles = newStats(), newStats()
    for _, k in ipairs(Perf.TEX_CALLS) do run.tex[k] = 0 end
    run.prev = newPrev()
    sync(run.prev)
    run.lastMem = mem()
    run.frame = CreateFrame("Frame")
    run.frame:SetScript("OnUpdate", function(f, dt)
        local sty = run and run.sty
        if sty then
            run.acc.fast, run.acc.slow = sty.fastMs, sty.slowMs
            run.cnt.fast, run.cnt.slow = sty.fastN, sty.slowN
        end
        onUpdate(f, dt)
    end)
    run.frame:Show()
    ns.Print(L.PERF_START, L[Perf.MODE_KEY[mode]], secs)
    return true
end

function Perf.Stop()
    if not run then return false end
    finish(L.PERF_STOPPED)
    return true
end

function Perf.IsRunning() return run ~= nil end

--- Diagnose /vials perf geom: Lage von Fuell-Textur, Fluessigkeits-Clip, Koerper und Kolben der ersten Raid-Roehren (x relativ zur Wurzel in %),
--- um zu sehen, wo die sichtbare Wasserkante und der Kolben wirklich liegen. Nur lesen.
function Perf.Geometry()
    local Liquid = ns.Liquid
    local list = Liquid and Liquid.CapTubes and Liquid.CapTubes() or {}
    if #list == 0 then
        ns.Print(L.PERF_GEOM_NONE)
        return
    end
    local function x(o, what)
        if not o then return nil end
        local ok, v = pcall(o[what], o)
        return ok and type(v) == "number" and not ns.Compat.IsSecret(v) and v or nil
    end
    for i = 1, math.min(#list, 4) do
        local lb = list[i]
        local rl, rw = x(lb.root, "GetLeft"), x(lb.root, "GetWidth")
        local function pct(o, what)
            local v = x(o, what or "GetRight")
            if not (v and rl and rw and rw > 0) then return "?" end
            return ("%.1f%%"):format((v - rl) / rw * 100)
        end
        local okV, val = pcall(lb.bar.GetValue, lb.bar)
        local okM, lo, hi = pcall(lb.bar.GetMinMaxValues, lb.bar)
        local fv = okV and type(val) == "number" and not ns.Compat.IsSecret(val) and val or "secret"
        local fm = okM and type(hi) == "number" and not ns.Compat.IsSecret(hi) and hi or "secret"
        ns.Print(L.PERF_GEOM_ROW, i, tostring(fv), tostring(fm), ("%.1f"):format(rw or 0), pct(lb.barTex), pct(lb.fill), pct(lb.fillIn),
            pct(lb.piston), pct(lb.base), pct(lb.flow), pct(lb.root), pct(lb.bar))
    end
    ns.Print(L.PERF_GEOM_HELP)
end

-- Notschalter und A/B-Vergleich der Roehren-Darstellung --------------------------------------------------------------------------
--- Referenzpfad (alles in Lua, Stand vor der Optimierung 1.2.0) fuer ALLE Roehren an/aus (Debug, kein Optionsfenster)
function Perf.SetRef(on)
    local Liquid = ns.Liquid
    if not Liquid then return end
    Liquid.refAll = on == true
    ns.Print(on and L.PERF_REF_ON or L.PERF_REF_OFF)
end

Perf.CMP = { w = 150, h = 18, gap = 12, rows = 2, rowGap = 26, pad = 14, top = 40, step = 0.9 }
Perf.CMP_VALUES = { 100, 55, 100, 30, 80, 100, 45, 100 } -- simulierte Schaden-/Heilung-Wechsel (Prozent)
local cmp -- Vergleichsfenster { frame, tubes = { { a, b }, ... }, ticker }

local function cmpTube(host, opts, ref, x, y)
    local Liquid = ns.Liquid
    local C = Perf.CMP
    local box = CreateFrame("Frame", nil, host)
    box:SetSize(C.w, C.h)
    box:SetPoint("TOPLEFT", host, "TOPLEFT", x, y)
    local lb = Liquid.Create(box, opts)
    lb.phase = 0.3 -- gleiche Phase: alt und neu laufen synchron
    lb.sloshGain = 1
    lb.useRef = ref
    local region = CreateFrame("Frame", nil, box)
    region:SetAllPoints(box)
    Liquid.SetStyle(lb, "piston")
    Liquid.Layout(lb, region, box:GetFrameLevel() + 1, C.w, C.h)
    Liquid.SetTint(lb, Skin.TINTS.player)
    Liquid.SetMax(lb, 100)
    Liquid.SnapValue(lb, 100)
    return lb
end

local function cmpBuild()
    local C = Perf.CMP
    local f = CreateFrame("Frame", "LucidVialsCompare", UIParent)
    f:SetSize(C.pad * 2 + C.w * 2 + C.gap, C.top + C.rows * (C.h + C.rowGap) + C.pad)
    f:SetPoint("CENTER", 0, 160)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetColorTexture(0.04, 0.035, 0.03, 0.95)
    local function label(text, x, y)
        local fs = f:CreateFontString(nil, "OVERLAY")
        if Skin.SetFont then Skin.SetFont(fs, 11) end
        fs:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
        fs:SetText(text)
        return fs
    end
    label(L.PERF_CMP_TITLE, C.pad, -10)
    label(L.PERF_CMP_A, C.pad, -C.top + 12)
    label(L.PERF_CMP_B, C.pad + C.w + C.gap, -C.top + 12)
    local kinds = { { { lite = true, trail = true }, L.PERF_CMP_LITE }, { { frame = "health", trail = true }, L.PERF_CMP_FULL } }
    local tubes = {}
    for i, k in ipairs(kinds) do
        local y = -C.top - (i - 1) * (C.h + C.rowGap)
        tubes[i] = { a = cmpTube(f, k[1], true, C.pad, y), b = cmpTube(f, k[1], false, C.pad + C.w + C.gap, y) }
        label(k[2], C.pad, y - C.h - 2)
    end
    f:Hide()
    return { frame = f, tubes = tubes, idx = 0 }
end

local function cmpFeed()
    if not cmp then return end
    cmp.idx = cmp.idx % #Perf.CMP_VALUES + 1
    local v = Perf.CMP_VALUES[cmp.idx]
    for _, pair in ipairs(cmp.tubes) do
        ns.Liquid.SetValue(pair.a, v)
        ns.Liquid.SetValue(pair.b, v)
    end
end

--- /vials perf vergleich [aus]: zwei Roehren je Art nebeneinander, links der Referenzpfad (alles in Lua), rechts der optimierte Pfad,
--- gleiche Phase und dieselben simulierten Schaden-/Heilung-Wechsel. Nur ausserhalb des Kampfes; der Kampf schliesst das Fenster.
function Perf.Compare(on)
    local Liquid = ns.Liquid
    if not Liquid then return false end
    if on and inCombat() then
        ns.Print(L.PERF_COMBAT_START)
        return false
    end
    if on then
        if not cmp then cmp = cmpBuild() end
        cmp.frame:Show()
        for _, pair in ipairs(cmp.tubes) do
            Liquid.Show(pair.a)
            Liquid.Show(pair.b)
        end
        cmp.idx = 0
        cmpFeed()
        if cmp.ticker then cmp.ticker:Cancel() end
        cmp.ticker = C_Timer and C_Timer.NewTicker and C_Timer.NewTicker(Perf.CMP.step, cmpFeed) or nil
        cmp.guard = cmp.guard or CreateFrame("Frame")
        cmp.guard:SetScript("OnUpdate", function() if inCombat() then Perf.Compare(false) end end)
        ns.Print(L.PERF_CMP_ON)
        return true
    end
    if cmp then
        if cmp.ticker then cmp.ticker:Cancel() end
        cmp.ticker = nil
        if cmp.guard then cmp.guard:SetScript("OnUpdate", nil) end
        for _, pair in ipairs(cmp.tubes) do
            Liquid.Hide(pair.a)
            Liquid.Hide(pair.b)
        end
        cmp.frame:Hide()
        ns.Print(L.PERF_CMP_OFF)
    end
    return false
end
function Perf.IsComparing() return cmp ~= nil and cmp.frame:IsShown() end
--- Roehrenpaare { a = alt, b = neu } des Vergleichs (Tests)
function Perf.CompareTubes() return cmp and cmp.tubes or nil end

--- /vials perf raid [voll|lite|statisch] [alt] [sek] | /vials perf stop | /vials perf vergleich [aus] | /vials perf ref [aus]
ns.commands.perf = function(rest)
    local a, b, c, d = (rest or ""):lower():match("^%s*(%S*)%s*(%S*)%s*(%S*)%s*(%S*)")
    if a == "stop" or a == "aus" or a == "off" then
        if not Perf.Stop() then ns.Print(L.PERF_NOT_RUNNING) end
        return
    end
    if a == "geom" then
        if ns.CopyBox and ns.CopyBox.Capture then ns.CopyBox.Capture("/vials perf geom", Perf.Geometry) else Perf.Geometry() end
        return
    end
    if a == "vergleich" or a == "compare" then
        Perf.Compare(b ~= "aus" and b ~= "off" and b ~= "stop")
        return
    end
    if a == "ref" or a == "alt" then
        Perf.SetRef(b ~= "aus" and b ~= "off")
        return
    end
    local mode, secs, alt = nil, nil, false
    for _, w in ipairs({ b or "", c or "", d or "" }) do
        if Perf.MODES[w] then mode = w elseif tonumber(w) then secs = tonumber(w)
        elseif w == "alt" or w == "ref" then alt = true
        elseif w ~= "" then
            ns.Print(L.PERF_USAGE)
            return
        end
    end
    Perf.Start(a, mode, secs, alt)
end
ns.AddHelp("HELP_PERF")
