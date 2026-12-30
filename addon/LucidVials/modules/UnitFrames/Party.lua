-- Klassische Gruppenrahmen (Delta "Gruppe/Raid 1.2.0", Stufe 2): Blizzards PartyFrame-Pool (PartyMemberFrame x 4 + Begleiter)
-- als Phiolen. Ergaenzt Skin.lua ueber die Haken Skin.Party.Refresh/Debug/States (Muster wie Deco.lua/AltMana.lua); Skin.lua
-- bleibt unberuehrt bis auf diese Haken und die Sperre je Rahmengruppe (Skin.Conflict("party")).
--
-- Aufbau (Quelle recherche-120 D1, Blizzard_UnitFrame Shared/PartyFrame.lua, Mainline/PartyMemberFrame.lua, PartyFrameTemplates.xml):
--   * PartyFrame (global, Eltern UIParent) haelt den Pool PartyMemberFramePool; InitializePartyMemberFrames (in OnShow) gibt alle
--     Rahmen frei und vergibt sie neu (MemberFrameN kann danach ein anderes Objekt sein). Darum wird die Einheit NIE ueber den
--     Index gemerkt: nach jeder Neuvergabe (Nachher-Hooks auf InitializePartyMemberFrames/UpdatePartyFrames, je Rahmen auf
--     Setup/UpdateMember, GROUP_ROSTER_UPDATE) werden die aktiven Rahmen neu aufgezaehlt (EnumerateActive, sonst MemberFrame1..4)
--     und die Einheit je Rahmen frisch aus frame.unitToken (Begleiter: frame.petUnitToken) gelesen. Ereignisse gehen ueber eine
--     Zuordnung Einheit -> Zustand, die bei jedem Durchlauf neu entsteht.
--   * Je Rahmen: Blizzards Zier (Texture, VehicleTexture, Flash, Status im PartyMemberOverlay), Name und die Fuellung der Leisten
--     per SetAlpha(0) (Skin.HideRegion: Nachher-Haken auf SetAlpha, Ruecknahme auf 1). Rolle, Leiter, PvP, Offline, Bereitschaft,
--     Auren, Heilvorhersage und Statustext bleiben Blizzard. Eigene Teile: ein Holder als Kind des Blizzard-Rahmens (SetAllPoints,
--     erbt Sichtbarkeit, Skalierung aus dem Bearbeitungsmodus und Alpha), darin Bronze-Ring am Portrait (klein wie beim Ziel des
--     Ziels), Name, je eine Roehre (ns.Liquid) fuer Leben und Ressource im Mass der kleinen Leisten (Begleiter: nur Leben).
--     Die Roehren haengen per Liquid.Layout an Blizzards Leisten (nur unsere Frames werden verankert, nie umgekehrt).
--   * Art-Wechsel: ToPlayerArt/ToVehicleArt/ToCharacterStyleArt sind beim Erzeugen kopierte Instanzmethoden - Nachher-Hooks je
--     Rahmen (einmal, Buchfuehrung in einer schwach-schluesseligen Tabelle). Fahrzeug-Optik bleibt Blizzard (wie beim
--     Spielerrahmen), danach wird neu angewendet. Zustand nur in eigenen Tabellen, keine Felder an Blizzard-Frames.
--   * Kampf: Blizzard vergibt Rahmen auch im Kampf neu. Bereits aufgebaute Rahmen werden sofort neu zugeordnet (eigene Frames,
--     Werte, Alpha - unkritisch). Das ERSTE Anlegen eigener Kind-Frames an einem geschuetzten PartyMemberFrame waehrend der
--     Kampfsperre unterbleibt (BUILD_IN_COMBAT = false), der Rahmen bleibt bis PLAYER_REGEN_ENABLED Blizzards Optik.
--     Offen fuer die S0-Probe (/vials probe gruppe kind): ob CreateFrame mit einem PartyMemberFrame als Eltern im Kampf ohne
--     ADDON_ACTION_BLOCKED/Taint geht (dann BUILD_IN_COMBAT = true); ob Pool-Neuvergabe im Kampf vorkommt (grp.pool in_combat)
--     und ob Leben/Ressource von partyN secret sind (wird ohnehin nur durchgereicht).
-- Optik je Rahmengruppe (unitframes.party.look, Schema.LOOKS): full = Roehre wie am Spieler (Schwappen, Spur nach Einstellung),
--   lite = Sparhebel (schwappt wie full, aber Takt LITE_STEP, keine Glutspur, keine Treffer-/Heil-Effekte; Gleiten bleibt), static = kein
--   Treiber (opts.hidden => Liquid.StepAll ueberspringt die Roehre), gezeichnet wird nur bei neuen Werten (Liquid.Step von Hand).
--   Effekte (LiquidFx) gibt es an Gruppenrahmen nie (sie folgen Spieler/Ziel).
-- Heil-Vorschau (Nachtrag 1.2.0): wie am Spieler/Ziel (Skin.AttachPrediction): Blizzards Segmente unter der HealthBar
--   (MyHealPredictionBar, OtherHealPredictionBar, TotalAbsorbBar, HealAbsorbBar, OverAbsorbGlow, OverHealAbsorbGlow) per Alpha 0,
--   Lucids Geist/Schild/Heil-Absorption an deren Masken; Staerke aus liquid.healStrength (global, Hotfix 1.1.3).
-- Profil: frames.party (Standard an), Rahmen-ID "party" im Rahmen-Waehler fuer Fluessigkeit/Texte/Schrift/Portrait ("fuer alle"
--   gilt mit). Portrait-Stile ueber Portrait.Attach mit sk.unit (Portrait.GROUP), Standard statisch.
-- Zier am Ring (Anhang R3, nur Mitglieder, nicht Begleiter; je Teil abschaltbar ueber party.role/gem/level/auras, ab Werk an):
--   * Rollen-Plakette (Media/raid/role-*) oben links am Ring aus UnitGroupRolesAssigned; unlesbar oder NONE => Blizzards RoleIcon bleibt,
--     sonst Alpha 0 (Skin.HideRegion). Klassen-Edelstein (gem-mono in Klassenfarbe) unten am Ring, nur bei lesbarer Klasse eines
--     Spielers (UnitIsPlayer + UnitClassBase). Stufe auf runder Plakette (uf-level-round) unten links, Winkel so, dass sie nie mit
--     dem Stein kollidiert (Party.DECOR). Alle Lagen als Winkel auf dem Ringband (Anteil des Ringdurchmessers), wie Deco.lua.
--   * Auren: eigener AuraContainer (CustomAuraContainerTemplate, wie am Ziel) als Kind des eigenen Holders, Einheit = Gruppeneinheit,
--     unter der untersten Roehre; Knoepfe in runder Bronzefassung (Media/raid/aura-round), Gruppen Schwaechungen (HARMFUL) und Staerkungen
--     (HELPFUL). Das Spiel rechnet Reihenfolge/Secret-Werte selbst; wir geben nur Optik und Platz (kein Lesen von Aura-Daten). Den
--     Bann-Farbrand meldet eine zweite Randtextur per AddDispelTypeTexture an (Party.RIM_OPTIONS; /vials debug zeigt rim=); ohne die
--     Methode bleibt der Rand bronze. Blizzards eigene Gruppen-Auren (Party.AURA_BLIZZARD = AuraFrameContainer am Rahmen)
--     bekommen Alpha 0, damit nichts doppelt steht; nichts wird verschoben. Fehlt die Vorlage oder SetIcon, bleiben Blizzards
--     Auren sichtbar. Im Testrahmen zeigen eigene Beispiel-Symbole alle Bannfarben.
-- Sperre je Rahmengruppe: Skin.Conflict("party") - die globale Sperre plus Addons, die nur Gruppe/Raid ersetzen (Cell, VuhDo) und
--   ein umgehaengter PartyFrame. Spieler/Ziel/ToT bleiben dann bei Lucid Vials.
-- /vials test gruppe [aus] zeigt TEST_N Testrahmen ohne Gruppe (eigene Ersatz-Regionen mit Blizzards parentKeys, Muster wie der
-- Deco-Testrahmen), /vials debug die Zeilen frames.party*.
-- Secret-Regel: Leben/Ressource gehen unveraendert (pcall) an Liquid/Text; gerechnet und verglichen wird nur mit lesbaren Zahlen.
local _, ns = ...
local Compat, L = ns.Compat, ns.L
local Liquid = ns.Liquid
local Fx = ns.LiquidFx
local Skin = ns.UnitFrameSkin

local Party = {}
Skin.Party = Party
ns.UnitFrameParty = Party

Party.ID = "party"
Party.MAX = 4
Party.BUILD_IN_COMBAT = false      -- erstes Anlegen eigener Kind-Frames im Kampf (S0-Probe entscheidet)
Party.LITE_STEP = 1 / 20           -- s, Takt der Roehren in der Optik "lite"
Party.MOTION = 0.6                 -- Bewegung gegenueber Spieler/Ziel (kleine Roehren)
-- Blizzard-Teile (parentKeys) mit Alpha 0 je Art; fehlt ein Teil im Client, ist das kein Befund
Party.HIDE = { member = { "Texture", "VehicleTexture", "Flash" }, pet = { "Texture", "Flash" } }
Party.HIDE_OVERLAY = { "Status" }  -- im PartyMemberOverlay (roter/gelber Ring im Kampf/beim Ausruhen)
-- Heil-Vorschau-Segmente unter der HealthBar (PartyFrameTemplates.xml, gleiche Schluessel wie am Spieler/Ziel)
Party.PREDICTION = { "MyHealPredictionBar", "OtherHealPredictionBar", "TotalAbsorbBar", "HealAbsorbBar", "OverAbsorbGlow",
    "OverHealAbsorbGlow" }
