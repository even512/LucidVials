-- Reiter "Schrift" (Delta "Ausbau 1.1.0", E3, Seite "font", Reihenfolge 50): je Textelement (Name, Stufe, Lebenswert, Ressourcenwert,
-- XP-Wert) Schrift, Groesse, Kontur und Schatten, oben der Rahmen-Waehler (W.FrameScope, Vertrag V2). Jede Zeile zeigt ein
-- Schriftmuster, gezeichnet mit derselben Funktion wie die echten Texte (ns.Fonts.Apply), also genau so, wie es im Rahmen aussieht.
-- Alle Werte gehen ueber Skin.Set("font.<element>.<feld>", wert, rahmen) (Pruefung, Profil, sofort anwenden). Bei einem Einzelrahmen
-- ohne Eigenwert sind die Regler grau und zeigen den geerbten Wert; der XP-Wert gilt nur unter "fuer alle".
-- Namen fremder Schriften (LibSharedMedia) gehen nur ueber W.Plain in Texte und Menues.
-- Der Grund der Muster folgt der Hintergrund-Wahl der Vorschau (dunkel / hell / Spielwelt mit Loch im Fensterhintergrund).
local _, ns = ...
local Skin, Fonts = ns.UnitFrameSkin, ns.Fonts
local Config, W = ns.Config, ns.Widgets
local L = ns.L
local C = W.COLORS

local Tab = {}
Config.Font = Tab

-- Zeilen: Element, Beschriftung (Locale-Schluessel), Beispieltext (Locale-Schluessel)
Tab.ROWS = {
    { "name", "UI_FONT_EL_NAME", "UI_FONT_SAMPLE_NAME" },
    { "level", "UI_FONT_EL_LEVEL", "UI_FONT_SAMPLE_LEVEL" },
    { "health", "UI_FONT_EL_HEALTH", "UI_FONT_SAMPLE_NUMBERS" },
    { "power", "UI_FONT_EL_POWER", "UI_FONT_SAMPLE_NUMBERS" },
    { "xp", "UI_FONT_EL_XP", "UI_FONT_SAMPLE_NUMBERS" },
}
Tab.ROW_H = 70
-- Schriftmuster-Feld je Zeile (Seitenkoordinaten) und sein Grund je Hintergrund-Wahl der Vorschau (Schrift bleibt in Originalfarbe;
-- "world" = kein Grund, der Fensterhintergrund hat dort ein Loch)
Tab.SAMPLE_X, Tab.SAMPLE_W, Tab.SAMPLE_H = 240, 500, 24
-- Gleiche Farben wie die Buehne der Vorschau (eine Quelle: ns.Preview.BACKGROUNDS im Kern); ohne Kern die gleichen Werte als Ersatz
local PREVIEW_BG = ns.Preview and ns.Preview.BACKGROUNDS
Tab.SAMPLE_BG = {
    dark = PREVIEW_BG and PREVIEW_BG.dark or { 0.045, 0.035, 0.03, 0.92 },
    light = PREVIEW_BG and PREVIEW_BG.light or { 1, 1, 1, 1 },
}
Tab.TOP = -64 -- unter dem Rahmen-Waehler (Hoehe 56)
-- Abschnitt "Namen in Gruppe & Raid" (1.2.0): je Rahmengruppe ein Block (Gruppe = Schrift des Rahmens "party" aus dem Bereich font, die
-- Kachel-Gruppen eigene Felder <gruppe>.nameFace/nameOutline/nameShadow/fontSize), dazu bei allen: Monochrom, Farbe, Ausrichtung, Laenge
Tab.GROUPS = {
    { key = "party", label = "UI_FONT_NAMES_PARTY", tile = false },
    { key = "raidparty", label = "UI_FONT_NAMES_RAIDPARTY", tile = true },
    { key = "raid", label = "UI_FONT_NAMES_RAID", tile = true },
}
Tab.BLOCK_H = 124
Tab.NAME_FONT_AUTO = 6 -- Reglerstellung ganz links = Auto (Kacheln: fontSize 0; Gruppe: font.name.size 0)
Tab.TILE_SIZE = { 7, 18 } -- Kachel-Schriftgroesse (Schema.TILE_RANGE.fontSize)
Tab.MAX_AUTO = 3 -- Reglerstellung ganz links = ohne Kuerzung (nameMax 0), sonst 4..24 Zeichen
Tab.SAMPLE_NAME = "UI_FONT_SAMPLE_GROUPNAME"

