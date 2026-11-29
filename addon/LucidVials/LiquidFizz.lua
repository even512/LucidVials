-- Sprudeln der Ressourcen-Fluessigkeit beim Regenerieren (Spieltest 16.11.: "richtig ein Sprudeln"; die Roehre ist im Spiel
-- nur ~220 x 10 px, darum grobe Sprites statt feiner Texturen). Nur die Ressourcenroehre des Spielers ("player-power"),
-- angelegt aus LiquidFx.Attach. Sprites aus dem freigegebenen Gemini-Bogen v2 (gen-unitframe-media.mjs FX2), Pfade in TEX.
--
-- Darstellung:
--   Blasen    Pool (BUBBLES), 3-7 px gross, steigen vom Boden auf, wackeln seitlich, platzen an der Oberflaeche (Platz-Atlas,
--             4 Phasen) mit kleinem Lichtpunkt. Im Fluessigkeits-Clip (nichts ueber dem Leerglas).
--   Funken    Pool (SPARKS): magische Lichtpuenktchen in heller Ressourcenfarbe rieseln NUR am Kolben (Fuellungsende, Anker an
--             lb.barTex wie der Kolben) nach unten/leicht seitlich aus der Roehre, verglimmen nach 0,5-1 s - nur beim
--             Auffuellen, bei voller Ressource nichts. Einziger Effekt AUSSERHALB des Glases (nicht geclippter Frame).
--   Welle     Kolben-Kammer: kleine Anregungen (sanft unruhige Oberflaeche), nur wenn sicher regeneriert wird.
--   Frames    je Bereich aeusserer Frame (Ein-/Ausblenden, eigene Zahl) und innerer Frame ("nicht voll" als secret Alpha, Weg b);
--             getrennt, damit sich die Alphas nicht ueberschreiben. Die frueheren vollflaechigen Lagen sind weg (sie bildeten an
--             Fuellungsende und Luftspalt ein hartkantiges hellblaues Rechteck).
-- Erkennung "regeneriert" (Wecker UNIT_POWER_FREQUENT/UNIT_POWER_UPDATE/UNIT_DISPLAYPOWER fuer "player"):
--   a) UnitPower/UnitPowerMax nicht secret: vergleichen - steigt => an (bis CFG.hold s nach dem letzten Anstieg), cur >= max
--      oder sinkt => sofort aus.
--   b) secret: Ressourcenart mit Regeneration (TYPES) => an; "nicht voll" ueber UnitPowerPercent("player", art, false, Kurve)
--      als secret Alpha an die inneren Frames (Blasen UND Funken; voll => unsichtbar). Die Kurve deckt beide moeglichen Skalen
--      ab (0..1 und 0..100): ab 99,5 % des Endwerts 0 (Spieltest: bei vollem Mana rieselte es trotzdem).
--   5-Sekunden-Regel (Mana, classic-artig): nach jedem eigenen erfolgreichen Zauber (UNIT_SPELLCAST_SUCCEEDED "player", nur
--      der Zeitpunkt) beginnt die Anzeige erst CFG.castLock s spaeter. Energie/Fokus ohne Sperre.
--   Ereignis-Takt (Hauptweg bei secret Werten, Spieltest: in Forever ist UnitPower auch ausserhalb des Kampfs secret, und
--      das Kurven-Alpha blendete nicht aus): UNIT_POWER_FREQUENT/UNIT_POWER_UPDATE kommen nur, wenn sich die Ressource aendert;
--      bei voller Ressource kommt nichts mehr. Also "regeneriert" <=> letzte Aenderung der eigenen Ressource (Payload-Token nach
--      Secret-Pruefung; secret/fehlend => jedes Ereignis) vor weniger als CFG.tickWindow s (Forever-Tick ~2 s) UND die
--      5-s-Sperre ist vorbei (Ausgeben faellt damit weg). Das Kurven-Alpha bleibt nur Zusatz (Debug zeigt, ob es greift).
-- state.reason nennt den Grund (fuer /vials debug): aktiv | aktiv(tick) | voll | 5s-regel | kein-anstieg | kein-tick |
-- keine-regeneration | test.
-- TYPES: Mana, Fokus, Energie regenerieren von selbst; Wut, Runenmacht, Astralmacht, Wahnsinn, Zorn, Pein usw. nicht.
-- /vials test mana: CFG.testSecs s Sprudeln und Funkenspruehen, auch bei voller Ressource.
-- Regeneration deutlich zeigen (Option liquid.regenPulse, Standard aus; Hotfix 1.1.2): setzt die Mana-Regeneration nach der
--   5-Sekunden-Regel wieder ein, gibt es einmal einen Lichtimpuls am Fuellungsende (Halo + Kern, uf-fx-burst), einen
--   Funkenstoss, sofort volles Sprudeln und eine kraeftigere Welle. Erkannt ueber dieselbe Entscheidung wie das Sprudeln
--   (decide): nach einem eigenen Zauber (state.lockSeen) und Mana wechselt der Grund auf aktiv bzw. aktiv(tick). Lesbar:
--   Anstieg verglichen; secret (Kampf, Forever auch draussen): nur der Ereignis-Takt - kein Secret wird verglichen.
--   Mini-Vorschau: Fizz.TestPulse (eigene Roehre, nur mit eingeschalteter Option).
-- Countdown bis zur Regeneration (Option liquid.regenCountdown, Standard aus; Hotfix 1.1.3): nach jedem eigenen erfolgreichen
--   Zauber (UNIT_SPELLCAST_SUCCEEDED "player", derselbe Zeitpunkt wie die 5-s-Sperre, nur bei Mana) laeuft rechts neben dem Ende
--   der eigenen Mana-Roehre ein kleiner Ring (Bronze-Fassung uf-ziel-aura, Glasgrund) in CFG.castLock s voll, optional mit
--   Sekundenzahl (liquid.regenSeconds). Gerechnet wird nur mit eigenen GetTime-Zeitpunkten - kein Secret wird gelesen. Fuellung:
--   Cooldown-Frame (Swipe mit runder Maske, rueckwaerts = waechst); fehlt er, waechst die Deckkraft einer Scheibe. Lesbar und voll
--   (z. B. Zauber ohne Kosten): Ring unsichtbar. Bei 0 verschwindet er; ist der Impuls an, kommt er lesbar sofort (nicht voll),
--   secret mit dem ersten Takt der Regeneration (wie bisher). Unabhaengig vom Effekte-Schalter (eigener OnUpdate nur solange er
--   laeuft). Mini-Vorschau: Fizz.TestCountdown (eigene Roehre, danach ggf. der Impuls).
-- 5-Sekunden-Regel nur bei Manakosten (Option liquid.regenCostOnly, Standard an; 1.2.0): UNIT_SPELLCAST_SUCCEEDED zaehlt (Sperre,
--   Countdown, Impuls) nur, wenn C_Spell.GetSpellPowerCost (bzw. GetSpellPowerCost) zum gewirkten Zauber einen Manaeintrag mit Kosten
--   > 0 liefert (Fizz.CastCounts: true | false | nil). nil = nicht pruefbar (Funktion fehlt, Zauber-ID oder Kosten secret, z. B. im
--   Kampf/Forever) => Rueckfall wie bisher: der Zauber zaehlt. Zauber ohne Manakosten (Schlafsack, Reittier) starten nichts.
-- Darstellung "Toenung" (liquid.regenStyle = ring | tint | both, Standard ring; 1.2.0): bei aktiver Regeneration (Mana, Regeneration
--   moeglich, nicht voll wenn lesbar) traegt die Mana-Roehre eine Toenung (additiv, Ressourcenfarbe aufgehellt, in der Maske der
--   Roehre). Zaubert man, verschwindet sie und kommt in CFG.castLock s zurueck: regenTintMode fade = Deckkraft waechst, sweep =
--   von links nach rechts gefuellt (Clip-Frame). Am Ende ein kleiner Glanz (uf-fx-burst) von 70 % der Roehre zum Roehrenende
--   (regenGleam, Standard an). Der Ring bleibt bei "tint" aus, bei "both" laufen beide. Alles haengt am Schalter regenCountdown.
--   Gerechnet wird nur mit eigenen GetTime-Zeitpunkten; Fizz.TintPhase/Fizz.GleamPhase sind reine Funktionen (Tests).
local ADDON_NAME, ns = ...
local Compat = ns.Compat

local Fizz = {}
ns.LiquidFizz = Fizz