-- Ersatzmasse (PartyFrameTemplates.xml, Mainline), wenn Blizzards Teile keine lesbare Groesse haben; Begleiter geschaetzt
Party.SIZE = { member = { portrait = 37, health = { 70, 10 }, power = { 74, 7 }, name = 10 },
    pet = { portrait = 20, health = { 35, 6 }, name = 8 } }
-- Ring-Anpassung der Roehren (Party.RingShift): linke obere Ecke (x, y) und Hoehe der Lebens-/Ressourcenleiste und des Portraits in
-- der Rahmenvorlage (PartyFrameTemplates.xml; nur Rueckfall, wenn die Ecken nicht lesbar sind)
Party.RING_FIT = { portraitX = 7, portraitY = -6, health = { 45, -19, 10 }, power = { 41, -30, 7 } }
Party.RING_BAND = { inner = 0.7925, outer = 0.9844, inset = 0.02 } -- Ringband (wie Deco.RING), Abstand der Kante zum Innenrand
Party.ART_HOOKS = { ToPlayerArt = "player", ToVehicleArt = "vehicle", ToCharacterStyleArt = "character" }
Party.FRAME_HOOKS = { "Setup", "UpdateMember" }
Party.ROOT_HOOKS = { "InitializePartyMemberFrames", "UpdatePartyFrames" }
Party.UNIT_EVENTS = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER",
    "UNIT_NAME_UPDATE", "UNIT_CONNECTION", "UNIT_FACTION", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "UNIT_LEVEL" }
Party.EVENTS = { "GROUP_ROSTER_UPDATE", "UNIT_PET", "PLAYER_REGEN_ENABLED", "PLAYER_ROLES_ASSIGNED" }
-- Testrahmen (/vials test gruppe): Anzahl, Lage (Mitte links), Masse wie PartyMemberFrameTemplate
Party.TEST_N = 4
Party.TEST_FRAME = { x = -420, y = 120, w = 120, h = 53, gap = 12 }
Party.TEST_WORDS = { gruppe = true, group = true }
-- Mini-Vorschau im Optionsfenster (Buehne 260 x 176): n Beispielrahmen, je per in einer Zeile, Abstaende so gross, dass Zier und
-- Auren (unter dem Rahmen) den Nachbarn nie beruehren; Hintergruende wie die Buehne (dunkel, hell, durchsichtig = false)
Party.PREVIEW = { n = 4, per = 2, gapX = 8, gapY = 24, top = -28, lift = 8 }
Party.PREVIEW_BG = { dark = { 0.045, 0.035, 0.03, 0.92 }, light = { 1, 1, 1, 1 }, world = false }

-- Zier (Anhang R3). Winkel in Grad gegen den Uhrzeigersinn ab rechts (wie Deco.LAYOUT), Groessen als Anteil des Portraits;
-- ringMid = Mitte des Ringbandes als Anteil des halben Ringdurchmessers (Deco.RING innen/aussen gemittelt)
local MEDIA = "Interface\\AddOns\\LucidVials\\Media\\raid\\"
Party.ROLE_TEX = { TANK = MEDIA .. "role-tank", HEALER = MEDIA .. "role-heal", DAMAGER = MEDIA .. "role-dps" }
Party.GEM_TEX = MEDIA .. "gem-mono"
Party.AURA_TEX = MEDIA .. "aura-round"
Party.DECOR = { ringMid = 0.8885, roleAngle = 135, role = 0.42, gemAngle = 270, gem = 0.30, levelAngle = 215, level = 0.34,
    levelFont = 0.5 }
-- Auren: Symbolgroesse, Abstand, Abstand unter der Roehre, Innenflaeche der Fassung (Anteil), Hoechstzahl je Gruppe
Party.AURA = { size = 16, gap = 2, top = 2, inner = 0.72, maxDebuffs = 4, maxBuffs = 4 }
-- Bann-Farbrand: CustomAuraButtonSharedMixin:AddDispelTypeTexture(texture, options) (Blizzard_AuraContainer/Blizzard_CustomAuraButton.lua);
-- unsere Randtextur behaelt ihr Bild (style PreserveAsset), die Engine zeigt sie bei Schwaechungen mit Bannart und faerbt sie je Bannart
Party.RIM_OPTIONS = { style = "PreserveAsset", showWhenHarmful = true, showWhenHelpful = false, showWithoutDispelType = false,
    customDispelColorMap = { Magic = { r = 0.2, g = 0.6, b = 1 }, Curse = { r = 0.7, g = 0.3, b = 0.9 },
        Disease = { r = 0.7, g = 0.55, b = 0.15 }, Poison = { r = 0.2, g = 0.8, b = 0.2 }, Bleed = { r = 0.9, g = 0.2, b = 0.2 } } }
-- Blizzards eigene Gruppen-Auren: PartyMemberFrameTemplate.AuraFrameContainer (PartyFrameTemplates.xml, direktes Kind des Rahmens;
-- das Begleiter-Gegenstueck PetFrame.AuraFrameContainer bleibt unberuehrt)
Party.AURA_BLIZZARD = { "AuraFrameContainer" }
Party.TEST_ROLES = { "TANK", "DAMAGER", "HEALER", "DAMAGER" }
Party.TEST_CLASSES = { "WARRIOR", "ROGUE", "PRIEST", "MAGE" }
Party.TEST_LEVELS = { 60, 57, 42, 18 }
-- Beispiel-Auren im Testrahmen: Symbol und Randfarbe (nil = bronze)
Party.TEST_AURAS = { { "Interface\\Icons\\Spell_Holy_PowerWordShield", nil }, { "Interface\\Icons\\Spell_Shadow_ShadowWordPain", { 0.2, 0.6, 1 } },
    { "Interface\\Icons\\Spell_Nature_NullifyPoison", { 0.2, 0.8, 0.2 } }, { "Interface\\Icons\\Spell_Shadow_CurseOfTounges", { 0.7, 0.3, 0.9 } } }

-- Zustand ---------------------------------------------------------------------------------------------------------------
local states = setmetatable({}, { __mode = "k" }) -- Blizzard-Rahmen -> eigener Zustand (sk), nie Felder am Blizzard-Rahmen
local list = {}                                    -- alle Zustaende in Aufbau-Reihenfolge (Debug, Text/Portrait)
local hooked = setmetatable({}, { __mode = "k" })  -- Blizzard-Rahmen -> true (Instanz-Hooks stehen)
local G = { engaged = false, blocker = nil, look = "full", queued = false, rootHooked = false, listening = false,
    byUnit = {}, slots = 0, pending = 0, scans = 0, via = "-", errors = {}, errorCount = 0, test = nil, testTicker = nil,
    testIndex = 0 }

local function now() return type(GetTime) == "function" and GetTime() or 0 end

-- Hilfen (Muster wie AltMana.lua) -----------------------------------------------------------------------------------------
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

local function call(obj, method, ...)
    local fn = field(obj, method)
    if type(fn) ~= "function" then return false end
    return pcall(fn, obj, ...)
end

local function num(obj, method)
    local ok, v = call(obj, method)
    return ok and Compat.Num(v) or nil
end

