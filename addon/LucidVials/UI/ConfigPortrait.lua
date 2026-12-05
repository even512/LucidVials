-- Reiter "Portrait" (Delta "Ausbau 1.1.0", E5, Seiten-ID "portrait", Reihenfolge 30): Stil der Portraits (statisch, lebendes Gemaelde,
-- im Kolben versunken, ggf. reagierendes Modell) und Staerke der Effekte, "fuer alle" oder je Rahmen (nur Spieler und Ziel, der
-- Rahmen-Waehler W.FrameScope kommt aus UI/ConfigWidgets.lua). Alle Werte gehen ueber Skin.Set (Pruefung, Profil, sofort anwenden);
-- die Vorschau steht in der Spalte rechts (UI/ConfigPreview.lua). Fasst keine Blizzard-Frames an; im Kampf bedienbar.
-- Hotfix 1.1.4: "Blickrichtung" mit je einer Auswahl fuer Spieler und Ziel (portrait.mirrorPlayer/mirrorTarget, globale Felder:
-- immer getrennt, unabhaengig vom Rahmen-Waehler; Standard = wie bisher), fuer alle Stile (auch statisch).
-- 1.2.4 (W1/W2): Abschnitt "Zier & Klassen-Wappen" unter dem Hinweis - Spieler-Zier (unitframes.deco.player) und je ein Haken
-- Klassen-Wappen fuer Spieler, Ziel und Fokus (deco.classBadge.<rahmen>); beides gilt immer "fuer alle" wie die Blickrichtung.
-- "class" (Klassen-Ornamente, 1.2.5) wird noch nicht angeboten; ein so gespeichertes Profil zeigt "Keine" (wirkt auch so).
local _, ns = ...
local Skin, Portrait = ns.UnitFrameSkin, ns.UnitPortrait
local Config, W = ns.Config, ns.Widgets
local L = ns.L
local C = W.COLORS

local Tab = {}
Config.Portrait = Tab

Tab.AREA = "portrait"
-- das Ziel des Ziels und das Fokus-Ziel bleiben immer statisch; Gruppe und Begleiter ohne Modell-Stile (Gemaelde)
Tab.FRAMES = { "player", "target", "focus", "pet", "party" }
Tab.LABEL = { static = "PORTRAIT_STYLE_STATIC", painting = "PORTRAIT_STYLE_PAINTING", submerged = "PORTRAIT_STYLE_SUBMERGED",
    model = "PORTRAIT_STYLE_MODEL", modelplain = "PORTRAIT_STYLE_MODELPLAIN", classicon = "PORTRAIT_STYLE_CLASSICON" }
Tab.DESC = { static = "UI_PORTRAIT_DESC_STATIC", painting = "UI_PORTRAIT_DESC_PAINTING", submerged = "UI_PORTRAIT_DESC_SUBMERGED",
    model = "UI_PORTRAIT_DESC_MODEL", modelplain = "UI_PORTRAIT_DESC_MODELPLAIN", classicon = "UI_PORTRAIT_DESC_CLASSICON" }

Tab.FACING_ROW = 46 -- Hoehe einer Zeile Blickrichtung (Beschriftung + Auswahl)

local function pctFmt(v) return ("%d %%"):format(v) end

-- Spieler-Zier: Auswahlwerte (ohne "class", kommt mit 1.2.5) und Rahmen mit Klassen-Wappen
Tab.DECO = { { value = "none", label = "UI_DECO_NONE" }, { value = "elite", label = "UI_DECO_ELITE" },
    { value = "rare", label = "UI_DECO_RARE" }, { value = "rareelite", label = "UI_DECO_RAREELITE" },
    { value = "boss", label = "UI_DECO_BOSS" } }
Tab.BADGE_FRAMES = { "player", "target", "focus" }
Tab.BADGE_X, Tab.BADGE_W = 300, 130 -- erster Haken, Abstand der Haken
--- Anzeige der Spieler-Zier: unbekannte bzw. noch nicht angebotene Werte ("class") wie "Keine"
function Tab.DecoValue(v)
    for _, o in ipairs(Tab.DECO) do if o.value == v then return v end end
    return "none"
