-- Reiter "Gruppe & Raid" (Delta "Gruppe/Raid 1.2.0", Oberflaeche): je Rahmengruppe ein Block mit Schalter (frames.<gruppe>),
-- Optik (<gruppe>.look: full|lite|static) und dem Hinweis auf eine Sperre je Rahmengruppe (Skin.Conflict(<gruppe>)):
-- Gruppe klassisch (Party.lua), Gruppe im Schlachtzugstil und Schlachtzug (Raid.lua). Darunter ein Hinweis auf Blizzards
-- Bearbeitungsmodus und Test-Knoepfe (/vials test gruppe, /vials test raid). Die Vorschau-Spalte zeigt auf diesem Reiter das
-- Mini-Raster aus Raid.Preview (UI/ConfigPreview.lua). Die Bausteine der Stufe 2 (vorher im Reiter Allgemein) leben hier weiter;
-- die Felder der klassischen Gruppe heissen wie bisher page.party, page.partyLook, page.partyNote.
-- Alle Werte gehen ueber Skin.Set (Pruefung, Profil, sofort anwenden); fasst keine Blizzard-Frames an, im Kampf bedienbar.
local _, ns = ...
local Skin = ns.UnitFrameSkin
local Config, W = ns.Config, ns.Widgets
local L = ns.L
local C = W.COLORS

local Group = {}
ns.ConfigGroup = Group
Config.Group = Group

Group.LOOKS = { "full", "lite", "static" }
Group.LOOK_TEXT = { full = "UI_LOOK_FULL", lite = "UI_LOOK_LITE", static = "UI_LOOK_STATIC" }
Group.HEIGHT = 82 -- Hoehe eines Blocks (Ueberschrift bis Hinweis)
-- Zier der klassischen Gruppe (Anhang R3): je ein Schalter (party.<teil>), Reihe unter dem Hinweis, nur im Block "party"
Group.PARTY_PARTS = { { "role", "UI_PARTY_ROLE", "UI_PARTY_ROLE_TIP" }, { "gem", "UI_PARTY_GEM", "UI_PARTY_GEM_TIP" },
    { "level", "UI_PARTY_LEVEL", "UI_PARTY_LEVEL_TIP" }, { "auras", "UI_PARTY_AURAS", "UI_PARTY_AURAS_TIP" } }
Group.PARTS_HEIGHT = 28 + 52 -- Reihe der Zier-Schalter plus der Schieber fuer die Groesse der Rollen-Plakette
-- Kachel-Felder der Compact-Gruppen (raidparty, raid; Schema.TILE_DEFAULT): Auswahllisten (Feld, Beschriftung, Tooltip, Werte).
-- Die Form "hochkant" (Feld shape) wird vorerst nicht angeboten: kommt mit 1.3.0 ueberarbeitet (Raid.VERTICAL_ENABLED); ein
-- gespeicherter Wert faellt auf "liegend" zurueck.
Group.TILE_CHOICES = {
    { "power", "UI_TILE_POWER", "UI_TILE_POWER_TIP", { { "none", "UI_TILE_POWER_NONE" }, { "healer", "UI_TILE_POWER_HEALER" },
        { "all", "UI_TILE_POWER_ALL" } } },
    { "color", "UI_TILE_COLOR", "UI_TILE_COLOR_TIP", { { "green", "UI_TILE_COLOR_GREEN" }, { "class", "UI_TILE_COLOR_CLASS" } } },
}
Group.TILE_ROW_H = 28 -- Zeile mit zwei Bedienelementen
Group.TILE_FONT_H = 48 -- Zeile mit dem Schriftgroessen-Regler
Group.FONT_AUTO = 6 -- Reglerstellung ganz links = "Auto" (Schema: fontSize 0)
Group.ANIM_EVERY = { { 1, "UI_ANIM_EVERY_1" }, { 2, "UI_ANIM_EVERY_2" }, { 3, "UI_ANIM_EVERY_3" } }
Group.ROLE_PCT = { 50, 120, 5 } -- Schieber Rollen-Plakette in Prozent (Schema: roleSize 0.5..1.2): von, bis, Schritt
-- Treffer-/Heil-Effekte (Delta Effekte Gruppe & Raid) und Schadensspur: eine Zeile mit drei Schaltern am Ende jedes Blocks (<gruppe>.hitFx/.healFx)
Group.FX_HEIGHT = 30
Group.FX_CHECKS = { { "hitFx", "UI_GROUP_HITFX", "UI_GROUP_HITFX_TIP" }, { "healFx", "UI_GROUP_HEALFX", "UI_GROUP_HEALFX_TIP" },
    { "trailFx", "UI_GROUP_TRAILFX", "UI_GROUP_TRAILFX_TIP" } } -- trailFx: die kurze Schadensspur, getrennt von den Treffer-Effekten