local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"
-- Texturen (austauschbar): Atlanten mit n Zellen (waagrecht); cells = genutzte Zellen
Fizz.TEX = {
    bubble = { path = MEDIA .. "uf-fx2-bubbles", n = 8, cells = { 1, 2, 3, 4, 5 } },
    pop = { path = MEDIA .. "uf-fx2-pop", n = 4, cells = { 2, 3, 4 } },
    spark = { path = MEDIA .. "uf-fx2-sparks", n = 8, cells = { 2, 3, 4, 6, 7 } },
}
Fizz.TYPES = { [0] = true, [2] = true, [3] = true }           -- Enum.PowerType: Mana, Focus, Energy
Fizz.TOKENS = { MANA = true, FOCUS = true, ENERGY = true }
Fizz.PULSE_TEX = MEDIA .. "uf-fx-burst"
-- Impuls: Dauer (s), Halo-Groesse (x Hoehe, von..bis), Kern-Groesse (x Hoehe), Deckkraft, Funken im Stoss, Wellen-Staerke
Fizz.PULSE = { secs = 0.9, haloFrom = 1.6, haloTo = 4.2, core = 1.4, alpha = 1.0, coreA = 0.9, sparks = 8, kick = 0.45 }
-- Countdown-Ring: Fassung (Bronze) und runde Maske (Swipe/Glasgrund)
Fizz.COUNTDOWN_TEX = { ring = MEDIA .. "uf-ziel-aura", disc = "Interface\\CharacterFrame\\TempPortraitAlphaMask" }
-- Groesse (x Roehrenhoehe, mindestens minPx), Abstand zum Roehrenende (px), Innenflaeche (Anteil der Groesse), Glasgrund
-- (Farbe, Deckkraft), Fuellung (Aufhellung der Ressourcenfarbe, Deckkraft), Schrift (x Groesse, mindestens px)
Fizz.COUNTDOWN = { size = 2.2, minPx = 16, gap = 3, inner = 0.74, back = { 0.03, 0.04, 0.07 }, backA = 0.7, bright = 0.25,
    fillA = 0.95, font = 0.55, fontMin = 7 }
-- hold: an nach dem letzten Anstieg (s); fadeIn/fadeOut (1/s); bright: Aufhellung der Ressourcenfarbe;
-- Blasen: Pool, Abstand (s), Groesse px (min..max), Steigzeit (s), Wackeln (px, Hz), Platzdauer (s), Alpha;
-- Funken: Pool, Abstand (s), Groesse px, Anfangs-Fall (x Hoehe/s), Schwerkraft (x Hoehe/s^2), seitlich (x Hoehe/s), Leben (s);
-- kick*: Wellen-Anregung (s, Staerke); testSecs: Testdauer
Fizz.CFG = { hold = 2.0, castLock = 5, tickWindow = 2.5, fadeIn = 3, fadeOut = 1.2, bright = 0.6,
    bubbles = 8, bubbleEvery = 0.32, sizeMin = 3, sizeMax = 7, riseMin = 1.7, riseMax = 3.3, wobble = 1.0, wobbleHz = 0.8,
    popT = 0.26, bubbleA = 0.95,
    sparks = 10, sparkEvery = 0.13, sparkMin = 4, sparkMax = 8, sparkFall = 0.6, sparkG = 4.5, sparkDrift = 0.4,
    sparkLifeMin = 0.5, sparkLifeMax = 1.0, sparkA = 1.0,
    kickEvery = 0.28, kickStr = 0.12, testSecs = 6 }

local tubes = setmetatable({}, { __mode = "k" })
local WHITE = { 1, 1, 1 }
local state = { mode = "none", prev = nil, last = nil, regen = false, testUntil = 0, castAt = nil, mana = false,
    reason = "-", costOnly = true, ignored = 0 } -- Spieler (global)
local notFullCurve
local listening, evFrame = false, nil
local update -- unten (Ereignis-Auswertung)
local stepPulse -- unten (Bild des Regenerations-Impulses)
local startCountdown, stopCountdown -- unten (Countdown bis zur Regeneration)
local applyTint, finishCountdown, stopRing, layoutTint -- unten (Toenung, Ende des Countdowns, Ring weg, Lage der Toenung)

local addGate -- unten (Gate-Frame je Anzeige)
-- welche Anzeigen der 5-Sekunden-Regel gewuenscht sind (Hauptschalter regenCountdown + Einzelschalter je Anzeige)
-- Vorschau-Test einer einzelnen Anzeige (fz.ovr = { ring, tint, glow, mode }): gilt statt der Einstellungen, bis der Test zu Ende ist
local function ringWanted(fz)
    if fz.ovr then return fz.cdOn == true and fz.ovr.ring == true end
    return fz.cdOn == true and fz.ringOn ~= false
end
local function tintWanted(fz)
    if fz.ovr then return fz.cdOn == true and fz.ovr.tint == true end
    return fz.cdOn == true and fz.tintOn == true
end
local function glowWanted(fz)
    if fz.ovr then return fz.cdOn == true and fz.ovr.glow == true end
    return fz.cdOn == true and fz.glowOn == true
end
local function tintModeOf(fz) return fz.ovr and fz.ovr.mode or fz.tintMode end
-- laeuft ein Vorschau-Test (erzwungen ohne Hauptschalter und/oder mit eigener Anzeige)?
local function testing(fz) return fz.cdForced == true or fz.ovr ~= nil end

local function now() return type(GetTime) == "function" and GetTime() or 0 end

local function free(t)
    if t.SetSnapToPixelGrid then pcall(t.SetSnapToPixelGrid, t, false) end
    if t.SetTexelSnappingBias then pcall(t.SetTexelSnappingBias, t, 0) end
    return t
end

local function cell(t, A, i)
    t:SetTexCoord((i - 1) / A.n, i / A.n, 0, 1)
end

local function sprite(frame, layer, sub, path)
    local t = free(frame:CreateTexture(nil, layer, nil, sub))
    t:SetTexture(path)
    if t.SetBlendMode then t:SetBlendMode("ADD") end
    t:Hide()
    return t
end

