-- Profil-Schema der Einheitenrahmen (Schema 2, Ausbau 1.1.0 K1): Abschnitt "unitframes" mit Bereichen, die einen Wert
-- "fuer alle" und optional einen Eigenwert je Rahmen haben. Reine Daten-Logik ohne Frames; Skin.lua reicht die Funktionen
-- als Skin.Defaults/Validate/RegisterArea/GetConfig/Set/SetOverride/HasOverride nach aussen.
--
-- Aufbau:  { enabled, frames = { player, target, tot, focus, focustarget, pet, party, raidparty, raid }, xp, altMana, auraSize, party = { look },
--            deco = { player, classBadge = { player, target, focus } },     -- Zier/Wappen (1.2.4), nur "fuer alle"
--            raidparty = { look, <Kachel> }, raid = { look, <Kachel> },   (Kachel: Schema.TILE_DEFAULT)
--            liquid = {...}, text = {...}, font = {...}, portrait = {...},          -- "fuer alle"
--            per = { player = { <bereich> = {...} }, target = ..., tot = ..., party = ... } } -- Eigenwert je Rahmen (fehlt = erbt)
--
--   * Eigenwerte gibt es je Bereich als Block: SetOverride(an) kopiert die "fuer alle"-Werte, SetOverride(aus) loescht ihn.
--   * Pruefung feldweise: ein ungueltiges Feld faellt auf seinen Standard zurueck, nie der ganze Abschnitt.
--   * Bereiche melden ihre Module per RegisterArea an (liquid hier, font/text/portrait in ihren Modulen). Ein Vertrags-Bereich
--     ohne Anmeldung (Modul fehlt) wird unveraendert durchgereicht, andere unbekannte Felder fallen weg.
--   * Globale Felder eines Bereichs (liquid.slosh*: die Bewegungsphysik ist eine fuer alle Roehren) kommen immer aus "fuer alle".
--   * Das Element "xp" (text/font) gibt es nur unter "fuer alle"; Portrait-Eigenwerte nur fuer Spieler, Ziel und Gruppe.
--   * Rahmengruppe "party" (1.2.0, Party.lua): die klassischen Gruppenrahmen teilen sich EINEN Eintrag im Rahmen-Waehler
--     (frames.party, per.party); die Optik der Gruppe steht unter party.look (full|lite|static, gilt nur "fuer alle").
--   * Rahmengruppen "raidparty" (Gruppe im Schlachtzugstil) und "raid" (Schlachtzug), Stufe 3 (Raid.lua): je ein Schalter
--     (frames.raidparty, frames.raid; ab Werk AUS, Entscheidung 28.11. - Profile ohne Wert bleiben aus) und eine Optik (raidparty.look, raid.look; Standard lite). Im Rahmen-Waehler teilen sich beide
--     den Eintrag "raid" (per.raid), nur fuer die Fluessigkeit; Name, Status und Rolle zeichnet die Raid-Kachel selbst (Anhang R).
--   * Optional def.migrate(out, raw) je Bereich: nach der Pruefung des ganzen Abschnitts alte Felder aus der Rohfassung
--     uebernehmen (z. B. portrait.mirror -> mirrorPlayer/mirrorTarget, Hotfix 1.1.4).
local _, ns = ...
local Store = ns.Store

local Schema = {}
ns.UnitFrameSchema = Schema

-- 1.2.3 (Teil P/F): Fokus (focus, Ziel-Optik), Fokus-Ziel (focustarget, wie das ToT) und Begleiter (pet, ToT-Stil), ab Werk an
Schema.FRAMES = { "player", "target", "tot", "focus", "focustarget", "pet", "party", "raid" }
local FRAME_SET = { player = true, target = true, tot = true, focus = true, focustarget = true, pet = true, party = true, raid = true }
Schema.FRAME_SET = FRAME_SET
-- Schalter unter frames (Rahmen bzw. Rahmengruppen); raidparty hat keinen eigenen Eintrag im Rahmen-Waehler (nutzt "raid")
local SWITCHES = { player = true, target = true, tot = true, focus = true, focustarget = true, pet = true, party = true,
    raidparty = true, raid = true }