-- Heiler-Spur (Delta 1.2.2): Zeile mit Schalter (<gruppe>.healerTrail) und Regler Haltezeit (<gruppe>.healerTrailHold, 1..5 s) unter den Effekt-Schaltern
Group.HEAL_HEIGHT = 48
Group.HEAL_HOLD = { 1, 5, 1 }
-- Lebenstext (Delta 1.2.3 H5): Zeile mit Auswahlliste (<gruppe>.healthText) am Ende jedes Blocks
Group.TEXT_HEIGHT = 30
Group.HEALTH_CHOICES = { { "blizzard", "UI_GROUP_HEALTHTEXT_BLIZZARD" }, { "off", "UI_GROUP_HEALTHTEXT_OFF" },
    { "percent", "UI_GROUP_HEALTHTEXT_PERCENT" }, { "value", "UI_GROUP_HEALTHTEXT_VALUE" }, { "missing", "UI_GROUP_HEALTHTEXT_MISSING" } }
-- Fuellhoehe der Kacheln (Anhang A Heiler-Spur-Delta): Auswahlliste <gruppe>.fillHeight in einer eigenen Zeile unter dem Kolben
Group.FILL_CHOICE = { "fillHeight", "UI_TILE_FILL", "UI_TILE_FILL_TIP", { { "air", "UI_TILE_FILL_AIR" }, { "thin", "UI_TILE_FILL_THIN" },
    { "full", "UI_TILE_FILL_FULL" } } }
Group.TILE_HEIGHT = 82 + 3 * Group.TILE_ROW_H + 2 * Group.TILE_FONT_H -- Zeile Kolben an/aus und Breite, Zeile Fuellhoehe
Group.PISTON_PCT = { 25, 100, 5 } -- Breite des Kolbens in Prozent der vollen Kolbenbreite (Schema pistonSize 0.25..1)
-- Rahmengruppen in Reihenfolge: Schluessel (Feldnamen page.<key>, page.<key>Look, page.<key>Note) und Texte
Group.BLOCKS = {
    { key = "party", head = "UI_GROUP_HEAD_PARTY", enable = "UI_PARTY_ENABLE", tip = "UI_PARTY_ENABLE_TIP",
        lookTip = "UI_PARTY_LOOK_TIP", blocked = "UI_PARTY_BLOCKED", default = "full" },
    { key = "raidparty", head = "UI_GROUP_HEAD_RAIDPARTY", enable = "UI_RAIDPARTY_ENABLE", tip = "UI_RAIDPARTY_ENABLE_TIP",
        lookTip = "UI_RAID_LOOK_TIP", blocked = "UI_RAIDPARTY_BLOCKED", default = "lite" },
    { key = "raid", head = "UI_GROUP_HEAD_RAID", enable = "UI_RAID_ENABLE", tip = "UI_RAID_ENABLE_TIP",
        lookTip = "UI_RAID_LOOK_TIP", blocked = "UI_RAID_BLOCKED", default = "lite" },
}

local function set(page, path, value)
    local ok = Skin.Set(path, value)
    if page.status then
        if ok then
            page.status:SetText("")
        else
            page.status:SetText(L.FRAMES_VALUE_INVALID)
            W.Color(page.status, C.warn)
        end
    end
    Config.Refresh()
end

