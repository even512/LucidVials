-- Einheitenrahmen: Zier am Portraet (Delta "Fluessiges Leben", Ziel-Portraet Variante A). Ergaenzt Skin.lua ueber die
-- Haken Skin.Deco.Build/Layout/Refresh/UpdateLevel/HideBlizzard/Remove; nur eigene Texturen/Frames, an Blizzard-Teilen
-- nur SetAlpha (ueber Skin.HideRegion, beim Ausschalten zurueck auf 1).
--   * Roehrenenden (alle Rahmen): die Glasroehren enden aussen am Portraetring statt unter dem Portraet (Blizzards Balken
--     reichen beim Ziel bis unter das Portraet). Aus den Bildschirm-Rechtecken von Balken und Portraet: Ende gerade im
--     Ringband: ringseitig offen (gerade, ohne Kapsel-Rundung und Endkappe, Liquid.SetOpenEnd), Ring liegt darueber.
--     Spieler und Ziel: statt uf-ring der Ring mit Rohraufnahmen (Skin.SOCKET, Gemini-Bogen sheet-ring-aufnahme-v3.jpg;
--     Ringkreis deckungsgleich mit uf-ring, Spieler gespiegelt): je Roehre Manschette -> offenes Fenster -> Sockel. Die
--     Roehre wird senkrecht auf ihr Fenster gerueckt (Liquid.SetEnds dy) und endet verdeckt im Sockel. Liegt eine Roehre zu
--     weit neben ihrem Fenster (fremder Aufbau), bleibt es beim schlichten uf-ring. Rechtecke unlesbar => wie bisher.
--   * Klassifikation (Ziel): Elite = Gold-Drache, Rar = Silber-Drache, Rar-Elite = Silber-Gold-Drache, Weltboss/Boss/Stufe
--     ?? = Boss-Kamm (Hoerner + Totenkopf; bei ?? Totenkopf statt Zahl). Lucids uf-ring bleibt; jedes Teil liegt in zwei
--     Lagen: hinten (unter dem Ring: Fluegel, Kopf, Schwanz) und vorn (ueber dem Ring: Krallen/Hals; der eigene Ring des
--     Teils ist per radialer Maske entfernt, scripts/gen-unitframe-media.mjs decoImages). Boss: hinten die Hoerner (Ansatz
--     unter dem Ring), vorn nur der Totenkopf unten mittig ueber dem Ringband (bossImages, ohne seitliche Dornen).
--   * Raidmarker oben auf dem Ring (grosse Fassung), Quest-Symbol oben aussen (kleine Fassung; Boss: rechts zwischen Horn
--     und Plakette) - dieselben Symbole wie an
--     den Plaketten (Style.QuestSymbol: Questie zuerst, sonst "!" ueber C_QuestLog). Zeigt Lucid ein Questie-Symbol,
--     wird Questies eigenes Symbol am Zielrahmen (profile.nameplateTargetFrameEnabled) per SetAlpha(0) verborgen.
--   * Stufen-Plakette mit Edelstein in Schwierigkeitsfarbe (nur angreifbare Ziele, sonst neutral).
--   * Auren: eigener CustomAuraContainer (Blizzard rechnet secret intern), runde Fassungen, Debuffs und Buffs je als eigener
--     Block unter den Roehren, der wie bei Blizzard in weitere Reihen umbricht (Hotfix 1.1.4: frueher begrenzte
--     maxFrameCount jede Gruppe auf eine Reihe, weitere Auren fehlten). Der Flow-Layout bricht an der Reihenbreite
--     (SetFlowLayoutMaximumLineSize = Roehrenbreite) um; Hoechstzahl wie Blizzard MAX_TARGET_DEBUFFS/BUFFS (16/32).
--     Fehlt die Vorlage, bleiben Blizzards Auren sichtbar. Groesse: unitframes.auraSize (Standard 22,
--     14-36, /vials auren), wirkt sofort (vorhandene Knoepfe werden umdimensioniert).
--     Blizzards Auren (TargetFrameContent.TargetFrameContentContextual.Auras) sind nur per SetAlpha(0) unsichtbar, ihre
--     AuraButtons fangen aber weiter die Maus (Tooltips an leeren Stellen, ueber den eigenen Symbolen der Tooltip einer
--     anderen Aura). Darum liegt ein
--     eigener Maus-Schild (DisableUntrustedLayoutScriptsTemplate, sonst ist das Anheften an den sich selbst bemessenden
--     Container verboten) deckungsgleich ueber Blizzards Container, und der eigene Container liegt eine Ebene darueber.
--     Blizzards Container wird nicht angefasst (nur gelesen: Ebene; angeheftet wird nur der eigene Schild).
--   * PvP-Abzeichen (Spieler und Ziel, Hotfix 1.1.3): Blizzards grosse Fraktions-Flagge (PVPIcon bzw. PvpIcon) samt
--     Prestige-Portrait/-Abzeichen ragte ueber Ring und Roehren. Diese Teile per SetAlpha(0), statt dessen eine kleine
--     Fassung (wie das Quest-Symbol) mit dem Fraktions-Wappen angeschmiegt aussen auf dem Ringband (Spieler oben links, Ziel
--     gespiegelt oben rechts). Gezeigt wie bei Blizzard: frei fuer alle (UnitIsPVPFreeForAll) => FFA, sonst UnitIsPVP und
--     Horde/Allianz (UnitFactionGroup). Secret oder unlesbar => Blizzards Symbol bleibt sichtbar, kein eigenes. Atlas
--     (UI-HUD-UnitFrame-Player-PVP-*), fehlt er: klassische Datei (Interface\TargetingFrame\UI-PVP-*). Neu bei Zielwechsel,
--     UNIT_FACTION und PLAYER_FLAGS_CHANGED. Mini-Vorschau: Spieler-Buehne mit dem Stand des Spielers, Ziel-Buehne ohne.
--   * Zier am Spieler (1.2.4 W1, unitframes.deco.player = none|elite|rare|rareelite|boss|class, Standard none = wie 1.2.3):
--     dieselben Teile wie am Ziel (uf-ziel-*, Hinter- und Vorderlage), waagerecht gespiegelt (SetTexCoord 1,0; Ringmitte der
--     Hinterlage bei 1 - cx). Eigene Texturen pzBack/pzFront, die Ziel-Zier (zBack/zFront) bleibt unberuehrt. "class"
--     (Klassen-Ornamente) kommt mit 1.2.5; ohne Bild still wie none, in der Auswahl noch nicht angeboten.
--   * Klassen-Wappen (1.2.4 W2, unitframes.deco.classBadge.player/target/focus, Standard aus): kleine Fassung (uf-ziel-marker-
--     small wie Quest/PvP) aussen auf dem Ringband mit dem Klassensymbol (PortraitClass.lua: Atlas classicon-<KLASSE>, sonst
--     UI-Classes-Circles + CLASS_ICON_TCOORDS) in runder Maske. Nur Spieler mit lesbarer Klasse (Class.UnitClassFile; secret
--     oder NPC => nichts), aus beim Portrait-Stil "classicon" (das Portrait zeigt das Symbol schon).
--   * Plaetze am Ring (Grad gegen den Uhrzeigersinn ab rechts; Spieler = ungespiegelt, Ziel/Fokus = 180 - Winkel):
--       Raidmarker (nur Ziel/Fokus) 90 oben; Quest-Fassung Ziel 36 (Boss 10); PvP-Abzeichen Spieler 148, Ziel 32;
--       Stufen-Plakette Spieler unten links (~225), Ziel unten rechts (~-45); Rohraufnahmen innen (Spieler rechts etwa -49..26,
--       Ziel links 154..229); Klassen-Wappen Spieler 184, Ziel/Fokus -4 (Fassung 0,21: je etwa +-14 Grad) - aussen
--       zwischen PvP-Abzeichen und Plakette, mit wenigen Grad Abstand zu beiden. Die Boss-Quest-Fassung (10) ueberlappt den
--       Wappen-Platz am Ziel; beides zugleich kommt nicht vor (Wappen nur bei Spielern, Quest-Symbol nur bei NPCs).
--       Die Zier am Spieler ist das Spiegelbild der Ziel-Zier und laesst damit dieselben Plaetze frei wie dort (PvP, Plakette,
--       Aufnahmen); ihre Vorderlage liegt nicht unter dem Wappen (Test: Alpha der Vorderlagen am Wappen-Platz).
-- /vials test ziel <art> zeigt die Zier ohne passendes Ziel (am Ziel bzw. an einem eigenen Testrahmen); /vials test spieler <art>
-- (1.2.4) Zier und Wappen am Spielerrahmen ohne Einstellung (normal = nur Wappen, aus = wieder nach Profil).
-- Mini-Vorschau (Preview.lua, sk.preview): Ziel-Art je Instanz (sk.previewKind statt des modulglobalen S.test), ohne Auren,
-- Raidmarker und Quest-Symbol, Stufe aus sk.previewLevel; echte Ziele und Questie bleiben unberuehrt.
local _, ns = ...
local Compat, L = ns.Compat, ns.L
local Style, Liquid = ns.Style, ns.Liquid
local Skin = ns.UnitFrameSkin

local Deco = {}
ns.UnitFrameDeco = Deco
Skin.Deco = Deco

local MEDIA = "Interface\\AddOns\\LucidVials\\Media\\"
-- Lagen aus scripts/gen-unitframe-media.mjs zielMeasurements() (der Test vergleicht): Ringmitte (cx, cy) der Hinterlage
-- je Art (tall = Vorderlage im Rahmen der Hinterlage statt quadratisch um die Ringmitte), Plakette (Scheibenmitte/-radius,
-- Stein-Fassung), Innenflaeche der Fassungen
Deco.GEO = { rin = 76, backW = 256, backH = 512, front = 256,
    elite = { cx = 0.4099, cy = 0.4926 }, rare = { cx = 0.4291, cy = 0.4914 },
    rareelite = { cx = 0.4234, cy = 0.4707 }, boss = { cx = 0.5025, cy = 0.5097, tall = true },
    level = { cx = 0.5, cy = 0.469, r = 0.4592, gx = 0.4991, gy = 0.8723 },
    aura = { inner = 0.7075 }, marker = { inner = 0.5729 },
    socket = { cx = 0.5512, cy = 0.4992, size = 1.0967, inner = 0.7837, outer = 0.9932,
        health = { top = 0.3678, bot = -0.2368, rimTop = 0.3918, rimBot = -0.2608, cuff = -1.1991, win = -1.1403,
            sock = -0.9867, endX = -0.8734 },
        power = { top = -0.3544, bot = -0.6519, rimTop = -0.3328, rimBot = -0.6759, cuff = -1.2003, win = -1.1403,
            sock = -0.9867, endX = -0.8296 } } }
-- uf-ring: Innen-/Aussenradius als Anteil des halben Durchmessers (Innen = ringInner der Messung, Aussen gemessen)
Deco.RING = { inner = 0.7925, outer = 0.9844 }
Deco.KIND_TEX = { elite = MEDIA .. "uf-ziel-elite", rare = MEDIA .. "uf-ziel-rare",
    rareelite = MEDIA .. "uf-ziel-rareelite", boss = MEDIA .. "uf-ziel-boss" }