end

-- Blickrichtung: Auswahlwerte <-> portrait.mirror
Tab.FACING = { { value = "normal", label = "UI_PORTRAIT_FACING_NORMAL", mirror = false },
    { value = "mirrored", label = "UI_PORTRAIT_FACING_MIRRORED", mirror = true },
    { value = "autoRight", label = "UI_PORTRAIT_FACING_AUTO_RIGHT", mirror = "right" },
    { value = "autoLeft", label = "UI_PORTRAIT_FACING_AUTO_LEFT", mirror = "left" } }
local FACING_OF = { [true] = "mirrored", right = "autoRight", left = "autoLeft" }
local function facingValue(mirror) return FACING_OF[mirror] or "normal" end
Tab.FacingValue = facingValue

local function setStatus(page, text, c)
    page.status:SetText(text or "")
    W.Color(page.status, c or C.muted)
end

--- Wert ueber die Profil-Pruefung setzen (Rahmen aus dem Waehler; nil = fuer alle), Anzeige nachziehen
local function set(page, path, value)
    if Skin.Set(path, value, page.scope:GetFrame()) then
        setStatus(page, "")
    else
        setStatus(page, L.FRAMES_VALUE_INVALID, C.warn)
    end
    Config.Refresh()
end

--- globales Feld (Blickrichtung): immer "fuer alle" gespeichert, gilt trotzdem nur fuer seinen Rahmen
local function setAll(page, path, value)
    if Skin.Set(path, value) then setStatus(page, "") else setStatus(page, L.FRAMES_VALUE_INVALID, C.warn) end
    Config.Refresh()
end

local FRAME_LABEL_KEY = { player = "UI_FRAMES_PLAYER", target = "UI_FRAMES_TARGET", focus = "UI_FRAMES_FOCUS", pet = "UI_FRAMES_PET" }

