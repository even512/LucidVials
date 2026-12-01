-- Reiter "Fluessigkeit" (Delta Ausbau 1.1.0, E2): Darstellung, Gleiten, Schadensspur, Effekte, Debuff-Toenung und Schwappen;
-- seit 1.2.0 unten der Schalter "Mana in Gestalt zeigen" (AltMana.lua, gilt fuer den Spielerrahmen).
-- Oben der Rahmen-Waehler: die Darstellung gilt fuer alle Rahmen oder je Rahmen einzeln (Eigenwert, sonst erbt der Rahmen
-- "fuer alle" - dann sind die Regler grau und zeigen den geerbten Wert). Schwappen ist eine gemeinsame Physik: bei einem
-- Einzelrahmen sind Haken und Regler grau mit Hinweis. Alle Werte gehen ueber Skin.Set (sofort wirksam, kein /reload).
local _, ns = ...
local Skin = ns.UnitFrameSkin
local Config, W = ns.Config, ns.Widgets
local L = ns.L
local C = W.COLORS

-- Zweispalten-Haken: Platz je Spalte (linke Spalte bei x 394 bis zur rechten bei x 570, rechte bis Seitenrand 740); laengere
-- Beschriftungen brechen darin um, statt ins Nachbar-Kaestchen zu laufen
local COL_L, COL_R = 570 - 394, 740 - 570

local function pctFmt(v) return ("%d %%"):format(v) end
local function pct100(x) return math.floor(x * 100 + 0.5) end

local function report(page, ok)
    if ok then
        page.status:SetText("")
    else
        page.status:SetText(L.FRAMES_VALUE_INVALID)
        W.Color(page.status, C.warn)
    end
    Config.Refresh()
end

--- Darstellungswert des gewaehlten Rahmens (bzw. "fuer alle") setzen
local function setLiquid(page, field, value)
    report(page, page.scope:Set("liquid." .. field, value))
end

--- globaler Wert (Schwappen): immer "fuer alle", auch wenn der Rahmen-Waehler auf einem Rahmen steht (dann sind die Regler grau)
local function setGlobal(page, field, value)
    report(page, Skin.Set("liquid." .. field, value))
end