Deco.TEX = { marker = MEDIA .. "uf-ziel-marker", markerSmall = MEDIA .. "uf-ziel-marker-small", gem = MEDIA .. "uf-ziel-gem",
    aura = MEDIA .. "uf-ziel-aura", level = MEDIA .. "uf-ziel-level",
    raid = "Interface\\TargetingFrame\\UI-RaidTargetingIcons", mask = "Interface\\CharacterFrame\\TempPortraitAlphaMask" }
Skin.PLATE_TEX.badge = Deco.TEX.level
Skin.PLATE.badge = 0.46
-- UnitClassification -> Zier
Deco.CLASS = { elite = "elite", rare = "rare", rareelite = "rareelite", worldboss = "boss" }
-- Lage (Anteile des Ring-Aussendurchmessers bzw. der Plakette); Winkel in Grad gegen den Uhrzeigersinn ab rechts
-- questAngleKind: eigener Platz je Zier (Boss: zwischen rechtem Horn und Stufen-Plakette, nicht auf dem Horn)
Deco.LAYOUT = { marker = 0.32, markerAngle = 90, raidIcon = 1.15, quest = 0.26, questAngle = 36, questIcon = 0.66,
    questAngleKind = { boss = 10 }, gem = 0.2, skull = 0.52, levelFont = 0.4 }
Deco.GEM_NEUTRAL = { 0.80, 0.76, 0.70 }
Deco.GEM_TEST = { 1.0, 0.50, 0.25 }
-- Auren: Symbolgroesse aus dem Profil (unitframes.auraSize, Skin.AURA_SIZE); gap/rowGap gelten bei refSize und wachsen
-- proportional mit. Abstand unter der Roehre, Anteil der Innenflaeche fuers Symbol
-- maxDebuffs/maxBuffs: Rueckfall, wenn Blizzards MAX_TARGET_DEBUFFS/MAX_TARGET_BUFFS fehlen (TargetFrameAuraShared.lua)
Deco.AURA = { refSize = 18, gap = 2, rowGap = 3, top = 3, iconFill = 1.04, perRowMax = 12, maxDebuffs = 16, maxBuffs = 32,
    -- neben dem ToT (Blizzard: TargetFrameAuraShared FlowLayoutLineSize 122, Mainline/TargetFrame.lua TOT_AURA_ROW_WIDTH 101,
    -- NUM_TOT_CONSTRAINED_AURA_ROWS 2): die ersten totRows Reihen sind um blizzLine - totLine kuerzer, alle weiteren voll
    blizzLine = 122, totLine = 101, totRows = 2, totGap = 3 }
-- ToT-Rahmen je Rahmen-Id, neben dem die Auren umbrechen (Fokus: FocusFrame.totFrame, folgt mit dem Fokus-Rahmen)
Deco.TOT_FRAME = { target = function() return Skin.TotRoot and Skin.TotRoot() or nil end,
    focus = function() return Skin.FocusTotRoot and Skin.FocusTotRoot() or nil end }
-- Ebenen: Schild = Blizzards Container + shieldLift (ueber dessen Knoepfen), eigener Container = Schild + ownLift;
-- ohne lesbare Ebene des Blizzard-Containers: Wurzel + levelFallback
Deco.AURA_LEVEL = { shieldLift = 4, ownLift = 2, levelFallback = 12 }
Deco.SHIELD_TEMPLATE = "DisableUntrustedLayoutScriptsTemplate"
-- PvP-Abzeichen: Blizzard-Teile (parentKeys beider Rahmen; fehlende sind kein Befund). PvpBackgroundIcon (Hotfix 1.1.4):
-- Forevers Camelot-Rahmen zeigen statt PVPIcon/PvpIcon einen kleinen Fraktionskreis (UI-HUD-UnitFrame-SmallCircle-*) unten
-- seitlich am Portrait (PlayerFrameContentMain bzw. TargetFrameContentContextual, GetPvPIndicatorElements in
-- Camelot/PlayerFrame.lua und Camelot/TargetFrame.lua); Retail hat die Textur nur leer und nie gezeigt, Lage (Grad gegen den Uhrzeigersinn ab
-- rechts, ungespiegelt; das Ziel spiegelt), Fassung (x Ringgroesse) und Wappen (x Fassung), Wappen je Fraktion
Deco.PVP_KEYS = { "PVPIcon", "PvpIcon", "PrestigePortrait", "PrestigeBadge", "PvpBackgroundIcon" }
Deco.PVP = { angle = 148, sock = 0.27, icon = 0.82 }
Deco.PVP_ATLAS = { Horde = "UI-HUD-UnitFrame-Player-PVP-HordeIcon", Alliance = "UI-HUD-UnitFrame-Player-PVP-AllianceIcon",
    FFA = "UI-HUD-UnitFrame-Player-PVP-FFAIcon" }
Deco.PVP_FILE = { Horde = "Interface\\TargetingFrame\\UI-PVP-Horde", Alliance = "Interface\\TargetingFrame\\UI-PVP-Alliance",
    FFA = "Interface\\TargetingFrame\\UI-PVP-FFA" }
Deco.PVP_FILE_COORD = { 0.05, 0.62, 0.02, 0.62 } -- klassische 64er-Dateien: Wappen oben links
Deco.PVP_UNIT = { player = "player", target = "target", focus = "focus" }
-- Ring mit Rohraufnahmen (uf-ring-aufnahme, 512 x 512; Lage in GEO.socket aus scripts/gen-unitframe-media.mjs
-- socketGeometry: Ringmitte cx/cy und Texturbreite size x Ring-Durchmesser; je Roehre Fenster-Innenkanten top/bot, Haarlinien
-- rimTop/rimBot, Manschette cuff, Fensterbeginn win, Sockelbeginn sock, Roehrenende endX - Anteile des halben Ring-
-- Durchmessers zur Ringmitte, Ring rechts wie am Ziel). ids = Rahmen mit Aufnahmen; maxDy = groesster senkrechter Versatz
-- (Anteil des halben Durchmessers), um den eine Roehre auf ihr Fenster gerueckt wird - mehr => schlichter uf-ring.
Skin.SOCKET = { path = MEDIA .. "uf-ring-aufnahme", ids = { player = true, target = true, focus = true }, maxDy = 0.2 }
Deco.ENDS_INSET = 0.02    -- Abstand der geraden Kante zum Ring-Innenrand (Anteil des Ringradius), nie ins Portraet
Deco.ENDS_MAX = 80        -- groesster Versatz eines Roehrenendes (UI); groesser = unbekannter Aufbau, nichts verschieben
Deco.ENDS_RETRY = 0.5     -- s, erneuter Versuch, wenn die Rechtecke noch nicht lesbar sind (hoechstens ENDS_TRIES)
Deco.ENDS_TRIES = 4
Deco.QUEST_DELAY, Deco.QUESTIE_RECHECK = 0.3, 0.05
Deco.TEST_ARGS = { elite = "elite", rare = "rare", rareelite = "rareelite", boss = "boss", normal = "normal",
    aus = "off", off = "off" }
Deco.TEST_FRAME = { x = 260, y = 120, w = 170, h = 120 }
-- Zier am Spieler (1.2.4 W1): unitframes.deco.player -> Art der Ziel-Zier (gespiegelt); "none" und "class" (Klassen-Ornamente
-- erst mit 1.2.5, ohne Bild still wie "none") fehlen hier
Deco.PLAYER_KINDS = { elite = "elite", rare = "rare", rareelite = "rareelite", boss = "boss" }
-- Klassen-Wappen (1.2.4 W2): Lage wie Deco.PVP (Grad gegen den Uhrzeigersinn ab rechts, ungespiegelt = Spieler; Ziel/Fokus
-- spiegeln), Fassung (x Ringgroesse), Symbol (x Fassung, runde Maske); Rahmen -> Einheit
Deco.BADGE = { angle = 184, sock = 0.21, icon = 0.64 }
Deco.BADGE_UNIT = { player = "player", target = "target", focus = "focus" }
-- /vials test spieler <art>: Zier und Wappen am Spielerrahmen ohne Einstellung (normal = nur Wappen, aus = wieder nach Profil)
Deco.PLAYER_TEST_ARGS = { elite = "elite", rare = "rare", rareelite = "rareelite", boss = "boss", normal = "none",
    aus = "off", off = "off" }

local S = { test = nil, ptest = nil, tf = nil, errors = {}, errorCount = 0, questPending = false, questieHooked = false,
    questieHidden = setmetatable({}, { __mode = "k" }), questieHiddenN = 0, auraInitFail = false,
    totHooked = setmetatable({}, { __mode = "k" }),
    auraFrames = setmetatable({}, { __mode = "k" }) } -- Aura-Knoepfe -> { icon, count } (zum Umdimensionieren)

-- Hilfen ----------------------------------------------------------------------------------------------------------------
local function field(t, key)
    if type(t) ~= "table" or Compat.IsSecret(t) then return nil end
    local ok, v = pcall(function() return t[key] end)
    if ok and not Compat.IsSecret(v) then return v end
    return nil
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

--- Einheit eines Rahmens der Ziel-Art (Ziel, Fokus); Testrahmen und Vorschau lesen keine Einheit, Rueckfall "target"
local function unitOf(sk)
    if sk.testFrame or sk.preview then return "target" end
    return Skin.UnitOf and Skin.UnitOf(sk.id) or "target"
end

--- Rahmen der Ziel-Art (Ziel, Fokus): Zier, Auren, Plakette mit Stein
local function isTargetKind(sk)
    return (Skin.KindOf and Skin.KindOf(sk.id) or sk.id) == "target"
end