local function sectionTop(page) return page.sectionTop end
-- Regler: Stufe 5 steht fuer "Auto" (Groesse 0), darueber die Pixelgroesse
Tab.SIZE_AUTO_STEP = Fonts.SIZE.min - 1

local function setStatus(page, text, c)
    page.status:SetText(text or "")
    W.Color(page.status, c or C.muted)
end

local function outlineText(key)
    return ({ none = L.UI_FONT_OUTLINE_NONE, thin = L.UI_FONT_OUTLINE_THIN, thick = L.UI_FONT_OUTLINE_THICK })[key]
end

local function sizeText(v)
    if v <= Tab.SIZE_AUTO_STEP then return L.UI_FONT_SIZE_AUTO end
    return L.UI_FONT_SIZE_PX:format(v)
end

--- Rahmen, auf den sich die Zeile bezieht: der Wahl des Waehlers; der XP-Wert gilt nur "fuer alle"
local function targetFrame(page, element)
    if element == "xp" then return nil end
    return page.scope:GetFrame()
end

--- Wert ueber die Profil-Pruefung setzen, Anzeige nachziehen
local function set(page, element, field, value)
    if Skin.Set("font." .. element .. "." .. field, value, targetFrame(page, element)) then
        setStatus(page, "")
    else
        setStatus(page, L.UI_FONT_INVALID, C.warn)
    end
    Config.Refresh()
end

--- Wert einer Rahmengruppe schreiben: Kachel-/Namensfelder liegen in der Gruppe, Schrift der klassischen Gruppe im Bereich font (Rahmen
--- "party", Eigenwert wird bei Bedarf angelegt)
local function setGroup(page, g, field, value)
    local ok
    local f = g.fontField and g.fontField[field] or field
    if g.fontField and not g.tile then
        if not Skin.HasOverride("party", "font") then Skin.SetOverride("party", "font", true) end
        ok = Skin.Set("font.name." .. f, value, "party")
    else
        ok = Skin.Set(g.key .. "." .. f, value)
    end
    if ok then setStatus(page, "") else setStatus(page, L.UI_FONT_INVALID, C.warn) end
    page.gridToggle.set(true) -- die Vorschau zeigt jetzt Gruppe & Raid
    Config.Refresh()
end

local function nameSizeText(v)
    if v <= Tab.NAME_FONT_AUTO then return L.UI_FONT_SIZE_AUTO end
    return L.UI_FONT_SIZE_PX:format(v)
end
local function maxText(v)
    if v <= Tab.MAX_AUTO then return L.UI_FONT_MAX_OFF end
    return L.UI_FONT_MAX_CHARS:format(v)
end

