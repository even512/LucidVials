-- Mana in Gestalt (Delta "Gruppe/Raid 1.2.0", Stufe 1): eine schmale Mana-Roehre unter der Ressourcen-Roehre des Spielers,
-- solange die Primaerressource nicht Mana ist, der Spieler aber Mana hat (Druide in Katzen-/Baerengestalt; in Retail auch
-- Eule, Schatten, Elementar). Vorbild XP.lua: eigene Roehre (ns.Liquid, Kapselrahmen "power"), eigener Kind-Frame, Blizzard
-- nur per SetAlpha.
--
-- Wann sichtbar (decide, nur lesbare Antworten zaehlen, nie ein Secret-Vergleich):
--   * Blizzards Zusatzleiste aktiv (PlayerFrame_GetAlternatePowerBar(), Retail/Forever Mainline): ist es die Mana-Leiste
--     (globaler Frame AlternatePowerBar, KeyValues powerType/powerName), zeigt die Roehre deren Ressource (dieselbe Quelle
--     UnitPower(player, powerType), Weg A wie Skin.lua) und Blizzards Leiste wird per SetAlpha(0) verdeckt (Kinder, Text,
--     Funke und Maske erben das Alpha; Ruecknahme ueber Skin.ShowRegion bzw. beim Ausschalten des Skins). Andere Leisten im
--     selben Slot (MonkStaggerBar, EvokerEbonMightBar, DemonHunterSoulFragmentsBar) bleiben UNBERUEHRT und die Roehre aus: sie
--     sind keine UnitPower-Leisten (eigene GetCurrentPower, Stagger mit Farbstufen, Ebon Might als Dauer) - gespiegelt waeren
--     sie nur ueber Hooks auf Blizzards SetValue mit ungeprueftem Secret-Verhalten und falscher Farbe; der Slot gehoert dann
--     Blizzard.
--   * sonst: UnitPowerType(player) lesbar und nicht Mana, und UnitPowerMax(player, Mana) lesbar > 0. Ist das Maximum secret,
--     entscheidet die Klasse (MANA_CLASSES); ist schon die Primaerressource unlesbar, entscheiden Klasse DRUID und Gestalt
--     (GetShapeshiftFormID in FORMS).
-- Lage (aus den Rahmenmassen abgeleitet, Blizzard_UnitFrame Mainline PlayerFrame.xml/.lua, AlternatePowerBarBase.xml, Forever und
--   Retail gleich): ManaBar 124 x 10 bei TOPLEFT 85|91/-61, Blizzards Zusatzleiste 124 x 9 bei 85/-73 (2 px unter der ManaBar).
--   Die eigene Region (Hoehe HEIGHT) haengt waagrecht an Blizzards ManaBar (gleiche Breite, folgt Art-Wechseln), senkrecht so,
--   dass die Kapsel-Oberkante bundig an der Kapsel-Unterkante der Ressourcen-Roehre sitzt (GAP): Kapselmasse aus den
--   Liquid.Layout-Feldern (regionDy, h, pad) beider Roehren. Bei ManaBar -61..-71 liegt die Mana-Kapsel bei etwa -74,5..-84,5.
--   Klassenleisten (Combo-Punkte, Runen ...) liegen in PlayerBottomManagedFrameContainer (Kind von UIParent, Strata MEDIUM,
--   TOP an PlayerFrame BOTTOM +25, also ab -75; mit aktiver Blizzard-Zusatzleiste +15, also ab -85). Die Roehre ist ein Kind des
--   PlayerFrame (Strata LOW): sie kann diese Leisten nie ueberdecken, sie zeichnen immer darueber.
-- Effekte "lite": Gleiten, Schwappen, Kolben-Kammer/Kante wie die Ressourcen-Roehre; kein Sprudeln (LiquidFizz haengt an der
--   Primaerressource: in Katzengestalt wuerde es mit der Energie sprudeln), keine Schadensspur, Rolle "player-altmana" ohne
--   eigene Treffer-/Heilungs-Effekte.
-- Profil unitframes.altMana (Standard an, gilt "fuer alle"; Reiter Fluessigkeit "Mana in Gestalt zeigen"); Testwort
-- /vials test gestalt|form zeigt die Roehre TEST_SECS s mit Beispielwerten, auch ohne Gestalt.
-- Secret-Regel: UnitPower/UnitPowerMax gehen unveraendert (pcall) an Liquid; gerechnet wird nur mit Compat.Num-lesbaren Zahlen.
local _, ns = ...
local Compat, L = ns.Compat, ns.L
local Liquid = ns.Liquid
local Skin = ns.UnitFrameSkin