Config.RegisterPage("liquid", {
    label = "UI_TAB_LIQUID",
    order = 20,
    height = 600,
    build = function(page)
        page.scope = W.FrameScope(page, "liquid", function() Config.Refresh() end, { frames = W.SCOPE_FRAMES_LIQUID })

        local h1 = W.Header(page, L.UI_FRAMES_HEAD_LIQUID, 740)
        h1:SetPoint("TOPLEFT", 0, -66)
        W.Label(page, L.UI_FRAMES_STYLE, 4, -92)
        page.style = W.Dropdown(page, 220, function(v) setLiquid(page, "style", v) end)
        page.style:SetPoint("TOPLEFT", 4, -108)
        page.style:SetOptions({
            { value = "piston", text = L.FRAMES_STYLE_PISTON },
            { value = "edge", text = L.FRAMES_STYLE_EDGE },
        })
        W.Tooltip(page.style, function() return L.UI_FRAMES_STYLE, L.UI_FRAMES_STYLE_TIP end)
        page.smooth = W.CheckAt(page, L.UI_FRAMES_SMOOTH, L.UI_FRAMES_SMOOTH_TIP, 394, -96,
            function(v) setLiquid(page, "smooth", v) end, COL_L)
        page.trail = W.CheckAt(page, L.UI_FRAMES_TRAIL, L.UI_FRAMES_TRAIL_TIP, 570, -96,
            function(v) setLiquid(page, "trail", v) end, COL_R)
        page.fx = W.CheckAt(page, L.UI_FRAMES_FX, L.UI_FRAMES_FX_TIP, 394, -122,
            function(v) setLiquid(page, "fx", v) end, COL_L)
        page.debuffs = W.CheckAt(page, L.UI_FRAMES_DEBUFFS, L.UI_FRAMES_DEBUFFS_TIP, 570, -122,
            function(v) setLiquid(page, "debuffs", v) end, COL_R)
        -- Regeneration deutlich zeigen: eine Einstellung fuer alle (wirkt nur an der eigenen Mana-Roehre)
        page.regenPulse = W.CheckAt(page, L.UI_LIQUID_REGEN, L.UI_LIQUID_REGEN_TIP, 394, -148,
            function(v) setGlobal(page, "regenPulse", v) end, COL_L)
        -- Hotfix 1.1.3, ebenfalls fuer alle: Countdown bis zur Regeneration (Sekunden nur mit Countdown bedienbar) und die
        -- Staerke der Heil-Vorschau (50-200 %, Kerbe am Standard 100 % = bisherige Optik)
        page.regenCountdown = W.CheckAt(page, L.UI_LIQUID_COUNTDOWN, L.UI_LIQUID_COUNTDOWN_TIP, 394, -174,
            function(v) setGlobal(page, "regenCountdown", v) end, COL_L)
        page.regenSeconds = W.CheckAt(page, L.UI_LIQUID_SECONDS, L.UI_LIQUID_SECONDS_TIP, 570, -174,
            function(v) setGlobal(page, "regenSeconds", v) end, COL_R)
        page.healStrength = W.SliderAt(page, L.UI_LIQUID_HEAL_STRENGTH, L.UI_LIQUID_HEAL_STRENGTH_TIP, 4, -148, 50, 200, 10,
            pctFmt, function(v) setGlobal(page, "healStrength", v / 100) end)
        -- 5-Sekunden-Regel (1.2.0, ebenfalls fuer alle): nur bei Manakosten, Darstellung Ring/Toenung/beides, Toenungs-Stil, Glanz.
        -- Stil und Glanz gelten nur mit "Countdown bis zur Regeneration" (Hauptschalter der Anzeige)
        page.regenCostOnly = W.CheckAt(page, L.UI_LIQUID_COSTONLY, L.UI_LIQUID_COSTONLY_TIP, 394, -200,
            function(v) setGlobal(page, "regenCostOnly", v) end, COL_L)
        page.regenGleam = W.CheckAt(page, L.UI_LIQUID_GLEAM, L.UI_LIQUID_GLEAM_TIP, 570, -200,
            function(v) setGlobal(page, "regenGleam", v) end, COL_R)
        page.regenRing = W.CheckAt(page, L.UI_LIQUID_RING, L.UI_LIQUID_RING_TIP, 4, -200,
            function(v) setGlobal(page, "regenRing", v) end, 106)
        page.regenTint = W.CheckAt(page, L.UI_LIQUID_TINT, L.UI_LIQUID_TINT_TIP, 110, -200,
            function(v) setGlobal(page, "regenTint", v) end, 140)
        page.regenGlow = W.CheckAt(page, L.UI_LIQUID_GLOW, L.UI_LIQUID_GLOW_TIP, 250, -200,
            function(v) setGlobal(page, "regenGlow", v) end, 140)
        W.Label(page, L.UI_LIQUID_TINTMODE, 4, -232)
        page.regenTintMode = W.Dropdown(page, 170, function(v) setGlobal(page, "regenTintMode", v) end)
        page.regenTintMode:SetPoint("TOPLEFT", 200, -228)
        page.regenTintMode:SetOptions({
            { value = "fade", text = L.UI_LIQUID_TINT_FADE },
            { value = "sweep", text = L.UI_LIQUID_TINT_SWEEP },
        })
        W.Tooltip(page.regenTintMode, function() return L.UI_LIQUID_TINTMODE, L.UI_LIQUID_TINTMODE_TIP end)

        local h2 = W.Header(page, L.UI_LIQUID_HEAD_SLOSH, 740)
        h2:SetPoint("TOPLEFT", 0, -270)
        page.sloshNote = W.Note(page, 4, -294, 736, "GameFontNormalSmall", C.warn)
        page.slosh = W.CheckAt(page, L.UI_FRAMES_SLOSH, L.UI_FRAMES_SLOSH_TIP, 0, -320,
            function(v) setGlobal(page, "slosh", v) end)
        page.strength = W.SliderAt(page, L.UI_FRAMES_STRENGTH, L.UI_FRAMES_STRENGTH_TIP, 4, -350, 0, 100, 5, pctFmt,
            function(v) setGlobal(page, "sloshStrength", v / 100) end)
        page.damping = W.SliderAt(page, L.UI_FRAMES_DAMPING, L.UI_FRAMES_DAMPING_TIP, 394, -350, 0, 100, 5, pctFmt,
            function(v) setGlobal(page, "sloshDamping", v / 100) end)

        -- Mana in Gestalt (AltMana.lua): eigene Roehre des Spielers, Feld unitframes.altMana gilt immer "fuer alle"
        local h3 = W.Header(page, L.UI_LIQUID_HEAD_ALTMANA, 740)
        h3:SetPoint("TOPLEFT", 0, -398)
        page.altMana = W.CheckAt(page, L.UI_LIQUID_ALTMANA, L.UI_LIQUID_ALTMANA_TIP, 0, -424,
            function(v) report(page, Skin.Set("altMana", v)) end)

        -- Kampf-Schimmer (Combat.lua): Feld unitframes.combatGlow gilt immer "fuer alle"
        local h4 = W.Header(page, L.UI_LIQUID_HEAD_COMBAT, 740)
        h4:SetPoint("TOPLEFT", 0, -458)
        page.combatGlow = W.CheckAt(page, L.UI_LIQUID_COMBAT, L.UI_LIQUID_COMBAT_TIP, 0, -484,
            function(v) report(page, Skin.Set("combatGlow", v)) end)

        -- Lebensfarbe der Roehren (1.2.0): je Rahmen (Rahmen-Waehler oben); Spieler nur Standard/Klassenfarbe, Ziel/Ziel des Ziels und
        -- "fuer alle" zusaetzlich Klassenfarbe mit NPC nach Reaktion
        local h5 = W.Header(page, L.UI_LIQUID_HEAD_HCOLOR, 740)
        h5:SetPoint("TOPLEFT", 0, -522)
        W.Label(page, L.UI_LIQUID_HCOLOR, 4, -554)
        page.healthColor = W.Dropdown(page, 330, function(v) setLiquid(page, "healthColor", v) end)
        page.healthColor:SetPoint("TOPLEFT", 200, -550)
        W.Tooltip(page.healthColor, function() return L.UI_LIQUID_HCOLOR, L.UI_LIQUID_HCOLOR_TIP end)

        page.status = W.Note(page, 4, -590, 736, "GameFontNormalSmall", C.muted)

        -- Standardwerte aus den Schema-Defaults (je Rahmen starten Eigenwerte mit denselben Werten; Schwappen gilt global)
        page.style:SetDefault("liquid.style")
        page.altMana:SetDefault("altMana")
        page.combatGlow:SetDefault("combatGlow")
        for _, key in ipairs({ "smooth", "trail", "fx", "debuffs", "slosh", "regenPulse", "regenCountdown", "regenSeconds", "regenCostOnly", "regenGleam", "regenRing", "regenTint",
            "regenGlow" }) do
            page[key]:SetDefault("liquid." .. key)
        end
        page.regenTintMode:SetDefault("liquid.regenTintMode")
        page.healthColor:SetDefault("liquid.healthColor")
        page.strength:SetDefault("liquid.sloshStrength", pct100)
        page.damping:SetDefault("liquid.sloshDamping", pct100)
        page.healStrength:SetDefault("liquid.healStrength", pct100)
    end,
    refresh = function(page)
        local scope = page.scope
        scope:Refresh()
        local frame = scope:GetFrame()
        local mine = not scope:IsInherited() -- Eigenwert oder "fuer alle": bedienbar; geerbt: grau mit dem geerbten Wert
        local liquid = Skin.GetConfig(frame).liquid
        page.style:SetValue(liquid.style)
        page.smooth:SetValue(liquid.smooth)
        page.trail:SetValue(liquid.trail)
        page.fx:SetValue(liquid.fx)
        page.debuffs:SetValue(liquid.debuffs)
        for _, key in ipairs({ "smooth", "trail", "fx", "debuffs" }) do page[key]:SetActive(mine) end
        page.style:SetActive(mine)
        -- Lebensfarbe: der Spieler-Rahmen kennt keine NPC-Reaktion (er ist immer ein Spieler)
        local opts = { { value = "default", text = L.UI_LIQUID_HCOLOR_DEFAULT }, { value = "class", text = L.UI_LIQUID_HCOLOR_CLASS } }
        if frame ~= "player" then opts[#opts + 1] = { value = "classnpc", text = L.UI_LIQUID_HCOLOR_CLASSNPC } end
        if page.hcolorFrame ~= (frame or "") then
            page.hcolorFrame = frame or ""
            page.healthColor:SetOptions(opts)
        end
        page.healthColor:SetValue(liquid.healthColor)
        page.healthColor:SetActive(mine)

        -- Schwappen: immer der globale Wert; nur bei "fuer alle" bedienbar
        local g = Skin.GetConfig().liquid
        local all = frame == nil
        page.regenPulse:SetValue(g.regenPulse)
        page.regenCountdown:SetValue(g.regenCountdown)
        page.regenSeconds:SetValue(g.regenSeconds)
        page.regenSeconds:SetActive(g.regenCountdown == true)
        page.regenCostOnly:SetValue(g.regenCostOnly)
        page.regenGleam:SetValue(g.regenGleam)
        page.regenRing:SetValue(g.regenRing)
        page.regenTint:SetValue(g.regenTint)
        page.regenGlow:SetValue(g.regenGlow)
        page.regenTintMode:SetValue(g.regenTintMode)
        local master = g.regenCountdown == true
        local layers = master and (g.regenTint or g.regenGlow)
        for _, key in ipairs({ "regenRing", "regenTint", "regenGlow" }) do page[key]:SetActive(master) end
        page.regenTintMode:SetActive(layers == true)
        page.regenGleam:SetActive(layers == true)
        page.healStrength:SetValue(pct100(g.healStrength))
        page.slosh:SetValue(g.slosh)
        page.strength:SetValue(pct100(g.sloshStrength))
        page.damping:SetValue(pct100(g.sloshDamping))
        page.slosh:SetActive(all)
        page.strength:SetActive(all and g.slosh)
        page.damping:SetActive(all and g.slosh)
        page.sloshNote:SetText(all and "" or L.UI_LIQUID_SLOSH_GLOBAL)
        page.combatGlow:SetValue(Skin.GetConfig().combatGlow == true)
        page.altMana:SetValue(Skin.GetConfig().altMana ~= false) -- nur Spieler, unabhaengig vom Rahmen-Waehler bedienbar
    end,
})