Schema.SWITCHES = SWITCHES
-- Bereiche aus dem Vertrag (werden ohne Anmeldung durchgereicht), in dieser Reihenfolge
Schema.CONTRACT_AREAS = { liquid = true, text = true, font = true, portrait = true }
-- Rahmen mit Eigenwert je Bereich (fehlt = alle); das Ziel des Ziels und das Fokus-Ziel haben immer das statische Portrait
-- Texte und Schrift ohne "raid": an Compact-Rahmen bleiben Name und Statustext Blizzard (nur SetAlpha an Blizzard-Teilen)
Schema.AREA_FRAMES = { portrait = { player = true, target = true, focus = true, pet = true, party = true },
    text = { player = true, target = true, tot = true, focus = true, focustarget = true, pet = true, party = true },
    font = { player = true, target = true, tot = true, focus = true, focustarget = true, pet = true, party = true } }
Schema.SHARED_ELEMENT = "xp" -- text/font-Element, das nur "fuer alle" gilt (die XP-Roehre ist kein Rahmen)
-- Felder auf oberster Ebene, die keine Bereiche sind
-- altMana: Mana-Roehre in Gestalt (AltMana.lua), gilt nur "fuer alle" wie xp
-- combatGlow: Kampf-Schimmer um den Spieler-Ring (Combat.lua, Standard aus), gilt nur "fuer alle"
-- party/raidparty/raid: Einstellungen der Rahmengruppen (Optik), gelten nur "fuer alle"
-- deco: Zier am Spieler-Ring und Klassen-Wappen (1.2.4, Deco.lua), gilt nur "fuer alle"
local RESERVED = { enabled = true, frames = true, xp = true, altMana = true, combatGlow = true, auraSize = true, per = true, party = true,
    raidparty = true, raid = true, deco = true }

-- Auren-Groesse am Ziel (unitframes.auraSize, ganze Pixel/UI-Einheiten; Deco.lua legt Knoepfe, Abstaende und Reihen danach aus)
Schema.AURA_SIZE = { default = 22, min = 14, max = 36 }

local copy = Store.DeepCopy

-- Zier und Wappen (1.2.4 W1/W2, Deco.lua), unitframes.deco:
--   player     = Zier am Spieler-Ring: none (Standard, wie 1.2.3) | elite | rare | rareelite | boss (die Ziel-Zier, gespiegelt) |
--                class (Klassen-Ornament, kommt mit 1.2.5; ohne Bild still wie none)
--   classBadge = { player, target, focus }: kleines Klassen-Wappen aussen am Ringband (nur Spieler-Einheiten), Standard aus
Schema.DECO_PLAYER = { none = true, elite = true, rare = true, rareelite = true, boss = true, class = true }
Schema.BADGE_FRAMES = { "player", "target", "focus" }
local BADGE_SET = { player = true, target = true, focus = true }

function Schema.DecoDefaults()
    return { player = "none", classBadge = { player = false, target = false, focus = false } }
end

--- Zier/Wappen feldweise pruefen: bereinigte Kopie und das erste ungueltige Feld
local function validateDeco(x)
    local out = Schema.DecoDefaults()
    if type(x) ~= "table" then return out, "deco" end
    local bad = nil
    for k, v in pairs(x) do
        if k == "player" then
            if type(v) == "string" and Schema.DECO_PLAYER[v] then out.player = v elseif not bad then bad = "deco.player" end
        elseif k == "classBadge" then
            if type(v) ~= "table" then
                if not bad then bad = "deco.classBadge" end
            else
                for fk, fv in pairs(v) do
                    if BADGE_SET[fk] then
                        if type(fv) == "boolean" then out.classBadge[fk] = fv elseif not bad then bad = "deco.classBadge." .. tostring(fk) end
                    end -- unbekannte Rahmen fallen weg
                end
            end
        end -- unbekannte Felder fallen weg
    end
    return out, bad
end
Schema.ValidateDeco = validateDeco