local function readFlag(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok or Compat.IsSecret(v) then return nil end
    return v
end

local function lockdown() return readFlag(_G.InCombatLockdown) == true end

local function recordError(err)
    G.errorCount = G.errorCount + 1
    G.errors[#G.errors + 1] = string.sub(tostring(err), 1, 160)
    while #G.errors > 3 do table.remove(G.errors, 1) end
    if Skin.RecordError then Skin.RecordError(err) end
end

local function safe(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then recordError(err) end
    return ok
end

local function fillTexture(bar)
    local ok, t = call(bar, "GetStatusBarTexture")
    if ok and isObject(t) then return t end
    return nil
end

local function unitExists(unit)
    if type(unit) ~= "string" then return false end
    local ok, v = pcall(UnitExists, unit)
    return ok and Compat.Bool(v) == true
end

-- Zustand je Rahmen -------------------------------------------------------------------------------------------------------
--- Zustand eines Blizzard-Rahmens (kind "member"|"pet"); legt nur die Tabelle an, keine Frames
local function stateOf(frame, kind, owner)
    local sk = states[frame]
    if sk then return sk end
    G.slots = G.slots + 1
    local bucketNo = G.slots
    sk = { id = Party.ID, kind = kind, root = frame, owner = owner, slot = (kind == "pet" and "partypet#" or "party#") .. G.slots,
        hidden = {}, hiddenCount = 0, missing = {}, applied = false, bucketNo = bucketNo }
    states[frame] = sk
    list[#list + 1] = sk
    return sk
end

--- Blizzard-Teile suchen (parentKeys aus PartyFrameTemplates.xml; einmal je Rahmen, neu solange die Lebensleiste fehlt)
local function discover(sk)
    local root = sk.root
    if sk.kind == "member" then
        local hbc = field(root, "HealthBarContainer")
        local hb = field(hbc, "HealthBar")
        if not isObject(hb) then hb = field(root, "healthbar") end
        local mb = field(root, "ManaBar")
        if not isObject(mb) then mb = field(root, "manabar") end
        sk.hb = isObject(hb) and hb or nil
        sk.mb = isObject(mb) and mb or nil
        sk.overlay = field(root, "PartyMemberOverlay")
    else
        local hb = field(root, "HealthBar")
        if not isObject(hb) then hb = field(root, "healthbar") end
        sk.hb = isObject(hb) and hb or nil
        sk.mb = nil
    end
    local p = field(root, "Portrait")
    sk.portrait = isObject(p) and p or nil
    local n = field(root, "Name")
    sk.nameFs = isObject(n) and n or nil
    local blizzAuras = {}
    if sk.kind == "member" then
        for _, k in ipairs(Party.AURA_BLIZZARD) do
            local r = field(root, k)
            if isObject(r) then blizzAuras[#blizzAuras + 1] = r end
        end
    end
    sk.blizzAuras = blizzAuras
    local missing = {}
    for _, k in ipairs(Party.HIDE[sk.kind]) do if not isObject(field(root, k)) then missing[#missing + 1] = k end end
    if not sk.hb then missing[#missing + 1] = "HealthBar" end
    if sk.kind == "member" and not sk.mb then missing[#missing + 1] = "ManaBar" end
    if not sk.portrait then missing[#missing + 1] = "Portrait" end
    sk.missing = missing
end

local function build(sk)
    local holder = CreateFrame("Frame", nil, sk.root)
    holder:SetAllPoints(sk.root)
    sk.holder = holder
    sk.ringFrame = CreateFrame("Frame", nil, holder)
    sk.ring = sk.ringFrame:CreateTexture(nil, "ARTWORK")
    sk.ring:SetTexture(Skin.RING_TEX)
    sk.deco = CreateFrame("Frame", nil, holder)
    sk.name = sk.deco:CreateFontString(nil, "OVERLAY")
    if sk.name.SetWordWrap then sk.name:SetWordWrap(false) end
    -- Optik "static": opts.hidden => Liquid.StepAll ueberspringt die Roehre (kein Treiber); gezeichnet wird in redraw
    local function still() return sk.look == "static" end
    sk.health = Liquid.Create(holder, { frame = "health", trail = true, fizz = false, motion = Party.MOTION, hidden = still })
    if sk.kind == "member" then
        sk.power = Liquid.Create(holder, { frame = "power", trail = false, fizz = false, motion = Party.MOTION, hidden = still })
    end
    if ns.Style and ns.Style.SnapTexture then ns.Style.SnapTexture(sk.ring) end
    if sk.kind == "member" then
        local okD, errD = pcall(Party.BuildDecor, sk)
        if not okD then recordError(errD) end
    end
    holder:Hide()
end

local function level(obj) return num(obj, "GetFrameLevel") end

--- Ebene unter Blizzards Leiste (Text, Heilvorhersage, Absorb bleiben darueber; wie Skin.lua layout)
local function baseLevel(bar, root)
    local bl = level(bar) or ((level(root) or 1) + 4)
    local okP, parent = call(bar, "GetParent")
    local pl = okP and level(parent) or nil
    local tl = pl and math.min(bl, pl) or bl
    return math.max(0, tl - 3)
end

--- Versatz (px) des linken Roehrenendes nach rechts, damit die Roehre am Portraetring beginnt statt im Ring: die gerade Kante liegt
--- im Ringband (zwischen Innen- und Aussenradius, in jeder Zeile der Roehre), der Ring deckt sie ab - wie beim Spielerrahmen
--- (Deco.lua bandEnd). Lesbare Ecken der Rahmen; sonst die Vorlagenmasse (Mitglied: fb = { x, y, h } der Leiste) bzw. 0 (Begleiter).
function Party.RingShift(sk, lb, region, ringSize, pw, fb)
    local F, R = Party.RING_FIT, Party.RING_BAND
    local pl, pr, pt, pb = num(sk.portrait, "GetLeft"), num(sk.portrait, "GetRight"), num(sk.portrait, "GetTop"), num(sk.portrait, "GetBottom")
    local rl, rt, rb = num(region, "GetLeft"), num(region, "GetTop"), num(region, "GetBottom")
    local cx, left, yc
    if pl and pr and pt and pb and rl and rt and rb then
        cx, left, yc = (pl + pr) / 2, rl, (rt + rb) / 2 - (pt + pb) / 2
    elseif fb then
        cx, left, yc = F.portraitX + pw / 2, fb[1], fb[2] - fb[3] / 2 - (F.portraitY - pw / 2)
    else
        return 0
    end
    local half = ringSize / 2
    local rIn, rMid, rOut = half * R.inner, half * (R.inner + R.outer) / 2, half * R.outer
    if math.abs(yc) >= rMid then return 0 end -- die Roehre laeuft am Ring vorbei
    local pad = lb.pad or {}
    local hf = ((lb.h or fb and fb[3] or 10) + (pad.top or 0) + (pad.bottom or 0)) / 2
    local y0, y1 = yc - hf, yc + hf
    local yMin = (y0 <= 0 and y1 >= 0) and 0 or math.min(math.abs(y0), math.abs(y1))
    local yMax = math.max(math.abs(y0), math.abs(y1))
    local lo = math.sqrt(math.max(0, rIn * rIn - yMin * yMin)) + R.inset * half
    local hi = math.sqrt(math.max(0, rOut * rOut - yMax * yMax))
    local d = lo <= hi and (lo + hi) / 2 or lo
    return math.max(0, math.floor(cx + d - left + 0.5))
end

local function layout(sk)
    local S = Party.SIZE[sk.kind]
    local root = sk.root
    sk.holder:ClearAllPoints()
    sk.holder:SetAllPoints(root)
    local base = baseLevel(sk.hb, root)
    local pw = num(sk.portrait, "GetWidth")
    if not (pw and pw > 4) then pw = S.portrait end
    sk.pw = pw
    local size = math.floor(pw * Skin.RING_SCALE + 0.5)
    -- Roehren beginnen aussen am Ring (wie beim Spielerrahmen: ringseitig offen, das Ende liegt knapp unter dem Ring)
    local F = Party.RING_FIT
    local member = sk.kind == "member"
    for _, def in ipairs({ { sk.health, sk.hb, F.health }, { sk.power, sk.mb, F.power } }) do
        local lb, region, fb = def[1], def[2], def[3]
        if lb and region then
            local shift = Party.RingShift(sk, lb, region, size, pw, member and fb or nil)
            Liquid.SetOpenEnd(lb, shift > 0 and "left" or nil)
            Liquid.SetEnds(lb, shift, 0, 0)
            sk.shift = sk.shift or {}
            sk.shift[lb == sk.health and "health" or "power"] = shift
        end
    end
    Liquid.Layout(sk.health, sk.hb, base, S.health[1], S.health[2])
    if sk.power and sk.mb then Liquid.Layout(sk.power, sk.mb, baseLevel(sk.mb, root), S.power[1], S.power[2]) end
    -- Ring ueber dem Portrait und den Roehren-Enden (klein wie beim Ziel des Ziels)
    local okPP, pParent = call(sk.portrait, "GetParent")
    local pL = okPP and level(pParent) or (level(root) or 1)
    local ringL = math.max(pL + 1, base + 4)
    sk.ringFrame:SetFrameLevel(ringL)
    sk.deco:SetFrameLevel(ringL + 1)
    local anchor = sk.portrait or root
    sk.ring:ClearAllPoints()
    sk.ring:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    sk.ring:SetSize(size, size)
    sk.ringSize, sk.anchor = size, anchor
    -- Name ueber der Lebensroehre, so breit wie die Roehre (mit "..." gekuerzt)
    local N = Skin.NAME
    local padT = (sk.health.pad and sk.health.pad.top) or 0
    sk.name:ClearAllPoints()
    sk.name:SetPoint("BOTTOMLEFT", sk.health.root, "TOPLEFT", N.x, padT + N.y)
    sk.name:SetPoint("BOTTOMRIGHT", sk.health.root, "TOPRIGHT", -N.x, padT + N.y)
    local pc = Skin.GetConfig().party
    pc = type(pc) == "table" and pc or {}
    sk.name:SetJustifyH(Party.NAME_ALIGN[pc.nameAlign] or "LEFT")
    Skin.SetFont(sk.name, S.name, "name", Party.ID, pc.nameMono == true)
    sk.name:SetTextColor(Party.NameColor(sk))
    if sk.dec then safe(Party.LayoutDecor, sk) end
end

local function tubes(sk)
    if sk.power then return { sk.health, sk.power } end
    return { sk.health }
end

--- Optik der Rahmengruppe auf die Roehren (full|lite|static); lq = Fluessigkeit des Rahmens "party"
local function applyLook(sk, lq)
    local look = sk.look
    local pc = Skin.GetConfig().party
    local every = type(pc) == "table" and pc.animEvery or 1 -- Animationstakt der Gruppe (jedes n-te Bild, Roehren versetzt)
    for _, lb in ipairs(tubes(sk)) do
        Liquid.SetFrameEvery(lb, every, sk.bucketNo)
        Liquid.SetSloshEnabled(lb, look ~= "static") -- voll und leicht schwappen (leicht: sparsamer Takt), statisch steht still
        Liquid.SetStepEvery(lb, look == "lite" and Party.LITE_STEP or nil)
        if lb ~= sk.health then Liquid.SetFx(lb, nil, false, false) end
    end
    -- Treffer-/Heil-Effekte (Delta Effekte Gruppe & Raid): nur Optik "voll", nur das Mitglied (nicht sein Begleiter), nur mit den
    -- Optionen party.hitFx/healFx; die Roehren der Mini-Vorschau im Optionsfenster bleiben ohne. Testrahmen: Rolle "party-test"
    -- (Ausloeser aus der Testwertfolge), echte: "party-health" an ihrer Einheit (UNIT_COMBAT).
    local fxOk = look == "full" and sk.kind == "member" and not sk.preview and type(pc) == "table"
    Liquid.SetFxGroup(sk.health, sk.test and "party-test" or "party-health", fxOk and pc.hitFx ~= false, fxOk and pc.healFx ~= false,
        sk.unit)
    -- Schadensspur (kurze Glutspur): nur Optik "voll", Option liquid.trail und party.trailFx (einzeln abschaltbar, unabhaengig von hitFx)
    Liquid.SetOptions(sk.health, lq.smooth, lq.trail and look == "full" and not (type(pc) == "table" and pc.trailFx == false))
    -- Heiler-Spur (Delta 1.2.2): rote Spur im leeren Teil der Roehre, bei "voll" und "leicht" (nicht "statisch"), nur das Mitglied und
    -- nicht in der Mini-Vorschau; ersetzt die kurze Glutspur dieser Roehre. Optionen party.healerTrail / party.healerTrailHold.
    local healer = look ~= "static" and sk.kind == "member" and not sk.preview and type(pc) == "table" and pc.healerTrail == true
    Liquid.SetHealerTrail(sk.health, healer, type(pc) == "table" and pc.healerTrailHold or nil)
    if sk.power then Liquid.SetOptions(sk.power, lq.smooth, false) end
end

--- Optik "static": einmal zeichnen (nach neuen Werten, Farbe, Lage); die Engine gleitet die Fuellung selbst
local function redraw(sk)
    if sk.look ~= "static" or not sk.applied then return end
    local t = now()
    for _, lb in ipairs(tubes(sk)) do pcall(Liquid.Step, lb, t) end
end

local function hideBlizzard(sk)
    for _, k in ipairs(Party.HIDE[sk.kind]) do Skin.HideRegion(sk, field(sk.root, k)) end
    if sk.overlay then
        for _, k in ipairs(Party.HIDE_OVERLAY) do Skin.HideRegion(sk, field(sk.overlay, k)) end
    end
    Skin.HideRegion(sk, sk.nameFs)
    Skin.HideRegion(sk, fillTexture(sk.hb))
    if sk.mb then Skin.HideRegion(sk, fillTexture(sk.mb)) end
end

--- alles zurueck auf Alpha 1 (Blizzards Alpha wird nie gelesen, wie Skin.lua restoreBlizzard)
local function restoreBlizzard(sk)
    local regions = {}
    for r in pairs(sk.hidden) do regions[#regions + 1] = r end
    for _, r in ipairs(regions) do Skin.ShowRegion(sk, r) end
end

-- Inhalte -----------------------------------------------------------------------------------------------------------------
local function composeName(vorname, nachname)
    if not Compat.isForever then return vorname end
    local a, b = Compat.Str(vorname), Compat.Str(nachname)
    if a and b then return a .. " " .. b end
    return vorname
end

Party.NAME_ALIGN = { left = "LEFT", center = "CENTER", right = "RIGHT" }

local function updateText(sk)
    local ok, name, surname = pcall(UnitName, sk.unit)
    local c = Skin.GetConfig().party
    local max = type(c) == "table" and c.nameMax or 0
    if ok then pcall(sk.name.SetText, sk.name, Skin.ShortenName(composeName(name, surname), max)) else sk.name:SetText("") end
    sk.name:SetTextColor(Party.NameColor(sk))
end

--- Farbe des Namens (Einstellung party.nameColor): Standard (Pergament wie bisher), weiss oder Klassenfarbe (unlesbar => Standard)
function Party.NameColor(sk)
    local c = Skin.GetConfig().party
    local mode = type(c) == "table" and c.nameColor or "default"
    if mode == "white" then return 1, 1, 1 end
    if mode == "class" then
        local file = sk.test and sk.testClass or Party.ClassFile(sk)
        if file then
            local r, g, b = Party.ClassColor(file)
            return r, g, b
        end
    end
    local N = Skin.NAME.color
    return N[1], N[2], N[3]
end

--- Klassenfarbe der Lebens-Roehre (Einstellung party.color = "class"); nil => bisherige Farbe (Standard, Klasse nicht lesbar)
local function classTint(sk)
    local c = Skin.GetConfig().party
    if type(c) ~= "table" or c.color ~= "class" then return nil end
    local file = Party.ClassFile(sk)
    if not file then return nil end
    local r, g, b = Party.ClassColor(file)
    return { tex = "mono", color = { r, g, b } }
end

local function healthTint(sk)
    if readFlag(_G.UnitIsConnected, sk.unit) == false then return Skin.TINTS.tapped end -- offline: grau wie Blizzard
    local class = classTint(sk)
    if class then return class end
    if readFlag(_G.UnitIsUnit, sk.unit, "player") == true then return Skin.TINTS.player end
    local stance = ns.Style and ns.Style.Stance and ns.Style.Stance(sk.unit)
    return Skin.TINTS[stance or "friendly"] or Skin.TINTS.friendly
end

local function recolor(sk)
    Liquid.SetTint(sk.health, healthTint(sk))
    if sk.power then
        local ok, ptype, token = pcall(UnitPowerType, sk.unit)
        if ok then Liquid.SetTint(sk.power, Skin.PowerTokenTint(ptype, token)) else Liquid.SetTint(sk.power, Skin.PowerTokenTint()) end
    end
end

local function testValue(sk, offset)
    if not sk.preview then return Skin.GroupTestValue(G.testIndex + (sk.testOffset or 0) + offset) end -- /vials test gruppe: 4er-Schleife
    local seq = Skin.TEST_SEQ
    local index = sk.preview and (G.previewIndex or 0) or G.testIndex
    return seq[((index + (sk.testOffset or 0) + offset) % #seq) + 1]
end

--- Werte einspeisen (how wie Skin.lua feed: "snap", "health", "maxhealth", "power", "maxpower"). Secret: nur durchgereicht.
local function feed(sk, how)
    if not sk.applied then return end
    if Skin.Text then Skin.Text.Update(sk, how) end
    local u, P = sk.unit, sk.power
    if sk.test then
        local hv, pv = testValue(sk, 0), testValue(sk, 2)
        -- Testfolge -> Effekt an der Testroehre (nie von echten Ereignissen): Fallen = Treffer, Steigen = Heilung
        if how == "health" and not sk.preview and Fx then Fx.TestStep(sk.health, sk.testPrev, hv) end
        sk.testPrev = hv
        for _, x in ipairs({ { sk.health, hv }, { P, pv } }) do
            if x[1] then
                if how == "snap" then
                    Liquid.Snap(x[1])
                    Liquid.SnapMax(x[1], Skin.TEST_MAX)
                    Liquid.SnapValue(x[1], x[2])
                else
                    Liquid.SetMax(x[1], Skin.TEST_MAX)
                    Liquid.SetValue(x[1], x[2])
                end
            end
        end
        redraw(sk)
        return
    end
    if how == "snap" then
        Liquid.Snap(sk.health)
        local okM, mx = pcall(UnitHealthMax, u)
        if okM then Liquid.SnapMax(sk.health, mx) end
        local okV, v = pcall(UnitHealth, u)
        if okV then Liquid.SnapValue(sk.health, v) end
        if P then
            Liquid.Snap(P)
            local okPM, pmx = pcall(UnitPowerMax, u)
            if okPM then Liquid.SnapMax(P, pmx) end
            local okP, pv = pcall(UnitPower, u)
            if okP then Liquid.SnapValue(P, pv) end
        end
    elseif how == "maxhealth" or how == "health" then
        if how == "maxhealth" then
            local okM, mx = pcall(UnitHealthMax, u)
            if okM then Liquid.SetMax(sk.health, mx) end
        end
        local okV, v = pcall(UnitHealth, u)
        if okV then Liquid.SetValue(sk.health, v) end
    elseif P and (how == "maxpower" or how == "power") then
        if how == "maxpower" then
            local okM, mx = pcall(UnitPowerMax, u)
            if okM then Liquid.SetMax(P, mx) end
        end
        local okP, pv = pcall(UnitPower, u)
        if okP then Liquid.SetValue(P, pv) end
    end
    redraw(sk)
end

-- Zier am Ring -------------------------------------------------------------------------------------------------------------
local function snap(t)
    if ns.Style and ns.Style.SnapTexture then ns.Style.SnapTexture(t) end
    return t
end

local function partOn(name)
    local c = Skin.GetConfig().party
    return not (type(c) == "table" and c[name] == false)
end
Party.PartOn = partOn

--- Groesse der Rollen-Plakette als Anteil der bisherigen Groesse (Einstellung party.roleSize, Standard 80 %)
function Party.RoleScale()
    local c = Skin.GetConfig().party
    local f = type(c) == "table" and c.roleSize or nil
    return type(f) == "number" and f or 0.8
end

local function polar(tex, ring, angle, radius, size)
    local a = math.rad(angle)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", ring, "CENTER", math.cos(a) * radius, math.sin(a) * radius)
    tex:SetSize(size, size)
end

--- Lage eines Zier-Teils (Mittelpunkt relativ zur Ringmitte und Groesse) fuer Ringdurchmesser ringSize und Portraitbreite pw
function Party.DecorPlace(which, ringSize, pw)
    local D = Party.DECOR
    local rm = ringSize / 2 * D.ringMid
    local a = math.rad(D[which .. "Angle"])
    return math.cos(a) * rm, math.sin(a) * rm, pw * D[which]
end

--- Aura-Knopf (Vorlage CustomAuraContainerTemplate): Symbol in Kreismaske, Ablauf, runde Fassung, Stapelzahl
local function initAuraButton(f)
    local A = Party.AURA
    pcall(f.SetSize, f, A.size, A.size)
    local icon = f:CreateTexture(nil, "ARTWORK")
    local inset = A.size * (1 - A.inner) / 2
    icon:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
    icon:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if f.CreateMaskTexture then
        local okM, m = pcall(f.CreateMaskTexture, f)
        if okM and m then
            pcall(m.SetTexture, m, "Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            m:SetAllPoints(icon)
            pcall(icon.AddMaskTexture, icon, m)
        end
    end
    if not call(f, "SetIcon", icon) then G.auraInitFail = true end
    local okC, cd = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate")
    if okC and cd then
        cd:SetAllPoints(icon)
        call(cd, "SetSwipeTexture", "Interface\\CharacterFrame\\TempPortraitAlphaMask")
        call(cd, "SetUseCircularEdge", true)
        call(cd, "SetDrawEdge", false)
        call(cd, "SetHideCountdownNumbers", true)
        call(cd, "SetReverse", true)
        call(f, "SetDurationCooldown", cd)
    end
    local top = CreateFrame("Frame", nil, f)
    top:SetAllPoints(f)
    top:SetFrameLevel((num(f, "GetFrameLevel") or 1) + 3)
    local ring = snap(top:CreateTexture(nil, "OVERLAY"))
    ring:SetTexture(Party.AURA_TEX)
    ring:SetAllPoints(top)
    -- Bann-Farbrand: zweite Randtextur, die die Engine nur bei Schwaechungen mit Bannart zeigt und faerbt
    local rim = snap(top:CreateTexture(nil, "OVERLAY", nil, 1))
    rim:SetTexture(Party.AURA_TEX)
    rim:SetAllPoints(top)
    if type(field(f, "AddDispelTypeTexture")) == "function" then
        if pcall(f.AddDispelTypeTexture, f, rim, Party.RIM_OPTIONS) then G.rim = "AddDispelTypeTexture" end
    end
    if G.rim then rim:Show() else rim:Hide() end
    local count = top:CreateFontString(nil, "OVERLAY")
    count:SetPoint("BOTTOMRIGHT", top, "BOTTOMRIGHT", 1, -1)
    Skin.SetFont(count, 8)
    call(f, "SetApplicationCount", count)
end

--- Aura-Container (Fallback: ohne Vorlage/SetIcon bleibt alles bei Blizzard) bzw. Beispiel-Symbole im Testrahmen
local function buildAuras(sk, d)
    d.auraState = "missing"
    if sk.test then
        d.samples = {}
        local A = Party.AURA
        for i, def in ipairs(Party.TEST_AURAS) do
            local fr = CreateFrame("Frame", nil, sk.deco)
            fr:SetSize(A.size, A.size)
            local ic = fr:CreateTexture(nil, "ARTWORK")
            local inset = A.size * (1 - A.inner) / 2
            ic:SetPoint("TOPLEFT", fr, "TOPLEFT", inset, -inset)
            ic:SetPoint("BOTTOMRIGHT", fr, "BOTTOMRIGHT", -inset, inset)
            ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            ic:SetTexture(def[1])
            local rm = snap(fr:CreateTexture(nil, "OVERLAY"))
            rm:SetTexture(Party.AURA_TEX)
            rm:SetAllPoints(fr)
            if def[2] then rm:SetVertexColor(def[2][1], def[2][2], def[2][3]) end
            fr:Hide()
            d.samples[i] = fr
        end
        d.auraState = "test"
        return
    end
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, sk.holder, "CustomAuraContainerTemplate")
    if not ok or type(c) ~= "table" or type(field(c, "AddAuraGroup")) ~= "function" then
        if ok and type(c) == "table" then pcall(c.Hide, c) end
        return
    end
    local A = Party.AURA
    local lvl = (num(sk.deco, "GetFrameLevel") or 1) + 2
    call(c, "SetFrameLevel", lvl)
    local sortM, sortD = _G.AuraContainerSortMethod, _G.AuraContainerSortDirection
    local function layoutOf(i)
        return { elementSpacing = A.gap, lineSpacing = A.gap, elementWidth = A.size, elementHeight = A.size, forceNewLine = false,
            layoutIndex = i }
    end
    local dOpts = { initializeFrame = initAuraButton, maxFrameCount = A.maxDebuffs, layout = layoutOf(1) }
    if type(sortM) == "table" and type(sortD) == "table" and sortM.UnitFrameDebuff and sortD.Normal then
        dOpts.sortMethod, dOpts.sortDirection = sortM.UnitFrameDebuff, sortD.Normal -- eigene Schwaechungen zuerst
    end
    local ok1 = call(c, "AddAuraGroup", "debuffs", "HARMFUL", dOpts)
    local ok2 = call(c, "AddAuraGroup", "buffs", "HELPFUL",
        { initializeFrame = initAuraButton, maxFrameCount = A.maxBuffs, layout = layoutOf(2) })
    if not (ok1 and ok2) or G.auraInitFail then
        pcall(c.Hide, c)
        d.auraState = G.auraInitFail and "noicon" or "failed"
        return
    end
    c:Hide()
    d.auras, d.auraState = c, "ok"
end

--- Zier eines Mitglieds anlegen (nur eigene Frames/Texturen am eigenen Holder)
function Party.BuildDecor(sk)
    local d = {}
    d.role = snap(sk.deco:CreateTexture(nil, "ARTWORK", nil, 2))
    d.gem = snap(sk.deco:CreateTexture(nil, "ARTWORK", nil, 2))
    d.gem:SetTexture(Party.GEM_TEX)
    d.plate = snap(sk.deco:CreateTexture(nil, "ARTWORK", nil, 1))
    d.plate:SetTexture(Skin.PLATE_TEX.round)
    d.levelText = sk.deco:CreateFontString(nil, "OVERLAY")
    d.levelText:SetJustifyH("CENTER")
    if d.levelText.SetJustifyV then d.levelText:SetJustifyV("MIDDLE") end
    for _, t in ipairs({ d.role, d.gem, d.plate }) do t:Hide() end
    sk.dec = d
    local okA, errA = pcall(buildAuras, sk, d)
    if not okA then
        d.auraState = "error"
        recordError(errA)
    end
end

--- Lage: Winkel auf dem Ringband (Rolle oben links, Stein unten, Stufe unten links), Aura-Reihe unter der untersten Roehre
function Party.LayoutDecor(sk)
    local d = sk.dec
    if not (d and sk.ring) then return end
    local size, pw = sk.ringSize or 46, sk.pw or 37
    for _, def in ipairs({ { "role", d.role }, { "gem", d.gem }, { "level", d.plate } }) do
        local x, y, s = Party.DecorPlace(def[1], size, pw)
        if def[1] == "role" then s = s * Party.RoleScale() end
        local tex = def[2]
        tex:ClearAllPoints()
        tex:SetPoint("CENTER", sk.ring, "CENTER", x, y)
        local px = math.floor(s + 0.5)
        tex:SetSize(px, px)
        if def[1] == "level" then sk.levelSize = px end
    end
    d.levelText:ClearAllPoints()
    d.levelText:SetAllPoints(d.plate)
    Skin.SetFont(d.levelText, math.max(7, math.floor((sk.levelSize or 12) * Party.DECOR.levelFont + 0.5)), "level", Party.ID)
    local c = Skin.NAME.color
    d.levelText:SetTextColor(c[1], c[2], c[3])
    local lb = sk.mb and sk.power or sk.health
    local A = Party.AURA
    local pad = lb.pad or {}
    local dy = -((lb.h or 8) + (pad.bottom or 0) + A.top)
    if d.auras then
        d.auras:ClearAllPoints()
        d.auras:SetPoint("TOPLEFT", lb.root, "TOPLEFT", 0, dy)
        call(d.auras, "SetFlowLayoutMaximumLineSize", lb.w or (Party.SIZE.member.health[1]))
    end
    for i, fr in ipairs(d.samples or {}) do
        fr:ClearAllPoints()
        fr:SetPoint("TOPLEFT", lb.root, "TOPLEFT", (i - 1) * (A.size + A.gap), dy)
    end
end

--- lesbare Klasse (Dateiname) eines Spielers oder nil
local function classFile(sk)
    if sk.test then return sk.testClass end
    local human = readFlag(_G.UnitIsPlayer, sk.unit)
    if human ~= true then return nil end
    local c = Compat.Str(readFlag(_G.UnitClassBase, sk.unit))
    if c then return c end
    if type(UnitClass) ~= "function" then return nil end
    local ok, _, file = pcall(UnitClass, sk.unit)
    return ok and Compat.Str(file) or nil
end

local function classColor(file)
    local C = _G.RAID_CLASS_COLORS
    local c = type(C) == "table" and C[file] or nil
    if type(c) == "table" and Compat.Num(c.r) and Compat.Num(c.g) and Compat.Num(c.b) then return c.r, c.g, c.b end
    local CC = _G.C_ClassColor
    if CC and type(CC.GetClassColor) == "function" then
        local ok, col = pcall(CC.GetClassColor, file)
        if ok and type(col) == "table" and type(col.GetRGB) == "function" then
            local ok2, r, g, b = pcall(col.GetRGB, col)
            if ok2 and Compat.Num(r) and Compat.Num(g) and Compat.Num(b) then return r, g, b end
        end
    end
    return 0.8, 0.8, 0.8
end

Party.ClassFile, Party.ClassColor = classFile, classColor

local function roleOf(sk)
    if sk.test then return sk.testRole end
    local r = readFlag(_G.UnitGroupRolesAssigned, sk.unit)
    if type(r) == "string" and Party.ROLE_TEX[r] then return r end
    return nil
end

--- Zier an die Einstellungen und die Einheit anpassen (Aufruf bei jedem Anwenden und bei Namens-/Stufen-/Verbindungs-Ereignissen)
function Party.SyncDecor(sk)
    local d = sk.dec
    if not (d and sk.applied) then return end
    -- Rolle: eigene Plakette, Blizzards Symbol Alpha 0; ohne lesbare Rolle bleibt Blizzards Symbol
    local blizzRole = sk.overlay and field(sk.overlay, "RoleIcon") or nil
    local role = partOn("role") and roleOf(sk) or nil
    if role then
        d.role:SetTexture(Party.ROLE_TEX[role])
        d.role:Show()
        if not sk.test and blizzRole then Skin.HideRegion(sk, blizzRole) end
    else
        d.role:Hide()
        if blizzRole then Skin.ShowRegion(sk, blizzRole) end
    end
    d.roleKind = role
    -- Klassen-Edelstein
    local cls = partOn("gem") and classFile(sk) or nil
    if cls then
        local r, g, b = classColor(cls)
        d.gem:SetVertexColor(r, g, b)
        d.gem:Show()
    else
        d.gem:Hide()
    end
    d.class = cls
    -- Stufe
    local showLevel = false
    if partOn("level") then
        if sk.test then
            d.levelText:SetText(tostring(sk.testLevel or 60))
            showLevel = true
        else
            local ok, lvl = pcall(UnitLevel, sk.unit)
            if ok and Compat.IsSecret(lvl) then
                pcall(d.levelText.SetText, d.levelText, lvl)
                showLevel = true
            elseif ok then
                local n = Compat.Num(lvl)
                if n then
                    d.levelText:SetText(n >= 1 and tostring(n) or "??")
                    showLevel = true
                end
            end
        end
    end
    d.plate:SetShown(showLevel)
    d.levelText:SetShown(showLevel)
    -- Auren
    local wantAuras = partOn("auras")
    d.auraOn = wantAuras and (d.auras ~= nil or d.samples ~= nil)
    if d.samples then
        for _, fr in ipairs(d.samples) do fr:SetShown(wantAuras) end
    end
    if d.auras then
        if wantAuras then
            if d.auraUnit ~= sk.unit then
                call(d.auras, "SetUnit", sk.unit)
                d.auraUnit = sk.unit
            end
            d.auras:Show()
            call(d.auras, "UpdateAllAuras")
        else
            d.auras:Hide()
        end
    end
    -- Blizzards eigene Auren: nur zugedeckt, solange unsere stehen
    for _, r in ipairs(sk.blizzAuras or {}) do
        if d.auraOn and d.auras then Skin.HideRegion(sk, r) else Skin.ShowRegion(sk, r) end
    end
end

-- Anwenden / Zurueckstellen -------------------------------------------------------------------------------------------------
local function remove(sk)
    if not sk.applied then return end
    if Skin.Text then pcall(Skin.Text.Detach, sk) end
    if Skin.Portrait then pcall(Skin.Portrait.Detach, sk) end -- vor restoreBlizzard: gibt Blizzards Portrait frei
    restoreBlizzard(sk)
    if Skin.ClearPrediction then Skin.ClearPrediction(sk.health) end
    for _, lb in ipairs(tubes(sk)) do
        Liquid.SetFx(lb, nil, false, false)
        Liquid.Hide(lb)
    end
    sk.holder:Hide()
    sk.applied = false
    sk.bound = nil
end

local function canBuild() return Party.BUILD_IN_COMBAT or not lockdown() end

--- Rahmen anwenden (idempotent). want = Gruppe gewuenscht (Schalter, keine Sperre). Liefert nichts; Fehler wirft pcall weiter.
local function apply(sk, want)
    local wantThis = want and (sk.test or (sk.unit ~= nil and sk.art ~= "vehicle"))
    if not wantThis then
        sk.pending = nil
        remove(sk)
        return
    end
    if not sk.hb then discover(sk) end
    if not sk.hb then
        remove(sk) -- ohne Lebensleiste kein Skin (unbekannter Aufbau)
        return
    end
    if not sk.holder then
        if not (canBuild() or sk.preview) then -- Kampf: Blizzards Optik bis PLAYER_REGEN_ENABLED (die Vorschau nutzt nur eigene Rahmen)
            sk.pending = true
            return
        end
        local ok, err = pcall(build, sk)
        if not ok then -- halb gebaut: verwerfen, der naechste Durchlauf baut neu
            if sk.holder then pcall(sk.holder.Hide, sk.holder) end
            sk.holder, sk.health, sk.power = nil, nil, nil
            error(err, 0)
        end
    end
    sk.pending = nil
    sk.look = G.look
    local lq = Skin.GetConfig(Party.ID).liquid -- Fluessigkeit des Rahmens "party" (Eigenwert oder "fuer alle")
    for _, lb in ipairs(tubes(sk)) do Liquid.SetStyle(lb, lq.style) end
    layout(sk)
    applyLook(sk, lq)
    hideBlizzard(sk)
    sk.holder:Show()
    Liquid.Show(sk.health)
    if sk.power then
        if sk.mb then Liquid.Show(sk.power) else Liquid.Hide(sk.power) end
    end
    local fresh = not sk.applied or sk.bound ~= sk.unit
    sk.applied = true
    sk.bound = sk.unit
    -- Heil-Vorschau wie am Spieler/Ziel (Segmente unter Blizzards HealthBar; der Testrahmen hat keine)
    Liquid.SetGhostStrength(sk.health, lq.healStrength)
    if Skin.AttachPrediction then
        local found = {}
        for _, k in ipairs(Party.PREDICTION) do found[k] = field(sk.hb, k) end
        sk.found = found
        local okG, errG = pcall(Skin.AttachPrediction, sk)
        if not okG then recordError(errG) end
    end
    if Skin.Portrait then
        local okP, errP = pcall(Skin.Portrait.Attach, sk, Party.ID)
        if not okP then recordError(errP) end
    end
    if Skin.Text then
        local okT, errT = pcall(Skin.Text.Attach, sk, Party.ID)
        if not okT then recordError(errT) end
    end
    recolor(sk)
    updateText(sk)
    if sk.dec then safe(Party.SyncDecor, sk) end
    if fresh then
        feed(sk, "snap")
        if Skin.Portrait then pcall(Skin.Portrait.Refresh, sk) end
    else
        feed(sk, "maxhealth")
        feed(sk, "maxpower")
    end
end

-- Pool aufzaehlen ---------------------------------------------------------------------------------------------------------
--- aktive Gruppenrahmen (Pool, sonst MemberFrame1..4) und der Weg, auf dem sie gefunden wurden
local function poolFrames()
    local out, seen, via = {}, {}, "fehlt"
    local pf = _G.PartyFrame
    local pool = field(pf, "PartyMemberFramePool")
    if pool and type(field(pool, "EnumerateActive")) == "function" then
        local ok = pcall(function()
            for f in pool:EnumerateActive() do
                if isObject(f) and not seen[f] then
                    seen[f] = true
                    out[#out + 1] = f
                end
            end
        end)
        via = ok and "pool" or "pool-fehler"
    end
    for i = 1, Party.MAX do
        local f = field(pf, "MemberFrame" .. i)
        if isObject(f) and not seen[f] then
            seen[f] = true
            out[#out + 1] = f
            if via ~= "pool" then via = "memberframe" end
        end
    end
    return out, via
end

local function artOf(sk)
    if sk.hookArt then return sk.hookArt end
    if readFlag(_G.UnitHasVehicleUI, sk.unit) == true then return "vehicle" end
    return "player"
end

local queueScan -- unten

--- Instanz-Hooks eines Pool-Rahmens (einmal je Objekt): Art-Wechsel merken, danach neu anwenden
local function hookFrame(frame, sk)
    if hooked[frame] or type(hooksecurefunc) ~= "function" then return end
    hooked[frame] = true
    for name, art in pairs(Party.ART_HOOKS) do
        if type(field(frame, name)) == "function" then
            pcall(hooksecurefunc, frame, name, function()
                sk.hookArt = art
                queueScan()
            end)
        end
    end
    for _, name in ipairs(Party.FRAME_HOOKS) do
        if type(field(frame, name)) == "function" then pcall(hooksecurefunc, frame, name, function() queueScan() end) end
    end
end

local function wanted()
    if not (G.engaged and not G.blocker) then return false end
    local cfg = Skin.GetConfig()
    return cfg.frames.party == true
end
Party.Wanted = wanted

local function scan()
    G.queued = false
    G.scans = G.scans + 1
    local want = wanted()
    local frames, via = poolFrames()
    G.via = via
    local byUnit, pending, seen = {}, 0, {}
    for _, frame in ipairs(frames) do
        local m = stateOf(frame, "member")
        seen[m] = true
        hookFrame(frame, m)
        m.unit = Compat.Str(field(frame, "unitToken")) -- frisch je Durchlauf, nie ueber den Index
        if m.unit then m.art = artOf(m) end
        safe(apply, m, want)
        if m.pending then pending = pending + 1 end
        if m.applied and m.unit then byUnit[m.unit] = m end
        local petFrame = field(frame, "PetFrame")
        if isObject(petFrame) then
            local p = stateOf(petFrame, "pet", m)
            seen[p] = true
            p.unit = Compat.Str(field(frame, "petUnitToken")) or Compat.Str(field(petFrame, "unit"))
            p.art = "player"
            safe(apply, p, want and m.unit ~= nil)
            if p.pending then pending = pending + 1 end
            if p.applied and p.unit then byUnit[p.unit] = p end
        end
    end
    -- freigegebene Pool-Rahmen (nicht mehr aktiv): zurueckstellen
    for _, sk in ipairs(list) do
        if not sk.test and not seen[sk] and sk.applied then safe(remove, sk) end
    end
    G.byUnit, G.pending = byUnit, pending
end
Party.Scan = scan

queueScan = function()
    if G.queued then return end
    G.queued = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function() safe(scan) end) -- nach Blizzards eigener Auswertung
    else
        safe(scan)
    end
end
Party.Queue = queueScan

-- Ereignisse ----------------------------------------------------------------------------------------------------------------
local function onUnitEvent(event, unit)
    if type(unit) ~= "string" or Compat.IsSecret(unit) then return end
    if event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE" then
        queueScan()
        return
    end
    local sk = G.byUnit[unit]
    if not (sk and sk.applied) or sk.unit ~= unit then return end
    if event == "UNIT_HEALTH" then
        feed(sk, "health")
    elseif event == "UNIT_MAXHEALTH" then
        feed(sk, "maxhealth")
    elseif event == "UNIT_POWER_UPDATE" then
        feed(sk, "power")
    elseif event == "UNIT_MAXPOWER" then
        feed(sk, "maxpower")
    elseif event == "UNIT_DISPLAYPOWER" then
        recolor(sk)
        feed(sk, "maxpower")
        if Skin.Text then pcall(Skin.Text.Attach, sk, Party.ID) end
    elseif event == "UNIT_NAME_UPDATE" then
        recolor(sk) -- die Klasse kann erst mit dem Namen lesbar werden (Klassenfarbe)
        redraw(sk)
        updateText(sk)
        if sk.dec then safe(Party.SyncDecor, sk) end
    elseif event == "UNIT_LEVEL" then
        if sk.dec then safe(Party.SyncDecor, sk) end
    elseif event == "UNIT_CONNECTION" or event == "UNIT_FACTION" then
        recolor(sk)
        redraw(sk)
        if sk.dec then safe(Party.SyncDecor, sk) end
    end
end
Party.OnUnitEvent = onUnitEvent

local evFrames, mainFrame = {}, nil
local function unitList()
    local out = {}
    for i = 1, Party.MAX do out[#out + 1] = "party" .. i end
    for i = 1, Party.MAX do out[#out + 1] = "partypet" .. i end
    return out
end

local function evFrame(unit)
    if evFrames[unit] then return evFrames[unit] end
    local f = CreateFrame("Frame")
    f:SetScript("OnEvent", function(_, event, u) safe(onUnitEvent, event, u) end)
    evFrames[unit] = f
    return f
end

local function onEvent(event)
    if event == "PLAYER_REGEN_ENABLED" and G.pending == 0 then return end -- nur nachholen, was im Kampf liegen blieb
    queueScan()
end

--- Einheiten-Ereignisse (je Einheit ein Frame mit Einheitenfilter, wie Skin.lua) nur, solange die Gruppe gewuenscht ist
local function setListening(on)
    on = on and true or false
    if on == G.listening then return end
    G.listening = on
    for _, unit in ipairs(unitList()) do
        local f = evFrame(unit)
        for _, ev in ipairs(Party.UNIT_EVENTS) do
            if on then
                if not pcall(f.RegisterUnitEvent, f, ev, unit) then pcall(f.RegisterEvent, f, ev) end
            else
                pcall(f.UnregisterEvent, f, ev)
            end
        end
    end
    if not mainFrame then
        mainFrame = CreateFrame("Frame")
        mainFrame:SetScript("OnEvent", function(_, event) safe(onEvent, event) end)
    end
    for _, ev in ipairs(Party.EVENTS) do
        if on then pcall(mainFrame.RegisterEvent, mainFrame, ev) else pcall(mainFrame.UnregisterEvent, mainFrame, ev) end
    end
end
function Party.IsListening() return G.listening end

--- Nachher-Hooks am PartyFrame (Pool-Neuvergabe); einmal, sobald der Rahmen existiert
local function installRootHooks()
    if G.rootHooked or type(hooksecurefunc) ~= "function" then return end
    local pf = _G.PartyFrame
    if not isObject(pf) then return end
    G.rootHooked = true
    G.rootHooks = {}
    for _, name in ipairs(Party.ROOT_HOOKS) do
        if type(field(pf, name)) == "function" then
            G.rootHooks[name] = pcall(hooksecurefunc, pf, name, function() queueScan() end) and "ok" or "failed"
        else
            G.rootHooks[name] = "missing"
        end
    end
end

-- Testrahmen /vials test gruppe -------------------------------------------------------------------------------------------
--- eigener Ersatz-Rahmen mit Blizzards parentKeys (Portrait, HealthBarContainer.HealthBar, ManaBar, Name), nur eigene Frames
--- parent/place nur fuer die Vorschau im Optionsfenster (place(f, i) legt den Rahmen); ohne beides der Testrahmen an UIParent
local function testRoot(i, parent, place)
    local T = Party.TEST_FRAME
    local f = CreateFrame("Frame", nil, parent or UIParent)
    f:SetSize(T.w, T.h)
    if place then
        place(f, i)
    else
        f:SetPoint("TOPLEFT", UIParent, "CENTER", T.x, T.y - (i - 1) * (T.h + T.gap))
        f:SetFrameStrata("MEDIUM")
    end
    local S = Party.SIZE.member
    local por = f:CreateTexture(nil, "BACKGROUND")
    por:SetSize(S.portrait, S.portrait)
    por:SetPoint("TOPLEFT", f, "TOPLEFT", 7, -6)
    if type(_G.SetPortraitTexture) == "function" then pcall(_G.SetPortraitTexture, por, "player") end
    f.Portrait = por
    local hbc = CreateFrame("Frame", nil, f)
    hbc:SetSize(S.health[1], S.health[2])
    hbc:SetPoint("TOPLEFT", f, "TOPLEFT", 45, -19)
    hbc.HealthBar = CreateFrame("Frame", nil, hbc)
    hbc.HealthBar:SetAllPoints(hbc)
    f.HealthBarContainer = hbc
    local mb = CreateFrame("Frame", nil, f)
    mb:SetSize(S.power[1], S.power[2])
    mb:SetPoint("TOPLEFT", f, "TOPLEFT", 41, -30)
    f.ManaBar = mb
    f.Name = f:CreateFontString(nil, "OVERLAY")
    return f
end

local function stopTestTicker()
    if G.testTicker then
        G.testTicker:Cancel()
        G.testTicker = nil
    end
end

local function testStep()
    G.testIndex = G.testIndex + 1
    for _, sk in ipairs(G.test or {}) do
        if sk.applied then safe(feed, sk, "health") end
        if sk.applied then safe(feed, sk, "power") end
    end
end

local function stopTest()
    stopTestTicker()
    for _, sk in ipairs(G.test or {}) do
        safe(remove, sk)
        call(sk.root, "Hide")
    end
    G.testOn = false
end

local function startTest()
    if not G.test then
        G.test = {}
        for i = 1, Party.TEST_N do
            local sk = stateOf(testRoot(i), "member")
            sk.test, sk.unit, sk.testOffset = true, "player", i - 1
            sk.testRole = Party.TEST_ROLES[(i - 1) % #Party.TEST_ROLES + 1]
            sk.testClass = Party.TEST_CLASSES[(i - 1) % #Party.TEST_CLASSES + 1]
            sk.testLevel = Party.TEST_LEVELS[(i - 1) % #Party.TEST_LEVELS + 1]
            G.test[#G.test + 1] = sk
        end
    end
    G.testOn = true
    G.testIndex = 0
    for _, sk in ipairs(G.test) do
        call(sk.root, "Show")
        safe(apply, sk, true)
    end
    stopTestTicker()
    if C_Timer and C_Timer.NewTicker then G.testTicker = C_Timer.NewTicker(Skin.TEST_STEP, testStep) end
end

--- Testrahmen neu anwenden (Einstellungen geaendert) bzw. beenden (Skin aus, Sperre)
local function refreshTest()
    if not G.testOn then return end
    if not (G.engaged and not G.blocker) then
        stopTest()
        return
    end
    for _, sk in ipairs(G.test) do safe(apply, sk, true) end
end

function Party.TestCommand(word)
    local w = (word or ""):lower():match("^%s*(%S*)") or ""
    if w == "aus" or w == "off" or (w == "" and G.testOn) then
        stopTest()
        ns.Print(L.PARTY_TEST_OFF)
        return false
    end
    if not Skin.IsEngaged() then
        ns.Print(L.FRAMES_TEST_NEED_ON)
        return nil
    end
    if G.blocker then
        ns.Print(L.PARTY_BLOCKED, Party.BlockerText())
        return nil
    end
    startTest()
    ns.Print(L.PARTY_TEST_ON, Party.TEST_N)
    return true
end

for word in pairs(Party.TEST_WORDS) do Skin.RegisterTest(word, function(rest) Party.TestCommand(rest) end) end

--- Mini-Vorschau der Gruppenrahmen (UI/ConfigPreview.lua, Reiter "Gruppe & Raid"): vier Beispielrahmen im Party-Stil (Portrait-Phiole,
--- Leben, Ressource, Zier, Auren) in zwei Spalten; obj:Show()/obj:Hide()/obj:Refresh()/obj:SetBackground(modus). Nur eigene Frames und
--- Beispielwerte (wie /vials test gruppe), keine Blizzard-Frames; Optik/Zier/Fluessigkeit folgen den Einstellungen von "party".
function Party.Preview(parent)
    if G.preview and G.preview.parent == parent then return G.preview end
    local P = Party.PREVIEW
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(frame)
    bg:SetColorTexture(Party.PREVIEW_BG.dark[1], Party.PREVIEW_BG.dark[2], Party.PREVIEW_BG.dark[3], Party.PREVIEW_BG.dark[4])
    local cap = frame:CreateFontString(nil, "OVERLAY")
    cap:SetPoint("TOP", frame, "TOP", 0, -10)
    if Skin.SetFont then Skin.SetFont(cap, 12) end
    cap:SetText(L.UI_PARTY_PREVIEW or "")
    local T = Party.TEST_FRAME
    local x0 = -math.floor((P.per * T.w + (P.per - 1) * P.gapX) / 2)
    local sks, obj = {}, nil
    local function place(root, i)
        -- Ebene: die Roehren und Portraits berechnen ihre Ebenen aus denen der Beispielrahmen (Blizzard-Vorbild: Leiste = Rahmen + 2, Basis
        -- = 3 darunter). Ohne Anhebung lagen sie unter dem Frame mit der Hintergrundflaeche der Vorschau und waren bei Dunkel/Hell
        -- verdeckt (Spielwelt: Hintergrund aus). Darum die Beispielrahmen deutlich ueber den Hintergrund setzen.
        root:SetFrameLevel((frame:GetFrameLevel() or 1) + Party.PREVIEW.lift)
        local col, row = (i - 1) % P.per, math.floor((i - 1) / P.per)
        root:SetPoint("TOPLEFT", frame, "TOP", x0 + col * (T.w + P.gapX), P.top - row * (T.h + P.gapY))
    end
    local function ensure()
        for i = #sks + 1, P.n do
            local sk = { id = Party.ID, kind = "member", root = testRoot(i, frame, place), slot = "party#preview" .. i, hidden = {},
                hiddenCount = 0, missing = {}, applied = false, test = true, preview = true, unit = "player", testOffset = (i - 1) * 3,
                testRole = Party.TEST_ROLES[(i - 1) % #Party.TEST_ROLES + 1], testClass = Party.TEST_CLASSES[(i - 1) % #Party.TEST_CLASSES + 1],
                testLevel = Party.TEST_LEVELS[(i - 1) % #Party.TEST_LEVELS + 1] }
            sks[i] = sk
        end
    end
    local function step()
        G.previewIndex = (G.previewIndex or 0) + 1
        for _, sk in ipairs(sks) do
            if sk.applied then safe(feed, sk, "health") end
            if sk.applied then safe(feed, sk, "power") end
        end
    end
    obj = { frame = frame, parent = parent, caption = cap, sks = sks, shown = false }
    function obj:Show()
        ensure()
        self.shown = true
        frame:Show()
        G.previewIndex = 0
        for _, sk in ipairs(sks) do
            call(sk.root, "Show")
            safe(apply, sk, true)
        end
        if self.ticker then self.ticker:Cancel() end
        self.ticker = nil
        if C_Timer and C_Timer.NewTicker then self.ticker = C_Timer.NewTicker(Skin.TEST_STEP, step) end
    end
    function obj:Hide()
        self.shown = false
        if self.ticker then self.ticker:Cancel() end
        self.ticker = nil
        for _, sk in ipairs(sks) do
            safe(remove, sk)
            call(sk.root, "Hide")
        end
        frame:Hide()
    end
    function obj:Refresh()
        if not self.shown then return end
        for _, sk in ipairs(sks) do safe(apply, sk, true) end
    end
    --- Hintergrund wie die Buehne (dark | light | world = durchsichtig, das Fenster hat dort ein Loch)
    function obj:SetBackground(mode)
        local c = Party.PREVIEW_BG[mode]
        if c == nil then c = Party.PREVIEW_BG.dark end
        if c then
            bg:SetColorTexture(c[1], c[2], c[3], c[4])
            bg:Show()
        else
            bg:Hide()
        end
    end
    frame:Hide()
    G.preview = obj
    return obj
end

-- Anbindung an Skin.lua ----------------------------------------------------------------------------------------------------
--- Aus Skin.Refresh: engaged = Skin wirkt (Modul aktiv, keine globale Sperre, Profil an oder Test). Liest Schalter, Optik und
--- Sperre der Gruppe, wendet alle bekannten Rahmen an bzw. stellt Blizzard her.
function Party.Refresh(engaged)
    G.engaged = engaged == true
    G.blocker = G.engaged and Skin.Conflict(Party.ID) or nil
    local cfg = Skin.GetConfig()
    G.look = (type(cfg.party) == "table" and cfg.party.look) or "full"
    local want = wanted()
    if want then installRootHooks() end
    setListening(want)
    scan()
    refreshTest()
    if G.preview then G.preview:Refresh() end
end

--- aufgebaute Zustaende (echte Pool-Rahmen und Testrahmen) fuer Text.lua/Portrait.lua (nur lesen)
function Party.States()
    local out = {}
    for _, sk in ipairs(list) do out[#out + 1] = sk end
    return out
end

--- Zustand zu einer Einheit (Tests/Debug; nur lesen)
function Party.ForUnit(unit) return G.byUnit[unit] end
function Party.Get() return G end
function Party.Blocker() return G.blocker end
function Party.IsTesting() return G.testOn == true end

--- Anzeigetext der Sperre (Name des Fremd-Addons oder Hinweis auf den umgehaengten Rahmen)
function Party.BlockerText(b)
    b = b or G.blocker
    if b == "hidden" then return L.PARTY_BLOCKED_HIDDEN end
    return tostring(b or "-")
end

-- spaet geladene Fremd-Addons, die nur Gruppe/Raid ersetzen
ns.On("ADDON_LOADED", function(_, name)
    for _, n in ipairs(Skin.CONFLICT_GROUP_ADDONS[Party.ID] or {}) do
        if n == name and G.engaged then
            Party.Refresh(Skin.IsEngaged())
            return
        end
    end
end)

-- Diagnose -------------------------------------------------------------------------------------------------------------------
function Party.Debug()
    local function yn(b) return b and L.NP_YES or L.NP_NO end
    local cfg = Skin.GetConfig()
    local hooks = {}
    for _, name in ipairs(Party.ROOT_HOOKS) do
        hooks[#hooks + 1] = name .. "=" .. tostring(G.rootHooks and G.rootHooks[name] or "-")
    end
    local applied = 0
    for _, sk in ipairs(list) do if sk.applied and not sk.test then applied = applied + 1 end end
    ns.Print("frames.party on=%s want=%s blocker=%s look=%s lockdown=%s via=%s frames=%d applied=%d pending=%d scans=%d "
        .. "listening=%s buildInCombat=%s test=%s errors=%d", yn(cfg.frames.party), yn(wanted()),
        tostring(G.blocker or "-"), tostring(G.look), yn(lockdown()), tostring(G.via), #list, applied, G.pending, G.scans,
        yn(G.listening), yn(Party.BUILD_IN_COMBAT), yn(G.testOn), G.errorCount)
    ns.Print("frames.party.hooks %s", table.concat(hooks, " "))
    for _, sk in ipairs(list) do
        if not sk.test then
            ns.Print("frames.party.%s unit=%s art=%s applied=%s pending=%s hidden=%d health=%s power=%s portrait=%s name=%s "
                .. "shown=%s style=%s missing=%s", sk.slot, tostring(sk.unit or "-"), tostring(sk.art or "-"), yn(sk.applied),
                yn(sk.pending), sk.hiddenCount or 0, yn(sk.hb ~= nil), yn(sk.mb ~= nil), yn(sk.portrait ~= nil),
                yn(sk.nameFs ~= nil), yn(Compat.QueryBool(sk.root, "IsVisible") == true),
                tostring(sk.pfx and sk.pfx.key or "static"), #sk.missing > 0 and table.concat(sk.missing, ",") or L.NP_NONE)
        end
    end
    for _, sk in ipairs(list) do
        local d = sk.dec
        if d and not sk.test then
            ns.Print("frames.party.%s.decor role=%s gem=%s level=%s auras=%s state=%s rim=%s blizz=%d", sk.slot,
                yn(d.role:IsShown()), yn(d.gem:IsShown()), yn(d.plate:IsShown()), yn(d.auras ~= nil and d.auraOn == true),
                tostring(d.auraState), tostring(G.rim or "-"), #(sk.blizzAuras or {}))
        end
    end
    for i, e in ipairs(G.errors) do ns.Print("frames.party.error.%d %s", i, (e:gsub("|", "||"))) end
end

ns.AddHelp("HELP_FRAMES_TESTGRUPPE")