function Group.IsTile(key) return key == "raidparty" or key == "raid" end

local function fontToUi(v) return (type(v) ~= "number" or v < 7) and Group.FONT_AUTO or v end
local function roleToUi(v) return type(v) == "number" and math.floor(v * 100 + 0.5) or 80 end
local function rolePct(v) return ("%d %%"):format(v) end
local function fontFmt(v) return v < 7 and L.UI_TILE_FONT_AUTO or ("%d pt"):format(v) end

--- Kachel-Felder einer Compact-Gruppe (Form, Ressource, Farbe, Rolle, Schriftgroesse) ab y bauen
local function buildTile(page, key, y)
    for i, def in ipairs(Group.TILE_CHOICES) do
        local field, labelKey, tipKey, values = def[1], def[2], def[3], def[4]
        local x, yy = i == 1 and 4 or 370, y - 84
        W.Label(page, L[labelKey], x, yy - 8)
        local dd = W.Dropdown(page, 200, function(v) set(page, key .. "." .. field, v) end)
        dd:SetPoint("TOPLEFT", x + 100, yy)
        local options = {}
        for _, v in ipairs(values) do options[#options + 1] = { value = v[1], text = L[v[2]] } end
        dd:SetOptions(options)
        dd:SetDefault(key .. "." .. field)
        W.Tooltip(dd, function() return L[labelKey], L[tipKey] end)
        page[key .. "_" .. field] = dd
    end
    local role = W.CheckAt(page, L.UI_TILE_ROLE, L.UI_TILE_ROLE_TIP, 4, y - 84 - Group.TILE_ROW_H,
        function(v) set(page, key .. ".role", v) end)
    role:SetDefault(key .. ".role")
    page[key .. "_role"] = role
    -- Die Namensschrift (Schriftart, Groesse = Schluessel fontSize, Kontur, Schatten, Farbe, Ausrichtung, Laenge) steht seit 1.2.0 im
    -- Reiter "Schrift" (Abschnitt "Namen in Gruppe & Raid"); der Schluessel <gruppe>.fontSize bleibt derselbe.
    local rs = W.SliderAt(page, L.UI_ROLE_SIZE, L.UI_ROLE_SIZE_TIP, 4, y - 84 - 2 * Group.TILE_ROW_H, Group.ROLE_PCT[1], Group.ROLE_PCT[2],
        Group.ROLE_PCT[3], rolePct, function(v) set(page, key .. ".roleSize", v / 100) end)
    rs:SetDefault(key .. ".roleSize", roleToUi)
    page[key .. "_roleSize"] = rs
    -- Animationstakt der Gruppe (Leistung): rechts neben dem Schieber
    W.Label(page, L.UI_ANIM_EVERY, 370, y - 84 - 2 * Group.TILE_ROW_H - 8)
    local ae = W.Dropdown(page, 170, function(v) set(page, key .. ".animEvery", v) end)
    ae:SetPoint("TOPLEFT", 500, y - 84 - 2 * Group.TILE_ROW_H)
    local aopts = {}
    for _, o in ipairs(Group.ANIM_EVERY) do aopts[#aopts + 1] = { value = o[1], text = L[o[2]] } end
    ae:SetOptions(aopts)
    ae:SetDefault(key .. ".animEvery")
    W.Tooltip(ae, function() return L.UI_ANIM_EVERY, L.UI_ANIM_EVERY_TIP end)
    page[key .. "_animEvery"] = ae
    -- Kolben an der Fuellkante (Raid-Kacheln): an/aus und Breite; Standard dezent (halbe Breite)
    local row3 = y - 84 - 2 * Group.TILE_ROW_H - Group.TILE_FONT_H
    local po = W.CheckAt(page, L.UI_PISTON, L.UI_PISTON_TIP, 4, row3, function(v) set(page, key .. ".pistonOn", v) end)
    po:SetDefault(key .. ".pistonOn")
    page[key .. "_pistonOn"] = po
    local ps = W.SliderAt(page, L.UI_PISTON_SIZE, L.UI_PISTON_SIZE_TIP, 370, row3, Group.PISTON_PCT[1], Group.PISTON_PCT[2],
        Group.PISTON_PCT[3], rolePct, function(v) set(page, key .. ".pistonSize", v / 100) end)
    ps:SetDefault(key .. ".pistonSize", roleToUi)
    page[key .. "_pistonSize"] = ps
    -- Fuellhoehe: wie viel Luft ueber der Fluessigkeit bleibt (Auswahlliste, Standard "Mit Luftschicht" = bisherige Optik)
    local fd = Group.FILL_CHOICE
    local row4 = row3 - 34
    W.Label(page, L[fd[2]], 4, row4 - 8)
    local fdd = W.Dropdown(page, 200, function(v) set(page, key .. "." .. fd[1], v) end)
    fdd:SetPoint("TOPLEFT", 104, row4)
    local fopts = {}
    for _, v in ipairs(fd[4]) do fopts[#fopts + 1] = { value = v[1], text = L[v[2]] } end
    fdd:SetOptions(fopts)
    fdd:SetDefault(key .. "." .. fd[1])
    W.Tooltip(fdd, function() return L[fd[2]], L[fd[3]] end)
    page[key .. "_" .. fd[1]] = fdd
end

--- Zeile der Effekt-Schalter ab y (negativ); Feldnamen page.<gruppe>_hitFx / page.<gruppe>_healFx
local function buildFx(page, key, y)
    for i, def in ipairs(Group.FX_CHECKS) do
        local field = def[1]
        local cb = W.CheckAt(page, L[def[2]], L[def[3]], (i - 1) * 180, y, function(v) set(page, key .. "." .. field, v) end, 180)
        cb:SetDefault(key .. "." .. field)
        page[key .. "_" .. field] = cb
    end
end

--- Zeile der Heiler-Spur ab y (negativ); Feldnamen page.<gruppe>_healerTrail / page.<gruppe>_healerTrailHold
local function buildHealer(page, key, y)
    local cb = W.CheckAt(page, L.UI_GROUP_HEALER, L.UI_GROUP_HEALER_TIP, 0, y, function(v) set(page, key .. ".healerTrail", v) end)
    cb:SetDefault(key .. ".healerTrail")
    page[key .. "_healerTrail"] = cb
    local hs = W.SliderAt(page, L.UI_GROUP_HEALER_HOLD, L.UI_GROUP_HEALER_HOLD_TIP, 370, y, Group.HEAL_HOLD[1], Group.HEAL_HOLD[2],
        Group.HEAL_HOLD[3], function(v) return L.UI_GROUP_HEALER_SECS:format(v) end, function(v) set(page, key .. ".healerTrailHold", v) end)
    hs:SetDefault(key .. ".healerTrailHold")
    page[key .. "_healerTrailHold"] = hs
end

--- Zeile des Lebenstextes ab y (negativ); Feldname page.<gruppe>_healthText
local function buildHealthText(page, key, y)
    W.Label(page, L.UI_GROUP_HEALTHTEXT, 4, y - 8)
    local dd = W.Dropdown(page, 200, function(v) set(page, key .. ".healthText", v) end)
    dd:SetPoint("TOPLEFT", 104, y)
    local options = {}
    for _, o in ipairs(Group.HEALTH_CHOICES) do options[#options + 1] = { value = o[1], text = L[o[2]] } end
    dd:SetOptions(options)
    dd:SetDefault(key .. ".healthText")
    W.Tooltip(dd, function() return L.UI_GROUP_HEALTHTEXT, L.UI_GROUP_HEALTHTEXT_TIP end)
    page[key .. "_healthText"] = dd
end

--- Farbe der Lebens-Roehren der klassischen Gruppe (1.2.6), rechts in der Zeile des Lebenstextes; Feldname page.party_color
local function buildPartyColor(page, y)
    W.Label(page, L.UI_TILE_COLOR, 370, y - 8)
    local dd = W.Dropdown(page, 200, function(v) set(page, "party.color", v) end)
    dd:SetPoint("TOPLEFT", 470, y)
    dd:SetOptions({ { value = "green", text = L.UI_TILE_COLOR_GREEN }, { value = "class", text = L.UI_TILE_COLOR_CLASS } })
    dd:SetDefault("party.color")
    W.Tooltip(dd, function() return L.UI_TILE_COLOR, L.UI_PARTY_COLOR_TIP end)
    page.party_color = dd
end

--- Block einer Rahmengruppe ab y (negativ) bauen; liefert die Hoehe
local function buildBlock(page, b, y)
    local key = b.key
    local h = W.Header(page, L[b.head], 740)
    h:SetPoint("TOPLEFT", 0, y)
    local check = W.CheckAt(page, L[b.enable], L[b.tip], 0, y - 24, function(v) set(page, "frames." .. key, v) end)
    check:SetDefault("frames." .. key)
    page[key] = check
    W.Label(page, L.UI_PARTY_LOOK, 300, y - 28)
    local dd = W.Dropdown(page, 200, function(v) set(page, key .. ".look", v) end)
    dd:SetPoint("TOPLEFT", 370, y - 20)
    local options = {}
    for _, k in ipairs(Group.LOOKS) do options[#options + 1] = { value = k, text = L[Group.LOOK_TEXT[k]] } end
    dd:SetOptions(options)
    dd:SetDefault(key .. ".look")
    W.Tooltip(dd, function() return L.UI_PARTY_LOOK, L[b.lookTip] end)
    page[key .. "Look"] = dd
    page[key .. "Note"] = W.Note(page, 4, y - 56, 736, "GameFontNormalSmall", C.warn)
    if key == "party" then
        for i, def in ipairs(Group.PARTY_PARTS) do
            local part = def[1]
            local cb = W.CheckAt(page, L[def[2]], L[def[3]], (i - 1) * 180, y - 84, function(v) set(page, "party." .. part, v) end, 180)
            cb:SetDefault("party." .. part)
            page["party_" .. part] = cb
        end
        local rs = W.SliderAt(page, L.UI_ROLE_SIZE, L.UI_ROLE_SIZE_TIP, 4, y - 84 - 28, Group.ROLE_PCT[1], Group.ROLE_PCT[2], Group.ROLE_PCT[3],
            rolePct, function(v) set(page, "party.roleSize", v / 100) end)
        rs:SetDefault("party.roleSize", roleToUi)
        page.party_roleSize = rs
        W.Label(page, L.UI_ANIM_EVERY, 370, y - 84 - 28 - 8)
        local ae = W.Dropdown(page, 170, function(v) set(page, "party.animEvery", v) end)
        ae:SetPoint("TOPLEFT", 500, y - 84 - 28)
        local aopts = {}
        for _, o in ipairs(Group.ANIM_EVERY) do aopts[#aopts + 1] = { value = o[1], text = L[o[2]] } end
        ae:SetOptions(aopts)
        ae:SetDefault("party.animEvery")
        W.Tooltip(ae, function() return L.UI_ANIM_EVERY, L.UI_ANIM_EVERY_TIP end)
        page.party_animEvery = ae
        buildFx(page, key, y - Group.HEIGHT - Group.PARTS_HEIGHT)
        buildHealer(page, key, y - Group.HEIGHT - Group.PARTS_HEIGHT - Group.FX_HEIGHT)
        buildHealthText(page, key, y - Group.HEIGHT - Group.PARTS_HEIGHT - Group.FX_HEIGHT - Group.HEAL_HEIGHT)
        buildPartyColor(page, y - Group.HEIGHT - Group.PARTS_HEIGHT - Group.FX_HEIGHT - Group.HEAL_HEIGHT)
        return Group.HEIGHT + Group.PARTS_HEIGHT + Group.FX_HEIGHT + Group.HEAL_HEIGHT + Group.TEXT_HEIGHT
    end
    if Group.IsTile(key) then
        buildTile(page, key, y)
        buildFx(page, key, y - Group.TILE_HEIGHT)
        buildHealer(page, key, y - Group.TILE_HEIGHT - Group.FX_HEIGHT)
        buildHealthText(page, key, y - Group.TILE_HEIGHT - Group.FX_HEIGHT - Group.HEAL_HEIGHT)
        return Group.TILE_HEIGHT + Group.FX_HEIGHT + Group.HEAL_HEIGHT + Group.TEXT_HEIGHT
    end
    return Group.HEIGHT
end

--- Test-Knopf: Schalter fuer ein Testwort (Party/Raid.TestCommand); der Text bleibt, der Zustand steht im Chat
local function testButton(page, text, tip, x, y, run)
    local btn = W.Button(page, text, 170, function() run() end)
    btn:SetPoint("TOPLEFT", x, y)
    W.Tooltip(btn, function() return text, tip end)
    return btn
end

local function stopTests()
    if Skin.Party and Skin.Party.IsTesting() then xpcall(Skin.Party.TestCommand, geterrorhandler(), "off") end
    if Skin.Raid and Skin.Raid.IsTesting() then xpcall(Skin.Raid.TestCommand, geterrorhandler(), "off") end
end
Group.StopTests = stopTests

--- Bloecke ab y bauen (auch fuer andere Seiten nutzbar); liefert die Hoehe
function Group.Build(page, y)
    local total = 0
    for _, b in ipairs(Group.BLOCKS) do total = total + buildBlock(page, b, y - total) end
    return total
end

--- Anzeige nachziehen (Werte, Sperre je Rahmengruppe; die globale Sperre nennt page.blockNote)
function Group.Refresh(page)
    if not page.party then return end
    local cfg = Skin.GetConfig()
    local global = Skin.Conflict()
    for _, b in ipairs(Group.BLOCKS) do
        local key = b.key
        page[key]:SetValue(cfg.frames[key] == true)
        page[key .. "Look"]:SetValue(type(cfg[key]) == "table" and cfg[key].look or b.default)
        for _, def in ipairs(Group.FX_CHECKS) do
            page[key .. "_" .. def[1]]:SetValue(not (type(cfg[key]) == "table" and cfg[key][def[1]] == false))
        end
        do -- Heiler-Spur: Schalter und Haltezeit (der Regler ruht, solange die Spur aus ist)
            local c = type(cfg[key]) == "table" and cfg[key] or {}
            local D = ns.UnitFrameSchema or {}
            page[key .. "_healerTrail"]:SetValue(c.healerTrail == true)
            page[key .. "_healerTrailHold"]:SetValue(c.healerTrailHold or D.HEALER_HOLD_DEFAULT or 2)
            page[key .. "_healerTrailHold"]:SetActive(c.healerTrail == true)
            page[key .. "_healthText"]:SetValue(c.healthText or "blizzard")
        end
        if key == "party" then
            for _, def in ipairs(Group.PARTY_PARTS) do
                page["party_" .. def[1]]:SetValue(not (type(cfg.party) == "table" and cfg.party[def[1]] == false))
            end
            page.party_roleSize:SetValue(roleToUi(type(cfg.party) == "table" and cfg.party.roleSize or nil))
            page.party_color:SetValue(type(cfg.party) == "table" and cfg.party.color or "green")
            page.party_animEvery:SetValue(type(cfg.party) == "table" and cfg.party.animEvery or 1)
        end
        if Group.IsTile(key) then
            local c = type(cfg[key]) == "table" and cfg[key] or {}
            local D = ns.UnitFrameSchema and ns.UnitFrameSchema.TILE_DEFAULT or {}
            for _, def in ipairs(Group.TILE_CHOICES) do page[key .. "_" .. def[1]]:SetValue(c[def[1]] or D[def[1]]) end
            page[key .. "_role"]:SetValue(c.role ~= false)
            page[key .. "_roleSize"]:SetValue(roleToUi(c.roleSize or D.roleSize))
            page[key .. "_animEvery"]:SetValue(c.animEvery or D.animEvery)
            page[key .. "_pistonOn"]:SetValue(c.pistonOn ~= false)
            page[key .. "_pistonSize"]:SetValue(roleToUi(c.pistonSize or D.pistonSize))
            page[key .. "_pistonSize"]:SetActive(c.pistonOn ~= false)
            page[key .. "_fillHeight"]:SetValue(c.fillHeight or D.fillHeight)
        end
        local blocker = nil
        if not global then blocker = Skin.Conflict(key) end
        local owner = key == "party" and Skin.Party or Skin.Raid
        local text = blocker and owner and owner.BlockerText and owner.BlockerText(blocker) or blocker
        page[key .. "Note"]:SetText(blocker and L[b.blocked]:format(W.Plain(text)) or "")
    end
    -- Schlachtzug-Rahmen sind ab Werk aus: kurzer Hinweis, solange eine der beiden Compact-Gruppen aus ist
    if page.raidHint then
        page.raidHint:SetText((cfg.frames.raidparty ~= true or cfg.frames.raid ~= true) and L.UI_RAID_OFF_HINT or "")
    end
    if page.blockNote then page.blockNote:SetText(global and L.UI_FRAMES_BLOCKED:format(W.Plain(global)) or "") end
end

Config.RegisterPage("group", {
    label = "UI_TAB_GROUP",
    order = 60,
    height = 24 + Group.HEIGHT + Group.PARTS_HEIGHT + 2 * Group.TILE_HEIGHT + 3 * (Group.FX_HEIGHT + Group.HEAL_HEIGHT + Group.TEXT_HEIGHT) + 250, -- Bloecke, Hinweise, Tests
    build = function(page)
        page.blockNote = W.Note(page, 4, -4, 740, "GameFontNormalSmall", C.warn)
        local used = Group.Build(page, -24)
        local y = -24 - used
        page.raidHint = W.Note(page, 4, y - 4, 736, "GameFontHighlightSmall", C.accent or C.muted)
        page.editNote = W.Note(page, 4, y - 22, 736, "GameFontHighlightSmall", C.muted)
        page.editNote:SetText(L.UI_GROUP_EDITMODE_NOTE)
        local h = W.Header(page, L.UI_GROUP_TESTS, 740)
        h:SetPoint("TOPLEFT", 0, y - 70)
        local function raidTest(n)
            return function() if Skin.Raid then Skin.Raid.TestCommand(tostring(n)) end end
        end
        page.partyTest = testButton(page, L.UI_PARTY_TEST, L.UI_PARTY_TEST_TIP, 4, y - 96, function()
            if Skin.Party then Skin.Party.TestCommand(Skin.Party.IsTesting() and "off" or "") end
        end)
        page.raidpartyTest = testButton(page, L.UI_RAIDPARTY_TEST, L.UI_RAIDPARTY_TEST_TIP, 184, y - 96, function()
            if not Skin.Raid then return end
            if Skin.Raid.IsTesting() then Skin.Raid.TestCommand("off") end
            Skin.Raid.TestCommand("", "raidparty")
        end)
        page.stopTest = testButton(page, L.UI_TEST_STOP, L.UI_TEST_STOP_TIP, 364, y - 96, function()
            stopTests()
            if page.status then page.status:SetText("") end
        end)
        page.raid10Test = testButton(page, L.UI_RAID_TEST_N:format(10), L.UI_RAID_TEST_TIP, 4, y - 126, raidTest(10))
        page.raidTest = testButton(page, L.UI_RAID_TEST_N:format(20), L.UI_RAID_TEST_TIP, 184, y - 126, raidTest(20))
        page.raid40Test = testButton(page, L.UI_RAID_TEST_N:format(40), L.UI_RAID_TEST_TIP, 364, y - 126, raidTest(40))
        page.testNote = W.Note(page, 4, y - 160, 736, "GameFontHighlightSmall", C.muted)
        page.testNote:SetText(L.UI_GROUP_TESTS_NOTE)
        page.status = W.Note(page, 4, y - 200, 736, "GameFontNormalSmall", C.muted)
    end,
    refresh = function(page) Group.Refresh(page) end,
    -- Fenster schliesst: laufende Gruppen-/Schlachtzug-Tests enden
    onClose = function() stopTests() end,
})