-- Optik je Rahmengruppe (party.look): full = volle Roehre, lite = Sparhebel (kein Schwappen, gedrosselter Takt, keine Spur/
-- Effekte), static = Roehre ohne Treiber (fester Pegel, nur bei Wertaenderung neu gezeichnet)
Schema.LOOKS = { full = true, lite = true, static = true }
Schema.GROUP_LOOK = { party = "full", raidparty = "lite", raid = "lite" } -- Standard je Rahmengruppe (gestaffelt, Spec)
-- Treffer- und Heil-Effekte der Gruppen-/Raidroehren (Delta Effekte Gruppe & Raid), je Rahmengruppe (party, raidparty, raid), ab Werk an;
-- wirksam nur bei Optik "full" (LiquidFx.ConfigureGroup); trailFx = die kurze glimmende Schadensspur (Glutspur) der Roehre, einzeln
-- abschaltbar, unabhaengig von den Treffer-Effekten (Blitz/Funken); wirkt bei Optik "full" und der Option liquid.trail; die Heiler-Spur
-- ersetzt sie weiterhin, wenn an
Schema.GROUP_FX = { hitFx = true, healFx = true, trailFx = true }
-- Heiler-Spur (Delta 1.2.2), je Rahmengruppe: healerTrail (Schalter, ab Werk aus) laesst verlorenes Leben als rote Spur im leeren Teil der
-- Roehre stehen; healerTrailHold = Haltezeit in Sekunden (1..5, Standard 2), danach fliesst die Spur ab. Wirkt bei Optik "full" und "lite".
Schema.HEALER_HOLD = { 1, 5 }
Schema.HEALER_HOLD_DEFAULT = 2
-- Lebenstext der Gruppenrahmen (Delta 1.2.3 H5), je Rahmengruppe (party, raidparty, raid): blizzard (Standard) = Blizzards Einstellung
-- (klassische Gruppe: CVar statusText/statusTextDisplay samt Maus-Verhalten, Raid und Gruppe im Schlachtzugstil: raidFramesHealthText),
-- off = keiner, percent = Prozent, value = aktueller Wert, missing = fehlendes Leben
Schema.HEALTH_TEXT = { blizzard = true, off = true, percent = true, value = true, missing = true }
Schema.HEALTH_TEXT_DEFAULT = "blizzard"

-- Zier der klassischen Gruppe (Anhang R, Party.lua), je ein Schalter, ab Werk alle an: Rollen-Plakette (role), Klassen-Edelstein
-- (gem), Stufe am Ring (level), Auren in runder Bronzefassung (auras). Gilt nur "fuer alle" (wie party.look).
Schema.PARTY_PARTS = { "role", "gem", "level", "auras" }
local PARTY_PART_SET = { role = true, gem = true, level = true, auras = true }

-- Farbe der Lebens-Roehren der klassischen Gruppe (1.2.6, party.color): green (Standard, wie bisher) | class = Klassenfarbe; gleiche
-- Werte und gleicher Schluessel wie an den Kacheln (raidparty.color, raid.color)
Schema.PARTY_COLOR_DEFAULT = "green"

-- Raid-Kachel (Anhang R, Raid.lua) je Compact-Gruppe (raidparty, raid; nicht party): Form (liegende Roehre / Phiole hochkant),
-- Mana-Roehre (nur Heiler / alle / keine), Fluessigkeitsfarbe (gruen / Klassenfarbe), Rollen-Plakette, Roehrenhoehe (Anteil der
-- freien Kachelhoehe) und Schriftgroesse (0 = nach Kachelhoehe). Groesse und Lage der Kachel bestimmt Blizzards Bearbeitungsmodus.
-- fillHeight (Anhang A Heiler-Spur-Delta, nur diese Kacheln): Luftschicht ueber der Fluessigkeit - air (wie bisher, Standard) | thin
-- (schmal, Oberflaeche wellt sich noch) | full (bis oben gefuellt; Blaeschen, Stroemung und Kolben bleiben)
-- Namensschrift (1.2.0, Reiter Schrift "Namen in Gruppe & Raid"), je Rahmengruppe: nameColor (default = wie bisher | white | class),
-- nameAlign (left | center | right), nameMax (0 = ohne Kuerzung, sonst 4..24 Zeichen, gekuerzt mit "..."), nameMono (monochrom,
-- Kontur-Zusatz). Nur Kacheln (raidparty, raid), weil die klassische Gruppe Schrift/Groesse/Kontur/Schatten aus dem Bereich
-- font (Rahmen "party") nimmt: nameFace, nameOutline (none|thin|thick), nameShadow; die Groesse ist fontSize (0 = Auto, wie bisher).
Schema.NAME_ENUMS = { nameColor = { default = true, white = true, class = true }, nameAlign = { left = true, center = true, right = true },
    nameOutline = { none = true, thin = true, thick = true } }
