-- Compact-Rahmen als Raid-Kachel (Delta "Gruppe/Raid 1.2.0", Stufe 3 + Anhang R2): Gruppe im Schlachtzugstil (CompactPartyFrame)
-- und Schlachtzug (CompactRaidFrameContainer: Gruppen CompactRaidGroupN und Fluss-Rahmen CompactRaidFrameN, Begleiter,
-- Main-Tank/-Assist) bekommen eine EIGENE Kachel-Optik statt der verkleinerten Spielerroehre (die Bronze-Kapsel ragte ueber die
-- Kachel hinaus, die Kacheln ueberlappten). Ergaenzt Skin.lua ueber die Haken Skin.Raid.Refresh/Debug; Sperre je Rahmengruppe
-- ueber Skin.Conflict("raidparty"|"raid").
--
-- Kachel (Entwuerfe docs/raid-src/entwurf-raid-liegend-v1.jpg / -hochkant-v1.jpg, Texturen aus scripts/cut-raid.mjs):
--   * Groesse = GENAU die Compact-Kachel (eigener Holder per SetAllPoints daran). Blizzard bestimmt Groesse, Abstand und Lage
--     (Bearbeitungsmodus); jedes eigene Teil liegt innerhalb dieser Flaeche - so ueberlappt nichts.
--   * Form je Rahmengruppe (raid.shape): "horizontal" = liegende Glasroehre mit duennem Bronzerahmen (tube.tga, 3-Slice), Fuellung
--     waagrecht ueber die Liquid-Engine im Lite-Modus (opts.lite: Kolben-Kammer ohne Rahmen, Fx und Glasreflexe); "vertical" =
--     Phiole hochkant (phial.tga) links in der Kachel, Pegel steigt von unten. Die Liquid-Engine kennt nur eine waagrechte
--     Fuellung (Kante, Kolben, Wellenfeld, Masken haengen am rechten Ende der Fuellungs-Textur) und Frames lassen sich nicht
--     drehen; die Phiole ist darum ein eigener kleiner Baustein (Vial unten): eine senkrechte StatusBar (SetOrientation
--     "VERTICAL", Wert nur durchgereicht, Engine-Gleiten), darin die Koerper-Textur der Engine (uf-body) mit gedrehter Lage
--     (SetRotatesTexture) und eine Stroemungs-Lage in einem Clip vom Boden bis zur Oberkante der Fuellung, deren UV im Takt
--     LITE_STEP nach oben laeuft, plus eine helle Oberflaechenlinie an der Oberkante.
--   * Mana-Roehre (raid.power): "healer" (Standard, nur Rolle Heiler), "all", "none"; liegend als duenne Roehre unter der
--     Lebensroehre (mana.tga), hochkant als schmale Phiole daneben. Begleiter (Mini-Rahmen) nie.
--   * Name und Status (tot/offline/Geist) IN der Roehre als eigene Texte (Name per SetText durchgereicht, secret erlaubt);
--     Blizzards name/statusText per SetAlpha(0). Ist der Zustand nicht lesbar, bleibt Blizzards statusText sichtbar.
--   * Lebenstext (1.2.3 H5): Blizzards statusText ist verdeckt, darum zeichnet die Kachel den Gesundheitstext selbst: rechts in der
--     liegenden Roehre (hochkant: keiner), nur bei Zustand "lebt". Modus aus <gruppe>.healthText: "Blizzard-Einstellung" (Standard)
--     folgt der CVar raidFramesHealthText (none/health/losthealth/perc, live ueber CVAR_UPDATE), sonst aus/Prozent/Wert/fehlend.
--     Werte secret-sicher ueber Text.SetGroupHealth (nur durchgereicht, nie verglichen); Test/Vorschau mit lesbaren Beispielzahlen.
--   * Rollen-Plakette (role-tank/-heal/-dps) oben links (liegend) bzw. oben rechts (hochkant) aus UnitGroupRolesAssigned;
--     unlesbar oder abgeschaltet (raid.role) => Blizzards roleIcon bleibt.
--   * Ziel/Bedrohung: Blizzards selectionHighlight/aggroHighlight per SetAlpha(0); ihr IsShown (secret-sicher gelesen) toent
--     unseren Bronzerahmen (Bedrohung rot) und legt den Gluehring (glow.tga) um die Rollen-Plakette (Ziel gold, Bedrohung
--     rot). Ist IsShown nicht lesbar, bleibt Blizzards Rand sichtbar.
--   * Reichweite wie bisher: Alpha am eigenen Holder aus Blizzards frame.outOfRange (secret: SetAlphaFromBoolean).
--   * Auren: Buffs/Debuffs/Dispel/Big-Defensive zeichnet seit 12.x die Engine selbst ueber Private-Aura-Anker des Compact-Rahmens
--     (recherche-120 D2: keine Addon-sichtbaren Icon-Frames, nur Zaehler/Attribute). Sie lassen sich weder an unsere Frames
--     ankern noch umsortieren; sie bleiben an Ort und liegen ueber unserer Kachel (eigene Ebenen-Schicht darunter). Anzahl,
--     Groesse und Anordnung kommen aus Blizzards Bearbeitungsmodus (Auren-Anordnung, Icon-Groessen, Dispel-Anzeige). Die
--     Bannart als farbiger Rand ist Blizzards Dispel-Overlay (Bearbeitungsmodus), nicht lesbar fuer uns.
-- Hook-Geruest (unveraendert aus Stufe 3, Quelle recherche-120 D2-D4): hooksecurefunc auf die GLOBALEN Compact-Funktionen
--   (Setup, SetUnit, UpdateVisible, Health/Power, Heil-Vorschau, Reichweite; neu: Name, Rolle, Status, Bedrohung, Auswahl);
--   Filter Pflicht (nur benannte, nicht verbotene Rahmen mit NAME_PATTERNS). Eigene Frames haengen nie an einem Compact-Rahmen,
--   sondern an einem eigenen Holder (Kind von UIParent), per SetAllPoints an den Compact-Rahmen geankert, eine Ebenen-Schicht
--   darunter; Massstab nachgebildet. Pool eigener Kachel-Objekte (POOL_LIMIT), im Kampf nur zugeordnet (CREATE_IN_COMBAT).
--   Blizzard-Teile nur per SetAlpha(0) (Skin.HideRegion); kein SetPoint/SetSize/Show/Hide an Blizzard-Frames.
-- Optik je Rahmengruppe (raidparty.look, raid.look; Standard lite): full = Schwappen + Effekte, lite = Schwappen ohne Effekte/Glutspur + Takt LITE_STEP,
--   static = kein Treiber. Kosten: Liquid.GroupStats("raid") und die Zeit in unseren Hooks in /vials debug.
-- Profil: frames.raidparty/frames.raid (Standard aus), Kachel-Einstellungen unter raid.* / raidparty.* (Schema.TILE_DEFAULT).
-- /vials test raid [n] zeigt n Beispielkacheln (40er-Raster, Rollen, tot/offline/Geist/ausser Reichweite, simulierte Debuffs);
-- /vials test raidgruppe zeigt 5 Kacheln der Gruppe im Schlachtzugstil. Raid.Preview(parent) baut das Mini-Raster der Vorschau.
-- Secret-Regel: Leben/Ressource/Reichweite/Name gehen unveraendert (pcall) an Liquid/StatusBar/SetAlphaFromBoolean/SetText;
-- Zustaende (Rolle, tot, offline, Klasse, IsShown) werden nur gelesen, wenn sie nicht secret sind (sonst Blizzards Anzeige).
local ADDON_NAME, ns = ...
local Compat, L = ns.Compat, ns.L
local Liquid = ns.Liquid
local Fx = ns.LiquidFx
local Style = ns.Style
local Skin = ns.UnitFrameSkin

local Raid = {}
Skin.Raid = Raid
ns.UnitFrameRaid = Raid

Raid.ID = "raid"                         -- Rahmen-ID im Rahmen-Waehler (Fluessigkeit) fuer beide Compact-Gruppen
Raid.GROUPS = { "raidparty", "raid" }
-- Namensmuster -> Rahmengruppe (Namensplaketten sind unbenannt und fallen heraus)
Raid.NAME_PATTERNS = { { "^CompactPartyFrame", "raidparty" }, { "^CompactRaidGroup%d", "raid" }, { "^CompactRaidFrame%d", "raid" } }
Raid.CREATE_IN_COMBAT = false            -- neue Pool-Eintraege im Kampf anlegen (eigene UIParent-Kinder; Probe entscheidet)
Raid.POOL_LIMIT = 100                    -- 40 Mitglieder + 40 Begleiter + Main-Tank/-Assist-Bloecke
Raid.SPARE = 4                           -- Reserve ueber der Gruppengroesse
Raid.LITE_STEP = 1 / 15                  -- s, Takt der Roehren in der Optik "lite" (recherche-120 D3) und der Phiolen-Stroemung
Raid.MOTION = 0.5                        -- Bewegung gegenueber Spieler/Ziel (kleine Roehren)
Raid.RANGE_ALPHA = 0.5                   -- wie CompactUnitFrame_GetRangeAlpha
Raid.STAT_KEY = "raid"                   -- Messgruppe in Liquid.GroupStats
-- eigene Ebenen-Schicht unter der des Compact-Rahmens (LOW im Standard)
Raid.STRATA_BELOW = { LOW = "BACKGROUND", MEDIUM = "LOW", HIGH = "MEDIUM", DIALOG = "HIGH", FULLSCREEN = "DIALOG",
    FULLSCREEN_DIALOG = "FULLSCREEN", TOOLTIP = "FULLSCREEN_DIALOG" }
Raid.LEVEL_SPAN = 9                      -- Ebenen, die eine Kachel ueber ihrer Basis belegt (Roehre +1..+4, Rahmen +6, Texte +7)
Raid.HIDE = { "background" }
Raid.HIDE_PREDICTION = { "myHealPrediction", "otherHealPrediction", "totalAbsorb", "totalAbsorbOverlay", "TotalAbsorbLeftShadow",
    "myHealAbsorb", "myHealAbsorbOverlay", "myHealAbsorbLeftShadow", "overAbsorbGlow", "overHealAbsorbGlow" }
-- Fallback-Masse (CompactUnitFrame.xml: 72 x 36)
Raid.SIZE = { w = 72, h = 36 }
Raid.HOOKS = { "DefaultCompactUnitFrameSetup", "DefaultCompactMiniFrameSetup", "CompactUnitFrame_SetUnit",
    "CompactUnitFrame_UpdateVisible", "CompactUnitFrame_UpdateMaxHealth", "CompactUnitFrame_UpdateHealth",
    "CompactUnitFrame_UpdateMaxPower", "CompactUnitFrame_UpdatePower", "CompactUnitFrame_UpdatePowerColor",
    "CompactUnitFrame_UpdateHealPrediction", "CompactUnitFrame_UpdateCenterStatusIcon", "CompactUnitFrame_UpdateName",
    "CompactUnitFrame_UpdateRoleIcon", "CompactUnitFrame_UpdateStatusText", "CompactUnitFrame_UpdateAggroHighlight",
    "CompactUnitFrame_UpdateSelectionHighlight" }
Raid.EVENTS = { "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED" }
-- vorhandene Rahmen beim Einschalten (Rahmen, die Blizzard schon vor dem Hook erzeugt hat)
Raid.KNOWN = { party = { "CompactPartyFrameMember", "CompactPartyFramePet" }, groups = 8, flow = "CompactRaidFrame" }