local function recordError(err)
    S.errorCount = S.errorCount + 1
    S.errors[#S.errors + 1] = string.sub(tostring(err), 1, 160)
    while #S.errors > 3 do table.remove(S.errors, 1) end
end

local function safe(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then recordError(err) end
    return ok
end

--- weiche Kanten: kein Einrasten aufs Pixelraster (Zier wird frei skaliert)
local function free(t)
    if t.SetSnapToPixelGrid then pcall(t.SetSnapToPixelGrid, t, false) end
    if t.SetTexelSnappingBias then pcall(t.SetTexelSnappingBias, t, 0) end
    return t
end

local function newTex(frame, layer, path, sub)
    local t = frame:CreateTexture(nil, layer, nil, sub)
    if path then t:SetTexture(path) end
    free(t)
    t:Hide()
    return t
end

--- effektive Skalierung (Texturen: die ihres Elternframes)
local function eff(obj)
    local s = num(obj, "GetEffectiveScale")
    if s and s > 0 then return s end
    local ok, p = call(obj, "GetParent")
    s = ok and num(p, "GetEffectiveScale") or nil
    return (s and s > 0) and s or nil
end

local function center(obj)
    local ok, x, y = call(obj, "GetCenter")
    if not ok then return nil end
    return Compat.Num(x), Compat.Num(y)
end

-- Roehrenenden + Rohraufnahmen ----------------------------------------------------------------------------------------------
--- Bildschirm-Lage einer Roehre zum Ring: Kanten des Balkens, Ringmitte, Roehrenmitte ohne eigenen Hoehenversatz (endDy)
--- relativ zur Ringmitte, halber Ring-Durchmesser (alles Bildschirm-Pixel). nil = Rechtecke unlesbar.
local function tubeRect(sk, lb, region)
    local effR, effP, effH = eff(region), eff(sk.anchor), eff(sk.holder)
    local l, r = num(region, "GetLeft"), num(region, "GetRight")
    local _, ry = center(region)
    local px, py = center(sk.anchor)
    if not (effR and effP and effH and l and r and ry and px and py and sk.ringSize) then return nil end
    local ringY = py * effP
    return { effR = effR, effH = effH, l = l * effR, r = r * effR, ringX = px * effP,
        yc = (ry + (lb.regionDy or 0) - (lb.endDy or 0)) * effR - ringY, half = sk.ringSize / 2 * effH }
end

--- Versatz der portraetseitigen Roehrenkante (UI des Balkens), wenn sie dEnd (Bildschirm-Pixel) vor der Ringmitte endet
local function endShift(t, dEnd, mirrored)
    local shift
    if mirrored then
        shift = ((t.ringX - dEnd) - t.r) / t.effR
    else
        shift = ((t.ringX + dEnd) - t.l) / t.effR
    end
    if shift ~= shift or math.abs(shift) > Deco.ENDS_MAX then return nil end
    return shift
end

--- schlichter Ring: Versatz der Roehrenkante und Ring-Aussenpunkt (UI des Holders); nil = unplausibel; 0 = Roehre laeuft
--- am Ring vorbei (rund).
local function bandEnd(t, lb, mirrored)
    local R = Deco.RING
    local yc, half = t.yc, t.half
    local rIn, rMid, rOut = half * R.inner, half * (R.inner + R.outer) / 2, half * R.outer
    if math.abs(yc) >= rMid then return 0 end
    -- gerade Kante des Rahmens (Hoehe hf x 2) muss in jeder Zeile unter dem Ringband liegen: nicht ins Portraet (lo),
    -- moeglichst nicht ueber den Ring hinaus (hi); passt beides nicht, gewinnt das Portraet
    local pad = lb.pad or {}
    local hf = ((lb.h or 10) + (pad.top or 0) + (pad.bottom or 0)) / 2 * t.effR
    local y0, y1 = yc - hf, yc + hf
    local yMin = (y0 <= 0 and y1 >= 0) and 0 or math.min(math.abs(y0), math.abs(y1))
    local yMax = math.max(math.abs(y0), math.abs(y1))
    local lo = math.sqrt(math.max(0, rIn * rIn - yMin * yMin)) + Deco.ENDS_INSET * half
    local hi = math.sqrt(math.max(0, rOut * rOut - yMax * yMax))
    local shift = endShift(t, lo <= hi and (lo + hi) / 2 or lo, mirrored)
    if shift == nil then return nil end
    return shift, true
end

--- Ring mit Aufnahmen: senkrechter Versatz (UI des Balkens) auf die Fenstermitte und Versatz der Roehrenkante (Ende im
--- Sockel); nil = Roehre liegt zu weit neben ihrem Fenster bzw. unplausibel.
local function socketEnd(t, key, mirrored)
    local W = Deco.GEO.socket[key]
    local d = (W.top + W.bot) / 2 * t.half - t.yc
    if math.abs(d) > Skin.SOCKET.maxDy * t.half then return nil end
    local shift = endShift(t, -W.endX * t.half, mirrored)
    if shift == nil then return nil end
    return shift, d / t.effR
end

--- Lage der Aufnahmen-Textur zur Ringmitte (UI): Versatz der Texturmitte x/y (y nach oben) und Kantenlaenge; mirrored =
--- Ring links der Roehren (Spieler, Textur gespiegelt)
function Deco.SocketPlace(ringSize, mirrored)
    local G = Deco.GEO.socket
    local size = ringSize * G.size
    local x = (0.5 - G.cx) * size
    return mirrored and -x or x, (G.cy - 0.5) * size, size
end

local function showSocket(sk, on)
    sk.socketOn = on
    if not sk.socket then return end
    if on then
        local spec = Skin.SPEC[sk.id]
        local x, y, size = Deco.SocketPlace(sk.ringSize, not spec.mirrored)
        sk.socket:ClearAllPoints()
        sk.socket:SetPoint("CENTER", sk.ring, "CENTER", x, y)
        sk.socket:SetSize(size, size)
        if spec.mirrored then sk.socket:SetTexCoord(0, 1, 0, 1) else sk.socket:SetTexCoord(1, 0, 0, 1) end
        sk.socket:Show()
        sk.ring:SetAlpha(0) -- bleibt Anker der Zier (Drachen, Marker, Plakette)
    else
        sk.socket:Hide()
        sk.ring:SetAlpha(1)
    end
end

local layoutEnds
local function retryEnds(sk)
    if not (C_Timer and C_Timer.After) or (sk.endsTries or 0) >= Deco.ENDS_TRIES then return end
    sk.endsTries = (sk.endsTries or 0) + 1
    C_Timer.After(Deco.ENDS_RETRY, function()
        if sk.applied and not sk.endsOk then safe(layoutEnds, sk) end
    end)
end

layoutEnds = function(sk)
    if not (sk.health and sk.anchor) then return end
    local spec = Skin.SPEC[sk.id]
    local parts = { { "health", sk.hb, spec.health }, { "power", sk.mb, spec.power } }
    local rects, okAll = {}, true
    for i, part in ipairs(parts) do
        local lb, region = sk[part[1]], part[2]
        if lb and region and lb.geo then rects[i] = tubeRect(sk, lb, region) end
        if not rects[i] then okAll = okAll and not (lb and region and lb.geo) end
    end
    -- Aufnahmen nur, wenn beide Roehren lesbar sind und je auf ihr Fenster passen
    local socket = sk.socket ~= nil and rects[1] ~= nil and rects[2] ~= nil
    local plan = {}
    for i, part in ipairs(parts) do
        local t = rects[i]
        if t then
            local shift, dy
            if socket then shift, dy = socketEnd(t, part[1], spec.mirrored) end
            if shift == nil then socket = false end
            plan[i] = { shift = shift, dy = dy }
        end
    end
    if sk.socket and rects[1] and rects[2] then showSocket(sk, socket) end
    -- aeussere Kapsel-Enden buendig: Blizzards Ressourcenbalken ist am Ziel anders breit/verankert als der Lebensbalken;
    -- die Ressourcenroehre beginnt aussen genau ueber der Lebensroehre (Ziel links, Spieler rechts)
    local outer = 0
    if rects[1] and rects[2] then
        local a, b = rects[1], rects[2]
        outer = (spec.mirrored and (a.l - b.l) or (a.r - b.r)) / b.effR
        if outer ~= outer or math.abs(outer) > Deco.ENDS_MAX then outer = 0 end
    end
    sk.ends = sk.ends or {}
    for i, part in ipairs(parts) do
        local key, fb, t = part[1], part[3], rects[i]
        local lb = sk[key]
        local shift, open, dy
        if t and socket then
            shift, open, dy = plan[i].shift, true, plan[i].dy
        elseif t then
            shift, open = bandEnd(t, lb, spec.mirrored)
            dy = 0
        end
        if shift == nil then
            if lb then Liquid.SetOpenEnd(lb, nil) end -- kein veraltetes offenes Ende stehen lassen
            if t then okAll = false end
        else
            -- ringseitig offen (keine Kapsel-Rundung, keine Endkappe) nur, wenn das Ende unter dem Ring liegt
            Liquid.SetOpenEnd(lb, open and (spec.mirrored and "right" or "left") or nil)
            local o = (i == 2) and outer or 0
            if spec.mirrored then Liquid.SetEnds(lb, o, shift, dy) else Liquid.SetEnds(lb, shift, o, dy) end
            Liquid.Layout(lb, part[2], nil, fb[1], fb[2])
        end
        sk.ends[key] = shift
    end
    sk.endsOk = okAll
    if not okAll then retryEnds(sk) end
end

-- Aufbau ------------------------------------------------------------------------------------------------------------------
--- Symbolgroesse (Profil, nur eigene Zahl) und die mitwachsenden Abstaende zwischen/unter den Symbolen
local function auraMetrics()
    local A, R = Deco.AURA, Skin.AURA_SIZE
    local s = Skin.GetConfig().auraSize
    if type(s) ~= "number" or s < R.min or s > R.max then s = R.default end
    local k = s / A.refSize
    return s, math.max(1, math.floor(A.gap * k + 0.5)), math.max(1, math.floor(A.rowGap * k + 0.5))
end

--- Groesse eines Aura-Knopfes setzen: Knopf, Symbol-Einzug (innerhalb der Fassung), Stapelzahl-Schrift
local function sizeAura(f, parts, s)
    local A, G = Deco.AURA, Deco.GEO
    pcall(f.SetSize, f, s, s)
    local inset = s * (1 - G.aura.inner * A.iconFill) / 2
    local icon = parts.icon
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
    icon:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
    if parts.count then Skin.SetFont(parts.count, math.max(7, math.floor(s * 0.5 + 0.5))) end
end

local function initAura(f)
    local icon = f:CreateTexture(nil, "ARTWORK")
    local parts = { icon = icon }
    S.auraFrames[f] = parts
    sizeAura(f, parts, (auraMetrics()))
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if f.CreateMaskTexture then
        local okM, m = pcall(f.CreateMaskTexture, f)
        if okM and m then
            pcall(m.SetTexture, m, Deco.TEX.mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            m:SetAllPoints(icon)
            pcall(icon.AddMaskTexture, icon, m)
        end
    end
    if not call(f, "SetIcon", icon) then S.auraInitFail = true end -- ohne SetIcon: leere Reihe => Rueckfall auf Blizzard
    local okC, cd = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate")
    if okC and cd then
        cd:SetAllPoints(icon)
        call(cd, "SetSwipeTexture", Deco.TEX.mask)
        call(cd, "SetUseCircularEdge", true)
        call(cd, "SetDrawEdge", false)
        call(cd, "SetHideCountdownNumbers", true)
        call(cd, "SetReverse", true) -- wie Blizzards Ziel-Auren: neu hell, der Kreis dunkelt zum Ablauf hin ab
        call(f, "SetDurationCooldown", cd)
    end
    local top = CreateFrame("Frame", nil, f)
    top:SetAllPoints(f)
    top:SetFrameLevel((num(f, "GetFrameLevel") or 1) + 3)
    local ring = top:CreateTexture(nil, "OVERLAY")
    ring:SetTexture(Deco.TEX.aura)
    ring:SetAllPoints(top)
    free(ring)
    local count = top:CreateFontString(nil, "OVERLAY")
    count:SetPoint("BOTTOMRIGHT", top, "BOTTOMRIGHT", 1, -1)
    parts.count = count
    Skin.SetFont(count, math.max(7, math.floor((auraMetrics()) * 0.5 + 0.5)))
    call(f, "SetApplicationCount", count)
end
Deco.InitAura = initAura

--- Rueckfall: Knoepfe ohne SetIcon (Vorlage anders als erwartet) => eigener Container weg, Blizzards Auren sichtbar
local showShield
local function auraFallback(sk)
    if sk.auras then pcall(sk.auras.Hide, sk.auras) end
    if showShield then showShield(sk, false) end
    sk.auras, sk.auraState = nil, "noicon"
    local r = sk.found and sk.found.Auras
    if r and sk.hidden and sk.hidden[r] then Skin.ShowRegion(sk, r) end
end

--- Hoechstzahl je Gruppe wie Blizzards Zielrahmen (Zahl aus dessen Globals, sonst Rueckfall)
local function auraMax(key)
    local A = Deco.AURA
    local g = key == "buffs" and _G.MAX_TARGET_BUFFS or _G.MAX_TARGET_DEBUFFS
    if type(g) == "number" and g >= 1 and g <= 64 and g == math.floor(g) then return g end
    return key == "buffs" and A.maxBuffs or A.maxDebuffs
end
Deco.AuraMax = auraMax

local function auraLayout(index, newLine)
    local s, gap, rowGap = auraMetrics()
    return { elementSpacing = gap, lineSpacing = rowGap, elementWidth = s, elementHeight = s,
        forceNewLine = newLine, layoutIndex = index }
end

--- Ebenen fuer Schild und eigenen Container: ueber Blizzards (unsichtbaren) Aura-Knoepfen
local function auraLevels(sk)
    local LV = Deco.AURA_LEVEL
    local blizz = sk.found and sk.found.Auras
    local bl = blizz and num(blizz, "GetFrameLevel")
    if not bl then bl = (num(sk.root, "GetFrameLevel") or num(sk.holder, "GetFrameLevel") or 1) + LV.levelFallback end
    local shieldL = bl + LV.shieldLift
    return shieldL, shieldL + LV.ownLift
end

--- Maus-Schild ueber Blizzards Auren: deckungsgleich mit deren Container, faengt Maus und Klicks ab (kein Tooltip einer
--- unsichtbaren Aura); ohne Vorlage oder wenn das Anheften scheitert: kein Schild (Zustand in /vials debug)
local function buildShield(sk, level)
    sk.auraShieldState = "missing"
    local ok, f = pcall(CreateFrame, "Frame", nil, sk.holder, Deco.SHIELD_TEMPLATE)
    if not ok or type(f) ~= "table" then return end
    pcall(f.Hide, f)
    call(f, "SetFrameLevel", level)
    call(f, "EnableMouse", true)
    sk.auraShield, sk.auraShieldState = f, "off"
end

--- Schild an Blizzards Container heften und zeigen (nur wenn Blizzards Auren gerade verborgen sind)
function showShield(sk, on)
    local f = sk.auraShield
    if not f then return end
    local blizz = sk.found and sk.found.Auras
    if not (on and blizz) then
        pcall(f.Hide, f)
        sk.auraShieldState = "off"
        return
    end
    if sk.auraShieldOn ~= blizz then
        call(f, "ClearAllPoints")
        if not call(f, "SetAllPoints", blizz) then
            pcall(f.Hide, f)
            sk.auraShieldState = "noanchor"
            return
        end
        sk.auraShieldOn = blizz
    end
    call(f, "SetFrameLevel", (auraLevels(sk)))
    pcall(f.Show, f)
    sk.auraShieldState = "on"
end
Deco.ShowShield = showShield

--- eigener Aura-Container (Fallback: ohne Vorlage bleibt alles bei Blizzard)
local function buildAuras(sk)
    sk.auraState = "missing"
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, sk.holder, "CustomAuraContainerTemplate")
    if not ok or type(c) ~= "table" or type(field(c, "AddAuraGroup")) ~= "function" then
        if ok and type(c) == "table" then pcall(c.Hide, c) end
        return
    end
    -- Ebene vor dem Anlegen der Gruppen setzen: die Knoepfe entstehen mit AddAuraGroup als Kinder (Ebene + 1)
    local shieldL, ownL = auraLevels(sk)
    call(c, "SetFrameLevel", ownL)
    local sortM, sortD = _G.AuraContainerSortMethod, _G.AuraContainerSortDirection
    local dOpts = { initializeFrame = initAura, maxFrameCount = auraMax("debuffs"), layout = auraLayout(1, false) }
    if type(sortM) == "table" and type(sortD) == "table" and sortM.UnitFrameDebuff and sortD.Normal then
        dOpts.sortMethod, dOpts.sortDirection = sortM.UnitFrameDebuff, sortD.Normal -- eigene Schwaechungen zuerst
    end
    local okU = call(c, "SetUnit", unitOf(sk))
    local ok1 = call(c, "AddAuraGroup", "debuffs", "HARMFUL", dOpts)
    local ok2 = call(c, "AddAuraGroup", "buffs", "HELPFUL",
        { initializeFrame = initAura, maxFrameCount = auraMax("buffs"), layout = auraLayout(2, true) })
    if not (okU and ok1 and ok2) then
        pcall(c.Hide, c)
        sk.auraState = "failed"
        return
    end
    sk.auras, sk.auraState, sk.auraHostile, sk.auraSize = c, "ok", true, (auraMetrics())
    sk.auraCaps = auraMax("debuffs") .. "/" .. auraMax("buffs")
    buildShield(sk, shieldL)
    if S.auraInitFail then auraFallback(sk) end
end

local function buildTarget(sk)
    sk.zBack = newTex(sk.ringFrame, "BORDER")           -- unter uf-ring (ARTWORK desselben Frames)
    sk.zFront = newTex(sk.deco, "BACKGROUND")           -- ueber dem Ring, unter Plakette und Fassungen
    sk.mSock = newTex(sk.deco, "ARTWORK", Deco.TEX.marker, 1)
    sk.mIcon = newTex(sk.deco, "OVERLAY", Deco.TEX.raid)
    sk.qSock = newTex(sk.deco, "ARTWORK", Deco.TEX.markerSmall, 1)
    sk.qIcon = newTex(sk.deco, "OVERLAY")
    sk.gem = newTex(sk.deco, "ARTWORK", Deco.TEX.gem, 2)
    sk.skull = newTex(sk.deco, "OVERLAY", Style and Style.SKULL_TEX)
end

--- PvP-Abzeichen anlegen (Spieler und Ziel): kleine Fassung und Wappen ueber dem Ring
local function buildPvp(sk)
    if not (Deco.PVP_UNIT[sk.id] and sk.deco) then return end
    sk.pvpSock = newTex(sk.deco, "ARTWORK", Deco.TEX.markerSmall, 1)
    sk.pvpIcon = newTex(sk.deco, "OVERLAY", nil, 1)
end

--- Zier am Spieler (1.2.4 W1): dieselben zwei Lagen wie am Ziel (hinten unter dem Ring, vorn darueber), waagerecht gespiegelt
local function buildPlayerZier(sk)
    if sk.id ~= "player" or not (sk.ringFrame and sk.deco) then return end
    sk.pzBack = newTex(sk.ringFrame, "BORDER")
    sk.pzFront = newTex(sk.deco, "BACKGROUND")
end

--- Klassen-Wappen (1.2.4 W2): kleine Fassung wie das PvP-Abzeichen, Klassensymbol in runder Maske
local function buildBadge(sk)
    if not (Deco.BADGE_UNIT[sk.id] and sk.deco) then return end
    sk.cbSock = newTex(sk.deco, "ARTWORK", Deco.TEX.markerSmall, 1)
    sk.cbIcon = newTex(sk.deco, "OVERLAY", nil, 1)
    if type(field(sk.deco, "CreateMaskTexture")) == "function" then
        local okM, m = pcall(sk.deco.CreateMaskTexture, sk.deco)
        if okM and m then
            pcall(m.SetTexture, m, Deco.TEX.mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            m:SetAllPoints(sk.cbIcon)
            pcall(sk.cbIcon.AddMaskTexture, sk.cbIcon, m)
        end
    end
end

function Deco.Build(sk)
    -- Ring mit Aufnahmen: im Ring-Frame neben uf-ring (gleiche Ebene ueber den Roehren, Zier-Hinterlage darunter)
    if Skin.SOCKET.ids[sk.id] then sk.socket = newTex(sk.ringFrame, "ARTWORK", Skin.SOCKET.path) end
    buildPvp(sk)
    buildPlayerZier(sk)
    buildBadge(sk)
    if Skin.Combat then safe(Skin.Combat.Build, sk) end -- Kampf-Schimmer (Combat.lua, nur Spieler)
    if not isTargetKind(sk) then return end
    buildTarget(sk)
    if not sk.preview then buildAuras(sk) end -- Vorschau: keine Auren (der Container zeigte die des echten Ziels)
end

-- Lage --------------------------------------------------------------------------------------------------------------------
local function polar(tex, ring, angle, radius, size)
    local a = math.rad(angle)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", ring, "CENTER", math.cos(a) * radius, math.sin(a) * radius)
    tex:SetSize(size, size)
end

--- Quest-Fassung: Platz haengt von der Zier ab (Boss-Hoerner)
local function placeQuest(sk)
    local Lt = Deco.LAYOUT
    local size = sk.ringSize or 72
    local rm = size / 2 * (Deco.RING.inner + Deco.RING.outer) / 2
    local a = (sk.zKind and Lt.questAngleKind[sk.zKind]) or Lt.questAngle
    local qa = Skin.SPEC.target.mirrored and a or (180 - a)
    polar(sk.qSock, sk.ring, qa, rm, size * Lt.quest)
    polar(sk.qIcon, sk.ring, qa, rm, size * Lt.quest * Lt.questIcon)
    sk.qIconSize = size * Lt.quest * Lt.questIcon
end

local function placeKind(sk)
    local kind = sk.zKind
    placeQuest(sk)
    if not kind then
        sk.zBack:Hide()
        sk.zFront:Hide()
        return
    end
    local G, size = Deco.GEO, sk.ringSize or 72
    local k = size / 2 * Deco.RING.inner / G.rin
    local g = G[kind]
    sk.zBack:SetTexture(Deco.KIND_TEX[kind])
    sk.zBack:ClearAllPoints()
    sk.zBack:SetPoint("TOPLEFT", sk.ring, "CENTER", -g.cx * G.backW * k, g.cy * G.backH * k)
    sk.zBack:SetSize(G.backW * k, G.backH * k)
    sk.zFront:SetTexture(Deco.KIND_TEX[kind] .. "-front")
    sk.zFront:ClearAllPoints()
    if g.tall then
        sk.zFront:SetPoint("TOPLEFT", sk.ring, "CENTER", -g.cx * G.backW * k, g.cy * G.backH * k)
        sk.zFront:SetSize(G.backW * k, G.backH * k)
    else
        sk.zFront:SetPoint("CENTER", sk.ring, "CENTER", 0, 0)
        sk.zFront:SetSize(G.front * k, G.front * k)
    end
    sk.zBack:Show()
    sk.zFront:Show()
end

local function layoutTarget(sk)
    local Lt, G = Deco.LAYOUT, Deco.GEO
    local size = sk.ringSize or 72
    local rm = size / 2 * (Deco.RING.inner + Deco.RING.outer) / 2
    polar(sk.mSock, sk.ring, Lt.markerAngle, rm, size * Lt.marker)
    polar(sk.mIcon, sk.ring, Lt.markerAngle, rm, size * Lt.marker * G.marker.inner * Lt.raidIcon)
    placeKind(sk) -- samt Quest-Fassung (Platz je Zier)
    if sk.plate then
        local ps = num(sk.plate, "GetWidth") or (sk.pw or 58) * Skin.PLATE.badge
        local P = G.level
        sk.gem:ClearAllPoints()
        sk.gem:SetPoint("CENTER", sk.plate, "TOPLEFT", P.gx * ps, -P.gy * ps)
        sk.gem:SetSize(ps * Lt.gem, ps * Lt.gem)
        sk.levelText:ClearAllPoints()
        sk.levelText:SetPoint("CENTER", sk.plate, "TOPLEFT", P.cx * ps, -P.cy * ps)
        sk.levelText:SetSize(2 * P.r * ps, 2 * P.r * ps)
        Skin.SetFont(sk.levelText, math.max(7, math.floor(ps * Lt.levelFont + 0.5)), "level", sk.id)
        sk.skull:ClearAllPoints()
        sk.skull:SetPoint("CENTER", sk.plate, "TOPLEFT", P.cx * ps, -P.cy * ps)
        sk.skull:SetSize(ps * Lt.skull, ps * Lt.skull)
    end
end

--- Auren-Groesse geaendert (/vials auren): vorhandene Knoepfe neu dimensionieren, beide Gruppen neu auslegen
local function resizeAuras(sk, s)
    sk.auraSize = s
    for f, parts in pairs(S.auraFrames) do safe(sizeAura, f, parts, s) end
    local hostile = sk.auraHostile == true
    call(sk.auras, "SetAuraGroupLayout", "debuffs", auraLayout(hostile and 1 or 2, not hostile))
    call(sk.auras, "SetAuraGroupLayout", "buffs", auraLayout(hostile and 2 or 1, hostile))
    call(sk.auras, "UpdateAllAuras")
end

-- ToT neben den Auren (1.2.3 H4) ------------------------------------------------------------------------------------------
--- Blizzards TargetFrameAuraFlowLayoutMixin:GetMaximumLineSizeForLine: nur die ersten constrainedRows Reihen sind
--- eingeschraenkt (narrow), alle weiteren haben die volle Breite; narrow = nil => keine Einschraenkung (ToT unsichtbar)
function Deco.AuraLineSize(line, full, narrow, constrainedRows)
    if narrow and line <= (constrainedRows or 0) then return narrow end
    return full
end

--- Breiten der ersten count Reihen (Blizzards Reihenmodell, fuer Anzeige und Test)
function Deco.AuraLineSizes(count, full, narrow, constrainedRows)
    local out = {}
    for i = 1, count do out[i] = Deco.AuraLineSize(i, full, narrow, constrainedRows) end
    return out
end

--- ToT-Rahmen dieses Rahmens (nil = keiner) und ob er gerade sichtbar ist (wie Blizzards IsTargetOfTargetShown)
local function totOf(sk)
    local get = Deco.TOT_FRAME[sk.id]
    if not get then return nil end
    local ok, f = pcall(get)
    if ok and type(f) == "table" and not Compat.IsSecret(f) then return f end
    return nil
end

local function totShown(tot)
    local ok, v = call(tot, "IsShown")
    return ok and not Compat.IsSecret(v) and v == true
end

--- Reihenbreite neben dem ToT: Blizzards Abzug (122 - TOT_AURA_ROW_WIDTH des Rahmens, Fokus klein 80), zusaetzlich nie ueber
--- die linke Kante des ToT (Bildschirm-Rechtecke, falls lesbar); mindestens ein Symbol, hoechstens die volle Breite
local function totNarrow(sk, tot, full, size)
    local A = Deco.AURA
    local row = Compat.Num(field(sk.root, "TOT_AURA_ROW_WIDTH")) or Compat.Num(_G.TOT_AURA_ROW_WIDTH) or A.totLine
    if row < 1 or row > A.blizzLine then row = A.totLine end
    local narrow = full - (A.blizzLine - row)
    local lb = sk.mb and sk.power or sk.health
    local effC, effT = eff(sk.holder), eff(tot)
    local cl, tl = lb and num(lb.root, "GetLeft"), num(tot, "GetLeft")
    if cl and tl and effC and effT then
        local avail = (tl * effT - cl * effC) / effC - A.totGap
        if avail < narrow then narrow = avail end
    end
    return math.max(size, math.min(narrow, full))
end

--- Eine Breite fuer den Flow-Layout des eigenen Containers. Blizzards Reihenmodell (nur die ersten Reihen kuerzer) laesst
--- sich dort nicht abbilden: der Layout liegt in Blizzards gesicherter Umgebung (Blizzard_AuraContainer, UseSecureEnvironment)
--- und kennt nur EINE Hoechstbreite. Mit sichtbarem ToT gilt darum die eingeschraenkte Breite fuer alle Reihen (kein Symbol
--- unter dem ToT), sonst die volle. Rueckgabe: Breite, eingeschraenkt?
function Deco.AuraLimit(sk, full, size)
    local tot = totOf(sk)
    if not (tot and totShown(tot)) then return full, false end
    -- eine Breite fuer alle Reihen: das Minimum aus Blizzards Reihenmodell, also die eingeschraenkte Breite
    return math.min(full, totNarrow(sk, tot, full, size)), true
end

--- Reihenbreite setzen (nur eigener Container); sk.auraLimit/auraTot fuer /vials debug
local function applyAuraLine(sk)
    local c = sk.auras
    if not c then return end
    local lb = sk.mb and sk.power or sk.health
    local size, gap = auraMetrics()
    local w = lb.w or Skin.SPEC.target.health[1]
    local limit, tot = Deco.AuraLimit(sk, w, size)
    -- Umbruch macht Blizzards Flow-Layout an der Reihenbreite; je_reihe (/vials debug) ist nur die Anzeige, wie viele
    -- Symbole in eine Reihe passen. Die Hoechstzahl bleibt fest (keine Begrenzung auf eine Reihe)
    local n = math.max(1, math.min(Deco.AURA.perRowMax, math.floor((limit + gap) / (size + gap))))
    call(c, "SetFlowLayoutMaximumLineSize", limit)
    sk.auraPerRow, sk.auraLimit, sk.auraTot = n, limit, tot
end

--- ToT erscheint/verschwindet (OnShow/OnHide wie bei Blizzards ConfigureAuraContainer) oder das Ziel des Ziels wechselt
function Deco.SyncAuraLine(sk)
    if not (sk and sk.applied and sk.auras) then return end
    local old = sk.auraLimit
    safe(applyAuraLine, sk)
    if sk.auraLimit ~= old then call(sk.auras, "UpdateAllAuras") end
end

--- HookScript auf OnShow/OnHide des ToT (nur Lesen, kein Eingriff in den geschuetzten Rahmen; wir fassen nur unseren Container an)
local function hookTot(sk)
    local tot = totOf(sk)
    if not tot or S.totHooked[tot] then return end
    local id = sk.id
    local function sync() Deco.SyncAuraLine(Skin.Get(id)) end
    local ok1 = call(tot, "HookScript", "OnShow", sync)
    local ok2 = call(tot, "HookScript", "OnHide", sync)
    if ok1 or ok2 then S.totHooked[tot] = true end
end

--- Hoechstzahl je Gruppe wie Blizzards Rahmen: der kleine Fokus zeigt nur 8 Schwaechungen und keine Staerkungen
--- (FocusFrameMixin:SetSmallSize setzt maxDebuffs = 8, maxBuffs = 0; gross nil = Standard). Nur Lesen der Felder.
local function syncAuraCaps(sk)
    local d = Compat.Num(field(sk.root, "maxDebuffs")) or auraMax("debuffs")
    local b = Compat.Num(field(sk.root, "maxBuffs")) or auraMax("buffs")
    local key = d .. "/" .. b
    if sk.auraCaps == key then return end
    local ok1 = call(sk.auras, "SetAuraGroupMaxFrameCount", "debuffs", d)
    local ok2 = call(sk.auras, "SetAuraGroupMaxFrameCount", "buffs", b)
    if ok1 and ok2 then
        sk.auraCaps = key
        call(sk.auras, "UpdateAllAuras")
    end
end
Deco.SyncAuraCaps = syncAuraCaps

local function layoutAuras(sk)
    local c, A = sk.auras, Deco.AURA
    local size = auraMetrics()
    if sk.auraSize ~= size then resizeAuras(sk, size) end
    local lb = sk.mb and sk.power or sk.health
    local pad = lb.pad or {}
    c:ClearAllPoints()
    c:SetPoint("TOPLEFT", lb.root, "TOPLEFT", 0, -((lb.h or 10) + (pad.bottom or 0) + A.top))
    applyAuraLine(sk)
    if not sk.preview then syncAuraCaps(sk) end
    hookTot(sk)
end

--- PvP-Abzeichen aussen auf dem Ringband (wie die Quest-Fassung), Ziel gespiegelt
local function layoutPvp(sk)
    if not (sk.pvpSock and sk.ring) then return end
    local P, size = Deco.PVP, sk.ringSize or 72
    local rm = size / 2 * (Deco.RING.inner + Deco.RING.outer) / 2
    local mirrored = Skin.SPEC[sk.id] and Skin.SPEC[sk.id].mirrored
    local a = mirrored and (180 - P.angle) or P.angle
    polar(sk.pvpSock, sk.ring, a, rm, size * P.sock)
    polar(sk.pvpIcon, sk.ring, a, rm, size * P.sock * P.icon)
end

--- Klassen-Wappen aussen auf dem Ringband (wie das PvP-Abzeichen), Ziel/Fokus gespiegelt
local function layoutBadge(sk)
    if not (sk.cbSock and sk.ring) then return end
    local B, size = Deco.BADGE, sk.ringSize or 72
    local rm = size / 2 * (Deco.RING.inner + Deco.RING.outer) / 2
    local mirrored = Skin.SPEC[sk.id] and Skin.SPEC[sk.id].mirrored
    local a = mirrored and (180 - B.angle) or B.angle
    polar(sk.cbSock, sk.ring, a, rm, size * B.sock)
    polar(sk.cbIcon, sk.ring, a, rm, size * B.sock * B.icon)
end

--- Zier am Spieler: Lagen wie placeKind (Ziel), aber waagerecht gespiegelt - die Ringmitte der Hinterlage liegt bei 1 - cx,
--- Fluegel und Kamm zeigen nach aussen (links), die Plakette unten links und das PvP-Abzeichen oben links bleiben frei
local function placePlayerZier(sk)
    if not sk.pzBack then return end
    local kind = sk.pzKind
    if not (kind and sk.ring) then
        sk.pzBack:Hide()
        sk.pzFront:Hide()
        return
    end
    local G, size = Deco.GEO, sk.ringSize or 72
    local k = size / 2 * Deco.RING.inner / G.rin
    local g = G[kind]
    local x0, y0 = -(1 - g.cx) * G.backW * k, g.cy * G.backH * k
    sk.pzBack:SetTexture(Deco.KIND_TEX[kind])
    sk.pzBack:SetTexCoord(1, 0, 0, 1)
    sk.pzBack:ClearAllPoints()
    sk.pzBack:SetPoint("TOPLEFT", sk.ring, "CENTER", x0, y0)
    sk.pzBack:SetSize(G.backW * k, G.backH * k)
    sk.pzFront:SetTexture(Deco.KIND_TEX[kind] .. "-front")
    sk.pzFront:SetTexCoord(1, 0, 0, 1)
    sk.pzFront:ClearAllPoints()
    if g.tall then
        sk.pzFront:SetPoint("TOPLEFT", sk.ring, "CENTER", x0, y0)
        sk.pzFront:SetSize(G.backW * k, G.backH * k)
    else
        sk.pzFront:SetPoint("CENTER", sk.ring, "CENTER", 0, 0)
        sk.pzFront:SetSize(G.front * k, G.front * k)
    end
    sk.pzBack:Show()
    sk.pzFront:Show()
end

function Deco.Layout(sk)
    layoutPvp(sk)
    layoutBadge(sk)
    placePlayerZier(sk)
    if Skin.Combat then safe(Skin.Combat.Layout, sk) end
    if sk.zBack then layoutTarget(sk) end
    if sk.auras then safe(layoutAuras, sk) end
    sk.endsTries = 0
    layoutEnds(sk)
end

-- Inhalte -----------------------------------------------------------------------------------------------------------------
--- Klassifikation einer Einheit: kind ("elite"|"rare"|"rareelite"|"boss"|nil), skull (Stufe ??), Rohwert
function Deco.Classify(unit)
    local c = readFlag(_G.UnitClassification, unit)
    local boss = readFlag(_G.UnitIsBossMob, unit) == true
    local lvl = Compat.Num(readFlag(_G.UnitEffectiveLevel or _G.UnitLevel, unit))
    local skull = lvl ~= nil and lvl <= 0
    local kind = (boss or c == "worldboss" or skull) and "boss" or Deco.CLASS[c]
    return kind, skull, type(c) == "string" and c or nil
end

local function unitExists(unit)
    local ok, v = pcall(UnitExists, unit)
    return ok and Compat.Bool(v)
end

--- Schwierigkeitsfarbe (nur angreifbare Ziele); nil = neutral
function Deco.GemColor(unit)
    if readFlag(_G.UnitCanAttack, "player", unit) ~= true then return nil end
    local c
    local cpi = _G.C_PlayerInfo
    local d = readFlag(field(cpi, "GetContentDifficultyCreatureForPlayer"), unit)
    if d ~= nil then c = readFlag(_G.GetDifficultyColor, d) end
    if type(c) ~= "table" then
        local lvl = Compat.Num(readFlag(_G.UnitEffectiveLevel or _G.UnitLevel, unit))
        if lvl and lvl > 0 then c = readFlag(_G.GetCreatureDifficultyColor, lvl) or readFlag(_G.GetQuestDifficultyColor, lvl) end
    end
    local r, g, b = Compat.Num(field(c, "r")), Compat.Num(field(c, "g")), Compat.Num(field(c, "b"))
    if not (r and g and b) then return nil end
    return { r, g, b }
end

--- Stufenzahl wie Skin.updateText (secret nur durchgereicht); Testrahmen: "30"
local function restoreLevel(sk)
    if sk.testFrame then
        sk.levelText:SetText("30")
        return
    end
    if sk.preview then
        sk.levelText:SetText(tostring(sk.previewLevel or 30))
        return
    end
    local ok, lvl = pcall(UnitLevel, unitOf(sk))
    if not ok then return end
    if Compat.IsSecret(lvl) then
        pcall(sk.levelText.SetText, sk.levelText, lvl)
        return
    end
    local n = Compat.Num(lvl)
    if n and n >= 1 then sk.levelText:SetText(tostring(n)) elseif n then sk.levelText:SetText("??") end
end

--- Stufen-Plakette: Stein (Farbe), Totenkopf bei ?? (statt Zahl)
function Deco.UpdateLevel(sk)
    if not sk.gem then return end
    local skull, color
    if sk.preview then
        skull, color = sk.previewKind == "boss", Deco.GEM_TEST
    elseif S.test then
        skull, color = S.test == "boss", Deco.GEM_TEST
    else
        local u = unitOf(sk)
        local _, sk2 = Deco.Classify(u)
        skull, color = sk2, Deco.GemColor(u)
    end
    if skull then
        sk.levelText:SetText("")
        sk.skull:Show()
    else
        sk.skull:Hide()
        restoreLevel(sk) -- nach Totenkopf (Test boss/aus, Klassifikationswechsel) wieder die Zahl
    end
    local c = color or Deco.GEM_NEUTRAL
    sk.gem:SetVertexColor(c[1], c[2], c[3])
    sk.gem:Show()
    sk.gemColor = color and "diff" or "neutral"
end

local function setRaidIcon(tex, idx)
    local fn = _G.SetRaidTargetIconTexture
    if type(fn) == "function" and pcall(fn, tex, idx) then return true end
    local n = Compat.Num(idx)
    if not n then return false end
    local col, row = (n - 1) % 4, math.floor((n - 1) / 4)
    tex:SetTexCoord(col / 4, (col + 1) / 4, row / 4, (row + 1) / 4)
    return true
end

local function refreshMarker(sk)
    local idx
    if S.test then
        idx = 1
    elseif unitExists(unitOf(sk)) then
        local ok, v = pcall(_G.GetRaidTargetIndex, unitOf(sk))
        if ok then idx = v end
    end
    local show
    if Compat.IsSecret(idx) then
        show = setRaidIcon(sk.mIcon, idx) -- secret: nur durchgereicht (SetRaidTargetIconTexture -> SetSpriteSheetCell)
        sk.markerState = show and "secret" or "-"
    else
        local n = Compat.Num(idx)
        show = n ~= nil and n >= 1 and n <= 8 and setRaidIcon(sk.mIcon, n)
        sk.markerState = show and tostring(n) or "-"
    end
    sk.mIcon:SetShown(show and true or false)
    sk.mSock:SetShown(show and true or false)
end

-- Questies Symbol am Zielrahmen: QuestieNameplate.GetTargetFrameIconFrame legt ein Frame (Kind von TargetFrame, Ebene 11,
-- Mittelpunkt RIGHT/RIGHT, quadratisch 16 x Skala) mit Textur .Icon an und zeigt/versteckt es in DrawTargetFrame bzw.
-- HideCurrentTargetFrame. Erkennung (nur lesen): Icon-Pfad aus Questies Tabellen ODER dieser Bauplan (der Client kann
-- GetTexture als Dateinummer liefern, dann passt kein Pfad); Alpha 0 statt Hide (Questie zeigt/versteckt selbst).
local QUESTIE_LEVEL = 11
local function isQuestieTargetFrame(f, tf, isQ)
    if type(field(f, "Icon")) ~= "table" then return false end
    local okT, path = call(field(f, "Icon"), "GetTexture")
    if okT and not Compat.IsSecret(path) and (type(path) == "string" or type(path) == "number") then
        local okQ, v = pcall(isQ, path)
        if okQ and v == true then return true end
    end
    if type(_G.Questie) ~= "table" then return false end
    local okL, lvl = call(f, "GetFrameLevel")
    if not (okL and Compat.Num(lvl) == QUESTIE_LEVEL) then return false end
    local okP, point, rel, relPoint = call(f, "GetPoint", 1)
    if not (okP and point == "RIGHT" and (rel == nil or rel == tf) and (relPoint == nil or relPoint == "RIGHT")) then
        return false
    end
    local w, h = num(f, "GetWidth"), num(f, "GetHeight")
    return w ~= nil and h ~= nil and w > 0 and math.abs(w - h) < 0.01
end

local function syncQuestieTarget(replace)
    local tf = _G.TargetFrame
    local isQ = Style and Style.IsQuestieIcon
    if replace and type(isQ) == "function" and type(tf) == "table" and type(field(tf, "GetChildren")) == "function" then
        local kids = { pcall(tf.GetChildren, tf) }
        for i = 2, #kids do
            local f = kids[i]
            if not S.questieHidden[f] and isQuestieTargetFrame(f, tf, isQ) then
                local okA, a = call(f, "GetAlpha")
                S.questieHidden[f] = (okA and Compat.Num(a)) or 1 -- Original-Alpha merken
                S.questieHiddenN = S.questieHiddenN + 1
            end
            if S.questieHidden[f] then call(f, "SetAlpha", 0) end
        end
        return
    end
    for f, a in pairs(S.questieHidden) do call(f, "SetAlpha", a) end
    S.questieHidden, S.questieHiddenN = setmetatable({}, { __mode = "k" }), 0
end
Deco.SyncQuestieTarget = syncQuestieTarget

local function refreshQuest(sk)
    local want, kind, status = false, nil, "-"
    if S.test then
        want, kind, status = true, "slay", "test"
    elseif unitExists(unitOf(sk)) and Style and Style.QuestSymbol then
        local ok, w, k, st = pcall(Style.QuestSymbol, unitOf(sk))
        if ok then want, kind, status = w == true, k, st end
    end
    sk.questWant, sk.questKind, sk.questStatus = want, kind, status
    if want and not Style then want = false end -- Testmodus ohne Plaketten-Stil: kein Symbol
    if want then
        local tex = kind and Style.OBJ_TEX[kind] or Style.QUEST_TEX
        sk.qIcon:SetTexture(tex)
        local s = sk.qIconSize or 12
        sk.qIcon:SetSize(kind and s or s / 2, s) -- "!" halb so breit wie die Ziel-Symbole (wie an den Plaketten)
    end
    sk.qIcon:SetShown(want)
    sk.qSock:SetShown(want)
    -- Questies Symbol haengt nur am Zielrahmen (nicht am Fokus)
    if not sk.testFrame and sk.id == "target" then syncQuestieTarget(want and kind ~= nil and status == "ok") end
end

--- Klassifikations-Zier
local function refreshKind(sk)
    local kind, _, raw
    if sk.preview then
        local pk = sk.previewKind
        kind = (pk and pk ~= "normal" and Deco.KIND_TEX[pk]) and pk or nil
        raw = "preview"
    elseif S.test then
        kind = S.test ~= "normal" and S.test or nil
        raw = "test"
    elseif unitExists(unitOf(sk)) then
        kind, _, raw = Deco.Classify(unitOf(sk))
    end
    sk.zKind, sk.zRaw = kind, raw
    placeKind(sk)
end

--- Reihenfolge der Auren: bei Gegnern Schwaechungen zuerst, sonst Staerkungen
local function refreshAuras(sk)
    local c = sk.auras
    if not c then return end
    local hostile = readFlag(_G.UnitCanAttack, "player", unitOf(sk)) == true
    if hostile ~= sk.auraHostile then
        sk.auraHostile = hostile
        call(c, "SetAuraGroupLayout", "debuffs", auraLayout(hostile and 1 or 2, not hostile))
        call(c, "SetAuraGroupLayout", "buffs", auraLayout(hostile and 2 or 1, hostile))
    end
    call(c, "UpdateAllAuras")
end

local function refreshTarget(sk)
    refreshKind(sk)
    Deco.UpdateLevel(sk)
    if sk.preview then -- Vorschau: kein Raidmarker, kein Quest-Symbol (haengen am echten Ziel)
        for _, t in ipairs({ sk.mIcon, sk.mSock, sk.qIcon, sk.qSock }) do t:Hide() end
        return
    end
    refreshMarker(sk)
    safe(refreshQuest, sk) -- Questie-Fehler bricht den Rest nicht ab
end

local function hookQuestie()
    if S.questieHooked then return end
    local api = field(_G.Questie, "API")
    local reg = field(api, "RegisterForQuestUpdates")
    if type(reg) ~= "function" then return end
    S.questieHooked = true
    pcall(reg, function() Deco.OnQuest() end)
    local ready = field(api, "RegisterOnReady")
    if type(ready) == "function" then pcall(ready, function() Deco.OnQuest() end) end
end

--- Nach Questies Zielrahmen-Zeichnung (DrawTargetFrame/RedrawFrameIcon) sofort neu abgleichen, statt nur nach Zeitfenster.
--- Nachher-Hook auf Questies eigener Modul-Tabelle (nie auf Blizzard-Frames); fehlt Questie oder das Modul: nichts.
local function hookQuestieNameplate()
    if S.questieNpHooked ~= nil then return end
    local mod
    local loader = _G.QuestieLoader
    local mods = field(loader, "_modules")
    if type(mods) == "table" then mod = field(mods, "QuestieNameplate") end
    if type(mod) ~= "table" then
        if type(field(_G, "Questie")) ~= "table" then return end -- Questie (noch) nicht da: spaeter erneut versuchen
        S.questieNpHooked = false -- Questie da, Modul nicht erreichbar: bleibt beim Zeitfenster
        return
    end
    local ok = type(hooksecurefunc) == "function"
    if ok then
        for _, name in ipairs({ "DrawTargetFrame", "RedrawFrameIcon" }) do
            if type(field(mod, name)) == "function" then
                ok = pcall(hooksecurefunc, mod, name, function() Deco.OnQuestieDraw() end) and ok
            end
        end
    end
    S.questieNpHooked = ok
end

-- PvP-Abzeichen: Stand lesen und zeigen --------------------------------------------------------------------------------
--- Stand der Einheit: "FFA" | "Horde" | "Alliance" | false (kein PvP) | nil (secret/unlesbar: Blizzard zeigt es)
--- Spielregel "PvP-Kontext an Einheitenrahmen aus" (wie Blizzard UnitFrameUtil/TargetFrame): aktiv => kein Symbol
local function pvpContextDisabled()
    local gr, E = _G.C_GameRules, _G.Enum
    local rule = type(E) == "table" and type(E.GameRule) == "table" and E.GameRule.UnitFramePvPContextualDisabled or nil
    if rule == nil or type(gr) ~= "table" then return false end
    return readFlag(gr.IsGameRuleActive, rule) == true
end
Deco.PvpContextDisabled = pvpContextDisabled

function Deco.PvpState(unit)
    if pvpContextDisabled() then return false end
    local ffa = readFlag(_G.UnitIsPVPFreeForAll, unit)
    if ffa == nil then return nil end
    if ffa then return "FFA" end
    local pvp = readFlag(_G.UnitIsPVP, unit)
    if pvp == nil then return nil end
    if not pvp then return false end
    local fn = _G.UnitFactionGroup
    if type(fn) ~= "function" then return nil end
    local ok, tag = pcall(fn, unit)
    if not ok or Compat.IsSecret(tag) or type(tag) ~= "string" then return nil end
    if tag ~= "Horde" and tag ~= "Alliance" then return false end -- neutral (Pandaren ohne Fraktion): kein Symbol
    -- Soeldner (Retail, nur der Spieler wie bei Blizzard): Wappen der anderen Seite
    if unit == "player" and readFlag(_G.UnitIsMercenary, unit) == true then
        tag = tag == "Horde" and "Alliance" or "Horde"
    end
    return tag
end

--- Wappen setzen: Atlas, sonst klassische Datei
local function setPvpTex(tex, kind)
    local atlas = Deco.PVP_ATLAS[kind]
    local ct = _G.C_Texture
    local info = ct and type(ct.GetAtlasInfo) == "function" and select(2, pcall(ct.GetAtlasInfo, atlas)) or nil
    if type(info) == "table" and call(tex, "SetAtlas", atlas) then
        call(tex, "SetTexCoord", 0, 1, 0, 1)
        return "atlas"
    end
    tex:SetTexture(Deco.PVP_FILE[kind])
    local c = Deco.PVP_FILE_COORD
    call(tex, "SetTexCoord", c[1], c[2], c[3], c[4])
    return "datei"
end

--- Abzeichen nach dem Stand der Einheit; Blizzards Teile nur verbergen, solange der Stand lesbar ist
local function refreshPvp(sk)
    if not sk.pvpSock then return end
    local unit = Deco.PVP_UNIT[sk.id]
    local state
    if sk.preview then
        state = sk.id == "player" and Deco.PvpState("player") or false
    elseif not unitExists(unit) or field(sk.root, "smallSize") == true then -- kleiner Fokus: Blizzard zeigt kein PvP
        state = false
    else
        state = Deco.PvpState(unit)
    end
    sk.pvpState = state
    local found = sk.found or {}
    for _, k in ipairs(Deco.PVP_KEYS) do
        local r = found[k]
        if r then
            if state == nil then Skin.ShowRegion(sk, r) else Skin.HideRegion(sk, r) end
        end
    end
    if not state then
        sk.pvpSock:Hide()
        sk.pvpIcon:Hide()
        return
    end
    if sk.pvpKind ~= state then
        sk.pvpKind = state
        sk.pvpTex = setPvpTex(sk.pvpIcon, state)
    end
    sk.pvpSock:Show()
    sk.pvpIcon:Show()
end
Deco.RefreshPvp = function(sk) if sk and sk.applied then safe(refreshPvp, sk) end end

-- Zier am Spieler und Klassen-Wappen (1.2.4 W1/W2) -----------------------------------------------------------------------
--- Einstellungen unitframes.deco ("fuer alle"); fehlt der Abschnitt, die Standards (keine Zier, kein Wappen)
local function decoConfig()
    local ok, c = pcall(Skin.GetConfig)
    local d = ok and type(c) == "table" and c.deco or nil
    if type(d) == "table" and type(d.classBadge) == "table" then return d end
    return { player = "none", classBadge = {} }
end
Deco.Config = decoConfig

--- Zier-Art am Spieler: Test (/vials test spieler, nicht in der Vorschau) vor Profil; nil = keine Zier
function Deco.PlayerKind(sk)
    local want = (S.ptest and not (sk and sk.preview)) and S.ptest or decoConfig().player
    return Deco.PLAYER_KINDS[want] -- "class": Klassen-Ornamente kommen mit 1.2.5, bis dahin still wie "none"
end

local function refreshPlayerZier(sk)
    if not sk.pzBack then return end
    sk.pzKind = Deco.PlayerKind(sk)
    placePlayerZier(sk)
end

--- Portrait-Stil des Rahmens (Eigenwert oder "fuer alle"); nil = unlesbar
local function portraitStyle(id)
    local ok, c = pcall(Skin.GetConfig, id)
    local p = ok and type(c) == "table" and c.portrait or nil
    return type(p) == "table" and p.style or nil
end

--- Klassen-Wappen: lesbarer Klassen-Dateiname der Einheit oder false und Grund ("off" | "classicon" | "-" | "npc").
--- Nur Spieler (UnitIsHumanPlayer bzw. UnitIsPlayer) mit lesbarer, nicht secret Klasse; Vorschau: Klasse des eigenen
--- Charakters auf der Spieler-Buehne und bei Ziel-Art "player"
function Deco.BadgeClass(sk)
    local on = decoConfig().classBadge[sk.id] == true or (sk.id == "player" and S.ptest ~= nil and not sk.preview)
    if not on then return false, "off" end
    if portraitStyle(sk.id) == "classicon" then return false, "classicon" end -- das Portrait zeigt das Symbol schon
    local unit
    if sk.preview then
        if sk.id ~= "player" and sk.previewKind ~= "player" then return false, "npc" end
        unit = "player"
    else
        unit = Deco.BADGE_UNIT[sk.id]
        if not (unit and unitExists(unit)) then return false, "-" end
    end
    local Class = ns.UnitPortrait and ns.UnitPortrait.ClassIcon
    local cls = Class and Class.UnitClassFile and Class.UnitClassFile(unit) or nil
    if not cls then return false, "npc" end
    return cls
end

local function hideBadge(sk)
    sk.cbSock:Hide()
    sk.cbIcon:Hide()
end

local function refreshBadge(sk)
    if not sk.cbSock then return end
    local cls, why = Deco.BadgeClass(sk)
    if not cls then
        sk.cbClass, sk.cbState = nil, why
        hideBadge(sk)
        return
    end
    if sk.cbClass ~= cls then
        local Class = ns.UnitPortrait.ClassIcon
        local mode = Class.SetIcon and Class.SetIcon(sk.cbIcon, cls) or nil
        if not mode then -- weder Atlas noch Kreissymbole: nichts zeigen
            sk.cbClass, sk.cbState = nil, "noicon"
            hideBadge(sk)
            return
        end
        sk.cbClass, sk.cbMode = cls, mode
    end
    sk.cbState = cls
    sk.cbSock:Show()
    sk.cbIcon:Show()
end
Deco.RefreshBadge = function(sk) if sk and sk.applied then safe(refreshBadge, sk) end end

function Deco.Refresh(sk)
    safe(refreshPvp, sk)
    safe(refreshBadge, sk)
    safe(refreshPlayerZier, sk)
    if Skin.Combat then safe(Skin.Combat.Refresh, sk) end
    if not sk.zBack then return end
    refreshTarget(sk)
    if sk.preview then
        sk.endsTries = 0
        layoutEnds(sk)
        return
    end
    safe(refreshAuras, sk)
    hookQuestie()
    hookQuestieNameplate()
    -- Blizzard legt Balken/Klassifikation beim Zielwechsel neu (Kleinvieh: kuerzerer Balken): Enden neu messen, jetzt und
    -- nach dem naechsten Bild; Questie zeichnet sein Symbol im selben Ereignis (Reihenfolge offen): kurz danach erneut
    sk.endsTries = 0
    layoutEnds(sk)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function() if sk.applied then safe(layoutEnds, sk) end end)
        C_Timer.After(Deco.QUESTIE_RECHECK, function() if sk.applied then safe(refreshQuest, sk) end end)
    end
end

--- Blizzards Auren nur verbergen, wenn der eigene Container laeuft (sonst bleiben sie sichtbar)
function Deco.HideBlizzard(sk)
    if sk.pvpSock and sk.pvpState ~= nil and sk.found then -- Blizzard kann sein Symbol neu gesetzt haben
        for _, k in ipairs(Deco.PVP_KEYS) do Skin.HideRegion(sk, sk.found[k]) end
    end
    if S.auraInitFail and sk.auras then auraFallback(sk) end -- spaet erzeugte Knoepfe ohne SetIcon
    if sk.auras and sk.found then Skin.HideRegion(sk, sk.found.Auras) end
    if sk.auras then showShield(sk, sk.found and sk.found.Auras ~= nil) end
end

function Deco.Remove(sk)
    if sk.id == "target" and not sk.preview then syncQuestieTarget(false) end
    for _, key in ipairs({ "health", "power" }) do
        if sk[key] then Liquid.SetOpenEnd(sk[key], nil) end
    end
    if sk.socket then showSocket(sk, false) end
    if Skin.Combat then safe(Skin.Combat.Remove, sk) end
    showShield(sk, false)
    if sk.pvpSock then
        sk.pvpSock:Hide()
        sk.pvpIcon:Hide()
        sk.pvpState, sk.pvpKind = nil, nil
    end
    if sk.cbSock then
        hideBadge(sk)
        sk.cbClass, sk.cbState = nil, nil
    end
    if sk.pzBack then
        sk.pzKind = nil
        placePlayerZier(sk)
    end
end

-- Ereignisse --------------------------------------------------------------------------------------------------------------
Deco.TARGET_IDS = { "target", "focus" } -- Rahmen der Ziel-Art (Zier, Quest-Symbol, Raidmarker, Auren)
local function targetSk(id)
    local sk = Skin.Get(id or "target")
    if sk and sk.applied and sk.zBack then return sk end
    return nil
end

local function eachTarget(fn, unit)
    for _, id in ipairs(Deco.TARGET_IDS) do
        local sk = targetSk(id)
        if sk and (unit == nil or unitOf(sk) == unit) then safe(fn, sk) end
    end
end

--- Questie hat sein Zielrahmen-Symbol gerade (neu) gezeichnet: Lucids Abgleich laeuft im selben Bild
function Deco.OnQuestieDraw()
    local sk = targetSk()
    if sk then safe(refreshQuest, sk) end
end

local function questRefresh()
    S.questPending = false
    eachTarget(refreshQuest)
end

function Deco.OnQuest()
    if S.questPending or not (targetSk("target") or targetSk("focus")) then return end
    S.questPending = true
    if C_Timer and C_Timer.After then
        C_Timer.After(Deco.QUEST_DELAY, questRefresh)
    else
        questRefresh()
    end
end

for _, ev in ipairs({ "QUEST_LOG_UPDATE", "UNIT_QUEST_LOG_CHANGED", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED" }) do
    Compat.TryOn(ev, function() Deco.OnQuest() end)
end
-- PvP-Abzeichen: Flaggen (PvP an/aus, FFA) und Fraktion; nur Spieler und Ziel
local function onPvpEvent(_, unit)
    if unit ~= nil and (type(unit) ~= "string" or Compat.IsSecret(unit)) then return end
    for id in pairs(Deco.PVP_UNIT) do
        if unit == nil or unit == Deco.PVP_UNIT[id] then Deco.RefreshPvp(Skin.Get(id)) end
    end
end
Compat.TryOn("PLAYER_FLAGS_CHANGED", onPvpEvent)
Compat.TryOn("UNIT_FACTION", onPvpEvent)
Compat.TryOn("RAID_TARGET_UPDATE", function() eachTarget(refreshMarker) end)
Compat.TryOn("UNIT_CLASSIFICATION_CHANGED", function(_, unit)
    if type(unit) ~= "string" or Compat.IsSecret(unit) then return end
    eachTarget(function(sk)
        refreshKind(sk)
        Deco.UpdateLevel(sk)
    end, unit)
end)

-- Testmodus /vials test ziel <art> --------------------------------------------------------------------------------
--- eigener Testrahmen (Portraet des Spielers, Ring, Plakette, Zier) fuer den Fall ohne Ziel
local function testFrame()
    if S.tf then return S.tf end
    local T = Deco.TEST_FRAME
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(T.w, T.h)
    f:SetPoint("CENTER", UIParent, "CENTER", T.x, T.y)
    f:SetFrameStrata("MEDIUM")
    local pw = Skin.SPEC.target.portraitSize
    local sk = { id = "target", testFrame = true, holder = f, pw = pw }
    local por = f:CreateTexture(nil, "BACKGROUND")
    por:SetSize(pw, pw)
    por:SetPoint("RIGHT", f, "RIGHT", -24, 0)
    if type(_G.SetPortraitTexture) == "function" then pcall(_G.SetPortraitTexture, por, "player") end
    sk.anchor = por
    sk.ringSize = math.floor(pw * Skin.RING_SCALE + 0.5)
    sk.ringFrame = CreateFrame("Frame", nil, f)
    sk.ringFrame:SetFrameLevel((num(f, "GetFrameLevel") or 1) + 2)
    sk.ring = free(sk.ringFrame:CreateTexture(nil, "ARTWORK"))
    sk.ring:SetTexture(Skin.RING_TEX)
    sk.ring:SetPoint("CENTER", por, "CENTER", 0, 0)
    sk.ring:SetSize(sk.ringSize, sk.ringSize)
    sk.deco = CreateFrame("Frame", nil, f)
    sk.deco:SetFrameLevel((num(f, "GetFrameLevel") or 1) + 3)
    local ps = math.floor(pw * Skin.PLATE.badge + 0.5)
    local inset = math.floor(pw * Skin.PLATE.inset + 0.5)
    sk.plate = free(sk.deco:CreateTexture(nil, "ARTWORK"))
    sk.plate:SetTexture(Skin.PLATE_TEX.badge)
    sk.plate:SetPoint("CENTER", por, "BOTTOMRIGHT", -inset, inset)
    sk.plate:SetSize(ps, ps)
    sk.levelText = sk.deco:CreateFontString(nil, "OVERLAY")
    sk.levelText:SetJustifyH("CENTER")
    local c = Skin.NAME.color
    sk.levelText:SetTextColor(c[1], c[2], c[3])
    buildTarget(sk)
    layoutTarget(sk)
    S.tf = sk
    return sk
end

function Deco.TestKind() return S.test end
function Deco.TestFrame() return S.tf end

--- /vials test ziel <art>; word = Rest der Eingabe
function Deco.TestCommand(word)
    local w = (word or ""):lower():match("^%s*(%S*)") or ""
    local what = Deco.TEST_ARGS[w]
    if not what then
        ns.Print(L.FRAMES_DECO_USAGE)
        return
    end
    S.test = what ~= "off" and what or nil
    local real = targetSk()
    if real then
        safe(refreshTarget, real)
    end
    if S.test and not (real and unitExists("target")) then
        local tf = testFrame()
        tf.holder:Show()
        tf.levelText:SetText("30")
        safe(refreshTarget, tf)
    elseif S.tf then
        S.tf.holder:Hide()
    end
    if S.test then ns.Print(L.FRAMES_DECO_TEST_ON, w) else ns.Print(L.FRAMES_DECO_TEST_OFF) end
end

function Deco.PlayerTestKind() return S.ptest end

--- /vials test spieler <art> (1.2.4): Zier und Klassen-Wappen am Spielerrahmen ohne Einstellung; aus = wieder nach Profil
function Deco.PlayerTestCommand(word)
    local w = (word or ""):lower():match("^%s*(%S*)") or ""
    local what = Deco.PLAYER_TEST_ARGS[w]
    if not what then
        ns.Print(L.FRAMES_PDECO_USAGE)
        return
    end
    S.ptest = what ~= "off" and what or nil
    local sk = Skin.Get("player")
    if sk and sk.applied then
        safe(refreshPlayerZier, sk)
        safe(refreshBadge, sk)
    elseif S.ptest then
        ns.Print(L.FRAMES_PDECO_NOFRAME)
    end
    if S.ptest then ns.Print(L.FRAMES_PDECO_TEST_ON, w) else ns.Print(L.FRAMES_PDECO_TEST_OFF) end
end
Skin.RegisterTest("spieler", function(rest) Deco.PlayerTestCommand(rest) end)
Skin.RegisterTest("player", function(rest) Deco.PlayerTestCommand(rest) end)

-- Diagnose ----------------------------------------------------------------------------------------------------------------
local function fmtEnd(v)
    if v == nil then return "-" end
    return string.format("%.1f", v)
end

function Deco.Debug()
    local yn = function(b) return b and L.NP_YES or L.NP_NO end
    local sk = Skin.Get("target")
    if sk and sk.zBack then
        local blizz = sk.found and sk.found.Auras
        ns.Print("frames.ziel klasse=%s zier=%s totenkopf=%s stein=%s quest=%s art=%s status=%s marker=%s auren=%s je_reihe=%s reihenbreite=%s "
            .. "blizzAuren=%s schild=%s questieVerborgen=%d questieHook=%s test=%s", tostring(sk.zRaw or "-"),
            tostring(sk.zKind or "-"),
            yn(sk.skull and sk.skull:IsShown()), tostring(sk.gemColor or "-"), yn(sk.questWant), tostring(sk.questKind or "!"),
            tostring(sk.questStatus or "-"), tostring(sk.markerState or "-"), tostring(sk.auraState or "-"),
            tostring(sk.auraPerRow or "-"),
            sk.auraLimit and string.format("%d%s", math.floor(sk.auraLimit + 0.5), sk.auraTot and "/tot" or "") or "-", blizz and (sk.auras and "verborgen" or "sichtbar") or "fehlt",
            tostring(sk.auraShieldState or "-"), S.questieHiddenN,
            S.questieNpHooked == nil and "-" or (S.questieNpHooked and "ja" or "nein"), tostring(S.test or "-"))
    else
        ns.Print("frames.ziel aufgebaut=%s test=%s", L.NP_NO, tostring(S.test or "-"))
    end
    local fk = Skin.Get("focus")
    if fk and fk.zBack then
        ns.Print("frames.fokus zier=%s auren=%s reihenbreite=%s hoechstzahl=%s klein=%s", tostring(fk.zKind or "-"),
            tostring(fk.auraState or "-"),
            fk.auraLimit and string.format("%d%s", math.floor(fk.auraLimit + 0.5), fk.auraTot and "/tot" or "") or "-",
            tostring(fk.auraCaps or "-"), yn(field(fk.root, "smallSize") == true))
    end
    local parts, sockets = {}, {}
    for _, id in ipairs(Skin.FRAMES) do
        local s = Skin.Get(id)
        local e = s and s.ends or {}
        parts[#parts + 1] = string.format("%s=%s/%s%s", id, fmtEnd(e.health), fmtEnd(e.power), (s and s.endsOk) and "" or "?")
        if s and s.socket then sockets[#sockets + 1] = id .. ":" .. yn(s.socketOn) end
    end
    local pvp = {}
    for id in pairs(Deco.PVP_UNIT) do
        local s = Skin.Get(id)
        if s and s.pvpSock then
            local st = s.pvpState
            pvp[#pvp + 1] = string.format("%s:%s%s", id, st == nil and "blizzard" or (st or "-"),
                st and ("/" .. tostring(s.pvpTex or "-")) or "")
        end
    end
    table.sort(pvp)
    ns.Print("frames.pvp %s", #pvp > 0 and table.concat(pvp, " ") or "-")
    local badges = {}
    for _, id in ipairs({ "player", "target", "focus" }) do
        local s = Skin.Get(id)
        if s and s.cbSock then badges[#badges + 1] = string.format("%s:%s", id, tostring(s.cbState or "-")) end
    end
    local ps = Skin.Get("player")
    ns.Print("frames.spieler zier=%s profil=%s test=%s wappen=%s", tostring(ps and ps.pzKind or "-"),
        tostring(decoConfig().player), tostring(S.ptest or "-"), #badges > 0 and table.concat(badges, " ") or "-")
    ns.Print("frames.enden %s aufnahmen=%s errors=%d", table.concat(parts, " "),
        #sockets > 0 and table.concat(sockets, ",") or "-", S.errorCount)
    for i, e in ipairs(S.errors) do ns.Print("frames.ziel.error.%d %s", i, (e:gsub("|", "||"))) end
end

ns.AddHelp("HELP_FRAMES_TESTZIEL")
ns.AddHelp("HELP_FRAMES_TESTSPIELER")