local AltMana = {}
Skin.AltMana = AltMana
ns.UnitFrameAltMana = AltMana

AltMana.HEIGHT = 7               -- Hoehe der eigenen Region (Blizzards Zusatzleiste: 9; schmaler als die Ressourcen-Roehre)
AltMana.GAP = 0                  -- senkrechter Abstand Kapsel an Kapsel (UI-Einheiten)
AltMana.FALLBACK_W = 124         -- Breite, wenn Blizzards ManaBar keine lesbare Breite hat
AltMana.MOTION = 0.6             -- Bewegung gegenueber Leben/Ressource (schmale Roehre)
AltMana.MANA_CLASSES = { DRUID = true, PRIEST = true, SHAMAN = true } -- Klassen mit Mana neben einer anderen Primaerressource
AltMana.FORMS = { [1] = true, [5] = true, [8] = true } -- GetShapeshiftFormID: Katze, Baer, Terrorbaer
AltMana.TEST_SECS = 12
AltMana.TEST_STEP = 1.6
AltMana.TEST_MAX = 100
AltMana.TEST_SEQ = { 90, 64, 70, 38, 46, 15, 28, 75 }
-- Ereignisse in zwei Stufen: EVENTS (selten) solange der Schalter wirkt - Spezialisierung/Weltwechsel entscheiden neu, ob der
-- Spieler ueberhaupt Kandidat ist; CANDIDATE_EVENTS (Ressourcen-Takt, Gestalt) und die Blizzard-Hooks nur fuer Kandidaten
-- (candidate: Klasse mit Mana-Nebenressource, lesbares Mana-Maximum > 0 neben anderer Primaerressource, Blizzard-Zusatzleiste,
-- laufender Test oder sichtbare Roehre). Ein Krieger bekommt so kein UNIT_POWER_UPDATE-Abo fuer seine Wut.
AltMana.EVENTS = { "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_ENTERING_WORLD" }
AltMana.CANDIDATE_EVENTS = { "UPDATE_SHAPESHIFT_FORM" }
AltMana.UNIT_EVENTS = { "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }
AltMana.HOOKS = { "PlayerFrame_OnAlternatePowerBarEnabled", "PlayerFrame_OnAlternatePowerBarDisabled" }

-- Zustand ---------------------------------------------------------------------------------------------------------------
local st = { applied = false } -- sk, holder, region, lb, mode, bar (verdeckte Blizzard-Leiste), ptype, token, reason, y
local engagedNow, wantNow = false, false
local testUntil, testTicker, testIndex = 0, nil, 0
local listening, unitListening, evf, hooked, queued = false, false, nil, false, false

local function now() return type(GetTime) == "function" and GetTime() or 0 end

-- Hilfen (Muster wie XP.lua) ----------------------------------------------------------------------------------------------
local function getField(t, k) return t[k] end
local function field(t, key)
    if type(t) ~= "table" or Compat.IsSecret(t) then return nil end
    local ok, v = pcall(getField, t, key)
    if ok and not Compat.IsSecret(v) then return v end
    return nil
end

local function isObject(v)
    return type(v) == "table" and not Compat.IsSecret(v) and type(field(v, "GetObjectType")) == "function"
end

local function num(obj, method)
    local fn = field(obj, method)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, obj)
    return ok and Compat.Num(v) or nil