-- Medien (scripts/cut-raid.mjs: PARTS/OPEN; der Test vergleicht): TGA-Masse, 3-Slice-Kappe (Anteil der Laengsachse) und
-- Glasoeffnung (Anteile der TGA vom jeweiligen Rand)
local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\raid\\"
Raid.MEDIA = MEDIA
Raid.MEDIA_GEO = {
    tube = { w = 512, h = 128, cap = 0.11, l = 0.036, r = 0.034, t = 0.121, b = 0.126 },
    phial = { w = 64, h = 256, cap = 0.2, l = 0.115, r = 0.115, t = 0.106, b = 0.087 },
    mana = { w = 512, h = 64, cap = 0.05, l = 0.028, r = 0.028, t = 0.212, b = 0.212 },
}
Raid.ROLE_TEX = { TANK = "role-tank", HEALER = "role-heal", DAMAGER = "role-dps" }
-- Kachel-Aufteilung (Anteile der Kachelhoehe h bzw. Pixel): Mana-Roehre, Abstand, Plakette, Phiole, Schrift
Raid.TILE = { manaRel = 0.24, manaMin = 6, gap = 1, manaInset = 0.14, role = 0.72, roleMax = 22, phial = 0.42, phialMin = 10,
    vmana = 0.5, font = 0.36, fontMin = 7, fontMax = 16, pad = 3, glow = 1.75 }
-- Farben: Bronze normal / Bedrohung, Gluehring Ziel / Bedrohung, Zustaende der Fluessigkeit, Name/Status
Raid.COLORS = { frame = { 1, 1, 1 }, aggro = { 1, 0.38, 0.30 }, target = { 1, 0.86, 0.45, 0.95 }, threat = { 1, 0.25, 0.18, 0.9 },
    name = { 1, 0.96, 0.88 }, status = { 0.78, 0.76, 0.72 }, health = { 0.96, 0.91, 0.78 } }
-- Lebenstext: reservierte Breite = Schriftgroesse x Zeichen x Zeichenbreite (Prozent bis "100%", Wert/fehlend bis "123,4 Mio")
Raid.HEALTH_TEXT = { chars = 6, charW = 0.6, testHp = 450 }
Raid.STATE_TINT = { dead = { tex = "mono", color = { 0.16, 0.16, 0.18 } }, offline = { tex = "mono", color = { 0.50, 0.50, 0.50 } },
    ghost = { tex = "mono", color = { 0.62, 0.74, 0.86 } } }
Raid.STATE_TEXT = { dead = "RAID_STATE_DEAD", offline = "RAID_STATE_OFFLINE", ghost = "RAID_STATE_GHOST" }

-- Testraster (/vials test raid [n]): Gruppen als Spalten zu je 5 wie Blizzards Standard, Kachel im Bearbeitungsmodus-Bereich
Raid.TEST_DEFAULT, Raid.TEST_MAX = 20, 40
Raid.TEST_GRID = { x = -640, y = 300, w = 110, h = 44, gap = 4, per = 5 }
Raid.TEST_WORDS = { raid = "raid", schlachtzug = "raid", raidgruppe = "raidparty", raidparty = "raidparty" }
Raid.TEST_PARTY_N = 5
Raid.TEST_ROLES = { "TANK", "HEALER", "DAMAGER", "DAMAGER", "DAMAGER" }
-- Testzustaende je Mitglied (Nummer im Raster): ausser Reichweite, tot, offline, Geist; Debuff-Anzahl jedes dritten Mitglieds
Raid.TEST_STATES = { [9] = "far", [14] = "dead", [19] = "offline", [27] = "ghost", [33] = "far", [38] = "dead" }
Raid.TEST_NAMES = { "Thorin", "Aelth", "Vela", "Jorun", "Garith", "Kvan", "Tenar", "Mansa", "Korun", "Sienn", "Varos", "Aesa",
    "Hurby", "Dockin", "Nargi", "Ninae", "Alega", "Catbok", "Magin", "Larith" }
Raid.TEST_ICONS = { "Interface\\Icons\\Spell_Shadow_ShadowWordPain", "Interface\\Icons\\Spell_Nature_CorrosiveBreath",
    "Interface\\Icons\\Spell_Frost_FrostNova", "Interface\\Icons\\Spell_Fire_Immolation" }
-- Mini-Raster der Vorschau-Buehne (260 x 256): zwei Gruppen zu je 5, als Spalten wie im Spiel. Kacheln in der Hoehe der echten
-- Kachel (Raid.SIZE); Abstaende so gross, dass der Gluehring der Plakette (Raid.TILE.glow) und die Debuff-Symbole nie in die
-- Nachbarkachel reichen. Hintergruende wie die Buehne (dunkel, hell, durchsichtig = false)
Raid.VERTICAL_ENABLED = false -- Kachel "hochkant" aus den Optionen genommen; der Code bleibt, kommt mit 1.3.0 ueberarbeitet
Raid.PREVIEW = { n = 10, per = 5, w = 112, h = 36, gapX = 12, gapY = 10, top = -26 }
Raid.PREVIEW_BG = { dark = { 0.045, 0.035, 0.03, 0.92 }, light = { 1, 1, 1, 1 }, world = false }

-- Zustand ---------------------------------------------------------------------------------------------------------------
local states = setmetatable({}, { __mode = "k" })  -- Compact-Rahmen -> eigener Zustand (sk)
local groupCache = setmetatable({}, { __mode = "k" }) -- Rahmen -> Rahmengruppe oder false (Plakette/fremd)
local scripted = setmetatable({}, { __mode = "k" })   -- Rahmen -> true (OnShow/OnHide-Haken stehen)
local list = {}                                      -- echte Zustaende in Aufbau-Reihenfolge (Debug)
local pool = {}                                      -- freie Kachel-Objekte
local dirty = {}                                     -- Zustaende, die im naechsten Bild neu angewendet werden
local G = { engaged = false, want = {}, blocker = {}, look = {}, tile = {}, anyWant = false, hooked = false, hooks = {},
    listening = false, created = 0, assigned = 0, pending = 0, queued = false, calls = {}, filtered = 0, hookMs = 0, hookMax = 0,
    hookN = 0, rangeMode = "-", errors = {}, errorCount = 0, test = nil, testOn = false, testN = 0, testGroup = "raid",
    preview = nil, slots = 0, vialTicker = nil }

local function now() return type(GetTime) == "function" and GetTime() or 0 end

-- Hilfen (Muster wie Party.lua) -------------------------------------------------------------------------------------------
local function getField(t, k) return t[k] end
local function field(t, key)
    if type(t) ~= "table" or Compat.IsSecret(t) then return nil end
    local ok, v = pcall(getField, t, key)
    if ok and not Compat.IsSecret(v) then return v end
    return nil
end

--- Feld lesen, Secret erlaubt (nur zum Durchreichen); ok = false bei Fehler
local function rawField(t, key)
    if type(t) ~= "table" or Compat.IsSecret(t) then return false, nil end
    return pcall(getField, t, key)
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

local function shownObject(obj)
    if isObject(obj) and Compat.QueryBool(obj, "IsShown") == true then return obj end
    return nil
end

local function round(x) return math.floor(x + 0.5) end

--- Rahmengruppe eines Compact-Rahmens ("raidparty"|"raid") oder nil (Namensplakette, verboten, fremd). Je Rahmen gemerkt.
local function groupOf(frame)
    if type(frame) ~= "table" then return nil end
    local c = groupCache[frame]
    if c ~= nil then return c or nil end
    local okF, forbidden = call(frame, "IsForbidden")
    if not okF or Compat.IsSecret(forbidden) or forbidden then return nil end -- verboten/unklar: nicht anfassen, nicht merken
    local okN, name = call(frame, "GetName")
    name = okN and Compat.Str(name) or nil
    local g = false
    if name then
        for _, p in ipairs(Raid.NAME_PATTERNS) do
            if name:find(p[1]) then
                g = p[2]
                break
            end
        end
    end
    groupCache[frame] = g
    return g or nil
end
Raid.GroupOf = groupOf

Raid.NAME_ALIGN = { left = "LEFT", center = "CENTER", right = "RIGHT" }

--- Kachel-Einstellungen einer Rahmengruppe (Schema.TILE_DEFAULT als Rueckfall)
local function tileCfg(group)
    local t = G.tile[group]
    if t then return t end
    local Schema = ns.UnitFrameSchema
    return (Schema and Schema.TILE_DEFAULT) or { shape = "horizontal", power = "healer", color = "green", role = true, tube = 1,
        fontSize = 0 }
end

-- Phiole hochkant (eigener Baustein, siehe Kopf) ---------------------------------------------------------------------------
-- Gleiche Aufrufe wie Liquid (Create/Layout/SetMax/SetValue/Snap/SnapMax/SnapValue/SetTint/Show/Hide), damit feed() beide
-- Formen gleich bedient. Werte gehen nur an die StatusBar (secret erlaubt), nie in Bedingungen oder Rechnungen.
local Vial = {}
Raid.Vial = Vial
Vial.FLOW = { speed = 0.12, tile = 1.6, alpha = 0.55, surf = 2, surfAlpha = 0.55, bodyAlpha = 0.95 }
local activeVials = setmetatable({}, { __mode = "k" })

local function interp()
    local E = _G.Enum and _G.Enum.StatusBarInterpolation
    return E and E.ExponentialEaseOut or nil
end

function Vial.Create(parent)
    local v = { epoch = 0, still = false, phase = math.random and math.random() or 0 }
    local root = CreateFrame("Frame", nil, parent)
    v.root = root
    local T = Liquid.TUBE
    v.back = root:CreateTexture(nil, "BACKGROUND", nil, 0)
    v.back:SetAllPoints(root)
    v.back:SetColorTexture(1, 1, 1, 1)
    local okG = pcall(v.back.SetGradient, v.back, "VERTICAL", CreateColor(T.backBottom[1], T.backBottom[2], T.backBottom[3], 1),
        CreateColor(T.backTop[1], T.backTop[2], T.backTop[3], 1))
    if not okG then v.back:SetVertexColor(T.backTop[1], T.backTop[2], T.backTop[3], 1) end
    v.bar = CreateFrame("StatusBar", nil, root)
    v.bar:SetAllPoints(root)
    pcall(v.bar.SetOrientation, v.bar, "VERTICAL")
    pcall(v.bar.SetStatusBarTexture, v.bar, Liquid.BODY_TEX)
    pcall(v.bar.SetRotatesTexture, v.bar, true)
    pcall(v.bar.SetMinMaxValues, v.bar, 0, 1)
    v.tex = fillTexture(v.bar)
    if v.tex then v.tex:SetAlpha(Vial.FLOW.bodyAlpha) end
    -- Stroemung: Clip vom Boden bis zur Oberkante der Fuellung, darin eine kachelnde Lage ueber die ganze Phiole
    v.clip = CreateFrame("Frame", nil, root)
    pcall(v.clip.SetClipsChildren, v.clip, true)
    v.clip:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 0, 0)
    v.clip:SetPoint("TOPRIGHT", v.tex or root, "TOPRIGHT", 0, 0)
    v.flow = v.clip:CreateTexture(nil, "ARTWORK", nil, 0)
    v.flow:SetTexture(Style.FLOW_TEX_MONO, "REPEAT", "REPEAT")
    if v.flow.SetBlendMode then v.flow:SetBlendMode("ADD") end
    v.flow:SetAlpha(Vial.FLOW.alpha)
    v.flow:SetAllPoints(root)
    -- Oberflaeche: helle Linie an der Oberkante der Fuellung
    v.surf = v.clip:CreateTexture(nil, "ARTWORK", nil, 1)
    v.surf:SetColorTexture(1, 1, 1, 1)
    if v.surf.SetBlendMode then v.surf:SetBlendMode("ADD") end
    v.surf:SetPoint("TOPLEFT", v.tex or root, "TOPLEFT", 0, 0)
    v.surf:SetPoint("TOPRIGHT", v.tex or root, "TOPRIGHT", 0, 0)
    v.surf:SetHeight(Vial.FLOW.surf)
    root:Hide()
    return v