local function buildBlock(page, i, g)
    local y = page.sectionTop - 56 - (i - 1) * Tab.BLOCK_H
    local b = { g = g, y = y }
    b.title = W.Text(page, "GameFontNormal", C.accent)
    b.title:SetPoint("TOPLEFT", 0, y - 3)
    b.title:SetText(L[g.label])
    b.box = CreateFrame("Frame", nil, page)
    b.box:SetSize(Tab.SAMPLE_W, Tab.SAMPLE_H)
    b.box:SetPoint("TOPLEFT", Tab.SAMPLE_X, y)
    b.bg = W.Fill(b.box, Tab.SAMPLE_BG.dark)
    W.Border(b.box)
    b.sample = W.Text(b.box, "GameFontHighlight", Skin.NAME.color)
    b.sample:SetPoint("LEFT", b.box, "LEFT", 10, 0)
    b.sample:SetPoint("RIGHT", b.box, "RIGHT", -10, 0)
    if b.sample.SetWordWrap then b.sample:SetWordWrap(false) end

    local fieldNames = g.tile and { face = "nameFace", outline = "nameOutline", shadow = "nameShadow", size = "fontSize" }
        or { face = "face", outline = "outline", shadow = "shadow", size = "size" }
    g.fontField = fieldNames
    local function put(field, value) setGroup(page, g, field, value) end
    local function fontPath(field) return g.tile and (g.key .. "." .. fieldNames[field]) or ("font.name." .. fieldNames[field]) end

    b.face = W.Dropdown(page, 220, function(v) put("face", v) end)
    b.face:SetPoint("TOPLEFT", 0, y - 28)
    W.Tooltip(b.face, function() return L[g.label], L.UI_FONT_FACE_TIP end)
    b.outline = W.Dropdown(page, 110, function(v) put("outline", v) end)
    b.outline:SetPoint("TOPLEFT", 240, y - 28)
    local opts = {}
    for _, key in ipairs(Fonts.OUTLINES) do opts[#opts + 1] = { value = key, text = outlineText(key) } end
    b.outline:SetOptions(opts)
    W.Tooltip(b.outline, function() return L[g.label], L.UI_FONT_OUTLINE_TIP end)
    b.shadow = W.Check(page, L.UI_FONT_SHADOW, function(v) put("shadow", v) end)
    b.shadow:SetPoint("TOPLEFT", 366, y - 28)
    W.Tooltip(b.shadow, function() return L.UI_FONT_SHADOW, L.UI_FONT_SHADOW_TIP end)
    local lo, hi = Tab.NAME_FONT_AUTO, g.tile and Tab.TILE_SIZE[2] or Fonts.SIZE.max
    b.size = W.Slider(page, L.UI_FONT_SIZE, lo, hi, 1, 250, nameSizeText, function(v)
        if g.tile then put("size", v <= lo and 0 or math.max(v, Tab.TILE_SIZE[1])) else put("size", v <= lo and 0 or v) end
    end)
    b.size:SetPoint("TOPLEFT", 490, y - 24)
    W.Tooltip(b.size, function() return L.UI_FONT_SIZE, L.UI_FONT_SIZE_TIP end)

    b.mono = W.Check(page, L.UI_FONT_MONO, function(v) setGroup(page, { key = g.key, tile = true }, "nameMono", v) end)
    b.mono:SetPoint("TOPLEFT", 0, y - 66)
    W.Tooltip(b.mono, function() return L.UI_FONT_MONO, L.UI_FONT_MONO_TIP end)
    b.color = W.Dropdown(page, 130, function(v) setGroup(page, { key = g.key, tile = true }, "nameColor", v) end)
    b.color:SetPoint("TOPLEFT", 130, y - 62)
    b.color:SetOptions({ { value = "default", text = L.UI_FONT_COLOR_DEFAULT }, { value = "white", text = L.UI_FONT_COLOR_WHITE },
        { value = "class", text = L.UI_FONT_COLOR_CLASS } })
    W.Tooltip(b.color, function() return L.UI_FONT_COLOR, L.UI_FONT_COLOR_TIP end)
    b.align = W.Dropdown(page, 100, function(v) setGroup(page, { key = g.key, tile = true }, "nameAlign", v) end)
    b.align:SetPoint("TOPLEFT", 280, y - 62)
    b.align:SetOptions({ { value = "left", text = L.UI_FONT_ALIGN_LEFT }, { value = "center", text = L.UI_FONT_ALIGN_CENTER },
        { value = "right", text = L.UI_FONT_ALIGN_RIGHT } })
    W.Tooltip(b.align, function() return L.UI_FONT_ALIGN, L.UI_FONT_ALIGN_TIP end)
    local R = ns.UnitFrameSchema.NAME_MAX
    b.max = W.Slider(page, L.UI_FONT_MAX, Tab.MAX_AUTO, R[2], 1, 250, maxText, function(v)
        setGroup(page, { key = g.key, tile = true }, "nameMax", v <= Tab.MAX_AUTO and 0 or math.max(v, R[1]))
    end)
    b.max:SetPoint("TOPLEFT", 400, y - 58)
    W.Tooltip(b.max, function() return L.UI_FONT_MAX, L.UI_FONT_MAX_TIP end)

    -- Standardwerte (Marken, Rechtsklick-Reset) aus den Schema-Defaults
    b.face:SetDefault(fontPath("face"))
    b.outline:SetDefault(fontPath("outline"))
    b.shadow:SetDefault(fontPath("shadow"))
    if g.tile then
        b.size:SetDefault(g.key .. ".fontSize", function(v) return v == 0 and lo or v end)
    else
        b.size:SetDefault("font.name.size", function(v) return v == 0 and lo or v end)
    end
    b.mono:SetDefault(g.key .. ".nameMono")
    b.color:SetDefault(g.key .. ".nameColor")
    b.align:SetDefault(g.key .. ".nameAlign")
    b.max:SetDefault(g.key .. ".nameMax", function(v) return v == 0 and Tab.MAX_AUTO or v end)
    return b
end

--- Beispielname eines Blocks: Schrift wie die echten Namen, Farbe/Ausrichtung/Kuerzung nach den Einstellungen
local function refreshBlock(page, b)
    local g = b.g
    local cfg = Skin.GetConfig()[g.key]
    cfg = type(cfg) == "table" and cfg or {}
    local face, outline, shadow, size
    if g.tile then
        face, outline, shadow, size = cfg.nameFace or Fonts.DEFAULT, cfg.nameOutline or "none", cfg.nameShadow ~= false, cfg.fontSize or 0
    else
        local spec = Fonts.Spec("name", "party")
        face, outline, shadow, size = spec.face, spec.outline, spec.shadow, spec.size
    end
    local known = Fonts.IsKnown(face)
    b.face.placeholder = (not known) and W.Plain(L.UI_FONT_MISSING:format(face)) or nil
    b.face:SetValue(face)
    b.outline:SetValue(outline)
    b.shadow:SetValue(shadow)
    b.size:SetValue(size == 0 and Tab.NAME_FONT_AUTO or size)
    b.mono:SetValue(cfg.nameMono == true)
    b.color:SetValue(cfg.nameColor or "default")
    b.align:SetValue(cfg.nameAlign or "left")
    b.max:SetValue((cfg.nameMax or 0) == 0 and Tab.MAX_AUTO or cfg.nameMax)
    -- Beispiel
    local px = size == 0 and 11 or size
    Fonts.ApplySpec(b.sample, { face = face, outline = outline, shadow = shadow, mono = cfg.nameMono == true }, px)
    local just = ({ left = "LEFT", center = "CENTER", right = "RIGHT" })[cfg.nameAlign or "left"]
    if b.sample.SetJustifyH then b.sample:SetJustifyH(just) end
    b.sample:SetText(Skin.ShortenName(L[Tab.SAMPLE_NAME], (cfg.nameMax or 0) > 0 and cfg.nameMax or nil))
    local r, gg, bb
    if cfg.nameColor == "white" then
        r, gg, bb = 1, 1, 1
    elseif cfg.nameColor == "class" then
        local t = Skin.ClassTint("player")
        if t then r, gg, bb = t.color[1], t.color[2], t.color[3] end
    end
    if not r then
        local c = g.tile and ns.UnitFrameRaid and ns.UnitFrameRaid.COLORS and ns.UnitFrameRaid.COLORS.name or Skin.NAME.color
        r, gg, bb = c[1], c[2], c[3]
    end
    W.Color(b.sample, { r, gg, bb })
end

local function buildRow(page, i, def)
    local element, labelKey, sampleKey = def[1], def[2], def[3]
    local y = Tab.TOP - (i - 1) * Tab.ROW_H
    local row = { element = element }

    row.title = W.Text(page, "GameFontNormal", C.accent)
    row.title:SetPoint("TOPLEFT", 0, y - 3)
    row.title:SetText(L[labelKey])

    -- Schriftmuster auf dem Grund der Vorschau-Wahl (dunkel / hell / Spielwelt = durchsichtig, Loch im Fensterhintergrund)
    row.sampleBox = CreateFrame("Frame", nil, page)
    row.sampleBox:SetSize(Tab.SAMPLE_W, Tab.SAMPLE_H)
    row.sampleBox:SetPoint("TOPLEFT", Tab.SAMPLE_X, y)
    row.sampleBg = W.Fill(row.sampleBox, Tab.SAMPLE_BG.dark)
    W.Border(row.sampleBox)
    row.sample = W.Text(row.sampleBox, "GameFontHighlight", Skin.NAME.color)
    row.sample:SetPoint("LEFT", 10, 0)
    row.sample:SetText(L[sampleKey])

    row.face = W.Dropdown(page, 220, function(v) set(page, element, "face", v) end)
    row.face:SetPoint("TOPLEFT", 0, y - 28)
    W.Tooltip(row.face, function() return L[labelKey], L.UI_FONT_FACE_TIP end)

    row.outline = W.Dropdown(page, 110, function(v) set(page, element, "outline", v) end)
    row.outline:SetPoint("TOPLEFT", 240, y - 28)
    local opts = {}
    for _, key in ipairs(Fonts.OUTLINES) do opts[#opts + 1] = { value = key, text = outlineText(key) } end
    row.outline:SetOptions(opts)
    W.Tooltip(row.outline, function() return L[labelKey], L.UI_FONT_OUTLINE_TIP end)

    row.shadow = W.Check(page, L.UI_FONT_SHADOW, function(v) set(page, element, "shadow", v) end)
    row.shadow:SetPoint("TOPLEFT", 366, y - 28)
    W.Tooltip(row.shadow, function() return L.UI_FONT_SHADOW, L.UI_FONT_SHADOW_TIP end)

    row.size = W.Slider(page, L.UI_FONT_SIZE, Tab.SIZE_AUTO_STEP, Fonts.SIZE.max, 1, 250, sizeText, function(v)
        set(page, element, "size", v <= Tab.SIZE_AUTO_STEP and 0 or v)
    end)
    row.size:SetPoint("TOPLEFT", 490, y - 24)
    W.Tooltip(row.size, function() return L.UI_FONT_SIZE, L.UI_FONT_SIZE_TIP end)
    -- Standardwerte aus den Schema-Defaults; Groesse 0 = Auto liegt am linken Ende (Stufe SIZE_AUTO_STEP)
    row.face:SetDefault("font." .. element .. ".face")
    row.outline:SetDefault("font." .. element .. ".outline")
    row.shadow:SetDefault("font." .. element .. ".shadow")
    row.size:SetDefault("font." .. element .. ".size", function(v) return v == 0 and Tab.SIZE_AUTO_STEP or v end)
    return row
end

--- Schriftliste in die Auswahl der Zeilen schreiben (nur, wenn sich die Liste geaendert hat, z. B. ein LSM-Addon dazukam)
local function syncList(page, list)
    if page.listRef == list then return end
    page.listRef = list
    local opts = {}
    for _, f in ipairs(list) do opts[#opts + 1] = { value = f.name, text = W.Plain(f.name) } end
    for _, row in ipairs(page.rows) do row.face:SetOptions(opts) end
end

--- Grund der Schriftmuster nach der Hintergrund-Wahl der Vorschau
local function paintSamples(page, mode)
    local c = Tab.SAMPLE_BG[mode]
    local all = {}
    for _, row in ipairs(page.rows or {}) do all[#all + 1] = row.sampleBg end
    for _, b in ipairs(page.blocks or {}) do all[#all + 1] = b.bg end
    for _, bg in ipairs(all) do
        if c then
            bg:SetColorTexture(c[1], c[2], c[3], c[4])
            bg:Show()
        else
            bg:Hide()
        end
    end
    page.sampleMode = mode
end
Tab.PaintSamples = paintSamples

local function refreshRow(page, row, frame, editable)
    local element = row.element
    local spec = Fonts.Spec(element, element == "xp" and "xp" or frame)
    local known = Fonts.IsKnown(spec.face)
    row.face.placeholder = (not known) and W.Plain(L.UI_FONT_MISSING:format(spec.face)) or nil
    row.face:SetValue(spec.face)
    row.outline:SetValue(spec.outline)
    row.shadow:SetValue(spec.shadow)
    row.size:SetValue(spec.size == 0 and Tab.SIZE_AUTO_STEP or spec.size)
    row.face:SetActive(editable)
    row.outline:SetActive(editable)
    row.shadow:SetActive(editable)
    row.size:SetActive(editable)
    -- Muster: dieselbe Funktion wie die echten Texte (Auto-Groesse: heutige Groesse des Rahmens)
    Fonts.Apply(row.sample, element, element == "xp" and "xp" or frame, Fonts.AUTO_SIZE[element])
    local c = Skin.NAME.color
    W.Color(row.sample, editable and c or { c[1] * 0.7, c[2] * 0.7, c[3] * 0.7 })
end

Config.RegisterPage("font", {
    label = "UI_TAB_FONT",
    order = 50,
    height = 1060,
    build = function(page)
        Tab.page = page
        page.scope = W.FrameScope(page, "font", function() Config.Refresh() end)
        if type(page.scope.SetPoint) == "function" then page.scope:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0) end
        page.rows = {}
        for i, def in ipairs(Tab.ROWS) do
            page.rows[i] = buildRow(page, i, def)
        end
        local yEnd = Tab.TOP - #Tab.ROWS * Tab.ROW_H
        -- Abschnitt "Namen in Gruppe & Raid" unter den Hinweisen
        page.sectionTop = yEnd - 100
        page.names = W.Header(page, L.UI_FONT_NAMES_HEAD, 740)
        page.names:SetPoint("TOPLEFT", 0, page.sectionTop)
        page.gridCheck = W.Check(page, L.UI_FONT_GRIDPREVIEW, function(v)
            Config.PreviewPanel.fontGrid = v == true
            Config.Refresh()
        end)
        page.gridCheck:SetPoint("TOPLEFT", 0, page.sectionTop - 24)
        page.gridCheck.noDefault = true -- reiner Anzeige-Schalter der Vorschau, kein Profilwert
        W.Tooltip(page.gridCheck, function() return L.UI_FONT_GRIDPREVIEW, L.UI_FONT_GRIDPREVIEW_TIP end)
        page.gridToggle = { set = function(on)
            if Config.PreviewPanel.fontGrid ~= on then
                Config.PreviewPanel.fontGrid = on
            end
        end }
        page.blocks = {}
        for i, g in ipairs(Tab.GROUPS) do page.blocks[i] = buildBlock(page, i, g) end
        page.note = W.Text(page, "GameFontHighlightSmall", C.muted)
        page.note:SetPoint("TOPLEFT", 4, yEnd - 2)
        page.note:SetWidth(730)
        if page.note.SetJustifyH then page.note:SetJustifyH("LEFT") end
        page.note:SetText(L.UI_FONT_HINT)
        page.xpNote = W.Text(page, "GameFontNormalSmall", C.warn)
        page.xpNote:SetPoint("TOPLEFT", 4, yEnd - 40)
        page.xpNote:SetWidth(730)
        if page.xpNote.SetJustifyH then page.xpNote:SetJustifyH("LEFT") end
        page.status = W.Text(page, "GameFontNormalSmall", C.muted)
        page.status:SetPoint("TOPLEFT", 4, yEnd - 60)
        page.status:SetWidth(730)
        if page.status.SetJustifyH then page.status:SetJustifyH("LEFT") end
    end,
    refresh = function(page)
        local scope = page.scope
        if type(scope.Refresh) == "function" then scope:Refresh() end
        local frame = scope:GetFrame()
        local inherited = frame ~= nil and scope:IsInherited()
        syncList(page, Fonts.List())
        for _, row in ipairs(page.rows) do
            local editable
            if row.element == "xp" then editable = frame == nil else editable = not inherited end
            refreshRow(page, row, frame, editable)
        end
        page.xpNote:SetText(frame ~= nil and L.UI_FONT_XP_ALL_ONLY or "")
        page.gridCheck:SetValue(Config.PreviewPanel.fontGrid == true)
        for _, b in ipairs(page.blocks) do refreshBlock(page, b) end
        paintSamples(page, Config.PreviewBackground())
    end,
    -- Hintergrund-Wahl der Vorschau: Grund der Muster sofort umstellen
    background = function(page, mode) paintSamples(page, mode) end,
    -- "Spielwelt": die Musterfelder sind Loecher bis in die Spielwelt
    holes = function(page)
        local out = {}
        for i = 1, #(page.rows or {}) do
            out[#out + 1] = { Tab.SAMPLE_X, -(Tab.TOP - (i - 1) * Tab.ROW_H), Tab.SAMPLE_W, Tab.SAMPLE_H }
        end
        for _, b in ipairs(page.blocks or {}) do out[#out + 1] = { Tab.SAMPLE_X, -b.y, Tab.SAMPLE_W, Tab.SAMPLE_H } end
        return out
    end,
})