--- Anlegen (aus LiquidFx.Attach, nur Ressourcenroehre)
function Fizz.Attach(lb)
    local fx = lb.fx
    local C = Fizz.CFG
    local outer = CreateFrame("Frame", nil, fx.clip)       -- Blasen: im Fluessigkeits-Clip
    local inner = CreateFrame("Frame", nil, outer)
    local sOuter = CreateFrame("Frame", nil, lb.root)       -- Funken: ueber dem Glas, nicht geclippt
    local sInner = CreateFrame("Frame", nil, sOuter)
    local fz = { outer = outer, inner = inner, sOuter = sOuter, sInner = sInner, a = 0, shownA = nil, on = false, kickT = 0,
        sign = 1, nextB = 0, nextS = 0,
        b = {}, bOn = {}, bX = {}, bY = {}, bV = {}, bS = {}, bPh = {}, bPop = {},
        s = {}, sOn = {}, sX = {}, sY = {}, sVX = {}, sVY = {}, sT = {}, sL = {}, sS = {} }
    local ok, m = pcall(inner.CreateMaskTexture, inner)
    if ok and m and pcall(m.SetTexture, m, ns.Liquid.MASK_TEX, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") then fz.mask = m end
    for i = 1, C.bubbles do
        local t = sprite(inner, "ARTWORK", 5, Fizz.TEX.bubble.path)
        if fz.mask then pcall(t.AddMaskTexture, t, fz.mask) end
        fz.b[i], fz.bOn[i], fz.bX[i], fz.bY[i], fz.bV[i], fz.bS[i], fz.bPh[i], fz.bPop[i] = t, false, 0, 0, 0, 4, 0, nil
    end
    for i = 1, C.sparks do
        fz.s[i], fz.sOn[i], fz.sX[i], fz.sY[i], fz.sVX[i], fz.sVY[i], fz.sT[i], fz.sL[i], fz.sS[i] =
            sprite(sInner, "OVERLAY", 4, Fizz.TEX.spark.path), false, 0, 0, 0, 0, 0, 1, 5
    end
    for _, f in ipairs({ outer, sOuter }) do
        f:SetAlpha(0)
        f:Hide()
    end
    -- Impuls (Regeneration deutlich zeigen): eigener, nicht geclippter Frame ueber dem Glas, eigene Deckkraft
    local pf = CreateFrame("Frame", nil, lb.root)
    fz.pFrame = pf
    fz.pHalo = sprite(pf, "OVERLAY", 5, Fizz.PULSE_TEX)
    fz.pCore = sprite(pf, "OVERLAY", 6, Fizz.PULSE_TEX)
    pf:Hide()
    fx.fizz = fz
    tubes[lb] = true
end

local function hideAll(fz)
    for i = 1, #fz.b do fz.bOn[i] = false; fz.b[i]:Hide() end
    for i = 1, #fz.s do fz.sOn[i] = false; fz.s[i]:Hide() end
    fz.outer:Hide()
    fz.sOuter:Hide()
    fz.pulseAt = nil
    fz.pFrame:Hide()
end

--- Option "Regeneration deutlich zeigen" je Roehre (Skin.lua/Preview.lua: nur die Ressourcenroehre des Spielers)
function Fizz.SetPulse(lb, on)
    local fz = lb and lb.fx and lb.fx.fizz
    if not fz then return end
    fz.pulseOn = on == true
    if not fz.pulseOn then
        fz.pulseAt = nil
        fz.pFrame:Hide()
    end
end

--- Option "Countdown bis zur Regeneration" je Roehre (Skin.lua/Preview.lua: nur die Ressourcenroehre des Spielers);
--- seconds = Sekundenzahl im Ring
function Fizz.SetCountdown(lb, on, seconds)
    local fz = lb and lb.fx and lb.fx.fizz
    if not fz then return end
    fz.cdSecs = seconds ~= false
    if testing(fz) and on ~= true then
        -- ein laufender Vorschau-Test ueberlebt das erneute Anwenden der Einstellungen (Fizz.EndTest beendet ihn)
        if fz.cd and fz.cd.num then
            if fz.cdSecs and fz.cdUntil then fz.cd.num:Show() else fz.cd.num:Hide() end
        end
        return
    end
    fz.cdOn = on == true
    fz.cdForced = nil -- Hauptschalter ist jetzt echt an
    if fz.cd and fz.cd.num then
        if fz.cdSecs and fz.cdUntil then fz.cd.num:Show() else fz.cd.num:Hide() end
    end
    if not fz.cdOn then stopCountdown(lb, fz) else applyTint(lb, fz, now()) end
    Fizz.UpdateListening()
    if fz.cdOn and not fz.own then pcall(update) end
end

--- an/aus (Rolle "player-power" bzw. "preview-power" und Effekte an). own = Roehre der Mini-Vorschau (Preview.lua): sprudelt
--- nur im eigenen Test (Fizz.TestTube), echte Ressourcen-Ereignisse und /vials test mana erreichen sie nie
function Fizz.Configure(lb, on, own)
    local fz = lb.fx and lb.fx.fizz
    if not fz then return end
    fz.on = on == true
    fz.own = own == true
    if not fz.on or fz.own then fz.testUntil = 0 end
    if not fz.on then
        fz.a, fz.shownA = 0, nil
        hideAll(fz)
    end
    Fizz.UpdateListening()
    if fz.on and not fz.own then pcall(update) end
end

function Fizz.SetLevel(lb, level)
    local fz = lb.fx.fizz
    fz.outer:SetFrameLevel(level)
    fz.inner:SetFrameLevel(level)
    fz.sOuter:SetFrameLevel(level + 3) -- ueber Glas und Rahmen (lb.top = Grund + 3)
    fz.sInner:SetFrameLevel(level + 3)
    if fz.pFrame then fz.pFrame:SetFrameLevel(level + 3) end
    fz.level = level
    if fz.cd then
        fz.cd.frame:SetFrameLevel(level + 3)
        if fz.cd.swipe then pcall(fz.cd.swipe.SetFrameLevel, fz.cd.swipe, level + 4) end
        fz.cd.top:SetFrameLevel(level + 5)
    end
    if fz.tn then
        fz.tn.frame:SetFrameLevel(level + 1)
        fz.tn.glow:SetFrameLevel(level + 2)
        fz.tn.gleamFrame:SetFrameLevel(level + 4)
    end
end

function Fizz.Layout(lb)
    local fz = lb.fx.fizz
    local root = lb.root
    for _, f in ipairs({ fz.outer, fz.inner, fz.sOuter, fz.sInner, fz.pFrame }) do
        f:ClearAllPoints()
        f:SetAllPoints(root)
    end
    if fz.mask then
        if lb.maskPath then pcall(fz.mask.SetTexture, fz.mask, lb.maskPath, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
        fz.mask:ClearAllPoints()
        fz.mask:SetAllPoints(root)
    end
    fz.tint = nil
    if fz.cd then Fizz.LayoutCountdown(lb) end
    if fz.tn then layoutTint(lb, fz) end
end

-- Erkennung ------------------------------------------------------------------------------------------------------------------
-- liefert Art (oder nil), regeneriert?, Mana? (unbekannt: wie Mana mit Regeneration)
local function powerType()
    local ok, ptype, token = pcall(UnitPowerType, "player")
    if not ok then return nil, true, true end
    if Compat.IsSecret(ptype) then return nil, true, true end
    local tok = type(token) == "string" and not Compat.IsSecret(token) and token or nil
    state.token = tok
    local mana = ptype == 0 or tok == "MANA"
    if tok and Fizz.TOKENS[tok] then return ptype, true, mana end
    return ptype, Fizz.TYPES[ptype] == true, mana
end

local function curveNotFull()
    if notFullCurve ~= nil then return notFullCurve or nil end
    notFullCurve = false
    local C = _G.C_CurveUtil
    if not (C and type(C.CreateCurve) == "function") then return nil end
    local ok, c = pcall(C.CreateCurve)
    if not ok or (type(c) ~= "table" and type(c) ~= "userdata") then return nil end
    -- linear, beide Skalen: 0..1 (voll = 1) und 0..100 (voll = 100); nur um 1 % Fuellung (Skala 0..100) faelschlich aus
    local linear = type(Enum) == "table" and type(Enum.LuaCurveType) == "table" and Enum.LuaCurveType.Linear or 0
    pcall(c.SetType, c, linear)
    for _, p in ipairs({ { 0, 1 }, { 0.985, 1 }, { 0.995, 0 }, { 1.5, 0 }, { 1.6, 1 }, { 98.5, 1 }, { 99.5, 0 }, { 1000, 0 } }) do
        pcall(c.AddPoint, c, p[1], p[2])
    end
    notFullCurve = c
    return c
end

local function setInner(alpha)
    state.innerSecret = Compat.IsSecret(alpha)
    state.gate = alpha -- Gate-Frames der Anzeigen (Ring, Toenung, Strahlen): voll => Alpha 0, sonst 1 (auch secret durchgereicht)
    for lb in pairs(tubes) do
        local fz = lb.fx and lb.fx.fizz
        if fz and fz.gates and not fz.own then
            for _, g in ipairs(fz.gates) do pcall(g.SetAlpha, g, alpha) end
        end
    end
    local okAll = true
    for lb in pairs(tubes) do
        local fz = lb.fx and lb.fx.fizz
        if fz and fz.on and not fz.own then
            local ok1 = pcall(fz.inner.SetAlpha, fz.inner, alpha)
            local ok2 = pcall(fz.sInner.SetAlpha, fz.sInner, alpha)
            okAll = okAll and ok1 and ok2
        end
    end
    state.alphaOk = okAll -- Debug: nahm Frame:SetAlpha den (secret) Wert an?
end

local function wakeAll()
    local any = false
    for lb in pairs(tubes) do
        local fz = lb.fx and lb.fx.fizz
        if fz and fz.on and not fz.own then
            lb.fx.busy = true
            any = true
        end
    end
    if any and ns.Liquid.Wake then ns.Liquid.Wake() end
end

--- Ressource des Spielers neu lesen (Ereignis): Weg a (lesbar, vergleichen) oder Weg b (secret, Kurve)
function update()
    local ptype, regen, mana = powerType()
    state.regen, state.mana = regen, mana
    if not mana then -- Formwechsel weg vom Mana: kein Countdown
        for lb in pairs(tubes) do
            local fz = lb.fx and lb.fx.fizz
            if fz and fz.cdUntil and not fz.own then stopCountdown(lb, fz) end
        end
    end
    local okC, cur = pcall(UnitPower, "player")
    local okM, mx = pcall(UnitPowerMax, "player")
    local c, m = okC and Compat.Num(cur) or nil, okM and Compat.Num(mx) or nil
    local testing = now() < state.testUntil
    if c and m then
        if state.mode ~= "num" or testing then setInner(1) end
        state.mode, state.cur, state.max = "num", c, m
        if regen and state.prev and c > state.prev and c < m then state.last = now() end
        if c >= m or (state.prev and c < state.prev) then state.last = nil end
        state.prev = c
    else
        state.mode, state.prev, state.last, state.cur, state.max = "secret", nil, nil, nil, nil
        local curve = regen and not testing and curveNotFull() or nil
        local fn = _G.UnitPowerPercent
        if curve and type(fn) == "function" then
            local ok, a = pcall(fn, "player", ptype, false, curve)
            if ok and (Compat.IsSecret(a) or a ~= nil) then setInner(a) else setInner(1) end -- secret Alpha nur durchgereicht
        else
            setInner(1)
        end
    end
    wakeAll()
    local tintT = now() -- Toenung der Mana-Roehre nach dem neuen Zustand
    for lb in pairs(tubes) do
        local fz = lb.fx and lb.fx.fizz
        if fz and fz.tn and not fz.own then applyTint(lb, fz, tintT) end
    end
end
Fizz.Update = update

--- Option "nur bei Manakosten" (global, Standard an)
function Fizz.SetCostOnly(on) state.costOnly = on ~= false end

--- Kostet der Zauber Mana? true | false | nil (nicht pruefbar: Funktion fehlt, Zauber-ID/Kosten secret, Aufruf scheitert).
--- Quelle: C_Spell.GetSpellPowerCost(zauber) -> Liste { type, cost, minCost, costPercent, costPerSec }; Mana = Enum.PowerType.Mana (0).
function Fizz.CastCounts(spellID)
    local id = Compat.Num(spellID)
    if not id then return nil end
    local fn = (type(_G.C_Spell) == "table" and _G.C_Spell.GetSpellPowerCost) or _G.GetSpellPowerCost
    if type(fn) ~= "function" then return nil end
    local ok, costs = pcall(fn, id)
    if not ok or type(costs) ~= "table" or Compat.IsSecret(costs) then return nil end
    local manaType = (type(_G.Enum) == "table" and type(_G.Enum.PowerType) == "table" and _G.Enum.PowerType.Mana) or 0
    for _, c in ipairs(costs) do
        if type(c) == "table" and not Compat.IsSecret(c) and Compat.Num(c.type) == manaType then
            local any, unreadable = false, true
            for _, key in ipairs({ "cost", "minCost", "costPercent", "costPerSec" }) do
                local v = Compat.Num(c[key])
                if v ~= nil then
                    unreadable = false
                    if v > 0 then any = true end
                end
            end
            if any then return true end
            if unreadable then return nil end
        end
    end
    return false
end

--- ein eigener Zauber zaehlt: 5-Sekunden-Sperre, Impuls-Vormerkung, Countdown/Toenung starten
local function registerCast(t)
    state.castAt = t -- 5-Sekunden-Regel (nur der Zeitpunkt)
    state.last = nil
    state.lockSeen = true -- Impuls, sobald danach die Regeneration einsetzt
    if state.mana then
        for lb in pairs(tubes) do
            local fz = lb.fx and lb.fx.fizz
            if fz and fz.cdOn and not fz.own then startCountdown(lb, fz, t) end
        end
    end
end

local function onEvent(_, event, unit, token, spellID)
    if unit ~= "player" then return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        -- Argumente: Einheit, Zauber-GUID, Zauber-ID
        if state.costOnly and Fizz.CastCounts(spellID) == false then
            state.ignored = (state.ignored or 0) + 1 -- ohne Manakosten: keine Sperre, kein Countdown
            return
        end
        registerCast(now())
        return
    end
    if event == "UNIT_POWER_FREQUENT" or event == "UNIT_POWER_UPDATE" then
        -- Takt: Aenderung der eigenen Ressource (fremder Token, z. B. Combo-Punkte, zaehlt nicht)
        local tok = type(token) == "string" and not Compat.IsSecret(token) and token or nil
        if not tok or not state.token or tok == state.token then state.tickAt = now() end
    end
    pcall(update)
end

--- Soll gerade sprudeln? Liefert want, sure (sicher regenerierend: Welle anregen), Grund
local function decide(t)
    local C = Fizz.CFG
    if t < state.testUntil then return true, true, "test" end
    if not state.regen then return false, false, "keine-regeneration" end
    if state.mana and state.castAt and t - state.castAt < C.castLock then return false, false, "5s-regel" end
    if state.mode == "num" then
        if state.cur and state.max and state.cur >= state.max then return false, false, "voll" end
        if state.last and t - state.last < C.hold then return true, true, "aktiv" end
        return false, false, "kein-anstieg"
    end
    if state.mode == "secret" then
        if state.tickAt and t - state.tickAt < C.tickWindow then return true, false, "aktiv(tick)" end
        return false, false, "kein-tick"
    end
    return false, false, "-"
end

--- Ereignisse nur, solange eine Ressourcenroehre sprudeln darf
function Fizz.UpdateListening()
    local want = false
    for lb in pairs(tubes) do
        local fz = lb.fx and lb.fx.fizz
        if fz and (fz.on or fz.cdOn) and not fz.own then want = true end
    end
    if want == listening then return end
    listening = want
    if not evFrame then
        evFrame = CreateFrame("Frame")
        evFrame:SetScript("OnEvent", onEvent)
    end
    for _, ev in ipairs({ "UNIT_POWER_FREQUENT", "UNIT_POWER_UPDATE", "UNIT_DISPLAYPOWER", "UNIT_SPELLCAST_SUCCEEDED" }) do
        if want then
            if not pcall(evFrame.RegisterUnitEvent, evFrame, ev, "player") then pcall(evFrame.RegisterEvent, evFrame, ev) end
        else
            pcall(evFrame.UnregisterEvent, evFrame, ev)
        end
    end
    if not want then state.mode, state.prev, state.last = "none", nil, nil end
end
function Fizz.IsListening() return listening end
function Fizz.State() return state end

--- Zustand einer Roehre fuer /vials debug: Ausblend-Alpha, aktive Blasen/Funken
function Fizz.TubeInfo(lb)
    local fz = lb and lb.fx and lb.fx.fizz
    if not fz then return nil end
    local nb, ns_ = 0, 0
    for i = 1, #fz.b do if fz.bOn[i] then nb = nb + 1 end end
    for i = 1, #fz.s do if fz.sOn[i] then ns_ = ns_ + 1 end end
    return fz.a, nb, ns_, fz.on
end

--- Testmodus: sprudelt CFG.testSecs s ohne echte Regeneration, auch bei voller Ressource
function Fizz.Test()
    state.testUntil = now() + Fizz.CFG.testSecs
    setInner(1)
    wakeAll()
end

--- Mini-Vorschau: eine eigene Roehre CFG.testSecs s sprudeln lassen (unabhaengig vom Spieler-Zustand). Liefert true, wenn sie
--- sprudeln darf (Effekte an).
function Fizz.TestTube(lb)
    local fz = lb and lb.fx and lb.fx.fizz
    if not (fz and fz.on and fz.own) then return false end
    fz.testUntil = now() + Fizz.CFG.testSecs
    pcall(fz.inner.SetAlpha, fz.inner, 1)
    pcall(fz.sInner.SetAlpha, fz.sInner, 1)
    lb.fx.busy = true
    if ns.Liquid.Wake then ns.Liquid.Wake() end
    return true
end

--- Mini-Vorschau: Countdown an der eigenen Roehre (nur mit eingeschalteter Option); danach, falls an, der Impuls. Liefert true,
--- wenn er laeuft.
--- style = nil: die eingestellten Anzeigen; "ring" | "tint" (Einblenden) | "fill" (von links fuellen) | "glow" (Strahlen): genau diese
--- eine Anzeige, unabhaengig von den Einstellungen (Ablauf: 5 s Warten, dann Regeneration)
Fizz.TEST_STYLES = { ring = { ring = true }, tint = { tint = true, mode = "fade" }, fill = { tint = true, mode = "sweep" },
    glow = { glow = true } }
function Fizz.TestCountdown(lb, style)
    local fz = lb and lb.fx and lb.fx.fizz
    if not (fz and fz.own) then return false end
    local ovr = style ~= nil and Fizz.TEST_STYLES[style] or nil
    if style ~= nil and not ovr then return false end
    if testing(fz) then Fizz.EndTest(lb) end -- ein neuer Test setzt den laufenden sauber zurueck
    fz.ovr = ovr
    -- Vorschau: der Test laeuft auch ohne eingeschalteten Hauptschalter (dann nur fuer die Dauer des Tests)
    if not fz.cdOn then fz.cdOn, fz.cdForced = true, true end
    if not (ringWanted(fz) or tintWanted(fz) or glowWanted(fz)) then
        Fizz.EndTest(lb)
        return false
    end
    return startCountdown(lb, fz, now())
end

--- Vorschau-Test abbrechen bzw. beenden: eigene Anzeige und erzwungener Hauptschalter weg, Anzeigen zurueck in den Ruhezustand
function Fizz.EndTest(lb)
    local fz = lb and lb.fx and lb.fx.fizz
    if not fz or not testing(fz) then return end
    local wasForced = fz.cdForced == true
    fz.ovr, fz.cdForced, fz.holdEnd = nil, nil, nil
    if wasForced then fz.cdOn = false end
    stopRing(lb, fz)
    fz.gleamAt, fz.glowAt, fz.cdEnd = nil, nil, nil
    if fz.tn then fz.tn.gleamFrame:Hide() end
    if fz.cd and fz.cd.frame then fz.cd.frame:Hide() end
    applyTint(lb, fz, now())
    Fizz.UpdateListening()
end

--- Mini-Vorschau: Regenerations-Impuls an der eigenen Roehre (nur mit Effekten und eingeschalteter Option). Liefert true,
--- wenn er laeuft.
function Fizz.TestPulse(lb)
    local fz = lb and lb.fx and lb.fx.fizz
    if not (fz and fz.on and fz.own and fz.pulseOn) then return false end
    fz.testUntil = now() + Fizz.CFG.testSecs
    fz.pulseAt = -1 -- im naechsten Bild starten (Zeit aus dem Treiber)
    pcall(fz.inner.SetAlpha, fz.inner, 1)
    pcall(fz.sInner.SetAlpha, fz.sInner, 1)
    lb.fx.busy = true
    if ns.Liquid.Wake then ns.Liquid.Wake() end
    return true
end

-- Countdown bis zur Regeneration ----------------------------------------------------------------------------------------------
local function call(obj, m, ...)
    local fn = obj and obj[m]
    if type(fn) ~= "function" then return false end
    return (pcall(fn, obj, ...))
end

--- Ring anlegen (erst beim ersten Start): Glasgrund, Fuellung (Cooldown-Swipe bzw. Scheibe), Fassung und Zahl darueber
local function buildCountdown(lb, fz)
    local T, K = Fizz.COUNTDOWN_TEX, Fizz.COUNTDOWN
    local gate = addGate(fz, CreateFrame("Frame", nil, lb.root))
    local f = CreateFrame("Frame", nil, gate)
    local cd = { frame = f, gate = gate }
    cd.back = free(f:CreateTexture(nil, "BACKGROUND"))
    cd.back:SetTexture(T.disc)
    cd.back:SetVertexColor(K.back[1], K.back[2], K.back[3], K.backA)
    local okC, sw = pcall(CreateFrame, "Cooldown", nil, f)
    if okC and type(sw) == "table" and type(sw.SetCooldown) == "function" then
        cd.swipe = sw
        call(sw, "SetSwipeTexture", T.disc)
        call(sw, "SetUseCircularEdge", true)
        call(sw, "SetDrawEdge", false)
        call(sw, "SetDrawBling", false)
        call(sw, "SetHideCountdownNumbers", true)
        call(sw, "SetReverse", true) -- der Swipe deckt den abgelaufenen Teil: der Ring laeuft voll
        cd.state = "swipe"
    else
        if okC and type(sw) == "table" and type(sw.Hide) == "function" then pcall(sw.Hide, sw) end
        cd.disc = free(f:CreateTexture(nil, "ARTWORK"))
        cd.disc:SetTexture(T.disc)
        cd.state = "scheibe"
    end
    cd.top = CreateFrame("Frame", nil, f)
    cd.top:SetAllPoints(f)
    cd.ring = free(cd.top:CreateTexture(nil, "OVERLAY", nil, 1))
    cd.ring:SetTexture(T.ring)
    cd.ring:SetAllPoints(cd.top)
    cd.num = cd.top:CreateFontString(nil, "OVERLAY")
    cd.num:SetPoint("CENTER", cd.top, "CENTER", 0, 0)
    cd.num:Hide()
    f:Hide()
    f:SetScript("OnUpdate", function() Fizz.StepCountdown(lb) end)
    fz.cd = cd
    if fz.level then Fizz.SetLevel(lb, fz.level) end
    Fizz.LayoutCountdown(lb)
    return cd
end

--- Lage und Groesse: rechts neben dem Roehrenende (Kapselrahmen bzw. Wurzel), senkrecht mittig
function Fizz.LayoutCountdown(lb)
    local fz = lb.fx.fizz
    local cd, K = fz.cd, Fizz.COUNTDOWN
    if not cd then return end
    local size = math.max(K.minPx, math.floor((lb.h or 10) * K.size + 0.5))
    local anchor = lb.right or lb.root
    cd.frame:ClearAllPoints()
    cd.frame:SetPoint("LEFT", anchor, "RIGHT", K.gap, 0)
    cd.frame:SetSize(size, size)
    local inner = size * K.inner
    for _, t in ipairs({ cd.back, cd.swipe, cd.disc }) do
        if t then
            t:ClearAllPoints()
            t:SetPoint("CENTER", cd.frame, "CENTER", 0, 0)
            t:SetSize(inner, inner)
        end
    end
    local fs = math.max(K.fontMin, math.floor(size * K.font + 0.5))
    if cd.fontSize ~= fs then
        cd.fontSize = fs
        local ok, used = false, false
        if ns.Fonts and ns.Fonts.ApplyDefault then ok, used = pcall(ns.Fonts.ApplyDefault, cd.num, fs) end
        if not (ok and used) then
            call(cd.num, "SetFontObject", "GameFontHighlightSmall")
            call(cd.num, "SetFont", STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", fs, "OUTLINE")
        end
    end
    fz.cdTint = nil
end

--- Fuellfarbe: Ressourcenfarbe, aufgehellt (nur bei Farbwechsel)
local function tintCountdown(lb, fz)
    if fz.cdTint == lb.tint then return end
    fz.cdTint = lb.tint
    local cd, K = fz.cd, Fizz.COUNTDOWN
    local c, k = lb.tint or WHITE, K.bright
    local r, g, b = c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k
    if cd.swipe then call(cd.swipe, "SetSwipeColor", r, g, b, K.fillA) end
    if cd.disc then cd.disc:SetVertexColor(r, g, b) end
end

--- Countdown starten bzw. neu starten (t0 = eigener Zeitpunkt); liefert true, wenn er laeuft
function startCountdown(lb, fz, t0)
    if not (fz.cdOn and lb.root and t0) then return false end
    local secs = Fizz.CFG.castLock
    fz.cdStart, fz.cdUntil, fz.cdShown, fz.cdHidden = t0, t0 + secs, nil, nil
    fz.gleamAt, fz.glowAt, fz.cdEnd, fz.holdEnd = nil, nil, nil, nil
    if fz.tn then fz.tn.gleamFrame:Hide() end
    if ringWanted(fz) then
        local cd = fz.cd or buildCountdown(lb, fz)
        tintCountdown(lb, fz)
        if cd.swipe then
            call(cd.swipe, "SetCooldown", t0, secs)
            call(cd.swipe, "Show")
        end
        if fz.cdSecs then cd.num:Show() else cd.num:Hide() end
        cd.frame:SetAlpha(1)
        cd.frame:Show()
        Fizz.StepCountdown(lb)
    elseif fz.cd then
        fz.cd.frame:Hide()
    end
    if tintWanted(fz) or glowWanted(fz) then
        applyTint(lb, fz, t0)
        if fz.tn then fz.tn.drv:Show() end
    end
    return fz.cdUntil ~= nil
end

--- nur der Ring: Zeitpunkte und Bild weg (die Toenung bleibt Sache von applyTint)
function stopRing(_, fz)
    fz.cdStart, fz.cdUntil, fz.cdShown, fz.cdHidden = nil, nil, nil, nil
    if fz.cd then
        if fz.cd.swipe then call(fz.cd.swipe, "Clear") end
        fz.cd.num:Hide()
        fz.cd.frame:Hide()
    end
end

--- Countdown abbrechen (Option aus, Formwechsel): Ring weg, Glanz weg, Toenung zurueck in den Ruhezustand
function stopCountdown(lb, fz)
    stopRing(lb, fz)
    fz.gleamAt = nil
    if fz.tn then
        fz.tn.gleamFrame:Hide()
        applyTint(lb, fz, now())
    end
end


--- Impuls bei 0: Vorschau immer (falls an); echt nur lesbar und nicht voll - secret bleibt es beim ersten Takt (decide)
local function countdownDone(lb, fz)
    if not (fz.on and fz.pulseOn) then return end
    if fz.own then
        Fizz.TestPulse(lb)
        return
    end
    if state.mode == "num" and state.lockSeen and state.cur and state.max and state.cur < state.max then
        state.lockSeen = false
        fz.pulseAt = -1
        state.pulses = (state.pulses or 0) + 1
        lb.fx.busy = true
        if ns.Liquid.Wake then ns.Liquid.Wake() end
    end
end

--- Countdown ist abgelaufen (vom Ring oder der Toenung, wer zuerst merkt): Ring weg, Toenung voll, Strahlen setzen ein (die
--- Regeneration beginnt jetzt), Glanz, ggf. Impuls. Ein Vorschau-Test zeigt die Regeneration danach noch holdSecs lang.
function finishCountdown(lb, fz)
    if not fz.cdUntil then return end
    stopRing(lb, fz)
    local t = now()
    fz.cdEnd = t -- secret: das Takt-Fenster beginnt hier (der erste Regenerations-Takt kommt erst spaeter)
    local rays = glowWanted(fz)
    if rays then fz.glowAt = t end
    applyTint(lb, fz, t)
    local shows = tintWanted(fz) or rays
    local gleam = shows and fz.gleamOn ~= false and fz.tn ~= nil
    if gleam then fz.gleamAt = t end
    if fz.tn and (gleam or rays) then fz.tn.drv:Show() end
    countdownDone(lb, fz)
    if testing(fz) then
        if shows and fz.tn then
            fz.holdEnd = t + Fizz.TINT.holdSecs
            fz.tn.drv:Show()
        elseif not gleam then
            Fizz.EndTest(lb) -- Vorschau-Test ohne Anzeige danach ist zu Ende
        end
    end
end

--- Ein Bild des Rings (OnUpdate, nur solange er laeuft): Zahl, Rueckfall-Fuellung, Ende
function Fizz.StepCountdown(lb)
    local fz = lb.fx and lb.fx.fizz
    if not (fz and fz.cd and fz.cdUntil) then return end
    local cd, t = fz.cd, now()
    local left = fz.cdUntil - t
    if left <= 0 then
        finishCountdown(lb, fz)
        return
    end
    tintCountdown(lb, fz)
    -- lesbar und voll (Zauber ohne Kosten): nichts zu zaehlen, Ring unsichtbar
    local full = (not fz.own and state.mode == "num" and state.cur and state.max and state.cur >= state.max) == true
    if fz.cdHidden ~= full then
        fz.cdHidden = full
        cd.frame:SetAlpha(full and 0 or 1)
    end
    if cd.disc then cd.disc:SetAlpha(Fizz.COUNTDOWN.fillA * math.min(1, (t - fz.cdStart) / Fizz.CFG.castLock)) end
    local n = math.ceil(left - 1e-6)
    if fz.cdShown ~= n then
        fz.cdShown = n
        cd.num:SetText(tostring(n))
    end
end

--- Zustand fuer /vials debug: "aus" | "an" | Rest in s, dazu der Fuellweg (swipe | scheibe | -)
function Fizz.CountdownInfo(lb)
    local fz = lb and lb.fx and lb.fx.fizz
    local how = fz and fz.cd and fz.cd.state or "-"
    if not (fz and fz.cdOn) then return "aus", how end
    if fz.cdUntil then return string.format("%.1fs", math.max(0, fz.cdUntil - now())), how end
    return "an", how
end

-- Anzeige der 5-Sekunden-Regel: Toenung, Strahlen, Glanz, Vorderkante (regenRing/regenTint/regenGlow) ---------------------------
-- Toenung: weisse Flaeche, additiv, Ressourcenfarbe aufgehellt (tint), in der Maske der Roehre; im Ruhezustand (Regeneration)
-- sichtbar, beim Zauber weg, in castLock s zurueck (fade: Deckkraft, sweep: von links ueber die ganze Fuellung; zeitbasiert ueber
-- GetTime, synchron zum Ring, StatusBar-Wert = Zeitanteil). Sweep traegt eine kleine helle Vorderkante an der Fuellkante.
-- Strahlen: dezenter Kantenglanz entlang Ober- und Unterkante (je drei duenne Streifen mit fallender Deckkraft, ohne die runden
-- Kappen). Sie leuchten NICHT waehrend der 5-s-Wartezeit, sondern setzen erst mit dem Beginn der Regeneration ein (weich) und
-- bleiben, solange Mana nicht voll ist. Glanz: uf-fx-burst, kurz von gleamFrom (Anteil der Roehrenlaenge) zum Roehrenende, Groesse
-- x Roehrenhoehe.
-- Sichtbarkeit: nur waehrend wirklich regeneriert wird (Mana nicht voll). Lesbar: UnitPower verglichen; secret: Ereignis-Takt
-- (tickAt) bzw. laufender Countdown (ein Zauber mit Manakosten senkt das Mana), dazu ein Gate-Frame je Anzeige, dessen Alpha das
-- secret Kurven-Alpha aus UnitPowerPercent (voll = 0) durchgereicht bekommt (setInner/setGates) - nie ein Secret-Vergleich.
Fizz.TINT = { tex = "Interface\\Buttons\\WHITE8X8", bright = 0.45, alpha = 0.38, gleamSecs = 0.55, gleamFrom = 0.7, gleamSize = 2.2,
    frontSize = 1.6, frontA = 0.7, holdSecs = 3 } -- holdSecs: ein Vorschau-Test zeigt die einsetzende Regeneration noch so lange (s)
-- Strahlen: leuchten NICHT waehrend der 5-Sekunden-Wartezeit, sondern setzen erst mit der Regeneration ein (weich in fadeIn s)
Fizz.GLOW = { strips = { 1, 0.55, 0.25 }, thick = 0.07, alpha = 0.6, inset = 0.45, bright = 0.7, fadeIn = 0.5 }

--- Phase der Anzeige nach einem Zauber: Deckkraft 0..1 und gefuellter Anteil 0..1 (fade: Deckkraft waechst, sweep: von links)
function Fizz.TintPhase(mode, elapsed, secs)
    local p = 1
    if type(secs) == "number" and secs > 0 and type(elapsed) == "number" then p = math.max(0, math.min(1, elapsed / secs)) end
    if mode == "sweep" then return 1, p end
    return p, 1
end

--- Phase des Glanzes: Lage 0..1 entlang der Roehre und Deckkraft; nil ausserhalb der Dauer
function Fizz.GleamPhase(elapsed)
    local G = Fizz.TINT
    if type(elapsed) ~= "number" or elapsed < 0 or elapsed >= G.gleamSecs then return nil end
    local p = elapsed / G.gleamSecs
    return G.gleamFrom + (1 - G.gleamFrom) * p, math.sin(p * math.pi)
end

--- Gate-Frame anmelden: sein Alpha traegt das (secret) Kurven-Alpha; eigene Roehren (Vorschau) bleiben bei 1
function addGate(fz, frame)
    fz.gates = fz.gates or {}
    fz.gates[#fz.gates + 1] = frame
    if not fz.own and state.gate ~= nil then pcall(frame.SetAlpha, frame, state.gate) end
    return frame
end

--- sichtbar, solange wirklich regeneriert wird (Mana, Regeneration moeglich, nicht voll); Vorschau-Roehren immer
local function regenVisible(fz, t)
    if fz.own then return true end
    if not (state.regen and state.mana) then return false end
    if state.mode == "num" then return not (state.cur and state.max and state.cur >= state.max) end
    if state.mode == "secret" then
        if fz.cdUntil then return true end -- ein Zauber mit Manakosten laeuft: das Mana ist nicht voll
        -- gerade zu Ende gelaufen: die Regeneration beginnt jetzt, der erste Takt kommt erst bis zu 2 s spaeter - ohne diese Bruecke
        -- verschwaende die Toenung am Ende der 5 s kurz und spraenge dann wieder herein
        if fz.cdEnd and t - fz.cdEnd < Fizz.CFG.tickWindow then return true end
        return state.tickAt ~= nil and t - state.tickAt < Fizz.CFG.tickWindow
    end
    return false
end

local function rootSize(lb)
    local w, h = 100, 10
    if lb.root then
        local okW, rw = pcall(lb.root.GetWidth, lb.root)
        local okH, rh = pcall(lb.root.GetHeight, lb.root)
        if okW and Compat.Num(rw) and rw > 0 then w = rw end
        if okH and Compat.Num(rh) and rh > 0 then h = rh end
    end
    return w, h
end

-- Toenung: eine StatusBar ueber exakt der Fuellung (Rohrbeginn bis Fuellungsende, wie fx.clip). Ihr Wert (0..1, unser eigener Zeitanteil)
-- bestimmt, wie weit die Toenung von links gefuellt ist - die Engine legt die Kante, es wird keine Breite gelesen (die Fuellbreite
-- ist in Forever secret) und die Fuellung laeuft immer ueber die ganze sichtbare Fuellung, linear ueber die vollen 5 s.
local function buildTint(lb, fz)
    local tn = {}
    -- Toenung: Gate im Fluessigkeits-Clip (nur ueber der Fuellung), darin die Anzeige, darin die Fuell-Leiste
    tn.gateClip = addGate(fz, CreateFrame("Frame", nil, lb.fx.clip))
    tn.frame = CreateFrame("Frame", nil, tn.gateClip)
    tn.bar = CreateFrame("StatusBar", nil, tn.frame)
    tn.bar:SetAllPoints(lb.fx.clip)
    pcall(tn.bar.SetMinMaxValues, tn.bar, 0, 1)
    pcall(tn.bar.SetStatusBarTexture, tn.bar, Fizz.TINT.tex)
    pcall(tn.bar.SetValue, tn.bar, 0)
    local okT, bt = pcall(tn.bar.GetStatusBarTexture, tn.bar)
    tn.barTex = okT and type(bt) == "table" and bt or nil
    if tn.barTex then
        free(tn.barTex)
        if tn.barTex.SetBlendMode then tn.barTex:SetBlendMode("ADD") end
        local ok, m = pcall(tn.frame.CreateMaskTexture, tn.frame)
        if ok and m and pcall(m.SetTexture, m, ns.Liquid.MASK_TEX, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") then
            tn.mask = m
            pcall(tn.barTex.AddMaskTexture, tn.barTex, m)
        end
    end
    -- Strahlen, Glanz und Vorderkante: Gate auf der Wurzel (nicht geclippt)
    tn.gateTop = addGate(fz, CreateFrame("Frame", nil, lb.root))
    tn.glow = CreateFrame("Frame", nil, tn.gateTop)
    tn.strips = {}
    for k = 1, #Fizz.GLOW.strips do
        for e = 1, 2 do -- 1 = Oberkante, 2 = Unterkante
            local t = free(tn.glow:CreateTexture(nil, "ARTWORK", nil, 3))
            t:SetTexture(Fizz.TINT.tex)
            if t.SetBlendMode then t:SetBlendMode("ADD") end
            tn.strips[#tn.strips + 1] = { tex = t, k = k, edge = e }
        end
    end
    tn.gleamFrame = CreateFrame("Frame", nil, tn.gateTop)
    tn.gleam = sprite(tn.gleamFrame, "OVERLAY", 6, Fizz.PULSE_TEX)
    tn.front = sprite(tn.gleamFrame, "OVERLAY", 6, Fizz.PULSE_TEX)
    tn.gleamFrame:Hide()
    tn.drv = CreateFrame("Frame", nil, lb.root) -- Treiber: laeuft nur, solange Zeit vergeht (Countdown, Glanz, secret)
    tn.drv:SetScript("OnUpdate", function() Fizz.StepTint(lb) end)
    tn.drv:Hide()
    tn.frame:Hide()
    tn.glow:Hide()
    fz.tn = tn
    if fz.level then Fizz.SetLevel(lb, fz.level) end
    layoutTint(lb, fz)
    return tn
end

function layoutTint(lb, fz)
    local tn = fz.tn
    if not tn then return end
    local w, h = rootSize(lb)
    tn.w, tn.h = w, h
    tn.frame:ClearAllPoints()
    tn.frame:SetAllPoints(lb.root)
    tn.bar:ClearAllPoints()
    tn.bar:SetAllPoints(lb.fx.clip)
    if tn.mask then
        tn.mask:ClearAllPoints()
        tn.mask:SetAllPoints(lb.root)
    end
    tn.glow:ClearAllPoints()
    tn.glow:SetAllPoints(lb.root)
    local G = Fizz.GLOW
    local th, inset = math.max(1, h * G.thick), h * G.inset
    for _, s in ipairs(tn.strips) do
        s.tex:ClearAllPoints()
        local y = (s.k - 1) * th
        if s.edge == 1 then
            s.tex:SetPoint("TOPLEFT", tn.glow, "TOPLEFT", inset, -y)
            s.tex:SetPoint("TOPRIGHT", tn.glow, "TOPRIGHT", -inset, -y)
        else
            s.tex:SetPoint("BOTTOMLEFT", tn.glow, "BOTTOMLEFT", inset, y)
            s.tex:SetPoint("BOTTOMRIGHT", tn.glow, "BOTTOMRIGHT", -inset, y)
        end
        s.tex:SetHeight(th)
    end
    tn.gleamFrame:ClearAllPoints()
    tn.gleamFrame:SetAllPoints(lb.root)
    local g = h * Fizz.TINT.gleamSize
    tn.gleam:SetSize(g, g)
    local f = h * Fizz.TINT.frontSize
    tn.front:SetSize(f, f)
    -- Vorderkante: haengt an der rechten Kante der gefuellten Toenung (Engine-Anker, kein Lesen der Breite)
    tn.front:ClearAllPoints()
    tn.front:SetPoint("CENTER", tn.barTex or lb.root, tn.barTex and "RIGHT" or "LEFT", 0, 0)
    fz.tintF, fz.tintColor = nil, nil
end

--- Zielwerte der Toenung zum Zeitpunkt t: Deckkraft, gefuellter Anteil (nicht regenerierend => 0)
local function layerTarget(fz, t)
    if not regenVisible(fz, t) then return 0, 1 end
    if fz.cdUntil and fz.cdStart then return Fizz.TintPhase(tintModeOf(fz), t - fz.cdStart, fz.cdUntil - fz.cdStart) end
    return 1, 1
end

--- Deckkraft der Strahlen: weg, solange die 5-Sekunden-Wartezeit laeuft (kein Leuchten ohne Regeneration); mit dem Ende der Wartezeit
--- setzen sie weich ein (GLOW.fadeIn) und bleiben, solange wirklich regeneriert wird (Mana nicht voll)
local function glowTarget(fz, t)
    if not regenVisible(fz, t) then return 0 end
    if fz.cdUntil then return 0 end
    if not fz.own and state.mana and state.castAt and t - state.castAt < Fizz.CFG.castLock then return 0 end
    if fz.glowAt then
        local u = (t - fz.glowAt) / Fizz.GLOW.fadeIn
        if u < 1 then return math.max(0, u) end
    end
    return 1
end

local function hideLayers(fz)
    local tn = fz.tn
    if not tn then return end
    tn.frame:Hide()
    tn.glow:Hide()
    tn.gleamFrame:Hide()
    tn.drv:Hide()
    fz.gleamAt = nil
    fz.tintA, fz.tintF, fz.glowA = nil, nil, nil
end

--- Anzeigen anlegen (nur wenn gewuenscht) und auf den Zustand zum Zeitpunkt t bringen
function applyTint(lb, fz, t)
    local wantT, wantG = tintWanted(fz), glowWanted(fz)
    if not (wantT or wantG) then
        hideLayers(fz)
        return
    end
    if not (lb.root and lb.fx and lb.fx.clip) then return end
    local tn = fz.tn or buildTint(lb, fz)
    local a, frac = layerTarget(fz, t)
    local ga = glowTarget(fz, t)
    if fz.tintColor ~= lb.tint then
        fz.tintColor = lb.tint
        local c = lb.tint or WHITE
        local k, G = Fizz.TINT.bright, Fizz.GLOW
        pcall(tn.bar.SetStatusBarColor, tn.bar, c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k, Fizz.TINT.alpha)
        local kg = G.bright
        local r, g, b = c[1] + (1 - c[1]) * kg, c[2] + (1 - c[2]) * kg, c[3] + (1 - c[3]) * kg
        for _, s in ipairs(tn.strips) do s.tex:SetVertexColor(r, g, b, G.alpha * G.strips[s.k]) end
    end
    if fz.tintA ~= a then
        fz.tintA = a
        tn.frame:SetAlpha(a)
    end
    if fz.glowA ~= ga then
        fz.glowA = ga
        tn.glow:SetAlpha(ga)
    end
    if fz.tintF ~= frac then
        fz.tintF = frac
        tn.bar:SetValue(frac) -- sofort, ohne Glaettung: exakt der Zeitanteil
    end
    local on = a > 0 and frac > 0
    tn.frame:SetShown(wantT and on)
    tn.glow:SetShown(wantG and ga > 0)
    -- Vorderkante des Sweeps: kleiner Lichtpunkt an der Fuellkante, solange er laeuft
    local front = wantT and tintModeOf(fz) == "sweep" and fz.cdUntil ~= nil and on and frac < 1
    if front then
        tn.front:SetAlpha(Fizz.TINT.frontA)
        tn.front:Show()
        tn.gleamFrame:Show()
    else
        tn.front:Hide()
        if not fz.gleamAt then tn.gleamFrame:Hide() end
    end
    -- secret: ohne Ereignis laeuft die Sichtbarkeit nur ueber die Zeit ab (Takt-Fenster) - Treiber wach halten
    if (a > 0 or ga > 0) and state.mode == "secret" and not fz.own then tn.drv:Show() end
end

--- Ein Bild (OnUpdate des Treibers): Anzeigen nachfuehren, Ende des Countdowns, Glanz; ohne laufende Zeit ruht der Treiber
function Fizz.StepTint(lb)
    local fz = lb and lb.fx and lb.fx.fizz
    local tn = fz and fz.tn
    if not tn then return end
    local t = now()
    local busy = false
    if fz.cdUntil then
        if t >= fz.cdUntil then
            finishCountdown(lb, fz)
        else
            applyTint(lb, fz, t)
            busy = true
        end
    elseif fz.glowAt then
        applyTint(lb, fz, t) -- Strahlen setzen ein
        if t - fz.glowAt >= Fizz.GLOW.fadeIn then fz.glowAt = nil else busy = true end
    elseif (fz.tintA and fz.tintA > 0 or fz.glowA and fz.glowA > 0) and state.mode == "secret" and not fz.own then
        applyTint(lb, fz, t) -- Takt-Fenster abgelaufen?
        busy = true
    end
    if fz.gleamAt then
        local x, a = Fizz.GleamPhase(t - fz.gleamAt)
        if x then
            tn.gleam:ClearAllPoints()
            tn.gleam:SetPoint("CENTER", lb.root, "LEFT", x * (tn.w or 100), 0)
            tn.gleam:SetAlpha(a)
            tn.gleam:Show()
            tn.gleamFrame:Show()
            busy = true
        else
            fz.gleamAt = nil
            tn.gleam:Hide()
            tn.gleamFrame:Hide()
        end
    end
    -- Vorschau-Test: die einsetzende Regeneration bleibt holdSecs sichtbar, dann ist der Test zu Ende
    if fz.holdEnd then
        if t >= fz.holdEnd then
            Fizz.EndTest(lb)
            return
        end
        busy = true
    end
    if not busy then tn.drv:Hide() end
end

--- Darstellung der 5-Sekunden-Regel je Roehre (Skin.lua/Preview.lua: nur die Mana-Roehre des Spielers):
--- o = { ring, tint, glow (Schalter), mode = fade | sweep, gleam }; ring ist ab Werk an, tint/glow aus
function Fizz.SetRegenStyle(lb, o)
    local fz = lb and lb.fx and lb.fx.fizz
    if not fz then return end
    o = type(o) == "table" and o or {}
    fz.ringOn = o.ring ~= false
    fz.tintOn = o.tint == true
    fz.glowOn = o.glow == true
    fz.tintMode = o.mode == "sweep" and "sweep" or "fade"
    fz.gleamOn = o.gleam ~= false
    if not ringWanted(fz) and fz.cd then -- Ring nicht gewuenscht: Bild weg, Zeitpunkte laufen fuer die anderen Anzeigen weiter
        if fz.cd.swipe then call(fz.cd.swipe, "Clear") end
        fz.cd.num:Hide()
        fz.cd.frame:Hide()
    elseif ringWanted(fz) and fz.cdUntil and fz.cdStart then
        startCountdown(lb, fz, fz.cdStart) -- Ring wieder gewuenscht: bei laufendem Countdown neu aufsetzen
    end
    if not fz.gleamOn and fz.tn then
        fz.gleamAt = nil
        fz.tn.gleam:Hide()
        fz.tn.gleamFrame:Hide()
    end
    applyTint(lb, fz, now())
end

-- Bild ------------------------------------------------------------------------------------------------------------------------
local function spawnSpark(fz, x, y, h)
    local C = Fizz.CFG
    for i = 1, #fz.s do
        if not fz.sOn[i] then
            local r = math.random()
            fz.sOn[i], fz.sX[i], fz.sY[i], fz.sT[i] = true, x, y, 0
            fz.sVX[i] = (math.random() - 0.5) * 2 * C.sparkDrift * h
            fz.sVY[i] = -C.sparkFall * h * (0.3 + 0.9 * r) -- nach unten (WoW: y nach oben positiv)
            fz.sL[i] = C.sparkLifeMin + (C.sparkLifeMax - C.sparkLifeMin) * math.random()
            fz.sS[i] = C.sparkMin + (C.sparkMax - C.sparkMin) * r
            local A = Fizz.TEX.spark
            cell(fz.s[i], A, A.cells[math.random(#A.cells)])
            fz.s[i]:SetSize(fz.sS[i], fz.sS[i])
            return
        end
    end
end

local function spawnBubble(fz, len, h, top)
    local C = Fizz.CFG
    for i = 1, #fz.b do
        if not fz.bOn[i] then
            local t, r = fz.b[i], math.random()
            fz.bOn[i], fz.bPop[i], fz.bPh[i] = true, nil, math.random() * 6.28
            fz.bS[i] = C.sizeMin + (C.sizeMax - C.sizeMin) * r
            fz.bX[i] = (0.04 + 0.92 * math.random()) * len
            fz.bY[i] = -h + fz.bS[i] * 0.6
            fz.bV[i] = (h - top) / (C.riseMin + (C.riseMax - C.riseMin) * (1 - r)) -- grosse Blasen steigen schneller
            t:SetTexture(Fizz.TEX.bubble.path)
            local A = Fizz.TEX.bubble
            cell(t, A, A.cells[math.random(#A.cells)])
            t:SetSize(fz.bS[i], fz.bS[i])
            t:SetAlpha(C.bubbleA)
            return
        end
    end
end

-- Blasen steigen, wackeln, platzen an der Oberflaeche; liefert, ob noch eine lebt
local function stepBubbles(lb, fz, t, dt, spawn, h, top, len)
    local C = Fizz.CFG
    local any = false
    if spawn and t >= fz.nextB then
        fz.nextB = t + C.bubbleEvery * (0.6 + 0.8 * math.random())
        spawnBubble(fz, len, h, top)
    end
    for i = 1, #fz.b do
        if fz.bOn[i] then
            any = true
            local tex = fz.b[i]
            if fz.bPop[i] then
                local u = (t - fz.bPop[i]) / C.popT
                if u >= 1 then
                    fz.bOn[i] = false
                    tex:Hide()
                else
                    local A = Fizz.TEX.pop
                    cell(tex, A, A.cells[math.min(#A.cells, math.floor(u * #A.cells) + 1)])
                    local s = fz.bS[i] * (1.3 + 0.8 * u)
                    tex:SetSize(s, s)
                    tex:SetAlpha(C.bubbleA * (1 - u))
                end
            else
                fz.bY[i] = fz.bY[i] + fz.bV[i] * dt
                local x = fz.bX[i] + C.wobble * math.sin(t * C.wobbleHz * 6.2832 + fz.bPh[i])
                if fz.bY[i] >= -top - fz.bS[i] * 0.5 then -- Oberflaeche: platzen (Lichtpunkt), ggf. Funke
                    fz.bPop[i] = t
                    fz.bY[i] = -top - fz.bS[i] * 0.3
                    tex:SetTexture(Fizz.TEX.pop.path)
                end
                tex:ClearAllPoints()
                tex:SetPoint("CENTER", lb.root, "TOPLEFT", x, fz.bY[i])
                tex:Show()
            end
        end
    end
    return any
end

-- Funken am Kolben: rieseln aus dem Fuellungsende nach unten/leicht seitlich, verglimmen (nur beim Auffuellen; secret:
-- zusaetzlich das "nicht voll"-Alpha am inneren Frame, voll => unsichtbar)
local function stepSparks(lb, fz, t, dt, spawn, h, top, len)
    local C = Fizz.CFG
    local any = false
    if spawn and t >= fz.nextS then
        fz.nextS = t + C.sparkEvery * (0.6 + 0.8 * math.random())
        -- nur am Kolben (Fuellungsende): Lage relativ zum Ende der Fuellung (Anker wie der Kolben, keine Breite gelesen)
        local P = ns.Liquid.PISTON
        spawnSpark(fz, -P.piston * h * (0.2 + 0.6 * math.random()), -h * (0.2 + 0.25 * math.random()), h)
    end
    for i = 1, #fz.s do
        if fz.sOn[i] then
            fz.sT[i] = fz.sT[i] + dt
            local u = fz.sT[i] / fz.sL[i]
            local tex = fz.s[i]
            if u >= 1 then
                fz.sOn[i] = false
                tex:Hide()
            else
                any = true
                fz.sX[i] = fz.sX[i] + fz.sVX[i] * dt
                fz.sY[i] = fz.sY[i] + fz.sVY[i] * dt
                fz.sVY[i] = fz.sVY[i] - C.sparkG * h * dt -- faellt
                fz.sVX[i] = fz.sVX[i] * (1 - 0.6 * dt)
                tex:ClearAllPoints()
                tex:SetPoint("CENTER", lb.barTex or lb.root, "RIGHT", fz.sX[i], fz.sY[i])
                tex:SetAlpha(C.sparkA * (1 - u) ^ 1.3)
                tex:Show()
            end
        end
    end
    return any
end

--- Impuls am Fuellungsende (Anker wie der Kolben): Halo waechst und verblasst, heller Kern; liefert true, solange er laeuft
function stepPulse(lb, fz, t)
    local at = fz.pulseAt
    if not at or at < 0 then return at ~= nil end
    local P = Fizz.PULSE
    local u = (t - at) / P.secs
    if u >= 1 then
        fz.pulseAt = nil
        fz.pFrame:Hide()
        return false
    end
    local h = lb.h or 10
    local c, k = lb.tint or WHITE, Fizz.CFG.bright
    local r, g, b = c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k
    local anchor = lb.barTex or lb.root
    local hs = h * (P.haloFrom + (P.haloTo - P.haloFrom) * u)
    fz.pHalo:ClearAllPoints()
    fz.pHalo:SetPoint("CENTER", anchor, "RIGHT", 0, 0)
    fz.pHalo:SetSize(hs, hs)
    fz.pHalo:SetVertexColor(r, g, b)
    fz.pHalo:SetAlpha(P.alpha * (1 - u) ^ 1.5)
    local cs = h * P.core * (1 - 0.4 * u)
    fz.pCore:ClearAllPoints()
    fz.pCore:SetPoint("CENTER", anchor, "RIGHT", 0, 0)
    fz.pCore:SetSize(cs, cs)
    fz.pCore:SetVertexColor(1, 1, 1)
    fz.pCore:SetAlpha(P.coreA * (1 - u) ^ 2)
    fz.pHalo:Show()
    fz.pCore:Show()
    fz.pFrame:Show()
    return true
end

--- Ein Bild (aus LiquidFx.Step); liefert true, solange es sprudelt, ausblendet oder Sprites leben
function Fizz.Step(lb, t, dt)
    local fz = lb.fx.fizz
    if not fz.on then return false end
    local C = Fizz.CFG
    local want, sure
    if fz.own then -- Vorschau: nur der eigene Test
        want = t < (fz.testUntil or 0)
        sure = want
    else
        local reason
        want, sure, reason = decide(t)
        state.reason = reason
        -- Einsetzen der Regeneration nach der 5-Sekunden-Regel: einmal Impuls (nur Mana, nur mit Option)
        if reason == "voll" or reason == "keine-regeneration" then
            state.lockSeen = false
        elseif want and state.lockSeen and state.mana and (reason == "aktiv" or reason == "aktiv(tick)") then
            state.lockSeen = false
            if fz.pulseOn then
                fz.pulseAt = -1
                state.pulses = (state.pulses or 0) + 1
            end
        end
    end
    if fz.pulseAt == -1 then -- Impuls beginnt: sofort volles Sprudeln, Funkenstoss, kraeftigere Welle
        fz.pulseAt = t
        fz.a = 1
        local h = lb.h or 10
        local P = ns.Liquid.PISTON
        for _ = 1, Fizz.PULSE.sparks do
            spawnSpark(fz, -P.piston * h * (0.1 + 0.8 * math.random()), -h * (0.1 + 0.5 * math.random()), h)
        end
        if lb.style == "piston" and lb.field and ns.LiquidWave and ns.LiquidWave.Kick then
            ns.LiquidWave.Kick(lb.field, "land", Fizz.PULSE.kick, fz.sign)
        end
    end
    local pulsing = stepPulse(lb, fz, t)
    local a = fz.a
    if want then a = math.min(1, a + dt * C.fadeIn) else a = math.max(0, a - dt * C.fadeOut) end
    fz.a = a
    if fz.shownA ~= a then
        if fz.shownA == nil and a > 0 then
            fz.outer:Show()
            fz.sOuter:Show()
        end
        fz.shownA = a > 0 and a or nil
        fz.outer:SetAlpha(a)
        fz.sOuter:SetAlpha(a)
    end
    if fz.tint ~= lb.tint then -- Ressourcenfarbe, aufgehellt (nur bei Farbwechsel)
        fz.tint = lb.tint
        local c, k = lb.tint or WHITE, C.bright
        local r, g, b = c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k
        for i = 1, #fz.b do fz.b[i]:SetVertexColor(r, g, b) end
        for i = 1, #fz.s do fz.s[i]:SetVertexColor(r, g, b) end
    end
    local h, w = lb.h or 10, lb.w or 100
    local top = lb.style == "piston" and ns.Liquid.PISTON.gap * h or 0
    local len = math.min(lb.lenPx or w, w)
    local spawn = want and a > 0.3
    local b1 = stepBubbles(lb, fz, t, dt, spawn, h, top, len)
    local b2 = stepSparks(lb, fz, t, dt, spawn, h, top, len)
    if a <= 0 and not b1 and not b2 then
        if fz.outer:IsShown() then
            fz.outer:Hide()
            fz.sOuter:Hide()
        end
        return want or pulsing
    end
    -- sanft unruhige Oberflaeche (Kolben-Kammer), nur wenn sicher regeneriert wird
    if sure and lb.style == "piston" and lb.field and t - fz.kickT > C.kickEvery then
        fz.kickT = t
        fz.sign = -fz.sign
        ns.LiquidWave.Kick(lb.field, "land", C.kickStr * a * (0.6 + 0.8 * math.random()), fz.sign)
    end
    return true
end
