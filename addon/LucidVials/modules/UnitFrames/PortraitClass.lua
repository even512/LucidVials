-- Portrait-Stil "classicon" ("Klassensymbol", Delta "Gruppe/Raid 1.2.0", Stufe 1): das Klassensymbol der Einheit in der runden
-- Kreismaske des Rings, angemeldet ueber Portrait.RegisterStyle (Schnittstelle im Kopf von Portrait.lua), nur Spieler und Ziel.
--
-- Quelle wie Blizzards eigener Portrait-Ersatz (UnitFramePortrait_Update, Mainline UnitFrame.lua): Atlas GetClassAtlas(klasse)
-- = "classicon-<KLASSE>" (SharedConstants.lua; fehlt die Funktion, dieselbe Formel). Fehlt der Atlas im Client
-- (C_Texture.GetAtlasInfo liefert nil), Rueckfall auf die Kreissymbole Interface/TargetingFrame/UI-Classes-Circles mit
-- CLASS_ICON_TCOORDS[klasse]; fehlt auch das, das normale Portrait.
-- Nur bei UnitIsHumanPlayer(einheit) (wie Blizzard; ohne die Funktion UnitIsPlayer) und lesbarer Klasse (UnitClassBase bzw.
-- UnitClass, Compat.Str: nicht secret, nicht leer). Sonst - NPCs, fremde Spieler mit verborgener Identitaet - das normale
-- Portrait per SetPortraitTexture in dieselbe runde Textur (P.base). Blizzards CVars ReplaceMyPlayerPortrait/
-- ReplaceOtherPlayerPortraits werden nicht gelesen: eigener Stil, Standard bleibt "static".
-- Aktualisierung ueber Portrait.lua: Refresh bei Zielwechsel (Skin.refreshUnit) und UNIT_PORTRAIT_UPDATE/UNIT_MODEL_CHANGED.
-- Glasglanz von Portrait.lua (Staerke = Regler), Tod entsaettigt (React "dead"). Mini-Vorschau: Einheit "player" (P.unit).
-- Secret-Regel: ein Atlasname wird nur aus einer lesbaren Klasse gebaut; nichts wird verglichen, was secret sein kann.
local _, ns = ...
local Compat = ns.Compat
local Portrait = ns.UnitPortrait
local U = Portrait.Util

local Class = {}
Portrait.ClassIcon = Class

Class.CIRCLES = "Interface\\TargetingFrame\\UI-Classes-Circles"
Class.stats = { icon = 0, circles = 0, portrait = 0 }

--- lesbarer Klassen-Dateiname ("WARRIOR") eines menschlichen Spielers oder nil
function Class.UnitClassFile(unit)
    local human = U.readFlag(_G.UnitIsHumanPlayer or _G.UnitIsPlayer, unit)
    if human ~= true then return nil end
    local c = Compat.Str(U.readFlag(_G.UnitClassBase, unit))
    if c then return c end
    if type(UnitClass) ~= "function" then return nil end
    local ok, _, file = pcall(UnitClass, unit)
    return ok and Compat.Str(file) or nil
end

local function atlasName(cls)
    local fn = _G.GetClassAtlas
    if type(fn) == "function" then
        local ok, a = pcall(fn, cls)
        if ok and Compat.Str(a) then return a end
    end
    return ("classicon-%s"):format(cls)
end

--- gibt es den Atlas? true/false; nil = nicht pruefbar (dann versuchen)
local function atlasKnown(name)
    local T = _G.C_Texture
    if not (T and type(T.GetAtlasInfo) == "function") then return nil end
    local ok, info = pcall(T.GetAtlasInfo, name)
    if not ok then return nil end
    return type(info) == "table"
end

--- Klassensymbol in tex; Ergebnis "icon"|"circles"|nil (nicht moeglich)
local function setIcon(tex, cls)
    local name = atlasName(cls)
    if atlasKnown(name) ~= false and type(tex.SetAtlas) == "function" and pcall(tex.SetAtlas, tex, name) then
        return "icon"
    end
    local tc = type(_G.CLASS_ICON_TCOORDS) == "table" and _G.CLASS_ICON_TCOORDS[cls] or nil
    if type(tc) == "table" and Compat.Num(tc[1]) and Compat.Num(tc[2]) and Compat.Num(tc[3]) and Compat.Num(tc[4]) then
        if pcall(tex.SetTexture, tex, Class.CIRCLES) then
            tex:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
            return "circles"
        end
    end
    return nil
end
Class.SetIcon = setIcon -- auch fuer das Klassen-Wappen am Ring (Deco.lua, 1.2.4 W2)

local function show(P)
    local s = P.s.classicon
    local tex = P.base
    tex:SetTexCoord(0, 1, 0, 1)
    local cls = Class.UnitClassFile(P.unit)
    local mode = cls and setIcon(tex, cls) or nil
    if not mode then -- (das Klassensymbol selbst hat keine Blickrichtung und bleibt ungespiegelt)
        tex:SetTexCoord(0, 1, 0, 1)
        if type(SetPortraitTexture) == "function" then pcall(SetPortraitTexture, tex, P.unit, true) end
        U.fullCoords(P, tex) -- NPC/verborgene Identitaet: echtes Portrait, die Blickrichtung des Rahmens gilt (1.2.3 H2)
        mode = "portrait"
    end
    Class.stats[mode] = Class.stats[mode] + 1
    s.mode, s.class = mode, cls
    U.call(tex, "Show")
end

function Class.Activate(P, cfg)
    P.s.classicon = P.s.classicon or {}
    P.cfg = cfg
    show(P)
end

function Class.Deactivate(P)
    -- die Textur gehoert auch den anderen Stilen: Atlas-/Raster-Ausschnitt und Entsaettigung zuruecknehmen
    P.base:SetTexCoord(0, 1, 0, 1)
    U.setDesaturated(P.base, false)
    local s = P.s.classicon
    if s then s.mode, s.class = nil, nil end
end

function Class.Configure(P, cfg)
    P.cfg = cfg
    local s = P.s.classicon
    if s and s.mode == "portrait" then U.fullCoords(P, P.base) end -- Blickrichtung umgeschaltet: Portrait-Bild spiegeln bzw. zurueck
end

function Class.Refresh(P)
    if P.s.classicon then show(P) end
end

function Class.React(P, what, arg)
    if what == "dead" then U.setDesaturated(P.base, arg == true) end
end

--- Zustand je Rahmen (Tests/Debug, nur lesen)
function Class.State(P) return P and P.s and P.s.classicon end

function Class.Debug()
    local Skin = ns.UnitFrameSkin
    local parts = {}
    for _, id in ipairs({ "player", "target" }) do
        local sk = Skin.Get(id)
        local s = sk and sk.pfx and sk.pfx.s and sk.pfx.s.classicon
        parts[#parts + 1] = ("%s=%s/%s"):format(id, tostring(s and s.mode or "-"), tostring(s and s.class or "-"))
    end
    ns.Print("frames.portrait.classicon %s icon=%d circles=%d portrait=%d", table.concat(parts, " "), Class.stats.icon,
        Class.stats.circles, Class.stats.portrait)
end

-- Reihenfolge in der Auswahl: hinten angehaengt, die bisherige Reihenfolge bleibt (Portrait.STYLE_ORDER gehoert Portrait.lua)
local inOrder = false
for _, k in ipairs(Portrait.STYLE_ORDER) do
    if k == "classicon" then inOrder = true end
end
if not inOrder then table.insert(Portrait.STYLE_ORDER, "classicon") end

Portrait.RegisterStyle("classicon", Class)