end

--- Phiole auf region legen (eigener Frame, Groesse gesetzt); level = unterste Ebene
function Vial.Layout(v, region, level, w, h)
    v.root:ClearAllPoints()
    v.root:SetAllPoints(region)
    v.w, v.h = w, h
    v.root:SetFrameLevel(level)
    v.bar:SetFrameLevel(level)
    v.clip:SetFrameLevel(level + 1)
end

function Vial.SetMax(v, m) return pcall(v.bar.SetMinMaxValues, v.bar, 0, m) end
Vial.SnapMax = Vial.SetMax

function Vial.SetValue(v, x)
    local ip = interp()
    if ip ~= nil and pcall(v.bar.SetValue, v.bar, x, ip) then return true end
    return pcall(v.bar.SetValue, v.bar, x)
end

function Vial.SnapValue(v, x) return pcall(v.bar.SetValue, v.bar, x) end
function Vial.Snap(v) v.epoch = v.epoch + 1 end

function Vial.SetTint(v, tint)
    local c = tint.color
    v.tint = c
    local b = tint.base or { c[1] * 0.62, c[2] * 0.62, c[3] * 0.62 }
    if v.tex then v.tex:SetVertexColor(b[1], b[2], b[3]) end
    v.flow:SetVertexColor(c[1], c[2], c[3])
    v.surf:SetVertexColor(c[1] * 0.5 + 0.5, c[2] * 0.5 + 0.5, c[3] * 0.5 + 0.5, Vial.FLOW.surfAlpha)
end

function Vial.Step(v, t)
    local F = Vial.FLOW
    local o = (t * F.speed + v.phase) % 1
    local rep = math.max(1, (v.h or 40) / math.max(1, (v.w or 12) * F.tile))
    v.flow:SetTexCoord(0, 1, o, o + rep)
end

local function vialTick()
    local t, any = now(), false
    for v in pairs(activeVials) do
        any = true
        if not v.still and Compat.QueryBool(v.root, "IsVisible") ~= false then pcall(Vial.Step, v, t) end
    end
    if not any and G.vialTicker then
        G.vialTicker:Cancel()
        G.vialTicker = nil
    end
end

function Vial.Show(v)
    v.root:Show()
    activeVials[v] = true
    Vial.Step(v, now())
    if not G.vialTicker and C_Timer and C_Timer.NewTicker then G.vialTicker = C_Timer.NewTicker(Raid.LITE_STEP, vialTick) end
end

function Vial.Hide(v)
    v.root:Hide()
    v.epoch = v.epoch + 1
    activeVials[v] = nil
end

function Raid.ActiveVials()
    local n = 0
    for _ in pairs(activeVials) do n = n + 1 end
    return n
end

-- Kachel-Objekt (Pool) ------------------------------------------------------------------------------------------------------
--- drei Lagen fuer einen 3-Slice-Rahmen (Textur path)
local function slices(parent, path)
    local s = {}
    for i = 1, 3 do
        local t = parent:CreateTexture(nil, "ARTWORK", nil, 1)
        t:SetTexture(path)
        s[i] = t
    end
    return s
end

local function sliceColor(s, c)
    for _, t in ipairs(s) do t:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
end

local function sliceShown(s, on)
    for _, t in ipairs(s) do t:SetShown(on) end
end

--- 3-Slice waagrecht (vertical = false) bzw. senkrecht auf region (Groesse w x h) legen; Kappen unverzerrt. Liefert die
--- Glasoeffnung als Abstaende { l, r, t, b } in UI-Einheiten.
local function placeSlices(s, geo, region, w, h, vertical)
    local a, m, b = s[1], s[2], s[3]
    for _, t in ipairs(s) do t:ClearAllPoints() end
    if not vertical then
        local k = h / geo.h -- Bildschirm-Einheiten je Textur-Punkt (Kappen unverzerrt)
        local cap = math.min(w / 2, geo.cap * geo.w * k)
        a:SetPoint("TOPLEFT", region, "TOPLEFT", 0, 0)
        a:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", 0, 0)
        a:SetWidth(cap)
        a:SetTexCoord(0, geo.cap, 0, 1)
        b:SetPoint("TOPRIGHT", region, "TOPRIGHT", 0, 0)
        b:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", 0, 0)
        b:SetWidth(cap)
        b:SetTexCoord(1 - geo.cap, 1, 0, 1)
        m:SetPoint("TOPLEFT", a, "TOPRIGHT", 0, 0)
        m:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", 0, 0)
        m:SetTexCoord(geo.cap, 1 - geo.cap, 0, 1)
        return { l = geo.l * geo.w * k, r = geo.r * geo.w * k, t = geo.t * h, b = geo.b * h }
    end
    local k = w / geo.w
    local cap = math.min(h / 2, geo.cap * geo.h * k)
    a:SetPoint("TOPLEFT", region, "TOPLEFT", 0, 0)
    a:SetPoint("TOPRIGHT", region, "TOPRIGHT", 0, 0)
    a:SetHeight(cap)
    a:SetTexCoord(0, 1, 0, geo.cap)
    b:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", 0, 0)
    b:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", 0, 0)
    b:SetHeight(cap)
    b:SetTexCoord(0, 1, 1 - geo.cap, 1)
    m:SetPoint("TOPLEFT", a, "BOTTOMLEFT", 0, 0)
    m:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", 0, 0)
    m:SetTexCoord(0, 1, geo.cap, 1 - geo.cap)
    return { l = geo.l * w, r = geo.r * w, t = geo.t * geo.h * k, b = geo.b * geo.h * k }
end

--- eigene Kachel: Holder (Kind von parent, Standard UIParent) mit Glasbereichen, Roehren (liegend: Liquid lite; hochkant:
--- Vial, erst bei Bedarf), Bronzerahmen, Rollen-Plakette, Gluehring, Name/Status
local function newEntry(parent)
    local holder = CreateFrame("Frame", nil, parent or UIParent)
    holder:Hide()
    Raid.bucketNo = (Raid.bucketNo or 0) + 1 -- laufende Nummer: verteilt die Kacheln beim Animationstakt (animEvery) auf die Bilder
    local e = { holder = holder, still = false, bucket = Raid.bucketNo }
    local function still() return e.still end -- Optik "static": Liquid.StepAll ueberspringt die Roehre
    e.glass = CreateFrame("Frame", nil, holder)     -- Bereich des Lebens-Rahmens
    e.open = CreateFrame("Frame", nil, holder)      -- Glasoeffnung Leben
    e.mglass = CreateFrame("Frame", nil, holder)    -- Bereich des Mana-Rahmens
    e.mopen = CreateFrame("Frame", nil, holder)     -- Glasoeffnung Mana
    -- cap: Kolben an der Fuellkante wie bei Spieler/Ziel (statt des hellen Meniskus-Strichs), eine feste Textur am Engine-Anker
    e.health = Liquid.Create(holder, { lite = true, trail = true, motion = Raid.MOTION, hidden = still, cap = true })
    e.power = Liquid.Create(holder, { lite = true, trail = false, motion = Raid.MOTION, hidden = still, cap = true })
    Liquid.AddHealGhost(e.health)
    for k in pairs(Liquid.SEGMENTS) do Liquid.AddSegment(e.health, k) end
    for k in pairs(Liquid.SEG_GLOWS) do Liquid.AddSegGlow(e.health, k) end
    Liquid.SetStatKey(e.health, Raid.STAT_KEY)
    Liquid.SetStatKey(e.power, Raid.STAT_KEY)
    -- Rahmen ueber den Roehren
    e.art = CreateFrame("Frame", nil, holder)
    e.art:SetAllPoints(holder)
    e.tubeArt = slices(e.art, MEDIA .. "tube")
    e.manaArt = slices(e.art, MEDIA .. "mana")
    e.phialArt = slices(e.art, MEDIA .. "phial")
    e.vmanaArt = slices(e.art, MEDIA .. "phial")
    -- Plakette, Gluehring, Texte
    e.over = CreateFrame("Frame", nil, holder)
    e.over:SetAllPoints(holder)
    e.glow = e.over:CreateTexture(nil, "ARTWORK", nil, 0)
    e.glow:SetTexture(MEDIA .. "glow")
    if e.glow.SetBlendMode then e.glow:SetBlendMode("ADD") end
    e.glow:Hide()
    e.role = e.over:CreateTexture(nil, "ARTWORK", nil, 2)
    e.role:Hide()
    e.name = e.over:CreateFontString(nil, "OVERLAY")
    if e.name.SetJustifyH then e.name:SetJustifyH("LEFT") end
    if e.name.SetWordWrap then e.name:SetWordWrap(false) end
    e.status = e.over:CreateFontString(nil, "OVERLAY")
    if e.status.SetJustifyH then e.status:SetJustifyH("CENTER") end
    if e.status.SetWordWrap then e.status:SetWordWrap(false) end
    e.status:Hide()
    e.hp = e.over:CreateFontString(nil, "OVERLAY")
    if e.hp.SetJustifyH then e.hp:SetJustifyH("RIGHT") end
    if e.hp.SetWordWrap then e.hp:SetWordWrap(false) end
    e.hp:Hide()
    return e
end
Raid.NewEntry = newEntry

--- Phiolen (hochkant) erst bei Bedarf anlegen
local function ensureVials(e)
    if e.vh then return end
    e.vh = Vial.Create(e.holder)
    e.vp = Vial.Create(e.holder)
end

local function canCreate() return Raid.CREATE_IN_COMBAT or not lockdown() end

local function createPooled()
    if G.created >= Raid.POOL_LIMIT or not canCreate() then return nil end
    local ok, e = pcall(newEntry, UIParent)
    if not ok then
        recordError(e)
        return nil
    end
    G.created = G.created + 1
    return e
end