end

local function readFlag(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok or Compat.IsSecret(v) then return nil end
    return v
end

local function manaType()
    local e = type(Enum) == "table" and type(Enum.PowerType) == "table" and Enum.PowerType or nil
    return Compat.Num(e and e.Mana) or 0
end

--- lesbarer Klassen-Dateiname des Spielers ("DRUID") oder nil
local function playerClass()
    local c = readFlag(_G.UnitClassBase, "player")
    if Compat.Str(c) then return c end
    if type(UnitClass) ~= "function" then return nil end
    local ok, _, file = pcall(UnitClass, "player")
    if ok then return Compat.Str(file) end
    return nil
end

-- Entscheidung ------------------------------------------------------------------------------------------------------------
--- aktive Blizzard-Zusatzleiste (Retail/Forever Mainline) oder nil
local function blizzAlt()
    local ok, bar = pcall(function()
        local fn = _G.PlayerFrame_GetAlternatePowerBar
        if type(fn) ~= "function" then return nil end
        return fn()
    end)
    if ok and isObject(bar) then return bar end
    return nil
end

--- eigene Roehre noetig? Liefert true/false und den Grund (Debug)
local function ownWanted()
    local mana = manaType()
    local ok, pt, tok = pcall(UnitPowerType, "player")
    local ptN = ok and Compat.Num(pt) or nil
    local tokS = ok and Compat.Str(tok) or nil
    if ptN == mana or tokS == "MANA" then return false, "primaer-mana" end
    if ptN == nil and tokS == nil then -- Primaerressource unlesbar: Klasse und Gestalt
        local form = Compat.Num(readFlag(_G.GetShapeshiftFormID))
        if playerClass() == "DRUID" and form and AltMana.FORMS[form] then return true, "gestalt" end
        return false, "unlesbar"
    end
    local okM, mx = pcall(UnitPowerMax, "player", mana)
    if not okM then return false, "kein-mana" end
    if Compat.IsSecret(mx) then -- Maximum secret: die Klasse entscheidet
        if AltMana.MANA_CLASSES[playerClass() or ""] then return true, "klasse" end
        return false, "kein-mana"
    end
    local n = Compat.Num(mx)
    if n and n > 0 then return true, "mana" end
    return false, "kein-mana"
end

--- mode ("mirror"|"own"|"test"|nil), Blizzard-Leiste (nur mirror), Ressourcen-Typ, Token, Grund
local function decide()
    local alt = blizzAlt()
    local mana = manaType()
    if alt then
        if alt == _G.AlternatePowerBar then
            local tok = Compat.Str(field(alt, "powerName"))
            return "mirror", alt, Compat.Num(field(alt, "powerType")) or mana, tok or "MANA", "blizzard-leiste"
        end
        if testUntil <= now() then return nil, nil, nil, nil, "fremde-leiste" end
    end
    if testUntil > now() then return "test", nil, mana, "MANA", "test" end
    local want, reason = ownWanted()
    if want then return "own", nil, mana, "MANA", reason end
    return nil, nil, nil, nil, reason
end

-- Roehre ------------------------------------------------------------------------------------------------------------------
local function build(sk)
    local holder = CreateFrame("Frame", nil, sk.holder)
    holder:SetAllPoints(sk.holder)
    st.holder = holder
    st.region = CreateFrame("Frame", nil, holder) -- unsichtbarer Anker der Roehre (wie Blizzards Balken fuer die anderen)
    st.lb = Liquid.Create(holder, { frame = "power", trail = false, fizz = false, motion = AltMana.MOTION })
    st.sk = sk
    holder:Hide()
end

--- Roehre bundig unter die Ressourcen-Roehre legen (Herleitung im Kopf)
local function layout(sk)
    local lb, P, region = st.lb, sk.power, st.region
    local w = num(sk.mb, "GetWidth")
    if not (w and w > 0) then w = AltMana.FALLBACK_W end
    local mbH = num(sk.mb, "GetHeight")
    if not (mbH and mbH >= 2) then mbH = Skin.SPEC.player.power[2] end
    local H = AltMana.HEIGHT
    region:SetSize(w, H)
    Liquid.Layout(lb, region, num(P.root, "GetFrameLevel") or 1, w, H)
    -- Kapsel-Unterkante der Ressourcen-Roehre ueber der Unterkante der ManaBar (nach oben positiv)
    local pBottom = mbH / 2 + (P.regionDy or 0) - (P.h or 0) / 2 - ((P.pad and P.pad.bottom) or 0)
    -- Kapsel-Oberkante der Mana-Roehre ueber der Oberkante ihrer Region
    local aTop = -H / 2 + (lb.regionDy or 0) + (lb.h or 0) / 2 + ((lb.pad and lb.pad.top) or 0)
    local y = pBottom - aTop - AltMana.GAP
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", sk.mb, "BOTTOMLEFT", 0, y)
    region:SetPoint("TOPRIGHT", sk.mb, "BOTTOMRIGHT", 0, y)
    st.y = y
end

local function testValue() return AltMana.TEST_SEQ[(testIndex % #AltMana.TEST_SEQ) + 1] end

--- Werte einspeisen (snap = ohne Gleiten, max = Maximum mitlesen). Secret: nur durchgereicht.
local function feed(snap, withMax)
    local lb = st.lb
    if not (st.applied and lb) then return end
    local okM, mx, okV, v
    if st.mode == "test" then
        okM, mx, okV, v = true, AltMana.TEST_MAX, true, testValue()
    else
        okV, v = pcall(UnitPower, "player", st.ptype)
        if withMax or snap then okM, mx = pcall(UnitPowerMax, "player", st.ptype) end
    end
    if snap then
        Liquid.Snap(lb)
        if okM then Liquid.SnapMax(lb, mx) end
        if okV then Liquid.SnapValue(lb, v) end
    else
        if okM then Liquid.SetMax(lb, mx) end
        if okV then Liquid.SetValue(lb, v) end
    end
end

--- verdeckte Blizzard-Leiste wechseln (nil = keine verdecken); nur Alpha, ueber die Skin-Buchhaltung des Spielerrahmens
local function coverBlizzard(sk, bar)
    if st.bar and st.bar ~= bar and st.sk then Skin.ShowRegion(st.sk, st.bar) end
    st.bar = bar
    if bar and sk then Skin.HideRegion(sk, bar) end
end

local function remove()
    if st.bar and st.sk and st.sk.applied then Skin.ShowRegion(st.sk, st.bar) end
    st.bar = nil
    if not st.applied then return end
    st.applied, st.mode = false, nil
    Liquid.SetFx(st.lb, nil, false, false)
    Liquid.Hide(st.lb)
    st.holder:Hide()
end

local function apply(sk, mode, bar, ptype, token)
    if st.sk ~= sk then -- neuer Spieler-Zustand (sollte nicht vorkommen): neu bauen
        remove()
        build(sk)
    elseif st.holder:GetParent() ~= sk.holder then
        st.holder:SetParent(sk.holder)
        st.holder:SetAllPoints(sk.holder)
    end
    local lq = Skin.GetConfig("player").liquid -- wie die Ressourcen-Roehre des Spielers
    Liquid.SetStyle(st.lb, lq.style) -- vor dem Layout (wie Skin.lua)
    layout(sk)
    Liquid.SetOptions(st.lb, lq.smooth, false)
    Liquid.SetFx(st.lb, "player-altmana", lq.fx, false)
    local fresh = not st.applied or st.ptype ~= ptype or st.mode ~= mode
    st.mode, st.ptype, st.token = mode, ptype, token
    if fresh then Liquid.SetTint(st.lb, Skin.PowerTokenTint(ptype, token)) end
    coverBlizzard(sk, mode == "mirror" and bar or nil)
    st.holder:Show()
    Liquid.Show(st.lb)
    st.applied = true
    if fresh then feed(true) else feed(false, true) end
end

--- kann der Spieler die Roehre ueberhaupt brauchen? (nur lesbare Antworten; unklar => Kandidat bleibt, wer schon zeigt)
local function candidate()
    if testUntil > now() or st.applied or blizzAlt() then return true end
    if AltMana.MANA_CLASSES[playerClass() or ""] then return true end
    local mana = manaType()
    local ok, pt, tok = pcall(UnitPowerType, "player")
    local ptN, tokS = ok and Compat.Num(pt) or nil, ok and Compat.Str(tok) or nil
    if ptN == nil and tokS == nil then return false end
    if ptN == mana or tokS == "MANA" then return false end
    local okM, mx = pcall(UnitPowerMax, "player", mana)
    local n = okM and Compat.Num(mx) or nil
    return n ~= nil and n > 0
end
AltMana.IsCandidate = candidate

local setUnitListening -- unten

local function evaluate()
    local sk = Skin.Get("player")
    local mode, bar, ptype, token, reason
    if not wantNow then
        reason = "aus"
    elseif not (sk and sk.applied and sk.mb and sk.power and sk.holder) then
        reason = "kein-rahmen"
    else
        mode, bar, ptype, token, reason = decide()
    end
    st.reason = reason
    if not mode then
        remove()
    else
        if not st.lb then build(sk) end
        apply(sk, mode, bar, ptype, token)
    end
    setUnitListening(wantNow and candidate())
end

-- Ereignisse ----------------------------------------------------------------------------------------------------------------
local function queueEvaluate()
    if queued or not wantNow then return end
    queued = true
    C_Timer.After(0, function() -- nach Blizzards eigener Auswertung (gleiches Ereignis, Reihenfolge offen)
        queued = false
        local ok, err = pcall(evaluate)
        if not ok and Skin.RecordError then Skin.RecordError(err) end
    end)
end
AltMana.Queue = queueEvaluate

function AltMana.OnEvent(event, unit, token)
    if not wantNow then return end
    if event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" then
        if unit ~= "player" or not st.applied or st.mode == "test" then return end
        local tok = Compat.Str(token) -- unlesbar => jedes Ereignis gilt
        if tok and tok ~= st.token then return end
        feed(false, event == "UNIT_MAXPOWER")
    else -- UNIT_DISPLAYPOWER, Gestalt, Spezialisierung, Weltwechsel
        queueEvaluate()
    end
end

local function listenUnit(f, ev)
    if pcall(f.RegisterUnitEvent, f, ev, "player") then return end
    pcall(f.RegisterEvent, f, ev)
end

local function eventFrame()
    if not evf then
        evf = CreateFrame("Frame")
        evf:SetScript("OnEvent", function(_, event, ...)
            local ok, err = pcall(AltMana.OnEvent, event, ...)
            if not ok and Skin.RecordError then Skin.RecordError(err) end
        end)
    end
    return evf
end

--- seltene Ereignisse, solange der Schalter wirkt (PLAYER_SPECIALIZATION_CHANGED fehlt evtl. in Forever: pcall)
local function setListening(on)
    if on == listening then return end
    listening = on
    local f = eventFrame()
    for _, ev in ipairs(AltMana.EVENTS) do
        if on then pcall(f.RegisterEvent, f, ev) else pcall(f.UnregisterEvent, f, ev) end
    end
end

--- Blizzard schaltet seine Zusatzleiste um: Nachher-Hooks (nur wenn vorhanden, einmal; erst fuer Kandidaten), danach neu entscheiden
local function installHooks()
    if hooked or type(hooksecurefunc) ~= "function" then return end
    hooked = true
    for _, name in ipairs(AltMana.HOOKS) do
        if type(_G[name]) == "function" then pcall(hooksecurefunc, name, function() queueEvaluate() end) end
    end
end

--- Ressourcen-Takt und Gestalt nur fuer Kandidaten
setUnitListening = function(on)
    on = on and true or false
    if on then installHooks() end
    if on == unitListening then return end
    unitListening = on
    local f = eventFrame()
    for _, ev in ipairs(AltMana.UNIT_EVENTS) do
        if on then listenUnit(f, ev) else pcall(f.UnregisterEvent, f, ev) end
    end
    for _, ev in ipairs(AltMana.CANDIDATE_EVENTS) do
        if on then pcall(f.RegisterEvent, f, ev) else pcall(f.UnregisterEvent, f, ev) end
    end
end
function AltMana.IsListening() return listening, unitListening end

--- Aus Skin.Refresh: engaged = Skin wirkt. Legt die Roehre an bzw. stellt Blizzard her.
function AltMana.Refresh(engaged)
    engagedNow = engaged == true
    local cfg = Skin.GetConfig()
    wantNow = engagedNow and (cfg.altMana == true or testUntil > now())
    setListening(wantNow)
    evaluate() -- meldet die Kandidaten-Ereignisse an bzw. ab
end

-- Testwort /vials test gestalt|form ---------------------------------------------------------------------------------------
local function stopTest()
    testUntil = 0
    if testTicker then
        testTicker:Cancel()
        testTicker = nil
    end
end

local function testStep()
    if testUntil <= now() then
        stopTest()
        AltMana.Refresh(engagedNow)
        return
    end
    testIndex = testIndex + 1
    feed(false)
end

function AltMana.TestCommand()
    if not Skin.IsEngaged() or not Skin.IsApplied("player") then
        ns.Print(L.FRAMES_TEST_NEED_ON)
        return
    end
    stopTest()
    testUntil, testIndex = now() + AltMana.TEST_SECS, 0
    AltMana.Refresh(engagedNow)
    testTicker = C_Timer.NewTicker(AltMana.TEST_STEP, testStep)
    ns.Print(L.FRAMES_ALTMANA_TEST, AltMana.TEST_SECS)
end

Skin.RegisterTest("gestalt", function() AltMana.TestCommand() end)
Skin.RegisterTest("form", function() AltMana.TestCommand() end)

-- Lesen (Tests/Debug) -----------------------------------------------------------------------------------------------------
function AltMana.Get() return st end
function AltMana.IsShown() return st.applied == true end

function AltMana.Debug()
    local function yn(b) return b and L.NP_YES or L.NP_NO end
    local cfg = Skin.GetConfig()
    local okM, mx = pcall(UnitPowerMax, "player", manaType())
    local maxS = not okM and "-" or (Compat.IsSecret(mx) and "secret" or tostring(Compat.Num(mx) or "-"))
    local okP, pt = pcall(UnitPowerType, "player")
    local ptS = not okP and "-" or (Compat.IsSecret(pt) and "secret" or tostring(Compat.Num(pt) or "-"))
    ns.Print("frames.altmana on=%s want=%s shown=%s mode=%s grund=%s primaer=%s manaMax=%s klasse=%s gestalt=%s blizzLeiste=%s y=%s",
        yn(cfg.altMana), yn(wantNow), yn(st.applied), tostring(st.mode or "-"), tostring(st.reason or "-"), ptS, maxS,
        tostring(playerClass() or "-"), tostring(Compat.Num(readFlag(_G.GetShapeshiftFormID)) or "-"),
        blizzAlt() and (blizzAlt() == _G.AlternatePowerBar and "mana" or "fremd") or "-",
        st.y and string.format("%.1f", st.y) or "-")
end