Schema.NAME_MAX = { 4, 24 }
-- animEvery (1.2.0, je Rahmengruppe): Animationstakt der Roehren - 1 = jedes Bild (Standard, bisherige Optik), 2 = jedes 2., 3 = jedes 3. Bild
-- (Roehren gleichmaessig versetzt, echte Zeitbasis); spart Rechenzeit bei vielen Kacheln
Schema.ANIM_EVERY = { 1, 2, 3 }
Schema.NAME_DEFAULT = { nameColor = "default", nameAlign = "left", nameMax = 0, nameMono = false, animEvery = 1 }
Schema.NAME_TILE_DEFAULT = { nameFace = "Marcellus", nameOutline = "none", nameShadow = true }
local function nameField(k, v)
    local E = Schema.NAME_ENUMS[k]
    if E then return type(v) == "string" and E[v] == true end
    if k == "animEvery" then return v == 1 or v == 2 or v == 3 end
    if k == "nameMono" or k == "nameShadow" then return type(v) == "boolean" end
    if k == "nameFace" then return type(v) == "string" and #v >= 1 and #v <= 64 and not v:find("|", 1, true) and not v:find("%c") and true or false end
    if k == "nameMax" then
        local R = Schema.NAME_MAX
        return type(v) == "number" and v == math.floor(v) and (v == 0 or (v >= R[1] and v <= R[2]))
    end
    return nil
end
Schema.TILE_GROUPS = { raidparty = true, raid = true }
Schema.TILE_ENUMS = { shape = { horizontal = true, vertical = true }, power = { healer = true, all = true, none = true },
    color = { green = true, class = true }, fillHeight = { air = true, thin = true, full = true } }
-- roleSize: Groesse der Rollen-Plakette als Anteil der bisherigen Groesse (1 = wie vor 1.2.0), ab Werk 80 %; gilt auch an der
-- klassischen Gruppe (party.roleSize)
Schema.ROLE_SIZE = { 0.5, 1.2 }
Schema.ROLE_SIZE_DEFAULT = 0.8
Schema.TILE_DEFAULT = { shape = "horizontal", power = "healer", color = "green", role = true, tube = 1, fontSize = 0, roleSize = 0.8,
    nameColor = "default", nameAlign = "left", nameMax = 0, nameMono = false, nameFace = "Marcellus", nameOutline = "none", nameShadow = true,
    animEvery = 1, pistonOn = true, pistonSize = 0.75, fillHeight = "air" }
Schema.TILE_RANGE = { tube = { 0.5, 1 }, fontSize = { 7, 18 }, roleSize = Schema.ROLE_SIZE, pistonSize = { 0.25, 1 } } -- fontSize 0 = automatisch

local function tileField(k, v)
    local n = nameField(k, v)
    if n ~= nil then return n end
    local E, R = Schema.TILE_ENUMS[k], Schema.TILE_RANGE[k]
    if E then return type(v) == "string" and E[v] == true end
    if k == "role" or k == "pistonOn" then return type(v) == "boolean" end
    if R then
        if type(v) ~= "number" or v ~= v then return false end
        if k == "fontSize" and v == 0 then return true end
        return v >= R[1] and v <= R[2]
    end
    return false
end

--- Einstellungen einer Rahmengruppe pruefen: bereinigte Kopie und das erste ungueltige Feld
local function validateGroup(name, x)
    local out = { look = Schema.GROUP_LOOK[name], hitFx = true, healFx = true, trailFx = true, healerTrail = false,
        healerTrailHold = Schema.HEALER_HOLD_DEFAULT, healthText = Schema.HEALTH_TEXT_DEFAULT }
    if name == "party" then
        for k in pairs(PARTY_PART_SET) do out[k] = true end
        out.roleSize = Schema.ROLE_SIZE_DEFAULT
        out.color = Schema.PARTY_COLOR_DEFAULT
        for k, v in pairs(Schema.NAME_DEFAULT) do out[k] = v end
    end
    local tile = Schema.TILE_GROUPS[name]
    if tile then for k, v in pairs(Schema.TILE_DEFAULT) do out[k] = v end end
    if type(x) ~= "table" then return out, name end
    local bad = nil
    for k, v in pairs(x) do
        if k == "look" then
            if type(v) == "string" and Schema.LOOKS[v] then out.look = v elseif not bad then bad = name .. ".look" end
        elseif Schema.GROUP_FX[k] then
            if type(v) == "boolean" then out[k] = v elseif not bad then bad = name .. "." .. k end
        elseif k == "healerTrail" then
            if type(v) == "boolean" then out[k] = v elseif not bad then bad = name .. "." .. k end
        elseif k == "healthText" then
            if type(v) == "string" and Schema.HEALTH_TEXT[v] then out[k] = v elseif not bad then bad = name .. "." .. k end
        elseif k == "healerTrailHold" then
            local R = Schema.HEALER_HOLD
            if type(v) == "number" and v == v and v >= R[1] and v <= R[2] then out[k] = v elseif not bad then bad = name .. "." .. k end
        elseif name == "party" and Schema.NAME_DEFAULT[k] ~= nil then
            if nameField(k, v) then out[k] = v elseif not bad then bad = name .. "." .. k end
        elseif name == "party" and k == "color" then
            if type(v) == "string" and Schema.TILE_ENUMS.color[v] then out[k] = v elseif not bad then bad = name .. "." .. k end
        elseif name == "party" and k == "roleSize" then
            if type(v) == "number" and v == v and v >= Schema.ROLE_SIZE[1] and v <= Schema.ROLE_SIZE[2] then out[k] = v
            elseif not bad then bad = name .. "." .. k end
        elseif name == "party" and PARTY_PART_SET[k] then
            if type(v) == "boolean" then out[k] = v elseif not bad then bad = name .. "." .. k end
        elseif tile and Schema.TILE_DEFAULT[k] ~= nil then
            if tileField(k, v) then out[k] = v elseif not bad then bad = name .. "." .. k end
        end -- unbekannte Felder fallen weg
    end
    return out, bad