--- Pool ausserhalb des Kampfs auf want freie Eintraege auffuellen (Standard: Gruppengroesse + SPARE abzueglich zugeordneter)
local function prefill(want)
    if not canCreate() then return end
    if not want then
        local n = readFlag(_G.GetNumGroupMembers) or 0
        if type(n) ~= "number" then n = 0 end
        want = math.max(0, n + Raid.SPARE - G.assigned)
    end
    while #pool < want do
        local e = createPooled()
        if not e then break end
        pool[#pool + 1] = e
    end
end
Raid.Prefill = prefill

local function acquire(sk)
    if sk.entry then return true end
    local e = table.remove(pool)
    if not e then e = createPooled() end
    if not e then return false end
    sk.entry = e
    G.assigned = G.assigned + 1
    return true
end

-- Zustand je Rahmen -------------------------------------------------------------------------------------------------------
local queue -- unten

local function syncShown(sk)
    local e = sk.entry
    if not e then return end
    local vis = Compat.QueryBool(sk.root, "IsVisible") -- nil bei Secret: zeigen (die Roehre ruht sonst nie falsch)
    local on = sk.applied and vis ~= false
    if on then e.holder:Show() else e.holder:Hide() end
end

local function hookScripts(sk)
    local frame = sk.root
    if scripted[frame] then return end
    scripted[frame] = true
    local function upd() if sk.applied then syncShown(sk) end end
    call(frame, "HookScript", "OnShow", function() safe(upd) end)
    call(frame, "HookScript", "OnHide", function() safe(upd) end)
end

local function stateOf(frame, group)
    local sk = states[frame]
    if sk then return sk end
    G.slots = G.slots + 1
    sk = { id = Raid.ID, group = group, root = frame, slot = group .. "#" .. G.slots, hidden = {}, hiddenCount = 0,
        applied = false }
    states[frame] = sk
    list[#list + 1] = sk
    return sk
end

--- Einheit frisch vom Rahmen (nie gemerkt): unit (Rahmen) und displayedUnit (Fahrzeug)
local function readUnit(sk)
    if sk.test then return end
    sk.unit = Compat.Str(field(sk.root, "unit"))
    sk.display = Compat.Str(field(sk.root, "displayedUnit")) or sk.unit
end

local function discover(sk)
    local hb, pb = field(sk.root, "healthBar"), field(sk.root, "powerBar")
    sk.hb = isObject(hb) and hb or nil
    sk.pb = isObject(pb) and pb or nil
end

--- Rolle (TANK/HEALER/DAMAGER/NONE) oder nil (unlesbar)
local function readRole(sk)
    if sk.test then return sk.testRole end
    local r = readFlag(_G.UnitGroupRolesAssigned, sk.display or sk.unit)
    return type(r) == "string" and r or nil
end

--- Mini-Rahmen (Begleiter, Ziel des Main-Tanks) haben keine Mana-Roehre
local function isMini(sk)
    if sk.mini then return true end
    local u = sk.unit
    return type(u) == "string" and (u:find("pet") ~= nil or u:find("target") ~= nil)
end

--- eigene Mana-Roehre nach Einstellung raid.power (healer|all|none)
local function wantPower(sk)
    if isMini(sk) then return false end
    local mode = tileCfg(sk.group).power
    if mode == "none" then return false end
    if mode == "all" then return true end
    return readRole(sk) == "HEALER"
end

local function tubes(sk)
    local e = sk.entry
    if not e then return {} end
    if sk.vertical then return {} end -- Phiolen laufen ueber den eigenen Takt (vialTick)
    if sk.powerOn then return { e.health, e.power } end
    return { e.health }
end

local function level(obj) return num(obj, "GetFrameLevel") end

--- Lage eines Rahmens (Groesse, Massstab, Mana-Roehre, Form): aendert sie sich, wird neu angewendet
function Raid.Signature(sk)
    local S = Raid.SIZE
    return ("%sx%s@%s%s%s"):format(num(sk.root, "GetWidth") or S.w, num(sk.root, "GetHeight") or S.h,
        num(sk.root, "GetEffectiveScale") or 1, sk.powerOn and "p" or "", sk.vertical and "v" or "h")
end

--- Ebenen-Basis und Massstab des Holders (eine Schicht unter dem Compact-Rahmen)
local function placeHolder(sk)
    local e, root = sk.entry, sk.root
    local h = e.holder
    h:ClearAllPoints()
    h:SetAllPoints(root)
    local base
    if sk.test then -- eigener Testrahmen: der Holder ist sein Kind
        base = (level(root) or 1) + 1
    else
        local okS, strata = call(root, "GetFrameStrata")
        strata = okS and Compat.Str(strata) or nil
        local below = strata and Raid.STRATA_BELOW[strata]
        local rl = level(root) or 1
        if below then
            h:SetFrameStrata(below)
            base = rl
        else -- schon in der untersten Schicht: so weit unter den Rahmen wie moeglich
            if strata then h:SetFrameStrata(strata) end
            base = math.max(0, rl - Raid.LEVEL_SPAN)
        end
        -- Massstab: der Holder haengt an UIParent, der Compact-Rahmen erbt den Bearbeitungsmodus-Massstab seines Containers
        local cs, us = num(root, "GetEffectiveScale"), num(UIParent, "GetEffectiveScale")
        if cs and us and cs > 0 and us > 0 then h:SetScale(cs / us) end
    end
    h:SetFrameLevel(base)
    sk.base = base
    return base
end

local function box(f, anchor, rel, x, y, w, hh)
    f:ClearAllPoints()
    f:SetPoint(anchor, rel, anchor, x, y)
    f:SetSize(math.max(1, w), math.max(1, hh))
end

--- Schriftgroesse: Einstellung oder nach Roehrenhoehe
local function fontSize(cfg, tubeH)
    local T = Raid.TILE
    if cfg.fontSize and cfg.fontSize > 0 then return cfg.fontSize end
    return math.max(T.fontMin, math.min(T.fontMax, math.floor(tubeH * T.font + 0.5)))
end

--- Groesse der Rollen-Plakette: bisherige Groesse (px) mal Einstellung roleSize (Standard 80 %), mindestens 8 px
local function roleSize(px, cfg)
    local f = type(cfg.roleSize) == "number" and cfg.roleSize or 0.8
    return math.max(8, round(px * f))
end

--- reservierte Breite des Lebenstextes bei Schriftgroesse size
function Raid.HealthWidth(size)
    local H = Raid.HEALTH_TEXT
    return math.ceil(size * H.chars * H.charW)
end

--- Kachel liegend: Lebensroehre ueber die volle Breite, darunter die Mana-Roehre; Plakette oben links, Name links im Glas
local function layoutHorizontal(sk, base, w, h, cfg)
    local e, T, M = sk.entry, Raid.TILE, Raid.MEDIA_GEO
    local manaH = sk.powerOn and math.max(T.manaMin, round(h * T.manaRel)) or 0
    local avail = h - manaH - (sk.powerOn and T.gap or 0)
    local tubeH = math.max(8, round(avail * (cfg.tube or 1)))
    local top = round((avail - tubeH) / 2)
    box(e.glass, "TOPLEFT", e.holder, 0, -top, w, tubeH)
    local o = placeSlices(e.tubeArt, M.tube, e.glass, w, tubeH, false)
    local ow, oh = w - o.l - o.r, tubeH - o.t - o.b
    box(e.open, "TOPLEFT", e.glass, o.l, -o.t, ow, oh)
    Liquid.Layout(e.health, e.open, base + 1, ow, oh)
    sliceShown(e.tubeArt, true)
    sliceShown(e.phialArt, false)
    sliceShown(e.vmanaArt, false)
    if sk.powerOn then
        local inset = round(h * T.manaInset)
        local mw = w - 2 * inset
        box(e.mglass, "BOTTOMLEFT", e.holder, inset, 0, mw, manaH)
        local mo = placeSlices(e.manaArt, M.mana, e.mglass, mw, manaH, false)
        local pw, ph = mw - mo.l - mo.r, manaH - mo.t - mo.b
        box(e.mopen, "TOPLEFT", e.mglass, mo.l, -mo.t, pw, ph)
        Liquid.Layout(e.power, e.mopen, base + 1, pw, ph)
    end
    sliceShown(e.manaArt, sk.powerOn == true)
    -- Plakette oben links (in der Kachel), Name links im Glas daneben
    local rp = roleSize(math.min(T.roleMax, round(tubeH * T.role)), cfg)
    e.role:ClearAllPoints()
    e.role:SetPoint("TOPLEFT", e.holder, "TOPLEFT", 0, 0)
    e.role:SetSize(rp, rp)
    local nameL = o.l + T.pad + ((sk.roleOn and rp * 0.6) or 0)
    local hpW = sk.hpMode and Raid.HealthWidth(fontSize(cfg, tubeH)) or 0 -- Platz rechts fuer den Lebenstext
    e.name:ClearAllPoints()
    e.name:SetPoint("LEFT", e.open, "LEFT", nameL - o.l, 0)
    e.name:SetPoint("RIGHT", e.open, "RIGHT", -T.pad - (hpW > 0 and hpW + T.pad or 0), 0)
    e.hp:ClearAllPoints()
    if hpW > 0 then
        e.hp:SetPoint("RIGHT", e.open, "RIGHT", -T.pad, 0)
        e.hp:SetWidth(hpW)
    end
    e.status:ClearAllPoints()
    e.status:SetPoint("LEFT", e.open, "LEFT", nameL - o.l, 0)
    e.status:SetPoint("RIGHT", e.open, "RIGHT", -T.pad, 0)
    sk.roleSize, sk.tubeH = rp, tubeH
    return tubeH
end

--- Kachel hochkant: Phiole links ueber die Kachelhoehe, schmale Mana-Phiole daneben; Plakette oben rechts, Name rechts davon
local function layoutVertical(sk, base, w, h, cfg)
    local e, T, M = sk.entry, Raid.TILE, Raid.MEDIA_GEO
    ensureVials(e)
    local vh = math.max(12, round(h * (cfg.tube or 1)))
    local vw = math.max(T.phialMin, round(vh * T.phial))
    local top = round((h - vh) / 2)
    box(e.glass, "TOPLEFT", e.holder, T.pad, -top, vw, vh)
    local o = placeSlices(e.phialArt, M.phial, e.glass, vw, vh, true)
    local ow, oh = vw - o.l - o.r, vh - o.t - o.b
    box(e.open, "TOPLEFT", e.glass, o.l, -o.t, ow, oh)
    Vial.Layout(e.vh, e.open, base + 1, ow, oh)
    sliceShown(e.tubeArt, false)
    sliceShown(e.manaArt, false)
    sliceShown(e.phialArt, true)
    local right = T.pad + vw
    if sk.powerOn then
        local mw = math.max(5, round(vw * T.vmana))
        local mh = round(vh * 0.85)
        box(e.mglass, "BOTTOMLEFT", e.glass, vw + T.gap, 0, mw, mh)
        local mo = placeSlices(e.vmanaArt, M.phial, e.mglass, mw, mh, true)
        local pw, ph = mw - mo.l - mo.r, mh - mo.t - mo.b
        box(e.mopen, "TOPLEFT", e.mglass, mo.l, -mo.t, pw, ph)
        Vial.Layout(e.vp, e.mopen, base + 1, pw, ph)
        right = right + T.gap + mw
    end
    sliceShown(e.vmanaArt, sk.powerOn == true)
    local rp = roleSize(math.min(T.roleMax, round(h * 0.45)), cfg)
    e.role:ClearAllPoints()
    e.role:SetPoint("TOPRIGHT", e.holder, "TOPRIGHT", 0, 0)
    e.role:SetSize(rp, rp)
    e.name:ClearAllPoints()
    e.name:SetPoint("LEFT", e.holder, "LEFT", right + T.pad, 0)
    e.name:SetPoint("RIGHT", e.holder, "RIGHT", -T.pad - ((sk.roleOn and rp * 0.5) or 0), 0)
    e.status:ClearAllPoints()
    e.status:SetPoint("LEFT", e.holder, "LEFT", right + T.pad, 0)
    e.status:SetPoint("RIGHT", e.holder, "RIGHT", -T.pad, 0)
    sk.roleSize, sk.tubeH = rp, h
    return math.min(h, round(h * 0.8))
end

local function layout(sk)
    local e, root = sk.entry, sk.root
    local base = placeHolder(sk)
    local S = Raid.SIZE
    local w = num(root, "GetWidth") or S.w
    local h = num(root, "GetHeight") or S.h
    local cfg = tileCfg(sk.group)
    local lv = base + 6
    e.art:SetFrameLevel(lv)
    e.over:SetFrameLevel(lv + 1)
    local textH
    if sk.vertical then textH = layoutVertical(sk, base, w, h, cfg) else textH = layoutHorizontal(sk, base, w, h, cfg) end
    local size = fontSize(cfg, textH)
    if Skin.SetFont then
        -- Name: Schrift, Kontur, Schatten, Monochrom und Ausrichtung nach den Einstellungen der Gruppe (Standard = bisherige Optik)
        if ns.Fonts and ns.Fonts.ApplySpec then
            ns.Fonts.ApplySpec(e.name, { face = cfg.nameFace, outline = cfg.nameOutline, shadow = cfg.nameShadow, mono = cfg.nameMono }, size)
        else
            Skin.SetFont(e.name, size)
        end
        if e.name.SetJustifyH then e.name:SetJustifyH(Raid.NAME_ALIGN[cfg.nameAlign] or "LEFT") end
        Skin.SetFont(e.status, size)
        Skin.SetFont(e.hp, size)
    end
    local G2 = Raid.TILE.glow * (sk.roleSize or 16)
    e.glow:ClearAllPoints()
    e.glow:SetPoint("CENTER", e.role, "CENTER", 0, 0)
    e.glow:SetSize(G2, G2)
    sk.sig = Raid.Signature(sk)
end

--- Optik der Rahmengruppe (full|lite|static); lq = Fluessigkeit des Rahmens "raid"
local function applyLook(sk, lq, look)
    local e = sk.entry
    e.still = look == "static"
    local cfgT = tileCfg(sk.group)
    local every = cfgT.animEvery
    for _, lb in ipairs({ e.health, e.power }) do
        Liquid.SetFrameEvery(lb, every, e.bucket)
        Liquid.SetCap(lb, cfgT.pistonOn, cfgT.pistonSize)
        Liquid.SetFillHeight(lb, cfgT.fillHeight) -- Fuellhoehe (Anhang A): air = wie bisher | thin | full; nur diese Kachel-Roehren
        Liquid.SetSloshEnabled(lb, look ~= "static") -- voll und leicht schwappen (leicht: sparsamer Takt), statisch steht still
        Liquid.SetStepEvery(lb, look == "lite" and Raid.LITE_STEP or nil)
        if lb ~= e.health then Liquid.SetFx(lb, nil, false, false) end
    end
    -- Treffer-/Heil-Effekte (Delta Effekte Gruppe & Raid): nur Optik "voll" (nicht waehrend /vials perf raid: die Messung vergleicht
    -- die Optiken ohne Effekte), nur mit den Optionen <gruppe>.hitFx/healFx; Kacheln der Mini-Vorschau und Testkacheln mit Zustand
    -- tot/offline/Geist ohne. Testkacheln: Rolle "raid-test" (Ausloeser aus der Testwertfolge), echte: "raid-health" an ihrer Einheit.
    local state = sk.testState
    local calm = state == "dead" or state == "offline" or state == "ghost" -- tot/offline/Geist: weder Effekte noch Glut-/Heiler-Spur
    local fxOk = look == "full" and not Raid.perfLook and not sk.preview and not calm
    Liquid.SetFxGroup(e.health, sk.test and "raid-test" or "raid-health", fxOk and cfgT.hitFx ~= false, fxOk and cfgT.healFx ~= false,
        not sk.test and sk.unit or nil)
    -- Schadensspur (kurze Glutspur): nur Optik "voll", Option liquid.trail und <gruppe>.trailFx (einzeln abschaltbar, unabhaengig von hitFx)
    Liquid.SetOptions(e.health, lq.smooth, lq.trail and look == "full" and cfgT.trailFx ~= false and not calm)
    -- Heiler-Spur (Delta 1.2.2): rote Spur im leeren Teil, bei "voll" und "leicht" (nicht "statisch", nicht in der Mini-Vorschau, nicht
    -- waehrend /vials perf raid); ersetzt die kurze Glutspur dieser Roehre. Optionen <gruppe>.healerTrail / .healerTrailHold.
    Liquid.SetHealerTrail(e.health, cfgT.healerTrail == true and look ~= "static" and not sk.preview and not sk.vertical
        and not Raid.perfLook and not calm and state ~= "far", cfgT.healerTrailHold)
    Liquid.SetOptions(e.power, lq.smooth, false)
    if e.vh then
        e.vh.still = e.still
        e.vp.still = e.still
    end
end

local function redraw(sk)
    if not (sk.applied and sk.entry and sk.entry.still) then return end
    local t = now()
    for _, lb in ipairs(tubes(sk)) do pcall(Liquid.Step, lb, t) end
end

local function hideBlizzard(sk)
    local root = sk.root
    for _, k in ipairs(Raid.HIDE) do Skin.HideRegion(sk, field(root, k)) end
    for _, k in ipairs(Raid.HIDE_PREDICTION) do Skin.HideRegion(sk, field(root, k)) end
    Skin.HideRegion(sk, fillTexture(sk.hb))
    Skin.HideRegion(sk, field(root, "name")) -- FontString; unser Name steht in der Roehre
    if sk.pb then
        Skin.HideRegion(sk, fillTexture(sk.pb))
        Skin.HideRegion(sk, field(sk.pb, "background"))
    end
end

local function restoreBlizzard(sk)
    local regions = {}
    for r in pairs(sk.hidden) do regions[#regions + 1] = r end
    for _, r in ipairs(regions) do Skin.ShowRegion(sk, r) end
end

-- Inhalte -----------------------------------------------------------------------------------------------------------------
--- Zustand: "dead" | "offline" | "ghost" | nil (lebt) | "?" (unlesbar => Blizzards statusText bleibt)
local function readState(sk)
    if sk.test then
        local s = sk.testState
        if s == "far" then return nil end
        return s
    end
    local u = sk.display or sk.unit
    local con = readFlag(_G.UnitIsConnected, u)
    if con == false then return "offline" end
    if readFlag(_G.UnitIsGhost, u) == true then return "ghost" end
    local dead = readFlag(_G.UnitIsDeadOrGhost, u)
    if dead == true then return "dead" end
    if con == nil or dead == nil then return "?" end
    return nil
end

local function classTint(sk)
    if sk.test then
        local C = _G.RAID_CLASS_COLORS
        local keys = { "WARRIOR", "PALADIN", "PRIEST", "MAGE", "ROGUE", "DRUID", "HUNTER", "WARLOCK", "SHAMAN" }
        local c = type(C) == "table" and C[keys[((sk.set and sk.set.slotOf and sk.set.slotOf[sk] or 1) - 1) % #keys + 1]]
        if type(c) == "table" and Compat.Num(c.r) then return { tex = "mono", color = { c.r, c.g, c.b } } end
        return nil
    end
    local ok, _, token = pcall(UnitClass, sk.display or sk.unit)
    if not ok or Compat.IsSecret(token) or type(token) ~= "string" then return nil end
    local C = _G.RAID_CLASS_COLORS
    local c = type(C) == "table" and C[token] or nil
    if type(c) ~= "table" or not (Compat.Num(c.r) and Compat.Num(c.g) and Compat.Num(c.b)) then return nil end
    return { tex = "mono", color = { c.r, c.g, c.b } }
end

local function healthTint(sk)
    local st = sk.state
    if st and Raid.STATE_TINT[st] then return Raid.STATE_TINT[st] end
    if tileCfg(sk.group).color == "class" then
        local c = classTint(sk)
        if c then return c end
    end
    return Skin.TINTS.friendly
end

local function recolor(sk)
    local e = sk.entry
    local tint = healthTint(sk)
    if sk.vertical then Vial.SetTint(e.vh, tint) else Liquid.SetTint(e.health, tint) end
    if sk.powerOn then
        local pt
        local ok, ptype, token = pcall(UnitPowerType, sk.display or sk.unit or "player")
        if ok and not sk.test then pt = Skin.PowerTokenTint(ptype, token) else pt = Skin.PowerTokenTint() end
        if sk.vertical then Vial.SetTint(e.vp, pt) else Liquid.SetTint(e.power, pt) end
    end
end

--- Name in der Roehre (secret erlaubt: nur an SetText durchgereicht)
local function syncName(sk)
    local e = sk.entry
    if not (e and sk.applied) then return end
    local max = tileCfg(sk.group).nameMax
    if sk.test then
        e.name:SetText(Skin.ShortenName(sk.testName or "", max))
        return
    end
    local ok, n = pcall(UnitName, sk.display or sk.unit)
    if ok then pcall(e.name.SetText, e.name, Skin.ShortenName(n, max)) end -- secret: unveraendert (die Engine kuerzt an der Breite)
end

--- Farbe des Namens: Standard (wie bisher), weiss oder Klassenfarbe (unlesbar => Standard)
local function nameColor(sk)
    local mode = tileCfg(sk.group).nameColor
    if mode == "white" then return 1, 1, 1 end
    if mode == "class" then
        local c = classTint(sk)
        if c and c.color then return c.color[1], c.color[2], c.color[3] end
    end
    local C = Raid.COLORS
    return C.name[1], C.name[2], C.name[3]
end

local function testValue(sk, offset)
    if sk.testState == "dead" or sk.testState == "ghost" then return 0 end
    if not sk.preview then return Skin.GroupTestValue((sk.set and sk.set.index or 0) + (sk.testOffset or 0) + offset) end -- 4er-Schleife
    local seq = Skin.TEST_SEQ
    return seq[(((sk.set and sk.set.index or 0) + (sk.testOffset or 0) + offset) % #seq) + 1]
end

--- Lebenstext der Kachel (1.2.3 H5): Modus aus <gruppe>.healthText (Blizzard-Einstellung = CVar raidFramesHealthText); nur im Zustand
--- "lebt" (tot/offline/Geist zeigen ihr Statuswort, unlesbarer Zustand => Blizzards statusText bleibt), nur liegend
local function syncHealthText(sk)
    local e = sk.entry
    if not (e and sk.applied) then return end
    local mode = sk.hpMode
    local T = Skin.Text
    if not (mode and T and T.SetGroupHealth) or sk.state ~= nil or sk.stateUnknown then
        e.hp:Hide()
        return
    end
    local c = Raid.COLORS.health
    e.hp:SetTextColor(c[1], c[2], c[3])
    if sk.test then
        local H = Raid.HEALTH_TEXT
        T.SetGroupHealth(e.hp, mode, nil, { health = { testValue(sk, 0) * H.testHp, Skin.TEST_MAX * H.testHp } })
    else
        T.SetGroupHealth(e.hp, mode, sk.display or sk.unit)
    end
    e.hp:Show()
end

--- Modus des Lebenstextes dieser Kachel: "percent" | "value" | "missing" oder nil (aus, hochkant, unbekannte Gruppe)
local function healthModeOf(sk)
    local T = Skin.Text
    if sk.vertical or not (T and T.GroupHealthMode) then return nil end
    local mode = T.GroupHealthMode(sk.group)
    if mode == "percent" or mode == "value" or mode == "missing" then return mode end
    return nil
end

--- Zustand tot/offline/Geist: Text statt Name, Fluessigkeit getoent; unlesbar => Blizzards statusText bleibt sichtbar
local function syncState(sk)
    local e = sk.entry
    if not (e and sk.applied) then return end
    local st = readState(sk)
    local blizz = field(sk.root, "statusText")
    sk.stateUnknown = st == "?"
    if st == "?" then
        Skin.ShowRegion(sk, blizz)
        st = nil
    elseif not sk.test then
        Skin.HideRegion(sk, blizz)
    end
    local changed = st ~= sk.state
    sk.state = st
    local key = st and Raid.STATE_TEXT[st]
    if key then
        e.status:SetText(L[key] or st)
        e.status:Show()
        e.name:Hide()
    else
        e.status:Hide()
        e.name:Show()
    end
    local C = Raid.COLORS
    e.name:SetTextColor(nameColor(sk))
    e.status:SetTextColor(C.status[1], C.status[2], C.status[3])
    if changed then recolor(sk) end
    syncHealthText(sk)
end

--- Rollen-Plakette; unlesbar oder abgeschaltet => Blizzards roleIcon bleibt
local function syncRole(sk)
    local e = sk.entry
    if not (e and sk.applied) then return end
    local cfg = tileCfg(sk.group)
    local role = readRole(sk)
    local tex = cfg.role ~= false and role and Raid.ROLE_TEX[role] or nil
    local blizz = field(sk.root, "roleIcon")
    if cfg.role ~= false and role ~= nil then
        if not sk.test then Skin.HideRegion(sk, blizz) end
    else
        Skin.ShowRegion(sk, blizz)
    end
    if tex then
        e.role:SetTexture(MEDIA .. tex)
        e.role:Show()
    else
        e.role:Hide()
    end
    sk.roleOn = tex ~= nil
end

--- Ziel-/Bedrohungsrand: Blizzards Raender (Alpha 0) gelesen, unser Rahmen getoent und Gluehring um die Plakette; IsShown
--- unlesbar => Blizzards Rand bleibt sichtbar
local function syncHighlight(sk)
    local e = sk.entry
    if not (e and sk.applied) then return end
    local target, aggro
    if sk.test then
        target, aggro = sk.testTarget == true, sk.testAggro == true
    else
        local sel, agg = field(sk.root, "selectionHighlight"), field(sk.root, "aggroHighlight")
        if isObject(sel) then
            target = Compat.QueryBool(sel, "IsShown")
            if target == nil then Skin.ShowRegion(sk, sel) else Skin.HideRegion(sk, sel) end
        end
        if isObject(agg) then
            aggro = Compat.QueryBool(agg, "IsShown")
            if aggro == nil then Skin.ShowRegion(sk, agg) else Skin.HideRegion(sk, agg) end
        end
    end
    local C = Raid.COLORS
    local fc = aggro == true and C.aggro or C.frame
    for _, s in ipairs({ e.tubeArt, e.manaArt, e.phialArt, e.vmanaArt }) do sliceColor(s, fc) end
    local gc = (target == true and C.target) or (aggro == true and C.threat) or nil
    if gc then
        e.glow:SetVertexColor(gc[1], gc[2], gc[3], gc[4] or 1)
        e.glow:Show()
    else
        e.glow:Hide()
    end
    sk.target, sk.aggro = target == true, aggro == true
end

--- Heil-Vorschau, Schild, Heil-Absorption, Glimmen an Blizzards (unsichtbaren) Texturen ausrichten (nur liegend)
local function syncPrediction(sk)
    if not (sk.applied and sk.entry) or sk.test or sk.vertical then return end
    local r, H = sk.root, sk.entry.health
    Liquid.SetHealGhost(H, shownObject(field(r, "otherHealPrediction")) or shownObject(field(r, "myHealPrediction")))
    Liquid.SetSegment(H, "shield", shownObject(field(r, "totalAbsorb")))
    Liquid.SetSegment(H, "healAbsorb", shownObject(field(r, "myHealAbsorb")))
    Liquid.SetSegGlow(H, "over", shownObject(field(r, "overAbsorbGlow")) ~= nil)
    Liquid.SetSegGlow(H, "overHeal", shownObject(field(r, "overHealAbsorbGlow")) ~= nil)
end

--- Reichweite nachbilden: eigenes Alpha am Holder aus Blizzards outOfRange (secret: SetAlphaFromBoolean); Rahmen-Alpha nie
local function syncRange(sk)
    local e = sk.entry
    if not (e and sk.applied) then return end
    local h = e.holder
    if sk.test then
        h:SetAlpha(sk.testState == "far" and Raid.RANGE_ALPHA or 1)
        return
    end
    local opt = field(sk.root, "optionTable")
    if type(opt) == "table" and field(opt, "fadeOutOfRange") == false then
        h:SetAlpha(1)
        G.rangeMode = "off"
        return
    end
    local function fromBool(b, alphaTrue, alphaFalse)
        if Compat.IsSecret(b) then
            if type(h.SetAlphaFromBoolean) == "function" and pcall(h.SetAlphaFromBoolean, h, b, alphaTrue, alphaFalse) then
                G.rangeMode = "secret"
            else
                h:SetAlpha(1)
                G.rangeMode = "none"
            end
            return
        end
        h:SetAlpha(not Compat.IsSecret(b) and b == true and alphaTrue or alphaFalse) -- lesbar (Secret oben abgefangen)
        G.rangeMode = "plain"
    end
    -- Secret-Regel: jeder Wert wird ZUERST auf Secret geprueft, verglichen wird nur ein lesbarer Wert (type() ist erlaubt)
    local ok, out = rawField(sk.root, "outOfRange")
    if ok and (Compat.IsSecret(out) or type(out) == "boolean") then
        fromBool(out, Raid.RANGE_ALPHA, 1)
        return
    end
    -- Rueckfall: UnitInRange (inRange, checkedRange); nicht geprueft => voll sichtbar. Ist checkedRange secret, entscheidet
    -- inRange allein (eine Verknuepfung zweier Secrets ist nicht moeglich).
    local okR, inRange, checked = pcall(UnitInRange, sk.display or sk.unit)
    if not okR then
        h:SetAlpha(1)
        return
    end
    if not Compat.IsSecret(checked) and checked ~= true then
        h:SetAlpha(1)
        return
    end
    if Compat.IsSecret(inRange) or type(inRange) == "boolean" then
        fromBool(inRange, 1, Raid.RANGE_ALPHA)
        return
    end
    h:SetAlpha(1)
end

--- aktive Roehren (Leben, Mana oder nil) und ihr Baustein (Liquid liegend, Vial hochkant)
local function live(sk)
    local e = sk.entry
    if sk.vertical then return e.vh, sk.powerOn and e.vp or nil, Vial end
    return e.health, sk.powerOn and e.power or nil, Liquid
end

--- Werte einspeisen (how: "snap", "health", "maxhealth", "power", "maxpower"). Secret: nur durchgereicht.
local function feed(sk, how)
    if not (sk.applied and sk.entry) then return end
    local H, P, O = live(sk)
    if sk.test then
        local hv, pv = testValue(sk, 0), testValue(sk, 3)
        -- Testfolge -> Effekt an der Testroehre (nie von echten Ereignissen): Fallen = Treffer, Steigen = Heilung
        if how == "health" and not sk.preview and Fx then Fx.TestStep(H, sk.testPrev, hv) end
        sk.testPrev = hv
        for _, x in ipairs({ { H, hv }, { P, pv } }) do
            if x[1] then
                if how == "snap" then
                    O.Snap(x[1])
                    O.SnapMax(x[1], Skin.TEST_MAX)
                    O.SnapValue(x[1], x[2])
                else
                    O.SetMax(x[1], Skin.TEST_MAX)
                    O.SetValue(x[1], x[2])
                end
            end
        end
        redraw(sk)
        return
    end
    local u = sk.display or sk.unit
    if how == "snap" then
        O.Snap(H)
        local okM, mx = pcall(UnitHealthMax, u)
        if okM then O.SnapMax(H, mx) end
        local okV, v = pcall(UnitHealth, u)
        if okV then O.SnapValue(H, v) end
        if P then
            O.Snap(P)
            local okPM, pmx = pcall(UnitPowerMax, u)
            if okPM then O.SnapMax(P, pmx) end
            local okP, pv = pcall(UnitPower, u)
            if okP then O.SnapValue(P, pv) end
        end
    elseif how == "maxhealth" then
        local okM, mx = pcall(UnitHealthMax, u)
        if okM then O.SetMax(H, mx) end
    elseif how == "health" then
        local okV, v = pcall(UnitHealth, u)
        if okV then O.SetValue(H, v) end
    elseif P and how == "maxpower" then
        local okM, mx = pcall(UnitPowerMax, u)
        if okM then O.SetMax(P, mx) end
    elseif P and how == "power" then
        local okP, pv = pcall(UnitPower, u)
        if okP then O.SetValue(P, pv) end
    end
    redraw(sk)
end

-- Anwenden / Zurueckstellen -------------------------------------------------------------------------------------------------
local function hideTubes(e)
    Liquid.SetFx(e.health, nil, false, false) -- Effekte aus, Einheit loesen (LiquidFx)
    Liquid.Hide(e.health)
    Liquid.Hide(e.power)
    if e.vh then
        Vial.Hide(e.vh)
        Vial.Hide(e.vp)
    end
end

--- Kachel-Objekt eines echten Compact-Rahmens zurueck in den Pool (eigene Frames: auch im Kampf unkritisch)
local function release(sk)
    local e = sk.entry
    if not e or sk.test then return end
    e.holder:ClearAllPoints()
    e.holder:Hide()
    e.holder:SetAlpha(1)
    e.still = false
    Liquid.SetFx(e.health, nil, false, false) -- Pool-Kachel: keine Bindung an die alte Einheit
    sk.entry = nil
    sk.state = nil
    G.assigned = math.max(0, G.assigned - 1)
    pool[#pool + 1] = e
end

local function remove(sk)
    if sk.applied then
        restoreBlizzard(sk)
        local e = sk.entry
        if e then
            if Skin.ClearPrediction then Skin.ClearPrediction(e.health) end
            hideTubes(e)
            e.holder:Hide()
            if not sk.test then e.holder:SetAlpha(1) end
        end
        sk.applied = false
        sk.bound = nil
    end
    release(sk)
end

local function wantOf(sk)
    if sk.preview then return true end
    if sk.test then return G.testOn and G.engaged and not G.blocker.raid end
    return G.want[sk.group] == true and sk.unit ~= nil
end

--- Rahmen anwenden (idempotent); im Kampf ohne freies Pool-Objekt bleibt er Blizzard (pending)
local function apply(sk)
    if not wantOf(sk) then
        sk.pending = nil
        remove(sk)
        return
    end
    if not sk.test then
        discover(sk)
        if not sk.hb then -- unbekannter Aufbau: kein Skin
            sk.pending = nil
            remove(sk)
            return
        end
    end
    if not acquire(sk) then
        sk.pending = true
        return
    end
    sk.pending = nil
    local look = Raid.perfLook or G.look[sk.group] or "lite" -- perfLook: nur waehrend /vials perf raid (Perf.lua)
    local lq = Skin.GetConfig(Raid.ID).liquid -- Fluessigkeit des Rahmens "raid" (Eigenwert oder "fuer alle")
    local cfg = tileCfg(sk.group)
    local e = sk.entry
    local wasVertical = sk.vertical
    -- Form "hochkant" wird vorerst nicht angeboten (kommt mit 1.3.0 ueberarbeitet): ein gespeicherter Wert faellt auf "liegend" zurueck
    sk.vertical = Raid.VERTICAL_ENABLED == true and cfg.shape == "vertical"
    sk.powerOn = wantPower(sk)
    sk.hpMode = healthModeOf(sk)
    sk.roleOn = cfg.role ~= false and readRole(sk) ~= nil and Raid.ROLE_TEX[readRole(sk)] ~= nil
    if sk.applied and wasVertical ~= sk.vertical then hideTubes(e) end -- Form gewechselt: alte Roehren weg
    Liquid.SetStyle(e.health, lq.style)
    Liquid.SetStyle(e.power, lq.style)
    layout(sk)
    applyLook(sk, lq, look)
    if not sk.test then
        hookScripts(sk)
        hideBlizzard(sk)
    end
    Liquid.SetGhostStrength(e.health, lq.healStrength)
    local fresh = not sk.applied or sk.bound ~= (sk.display or sk.unit) or wasVertical ~= sk.vertical
    sk.applied = true
    sk.bound = sk.display or sk.unit
    if sk.vertical then
        Liquid.Hide(e.health)
        Liquid.Hide(e.power)
        Vial.Show(e.vh)
        if sk.powerOn then Vial.Show(e.vp) else Vial.Hide(e.vp) end
    else
        if e.vh then
            Vial.Hide(e.vh)
            Vial.Hide(e.vp)
        end
        Liquid.Show(e.health)
        if sk.powerOn then Liquid.Show(e.power) else Liquid.Hide(e.power) end
    end
    sk.state = nil
    syncName(sk)
    syncRole(sk)
    syncState(sk)
    recolor(sk)
    syncHighlight(sk)
    syncShown(sk)
    syncRange(sk)
    syncPrediction(sk)
    if fresh then
        feed(sk, "snap")
    else
        feed(sk, "maxhealth")
        feed(sk, "health")
        feed(sk, "maxpower")
        feed(sk, "power")
    end
end

local function countPending()
    local n = 0
    for _, sk in ipairs(list) do if sk.pending then n = n + 1 end end
    G.pending = n
end

local function flush()
    G.queued = false
    local d = dirty
    dirty = {}
    -- erst freigeben (Rahmen ohne Einheit/abgeschaltet), dann zuordnen: freigewordene Objekte stehen im selben Durchlauf bereit
    local later = {}
    for sk in pairs(d) do
        if wantOf(sk) then later[#later + 1] = sk else safe(apply, sk) end
    end
    for _, sk in ipairs(later) do safe(apply, sk) end
    -- liegengebliebene Rahmen (Kampf, Pool leer) bekommen frei gewordene Objekte
    if #pool > 0 then
        for _, sk in ipairs(list) do
            if sk.pending and #pool > 0 then safe(apply, sk) end
        end
    end
    countPending()
end
Raid.Flush = flush

queue = function(sk)
    dirty[sk] = true
    if G.queued then return end
    G.queued = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function() safe(flush) end) -- einmal je Bild, nach Blizzards eigener Auswertung
    else
        safe(flush)
    end
end

-- Hooks -------------------------------------------------------------------------------------------------------------------
local ON = {}

--- Aufbau/Groesse (Bearbeitungsmodus): nur bei geaenderter Lage neu anwenden (Blizzard ruft das Setup bei jedem UpdateAll)
local function onSetup(sk, mini)
    sk.mini = mini
    readUnit(sk)
    if not sk.applied then
        if wantOf(sk) then queue(sk) end
        return
    end
    if Raid.Signature(sk) ~= sk.sig then queue(sk) end
end
function ON.setup(sk) onSetup(sk, false) end
function ON.setupMini(sk) onSetup(sk, true) end

function ON.unit(sk)
    readUnit(sk)
    queue(sk)
end

function ON.visible(sk)
    if sk.applied then
        syncShown(sk)
    elseif wantOf(sk) then
        readUnit(sk)
        queue(sk)
    end
end

function ON.health(sk)
    if not sk.applied then return end
    readUnit(sk)
    feed(sk, "health")
    syncState(sk) -- tot/Geist folgt dem Leben (und zeichnet den Lebenstext neu)
end

function ON.maxhealth(sk)
    if not sk.applied then return end
    readUnit(sk)
    feed(sk, "maxhealth")
    syncHealthText(sk)
end

function ON.power(sk) if sk.applied then feed(sk, "power") end end
function ON.maxpower(sk) if sk.applied then feed(sk, "maxpower") end end

function ON.powercolor(sk)
    if not sk.applied then return end
    readUnit(sk)
    if wantPower(sk) ~= (sk.powerOn == true) then
        queue(sk)
        return
    end
    recolor(sk)
    redraw(sk)
end

function ON.prediction(sk) syncPrediction(sk) end
function ON.range(sk) syncRange(sk) end
function ON.name(sk) syncName(sk) end
function ON.status(sk) syncState(sk) end
function ON.highlight(sk) syncHighlight(sk) end

function ON.role(sk)
    if not sk.applied then return end
    readUnit(sk)
    if wantPower(sk) ~= (sk.powerOn == true) then -- Heiler-Mana folgt der Rolle
        queue(sk)
        return
    end
    syncRole(sk)
end

Raid.HOOK_KIND = { DefaultCompactUnitFrameSetup = "setup", DefaultCompactMiniFrameSetup = "setupMini",
    CompactUnitFrame_SetUnit = "unit", CompactUnitFrame_UpdateVisible = "visible", CompactUnitFrame_UpdateMaxHealth = "maxhealth",
    CompactUnitFrame_UpdateHealth = "health", CompactUnitFrame_UpdateMaxPower = "maxpower", CompactUnitFrame_UpdatePower = "power",
    CompactUnitFrame_UpdatePowerColor = "powercolor", CompactUnitFrame_UpdateHealPrediction = "prediction",
    CompactUnitFrame_UpdateCenterStatusIcon = "range", CompactUnitFrame_UpdateName = "name",
    CompactUnitFrame_UpdateRoleIcon = "role", CompactUnitFrame_UpdateStatusText = "status",
    CompactUnitFrame_UpdateAggroHighlight = "highlight", CompactUnitFrame_UpdateSelectionHighlight = "highlight" }

--- Nachher-Hook: Filter (Plaketten, verboten, fremde Rahmen), Gruppe gewuenscht, Zeitmessung
local function handler(kind)
    local fn = ON[kind]
    return function(frame)
        if not G.anyWant then return end
        local group = groupOf(frame)
        if not group then
            G.filtered = G.filtered + 1
            return
        end
        if not G.want[group] then return end
        local prof = type(debugprofilestop) == "function" and debugprofilestop or nil
        local t0 = prof and prof() or nil
        local sk = stateOf(frame, group)
        local ok, err = pcall(fn, sk)
        if not ok then recordError(err) end
        G.calls[kind] = (G.calls[kind] or 0) + 1
        if t0 then
            local d = prof() - t0
            G.hookMs = G.hookMs + d
            G.hookN = G.hookN + 1
            if d > G.hookMax then G.hookMax = d end
        end
    end
end

local function installHooks()
    if G.hooked or type(hooksecurefunc) ~= "function" then return end
    G.hooked = true
    for _, name in ipairs(Raid.HOOKS) do
        if type(_G[name]) == "function" then
            G.hooks[name] = pcall(hooksecurefunc, name, handler(Raid.HOOK_KIND[name])) and "ok" or "failed"
        else
            G.hooks[name] = "missing"
        end
    end
end

--- Rahmen, die Blizzard schon vor den Hooks erzeugt hat (Einschalten nach dem Login, /reload im Schlachtzug)
local function knownFrames()
    local out = {}
    local function add(name)
        local f = _G[name]
        if isObject(f) then out[#out + 1] = f end
        return f ~= nil
    end
    for _, prefix in ipairs(Raid.KNOWN.party) do
        for i = 1, 5 do add(prefix .. i) end
    end
    for g = 1, Raid.KNOWN.groups do
        for i = 1, 5 do add("CompactRaidGroup" .. g .. "Member" .. i) end
    end
    for i = 1, Raid.POOL_LIMIT do
        if not add(Raid.KNOWN.flow .. i) then break end
    end
    return out
end

local function scanKnown()
    for _, f in ipairs(knownFrames()) do
        local group = groupOf(f)
        if group and G.want[group] then
            local sk = stateOf(f, group)
            readUnit(sk)
        end
    end
end

-- Ereignisse ----------------------------------------------------------------------------------------------------------------
local mainFrame
local function onEvent(event)
    if event == "GROUP_ROSTER_UPDATE" then
        if not lockdown() then prefill() end
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        if G.pending == 0 then return end
        prefill()
        for _, sk in ipairs(list) do if sk.pending then queue(sk) end end
    end
end

local function setListening(on)
    on = on and true or false
    if on == G.listening then return end
    G.listening = on
    if not mainFrame then
        mainFrame = CreateFrame("Frame")
        mainFrame:SetScript("OnEvent", function(_, event) safe(onEvent, event) end)
    end
    for _, ev in ipairs(Raid.EVENTS) do
        if on then pcall(mainFrame.RegisterEvent, mainFrame, ev) else pcall(mainFrame.UnregisterEvent, mainFrame, ev) end
    end
end
function Raid.IsListening() return G.listening end

-- Bearbeitungsmodus: Groesse/Massstab koennen sich ohne Setup-Aufruf aendern (Rahmengroesse skaliert den Container) - beim
-- Verlassen alle angewendeten Rahmen neu legen
if EventRegistry and EventRegistry.RegisterCallback then -- eigener Besitzer (Raid), damit kein anderer Rueckruf ersetzt wird
    pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Exit", function()
        for _, sk in ipairs(list) do if sk.applied then queue(sk) end end
    end, Raid)
end

-- Beispielkacheln (Testraster, Vorschau) ------------------------------------------------------------------------------------
--- eigener Ersatz-Rahmen in Kachelgroesse; simulierte Debuffs (wo Blizzard sie zeichnet: unten links) auf eigener Ebene darueber
local function sampleRoot(parent, w, h)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w, h)
    local over = CreateFrame("Frame", nil, f)
    over:SetAllPoints(f)
    over:SetFrameLevel((num(f, "GetFrameLevel") or 1) + Raid.LEVEL_SPAN + 4)
    f.debuffs = {}
    local ds = math.max(8, math.floor(h * 0.36))
    for i = 1, 3 do
        local fr = over:CreateTexture(nil, "OVERLAY", nil, 1)
        fr:SetTexture(MEDIA .. "aura-square")
        fr:SetSize(ds + 2, ds + 2)
        fr:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3 - (i - 1) * (ds + 3), 2)
        local ic = over:CreateTexture(nil, "OVERLAY", nil, 0)
        ic:SetPoint("CENTER", fr, "CENTER", 0, 0)
        ic:SetSize(ds - 2, ds - 2)
        ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ic:SetTexture(Raid.TEST_ICONS[(i - 1) % #Raid.TEST_ICONS + 1])
        fr:Hide()
        ic:Hide()
        f.debuffs[i] = { frame = fr, icon = ic }
    end
    return f
end

--- Testwerte je Kachel i: Rolle, Name, Zustand, Ziel/Bedrohung, Debuff-Anzahl
local function testProfile(sk, i)
    sk.testRole = Raid.TEST_ROLES[(i - 1) % #Raid.TEST_ROLES + 1]
    sk.testName = Raid.TEST_NAMES[(i - 1) % #Raid.TEST_NAMES + 1]
    sk.testState = Raid.TEST_STATES[i]
    sk.testTarget = i == 7
    sk.testAggro = i == 1 or i == 6
    sk.testDebuffs = (i % 3 == 0) and ((i / 3) % 3) + 1 or 0
    if sk.testState then sk.testDebuffs = 0 end
    for k, d in ipairs(sk.root.debuffs or {}) do
        local on = k <= sk.testDebuffs
        d.frame:SetShown(on)
        d.icon:SetShown(on)
    end
end

--- Satz Beispielkacheln: n Kacheln, anchor(root, i) legt Kachel i; eigene Kachel-Objekte (Holder = Kind der Beispielkachel)
local function newSet(parent, geo, anchor, preview)
    local set = { roots = {}, sks = {}, geo = geo, parent = parent, anchor = anchor, preview = preview, index = 0, shown = 0,
        slotOf = {}, group = "raid" }
    function set:Ensure(n)
        for i = #self.sks + 1, n do
            local root = sampleRoot(self.parent, geo.w, geo.h)
            self.anchor(root, i)
            local sk = { id = Raid.ID, group = "raid", root = root, slot = (preview and "preview#" or "test#") .. i, hidden = {},
                hiddenCount = 0, applied = false, test = true, preview = preview, unit = "player", testOffset = preview and (i - 1) * 2 or i - 1,
                set = self }
            sk.entry = newEntry(root)
            self.roots[i], self.sks[i] = root, sk
            self.slotOf[sk] = i
        end
    end
    function set:Show(n, group)
        self:Ensure(n)
        self.shown = n
        self.group = group or self.group
        for i, sk in ipairs(self.sks) do
            sk.group = self.group
            if i <= n then
                call(sk.root, "Show")
                testProfile(sk, i)
                safe(apply, sk)
            else
                safe(remove, sk)
                call(sk.root, "Hide")
            end
        end
        if self.ticker then self.ticker:Cancel() end
        self.ticker = nil
        if C_Timer and C_Timer.NewTicker then
            self.ticker = C_Timer.NewTicker(Skin.TEST_STEP, function() self:Step() end)
        end
    end
    function set:Step()
        self.index = self.index + 1
        for i = 1, self.shown do
            local sk = self.sks[i]
            if sk.applied then
                safe(feed, sk, "health")
                safe(feed, sk, "power")
                safe(syncHealthText, sk)
            end
        end
    end
    function set:Reapply()
        for i = 1, self.shown do safe(apply, self.sks[i]) end
    end
    function set:Hide()
        if self.ticker then self.ticker:Cancel() end
        self.ticker = nil
        for _, sk in ipairs(self.sks) do
            safe(remove, sk)
            call(sk.root, "Hide")
        end
        self.shown = 0
    end
    return set
end

local function testSet()
    if G.test then return G.test end
    local T = Raid.TEST_GRID
    G.test = newSet(UIParent, T, function(root, i)
        local col, row = math.floor((i - 1) / T.per), (i - 1) % T.per -- Gruppen als Spalten
        root:SetPoint("TOPLEFT", UIParent, "CENTER", T.x + col * (T.w + T.gap), T.y - row * (T.h + T.gap))
        call(root, "SetFrameStrata", "MEDIUM")
    end, false)
    return G.test
end

local function stopTest()
    if G.test then G.test:Hide() end
    G.testOn = false
    G.testN = 0
end

local function refreshTest()
    if not G.testOn then return end
    if not (G.engaged and not G.blocker.raid) then
        stopTest()
        return
    end
    G.test:Reapply()
end

--- /vials test raid [n|aus] bzw. /vials test raidgruppe: Testraster ohne Schlachtzug (n = 1..40, Standard TEST_DEFAULT)
function Raid.TestCommand(word, group)
    group = group == "raidparty" and "raidparty" or "raid"
    local w = (word or ""):lower():match("^%s*(%S*)") or ""
    local n = tonumber(w)
    if w == "aus" or w == "off" or (w == "" and G.testOn) then
        stopTest()
        ns.Print(L.RAID_TEST_OFF)
        return false
    end
    if not Skin.IsEngaged() then
        ns.Print(L.FRAMES_TEST_NEED_ON)
        return nil
    end
    if G.blocker.raid then
        ns.Print(L.RAID_BLOCKED, Raid.BlockerText(G.blocker.raid))
        return nil
    end
    if group == "raidparty" then n = Raid.TEST_PARTY_N end
    n = math.floor(math.max(1, math.min(Raid.TEST_MAX, n or Raid.TEST_DEFAULT)))
    G.testOn, G.testN, G.testGroup = true, n, group
    if Liquid.ResetGroupStats then Liquid.ResetGroupStats(Raid.STAT_KEY) end
    testSet():Show(n, group)
    ns.Print(L.RAID_TEST_ON, n)
    return true
end

for word, group in pairs(Raid.TEST_WORDS) do Skin.RegisterTest(word, function(rest) Raid.TestCommand(rest, group) end) end

--- Mini-Raster fuer die Vorschau-Buehne (UI/ConfigPreview.lua, Reiter "Gruppe & Raid"): obj:Show()/obj:Hide()/obj:Refresh().
--- Nur eigene Beispielwerte, keine Blizzard-Frames; folgt Optik/Form raid.* und der Fluessigkeit des Rahmens "raid".
function Raid.Preview(parent)
    if G.preview and G.preview.parent == parent then return G.preview end
    local P = Raid.PREVIEW
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(frame)
    bg:SetColorTexture(0.045, 0.035, 0.03, 0.92)
    local cap = frame:CreateFontString(nil, "OVERLAY")
    cap:SetPoint("TOP", frame, "TOP", 0, -10)
    if Skin.SetFont then Skin.SetFont(cap, 12) end
    cap:SetText(L.UI_RAID_PREVIEW or "")
    local groups = math.ceil(P.n / P.per)
    local x0 = -math.floor((groups * P.w + (groups - 1) * P.gapX) / 2)
    local set = newSet(frame, { w = P.w, h = P.h, gap = P.gapY, per = P.per }, function(root, i)
        local col, row = math.floor((i - 1) / P.per), (i - 1) % P.per -- Gruppen als Spalten (wie im Spiel)
        root:SetPoint("TOPLEFT", frame, "TOP", x0 + col * (P.w + P.gapX), P.top - row * (P.h + P.gapY))
    end, true)
    local obj = { frame = frame, set = set, parent = parent, caption = cap }
    function obj:Show()
        frame:Show()
        set:Show(P.n, "raid")
    end
    function obj:Hide()
        set:Hide()
        frame:Hide()
    end
    function obj:Refresh() if set.shown > 0 then set:Reapply() end end
    --- Hintergrund wie die Buehne (dark | light | world = durchsichtig, das Fenster hat dort ein Loch)
    function obj:SetBackground(mode)
        local c = Raid.PREVIEW_BG[mode]
        if c == nil then c = Raid.PREVIEW_BG.dark end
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
--- Aus Skin.Refresh: engaged = Skin wirkt. Liest Schalter, Optik, Kachel-Einstellungen und Sperre je Rahmengruppe, wendet alle
--- bekannten Rahmen an bzw. stellt Blizzard her.
function Raid.Refresh(engaged)
    G.engaged = engaged == true
    local cfg = Skin.GetConfig()
    local Schema = ns.UnitFrameSchema
    local any = false
    for _, g in ipairs(Raid.GROUPS) do
        G.blocker[g] = G.engaged and Skin.Conflict(g) or nil
        G.look[g] = (type(cfg[g]) == "table" and cfg[g].look) or (Schema and Schema.GROUP_LOOK[g]) or "lite"
        G.tile[g] = type(cfg[g]) == "table" and cfg[g].shape and cfg[g] or nil
        G.want[g] = G.engaged and not G.blocker[g] and cfg.frames[g] == true
        any = any or G.want[g]
    end
    G.anyWant = any
    if any then
        installHooks()
        prefill()
        scanKnown()
    end
    setListening(any)
    for _, sk in ipairs(list) do safe(apply, sk) end
    countPending()
    refreshTest()
    if G.preview then G.preview:Refresh() end
end

--- Blizzards CVar raidFramesHealthText hat sich geaendert (CVAR_UPDATE): Lebenstext aller Kacheln neu bestimmen und legen
function Raid.RefreshHealthText()
    for _, sk in ipairs(list) do
        if sk.applied and healthModeOf(sk) ~= sk.hpMode then queue(sk) end -- Name braucht anderen Platz => neu anwenden
    end
    for _, sk in ipairs(list) do
        if sk.applied then safe(syncHealthText, sk) end
    end
    if G.test then G.test:Reapply() end
    if G.preview then G.preview:Refresh() end
end

--- Zustand zu einem Compact-Rahmen (Tests/Debug; nur lesen)
function Raid.ForFrame(frame) return states[frame] end
function Raid.States()
    local out = {}
    for _, sk in ipairs(list) do out[#out + 1] = sk end
    return out
end
function Raid.Get() return G end
function Raid.PoolSize() return #pool end
function Raid.Blocker(group) return G.blocker[group or "raid"] end
function Raid.IsTesting() return G.testOn == true end

--- Anzeigetext der Sperre (Name des Fremd-Addons oder Hinweis auf den umgehaengten Rahmen)
function Raid.BlockerText(b)
    if b == "hidden" then return L.RAID_BLOCKED_HIDDEN end
    return tostring(b or "-")
end

-- spaet geladene Fremd-Addons, die nur Gruppe/Raid ersetzen
ns.On("ADDON_LOADED", function(_, name)
    if not G.engaged then return end
    for _, g in ipairs(Raid.GROUPS) do
        for _, n in ipairs(Skin.CONFLICT_GROUP_ADDONS[g] or {}) do
            if n == name then
                Raid.Refresh(Skin.IsEngaged())
                return
            end
        end
    end
end)

-- Diagnose -------------------------------------------------------------------------------------------------------------------
function Raid.Debug()
    local function yn(b) return b and L.NP_YES or L.NP_NO end
    local cfg = Skin.GetConfig()
    for _, g in ipairs(Raid.GROUPS) do
        local applied, n = 0, 0
        for _, sk in ipairs(list) do
            if sk.group == g then
                n = n + 1
                if sk.applied then applied = applied + 1 end
            end
        end
        local t = tileCfg(g)
        ns.Print("frames.%s on=%s want=%s blocker=%s look=%s frames=%d applied=%d shape=%s power=%s", g, yn(cfg.frames[g]),
            yn(G.want[g]), tostring(G.blocker[g] or "-"), tostring(G.look[g]), n, applied, tostring(t.shape), tostring(t.power))
    end
    local st = Liquid.GroupStats and Liquid.GroupStats(Raid.STAT_KEY) or {}
    local avgHook = G.hookN > 0 and G.hookMs / G.hookN or 0
    ns.Print("frames.raid.pool created=%d free=%d assigned=%d limit=%d pending=%d lockdown=%s createInCombat=%s listening=%s "
        .. "range=%s errors=%d", G.created, #pool, G.assigned, Raid.POOL_LIMIT, G.pending, yn(lockdown()),
        yn(Raid.CREATE_IN_COMBAT), yn(G.listening), tostring(G.rangeMode), G.errorCount)
    ns.Print("frames.raid.cost tubes=%d stepped=%d lastMs=%.3f avgMs=%.3f maxMs=%.3f vials=%d hookCalls=%d hookAvgMs=%.4f "
        .. "hookMaxMs=%.3f filtered=%d test=%s", st.n or 0, st.stepped or 0, st.last or 0, st.avg or 0, st.max or 0,
        Raid.ActiveVials(), G.hookN, avgHook, G.hookMax, G.filtered, G.testOn and tostring(G.testN) or L.NP_NO)
    local hooks = {}
    for _, name in ipairs(Raid.HOOKS) do
        hooks[#hooks + 1] = (name:gsub("^CompactUnitFrame_", "CUF_")) .. "=" .. tostring(G.hooks[name] or "-") .. "/"
            .. tostring(G.calls[Raid.HOOK_KIND[name]] or 0)
    end
    ns.Print("frames.raid.hooks %s", table.concat(hooks, " "))
    for _, sk in ipairs(list) do
        local okN, name = call(sk.root, "GetName")
        ns.Print("frames.raid.%s name=%s unit=%s applied=%s pending=%s power=%s role=%s state=%s hidden=%d shown=%s size=%s",
            sk.slot, tostring(okN and Compat.Str(name) or "-"), tostring(sk.display or sk.unit or "-"), yn(sk.applied),
            yn(sk.pending), yn(sk.powerOn), tostring(sk.roleOn and readRole(sk) or "-"), tostring(sk.state or "-"),
            sk.hiddenCount or 0, yn(Compat.QueryBool(sk.root, "IsVisible") == true), tostring(sk.sig or "-"))
    end
    for i, e in ipairs(G.errors) do ns.Print("frames.raid.error.%d %s", i, (e:gsub("|", "||"))) end
end

ns.AddHelp("HELP_FRAMES_TESTRAID")