--- Auswahlliste: angemeldete Stile; ein gespeicherter, aber nicht angemeldeter Stil (z. B. Modell ohne Modul) bleibt sichtbar, gesperrt
local function styleOptions(current)
    local out, seen = {}, {}
    for _, key in ipairs(Portrait.StyleKeys()) do
        out[#out + 1] = { value = key, text = L[Tab.LABEL[key]] }
        seen[key] = true
    end
    if current and not seen[current] and Tab.LABEL[current] then
        out[#out + 1] = { value = current, text = L[Tab.LABEL[current]], disabled = true }
    end
    return out
end

local function signature(options)
    local keys = {}
    for _, o in ipairs(options) do keys[#keys + 1] = o.value .. (o.disabled and "!" or "") end
    return table.concat(keys, ",")
end

--- Modell gewaehlt, aber gerade im Rueckfall (z. B. fremde Einheit in einer Instanz): Zusatzzeile mit den betroffenen Rahmen
local FRAME_LABEL = { player = "UI_FRAMES_PLAYER", target = "UI_FRAMES_TARGET", focus = "UI_FRAMES_FOCUS", pet = "UI_FRAMES_PET",
    party = "UI_SCOPE_PARTY" }
local FALLBACK_NOTE = { model = "UI_PORTRAIT_MODEL_FALLBACK", modelplain = "UI_PORTRAIT_MODELPLAIN_FALLBACK" }

--- Rueckfall: "model" laeuft dann als Gemaelde, "modelplain" zeigt im eigenen Rahmen das statische Bild (Zustand still)
local function inFallback(id, style)
    if style == "modelplain" then
        local sk = Skin.Get(id)
        local s = sk and sk.pfx and sk.pfx.s and sk.pfx.s.model
        return Portrait.ActiveKey(id) == "modelplain" and s ~= nil and s.active == true and s.still == true
    end
    return Portrait.ActiveKey(id) == "painting"
end

function Tab.FallbackNote(style, frame)
    if not FALLBACK_NOTE[style] or not Portrait.GetStyle(style) then return "" end
    local list = {}
    for _, id in ipairs(Tab.FRAMES) do
        local ok, c = pcall(Skin.GetFrameConfig, id)
        local own = ok and type(c) == "table" and type(c.portrait) == "table" and c.portrait.style or nil
        if (frame == nil or frame == id) and own == style and inFallback(id, style) then
            list[#list + 1] = L[FRAME_LABEL[id]]
        end
    end
    if #list == 0 then return "" end
    return "\n" .. L[FALLBACK_NOTE[style]]:format(table.concat(list, ", "))
end

Config.RegisterPage("portrait", {
    label = "UI_TAB_PORTRAIT",
    order = 30,
    build = function(page)
        Tab.page = page
        page.scope = W.FrameScope(page, Tab.AREA, function() Config.Refresh() end, { frames = Tab.FRAMES })

        local h1 = W.Header(page, L.UI_PORTRAIT_HEAD_STYLE, 740)
        h1:SetPoint("TOPLEFT", 0, -66)
        local lbl = W.Text(page, "GameFontNormalSmall", C.muted)
        lbl:SetPoint("TOPLEFT", 4, -92)
        lbl:SetText(L.UI_PORTRAIT_STYLE)
        page.style = W.Dropdown(page, 260, function(v) set(page, "portrait.style", v) end)
        page.style:SetPoint("TOPLEFT", 4, -108)
        W.Tooltip(page.style, function() return L.UI_PORTRAIT_STYLE, L.UI_PORTRAIT_STYLE_TIP end)
        local fopts = {}
        for _, o in ipairs(Tab.FACING) do fopts[#fopts + 1] = { value = o.value, text = L[o.label] } end
        page.facing = {}
        local n = 0
        for _, id in ipairs(Tab.FRAMES) do
          local field = Portrait.MIRROR_FIELD[id]
          if field then -- Blickrichtung je Rahmen (nicht fuer die Gruppe); je Zeile zwei Auswahlen, Zeile 2 fuer Fokus/Begleiter
            n = n + 1
            local x = 300 + ((n - 1) % 2) * 200
            local y = -92 - math.floor((n - 1) / 2) * Tab.FACING_ROW
            local flbl = W.Text(page, "GameFontNormalSmall", C.muted)
            flbl:SetPoint("TOPLEFT", x, y)
            flbl:SetText(L.UI_PORTRAIT_FACING .. ": " .. L[FRAME_LABEL_KEY[id]])
            local dd = W.Dropdown(page, 180, function(v)
                for _, o in ipairs(Tab.FACING) do
                    if o.value == v then setAll(page, "portrait." .. field, o.mirror) end
                end
            end)
            dd:SetPoint("TOPLEFT", x, y - 16)
            dd:SetOptions(fopts)
            dd:SetDefault(function() return facingValue(W.DefaultValue("portrait." .. field)) end)
            W.Tooltip(dd, function() return L.UI_PORTRAIT_FACING, L.UI_PORTRAIT_FACING_TIP end)
            page.facing[id] = dd
          end
        end
        local dy = -math.floor((n - 1) / 2) * Tab.FACING_ROW -- weitere Zeilen Blickrichtung schieben den Rest nach unten
        page.desc = W.Text(page, "GameFontHighlightSmall", C.text)
        page.desc:SetPoint("TOPLEFT", 4, -140 + dy)
        page.desc:SetWidth(700)
        if page.desc.SetJustifyH then page.desc:SetJustifyH("LEFT") end

        page.intensity = W.Slider(page, L.UI_PORTRAIT_INTENSITY, 0, 100, 5, 340, pctFmt,
            function(v) set(page, "portrait.intensity", v / 100) end)
        page.intensity:SetPoint("TOPLEFT", 4, -196 + dy)
        W.Tooltip(page.intensity, function() return L.UI_PORTRAIT_INTENSITY, L.UI_PORTRAIT_INTENSITY_TIP end)
        -- Standardwerte aus den Schema-Defaults
        page.style:SetDefault("portrait.style")
        page.intensity:SetDefault("portrait.intensity", function(v) return math.floor(v * 100 + 0.5) end)

        page.status = W.Text(page, "GameFontNormalSmall", C.muted)
        page.status:SetPoint("TOPLEFT", 4, -246 + dy)
        page.status:SetWidth(700)
        if page.status.SetJustifyH then page.status:SetJustifyH("LEFT") end
        page.note = W.Text(page, "GameFontHighlightSmall", C.muted)
        page.note:SetPoint("TOPLEFT", 4, -274 + dy)
        page.note:SetWidth(700)
        if page.note.SetJustifyH then page.note:SetJustifyH("LEFT") end
        page.note:SetText(L.UI_PORTRAIT_NOTE)

        -- Zier & Klassen-Wappen (1.2.4): globale Felder, immer "fuer alle"
        local h2 = W.Header(page, L.UI_PORTRAIT_HEAD_DECO, 740)
        h2:SetPoint("TOPLEFT", 0, -318 + dy)
        W.Label(page, L.UI_DECO_PLAYER, 4, -344 + dy)
        page.decoPlayer = W.Dropdown(page, 260, function(v) setAll(page, "deco.player", v) end)
        page.decoPlayer:SetPoint("TOPLEFT", 4, -360 + dy)
        local dopts = {}
        for _, o in ipairs(Tab.DECO) do dopts[#dopts + 1] = { value = o.value, text = L[o.label] } end
        page.decoPlayer:SetOptions(dopts)
        page.decoPlayer:SetDefault("deco.player")
        W.Tooltip(page.decoPlayer, function() return L.UI_DECO_PLAYER, L.UI_DECO_PLAYER_TIP end)
        W.Label(page, L.UI_DECO_BADGE, Tab.BADGE_X, -344 + dy)
        page.badge = {}
        for i, id in ipairs(Tab.BADGE_FRAMES) do
            local cb = W.CheckAt(page, L[FRAME_LABEL_KEY[id]], L.UI_DECO_BADGE_TIP, Tab.BADGE_X + (i - 1) * Tab.BADGE_W, -360 + dy,
                function(v) setAll(page, "deco.classBadge." .. id, v) end, Tab.BADGE_W)
            cb:SetDefault("deco.classBadge." .. id)
            W.Tooltip(cb, function() return L.UI_DECO_BADGE .. ": " .. L[FRAME_LABEL_KEY[id]], L.UI_DECO_BADGE_TIP end)
            page.badge[id] = cb
        end
    end,
    refresh = function(page)
        local frame = page.scope:GetFrame()
        page.scope:Refresh()
        local cfg = Skin.GetConfig(frame)
        local pc = type(cfg) == "table" and type(cfg.portrait) == "table" and cfg.portrait or Portrait.Defaults()
        local options = styleOptions(pc.style)
        local sig = signature(options)
        if page.sig ~= sig then
            page.sig = sig
            page.style:SetOptions(options)
        end
        page.style:SetValue(pc.style)
        page.intensity:SetValue(math.floor(pc.intensity * 100 + 0.5))
        local all = Skin.GetConfig()
        local ap = type(all) == "table" and type(all.portrait) == "table" and all.portrait or Portrait.Defaults()
        for id, dd in pairs(page.facing) do dd:SetValue(facingValue(ap[Portrait.MIRROR_FIELD[id]])) end -- immer je Rahmen
        local deco = type(all) == "table" and type(all.deco) == "table" and all.deco or {}
        page.decoPlayer:SetValue(Tab.DecoValue(deco.player))
        local cbs = type(deco.classBadge) == "table" and deco.classBadge or {}
        for id, cb in pairs(page.badge) do cb:SetValue(cbs[id] == true) end
        local own = not page.scope:IsInherited()
        page.style:SetActive(own)
        page.intensity:SetActive(own and pc.style ~= "static")
        page.desc:SetText(L[Tab.DESC[pc.style] or Tab.DESC.static] .. Tab.FallbackNote(pc.style, frame))
    end,
    -- Fenster schliesst: ein laufender Portrait-Test (Vorschau-Spalte) endet
    onClose = function()
        pcall(Portrait.StopTest)
    end,
})