end

-- Bereiche ----------------------------------------------------------------------------------------------------------------
local areas, areaOrder = {}, {}

local function toSet(list)
    if type(list) ~= "table" then return nil end
    local s = {}
    for k, v in pairs(list) do
        if type(k) == "number" then s[v] = true elseif v then s[k] = true end
    end
    return s
end

--- Bereich anmelden: def.defaults() -> vollstaendige Tabelle, def.validate(t) -> bereinigte Kopie (feldweise, optional
--- zweite Rueckgabe = erstes ungueltiges Feld) oder nil. Optional def.frames (Rahmen mit Eigenwert, Liste oder Menge) und
--- def.global (Felder, die immer "fuer alle" gelten).
function Schema.RegisterArea(name, def)
    assert(type(name) == "string" and name:match("^%a%w*$") and not RESERVED[name] and not areas[name],
        "LucidVials: Bereich fehlt, ist reserviert oder doppelt: " .. tostring(name))
    assert(type(def) == "table" and type(def.defaults) == "function" and type(def.validate) == "function",
        "LucidVials: Bereich braucht defaults und validate: " .. name)
    areas[name] = { defaults = def.defaults, validate = def.validate, migrate = def.migrate,
        frames = toSet(def.frames) or Schema.AREA_FRAMES[name], global = toSet(def.global) or {} }
    areaOrder[#areaOrder + 1] = name
end

function Schema.IsArea(name) return areas[name] ~= nil end

local function knownArea(name) return areas[name] ~= nil or Schema.CONTRACT_AREAS[name] == true end

--- darf der Rahmen fuer den Bereich einen Eigenwert haben?
local function frameAllowed(area, frameId)
    if not FRAME_SET[frameId] or not knownArea(area) then return false end
    local set = (areas[area] and areas[area].frames) or Schema.AREA_FRAMES[area]
    return set == nil or set[frameId] == true
end
Schema.FrameAllowed = frameAllowed

local function isGlobal(area, fieldName)
    local a = areas[area]
    return a ~= nil and a.global[fieldName] == true
end
Schema.IsGlobal = isGlobal

--- Bereich pruefen: bereinigte Tabelle (nie nil) und ggf. das erste ungueltige Feld
local function checkArea(name, v)
    local a = areas[name]
    if type(v) ~= "table" then return a.defaults(), "" end
    local ok, res, detail = pcall(a.validate, v)
    if not ok or type(res) ~= "table" then return a.defaults(), "" end
    return res, detail
end

-- Fluessigkeit ------------------------------------------------------------------------------------------------------------
-- Felder: "bool", "unit" (Zahl 0..1) oder "style" (Darstellung "edge" = Fluessigkeitskante, "piston" = Kolben-Kammer).
-- style/smooth/trail/fx/debuffs je Rahmen, slosh* global (Bewegungsphysik), regenPulse global (nur die eigene Mana-Roehre:
-- Impuls beim Einsetzen der Regeneration nach der 5-Sekunden-Regel, Standard aus).
-- Hotfix 1.1.3, global: regenCountdown (Ring am Ende der eigenen Mana-Roehre laeuft in 5 s voll, Standard aus), regenSeconds
-- (Sekundenzahl im Ring, Standard an), healStrength ("ghost": Staerke der Heil-Vorschau, Schema.HEAL_STRENGTH, 1 = bisherige Optik).
-- 5-Sekunden-Regel (1.2.0, alle global): regenCostOnly (Countdown/Impuls nur bei Zaubern mit Manakosten, Standard an), Anzeigen als
-- Mehrfachschalter regenRing (Ring wie bisher, Standard an), regenTint (Toenung der Mana-Roehre, aus), regenGlow (Strahlen = Glanz an
-- den Roehrenkanten, aus), regenTintMode (fade = einblenden | sweep = von links nach rechts fuellen, Standard fade), regenGleam
-- (kleiner Glanz zum Roehrenende, Standard an). Alle Anzeigen haengen am Hauptschalter regenCountdown.
-- healthColor (1.2.0, je Rahmen): Farbe der Lebens-Roehre. default = wie bisher (Spieler gruen, Ziel nach Reaktion), class = Spieler
-- in Klassenfarbe (NPC wie bisher gruen), classnpc = Spieler in Klassenfarbe, NPC nach Reaktion (nur Ziel/Ziel des Ziels)
Schema.HEALTH_COLORS = { default = true, class = true, classnpc = true }
Schema.STYLES = { edge = true, piston = true }
Schema.REGEN_TINT_MODES = { fade = true, sweep = true }
Schema.HEAL_STRENGTH = { min = 0.5, max = 2 }
local LIQUID_KEYS = { smooth = "bool", trail = "bool", slosh = "bool", sloshStrength = "unit", sloshDamping = "unit",
    style = "style", fx = "bool", debuffs = "bool", regenPulse = "bool", regenCountdown = "bool", regenSeconds = "bool",
    healStrength = "ghost", regenCostOnly = "bool", regenRing = "bool", regenTint = "bool", regenGlow = "bool", regenTintMode = "tintMode",
    regenGleam = "bool", healthColor = "hcolor" }

function Schema.LiquidDefaults()
    return { smooth = true, trail = true, slosh = true, sloshStrength = 0.6, sloshDamping = 0.4, style = "piston",
        fx = true, debuffs = true, regenPulse = false, regenCountdown = false, regenSeconds = true, healStrength = 1,
        regenCostOnly = true, regenRing = true, regenTint = false, regenGlow = false, regenTintMode = "fade", regenGleam = true,
        healthColor = "default" }
end

local function validLiquid(kind, v)
    if kind == "bool" then return type(v) == "boolean" end
    if kind == "style" then return type(v) == "string" and Schema.STYLES[v] == true end
    if kind == "hcolor" then return type(v) == "string" and Schema.HEALTH_COLORS[v] == true end
    if kind == "tintMode" then return type(v) == "string" and Schema.REGEN_TINT_MODES[v] == true end
    if kind == "ghost" then
        local H = Schema.HEAL_STRENGTH
        return type(v) == "number" and v == v and v >= H.min and v <= H.max
    end
    return type(v) == "number" and v == v and v >= 0 and v <= 1
end

--- Fluessigkeit feldweise pruefen: ungueltige Felder bekommen ihren Standard, unbekannte fallen weg
function Schema.ValidateLiquid(t)
    local out, bad = Schema.LiquidDefaults(), nil
    for k, v in pairs(t) do
        local kind = LIQUID_KEYS[k]
        if kind then
            if validLiquid(kind, v) then out[k] = v elseif not bad then bad = tostring(k) end
        end
    end
    return out, bad
end

Schema.RegisterArea("liquid", { defaults = Schema.LiquidDefaults, validate = Schema.ValidateLiquid,
    global = { "slosh", "sloshStrength", "sloshDamping", "regenPulse", "regenCountdown", "regenSeconds", "healStrength",
        "regenCostOnly", "regenRing", "regenTint", "regenGlow", "regenTintMode", "regenGleam" } })

-- Abschnitt ---------------------------------------------------------------------------------------------------------------
function Schema.Defaults()
    local out = { enabled = true, frames = { player = true, target = true, tot = true, focus = true, focustarget = true, pet = true,
        party = true, raidparty = false, raid = false },
        xp = true, altMana = true, combatGlow = false, auraSize = Schema.AURA_SIZE.default, party = (validateGroup("party", {})),
        raidparty = (validateGroup("raidparty", {})), raid = (validateGroup("raid", {})), deco = Schema.DecoDefaults() }
    for _, name in ipairs(areaOrder) do out[name] = areas[name].defaults() end
    return out
end

--- Eigenwerte pruefen: { [rahmen] = { [bereich] = block } } oder nil (leer), erstes ungueltiges Feld
local function validatePer(x)
    if type(x) ~= "table" then return nil, "per" end
    local per, bad = nil, nil
    for fid, blocks in pairs(x) do
        if FRAME_SET[fid] and type(blocks) == "table" then
            for area, block in pairs(blocks) do
                if type(area) == "string" and frameAllowed(area, fid) and type(block) == "table" then
                    local clean, detail
                    if areas[area] then clean, detail = checkArea(area, block) else clean = copy(block) end
                    clean[Schema.SHARED_ELEMENT] = nil -- xp gilt nur "fuer alle"
                    if detail and not bad then bad = "per." .. fid .. "." .. area .. (detail ~= "" and ("." .. detail) or "") end
                    per = per or {}
                    per[fid] = per[fid] or {}
                    per[fid][area] = clean
                end -- verbotener Rahmen (z. B. per.tot.portrait) oder unbekannter Bereich: verworfen
            end
        end
    end
    return per, bad
end

--- Abschnitt "unitframes" feldweise pruefen: vollstaendige bereinigte Kopie und das erste ungueltige Feld (nil = alles gut).
--- Nur ein Nicht-Table liefert nil, "type".
function Schema.Validate(v)
    if type(v) ~= "table" then return nil, "type" end
    local out, bad = Schema.Defaults(), nil
    local function mark(k) if not bad then bad = k end end
    for k, x in pairs(v) do
        if k == "enabled" or k == "xp" or k == "altMana" or k == "combatGlow" then -- xp: Erfahrungsleiste (XP.lua), altMana: Mana in Gestalt (AltMana.lua)
            if type(x) == "boolean" then out[k] = x else mark(k) end
        elseif k == "auraSize" then
            local R = Schema.AURA_SIZE
            if type(x) == "number" and x == x and x == math.floor(x) and x >= R.min and x <= R.max then out[k] = x else mark(k) end
        elseif k == "frames" then
            if type(x) ~= "table" then
                mark(k)
            else
                for fk, fv in pairs(x) do
                    if SWITCHES[fk] then
                        if type(fv) == "boolean" then out.frames[fk] = fv else mark(k .. "." .. tostring(fk)) end
                    end -- unbekannte Rahmen fallen weg
                end
            end
        elseif Schema.GROUP_LOOK[k] then
            local g, d = validateGroup(k, x)
            out[k] = g
            if d then mark(d) end
        elseif k == "deco" then
            local dc, d = validateDeco(x)
            out.deco = dc
            if d then mark(d) end
        elseif k == "per" then
            local per, d = validatePer(x)
            out.per = per
            if d then mark(d) end
        elseif type(k) == "string" and areas[k] then
            local clean, d = checkArea(k, x)
            out[k] = clean
            if d then mark(k .. (d ~= "" and ("." .. d) or "")) end
        elseif type(k) == "string" and Schema.CONTRACT_AREAS[k] and type(x) == "table" then
            out[k] = copy(x) -- Bereich ohne Anmeldung (Modul fehlt): unveraendert durchreichen
        end -- unbekannte Felder fallen weg
    end
    for _, name in ipairs(areaOrder) do
        local mig = areas[name].migrate
        if type(mig) == "function" and type(out[name]) == "table" then pcall(mig, out, v) end
    end
    return out, bad
end

--- wirksame Werte fuer einen Rahmen (frameId nil, "xp" oder unbekannt = "fuer alle"). Liefert c selbst, wenn der Rahmen
--- keine Eigenwerte hat, sonst eine flache Kopie mit den Bloecken des Rahmens (globale Felder aus "fuer alle").
function Schema.Resolve(c, frameId)
    if type(c) ~= "table" or not FRAME_SET[frameId] then return c end
    local own = type(c.per) == "table" and c.per[frameId] or nil
    if type(own) ~= "table" or next(own) == nil then return c end
    local r = {}
    for k, x in pairs(c) do r[k] = x end
    for area, block in pairs(own) do
        local merged = block
        local a = areas[area]
        local all = c[area]
        local shared = type(all) == "table" and all[Schema.SHARED_ELEMENT] or nil
        if type(all) == "table" and ((a and next(a.global) ~= nil) or shared ~= nil) then
            merged = {}
            for k, x in pairs(block) do merged[k] = x end
            if a then for f in pairs(a.global) do merged[f] = all[f] end end
            merged[Schema.SHARED_ELEMENT] = shared -- Element xp immer aus "fuer alle"
        end
        r[area] = merged
    end
    return r
end

local function splitPath(path)
    if type(path) ~= "string" or path == "" or path:find("^%.") or path:find("%.$") or path:find("%.%.") then return nil end
    local parts = {}
    for s in path:gmatch("[^%.]+") do parts[#parts + 1] = s end
    if #parts > 3 then return nil end
    return parts
end

--- Feld setzen auf einer Kopie von stored. path = "feld", "bereich.feld" oder "bereich.element.feld"; nur Skalare.
--- frameId nil = "fuer alle", sonst Eigenwert (nur wenn der Rahmen fuer den Bereich einen Eigenwert hat; keine globalen
--- Felder, kein Element "xp"). Liefert die bereinigte neue Fassung und den Bereich (oder nil), sonst nil.
function Schema.Apply(stored, path, value, frameId)
    local parts = splitPath(path)
    local tv = type(value)
    if not parts or not (tv == "boolean" or tv == "number" or tv == "string") then return nil end
    local area = parts[1]
    local cand = type(stored) == "table" and (Schema.Validate(stored)) or Schema.Defaults()
    local target, from = cand, 1
    if frameId ~= nil then
        if not areas[area] or #parts < 2 or not frameAllowed(area, frameId) or isGlobal(area, parts[2]) then return nil end
        if #parts == 3 and parts[2] == Schema.SHARED_ELEMENT then return nil end
        local own = cand.per and cand.per[frameId] and cand.per[frameId][area]
        if type(own) ~= "table" then return nil end -- kein Eigenwert: erst SetOverride
        target, from = own, 2
    elseif area == "per" or (#parts > 1 and not RESERVED[area] and not areas[area]) then
        return nil -- Eigenwerte nur ueber frameId; Bereich ohne Modul ist nicht pruefbar
    end
    local t = target
    for i = from, #parts - 1 do
        if type(t[parts[i]]) ~= "table" then t[parts[i]] = {} end
        t = t[parts[i]]
    end
    t[parts[#parts]] = value
    local clean = Schema.Validate(cand)
    if not clean then return nil end
    -- feldweise Pruefung: der gesetzte Wert muss die Bereinigung ueberstehen (sonst ungueltig oder unbekanntes Feld)
    local chk = clean
    if frameId ~= nil then chk = clean.per and clean.per[frameId] and clean.per[frameId][area] end
    for i = from, #parts do
        if type(chk) ~= "table" then return nil end
        chk = chk[parts[i]]
    end
    if chk ~= value then return nil end
    return clean, knownArea(area) and area or nil
end

--- Eigenwert eines Bereichs an (Kopie der "fuer alle"-Werte; ist er schon an, bleibt er) oder aus (Block geloescht).
--- Liefert die bereinigte neue Fassung oder nil (unbekannter Rahmen/Bereich, Rahmen ohne Eigenwert fuer den Bereich).
function Schema.Override(stored, frameId, area, on)
    if not areas[area] or not frameAllowed(area, frameId) then return nil end
    local cand = type(stored) == "table" and (Schema.Validate(stored)) or Schema.Defaults()
    local per = cand.per or {}
    if on then
        per[frameId] = per[frameId] or {}
        if type(per[frameId][area]) ~= "table" then
            local block = copy(cand[area])
            block[Schema.SHARED_ELEMENT] = nil -- xp gilt nur "fuer alle"
            per[frameId][area] = block
        end
    elseif per[frameId] then
        per[frameId][area] = nil
        if next(per[frameId]) == nil then per[frameId] = nil end
    end
    cand.per = next(per) ~= nil and per or nil
    return cand
end

--- hat der Rahmen fuer den Bereich einen Eigenwert?
function Schema.HasOverride(stored, frameId, area)
    if type(stored) ~= "table" or type(stored.per) ~= "table" or not frameAllowed(area, frameId) then return false end
    local own = stored.per[frameId]
    return type(own) == "table" and type(own[area]) == "table"
end
