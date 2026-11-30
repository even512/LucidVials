-- Heiler-Spur (Delta 1.2.2, Gruppen- und Raidroehren): verlorenes Leben bleibt als rote Spur im leeren Teil der Roehre stehen und
-- fliesst nach einer einstellbaren Haltezeit in etwa einer Sekunde ab (Richtung aktueller Fuellstand). Weiterer Schaden vor dem
-- Abfliessen vergroessert die Spur, Heilung kuerzt sie von unten (die Spur liegt nie ueber der Fluessigkeit).
--
-- Aufbau (alles ohne Vergleich secret Werte; Leben ist im Kampf oft secret, Lua reicht es nur durch):
--   lb.trail  der Anker: dieselbe unsichtbare StatusBar wie bei der Schadensspur (Liquid.lua). Sie bekommt den echten (ggf. secret)
--             Wert per SetValue; ihre Fuellung bleibt unsichtbar, nur ihr rechtes Ende (lb.trailTex) zaehlt. Sie bleibt beim
--             ALTEN Stand stehen, solange die Haltezeit laeuft; die Engine legt die Kante, Lua liest nichts.
--   lb.hot    Clip-Frame (Ebene der Glut, ueber der Fluessigkeit): links begrenzt am Fuellungsende der Fluessigkeit (lb.barTex), rechts
--             die Roehre. Darin "rote Fluessigkeit": dieselben Texturen wie die Fuellung (Grundtextur np-fill + Koerper uf-body), nur
--             dunkel blutrot getoent und leicht durchscheinend, mit Luftspalt wie die Fluessigkeit (Oberkante auf Hoehe des Spiegels),
--             feiner Oberflaechenlinie und weichem helleren Auslauf am Ende. Sie haengt rechts am Anker und reicht nach links ueber die
--             ganze Roehre. Sichtbar ist so genau der Abschnitt [aktueller Stand, Anker]; liegt der Anker links vom Fuellungsende
--             (Heilung), ist nichts zu sehen. Dieselbe Kapselmaske wie die Roehre; Rahmen/Glas der Roehre liegen darueber.
--   Abfliessen  eine Engine-Animation (Scale in x um den linken Rand des Clips = das Fuellungsende, dazu Alpha): die Spur schrumpft
--             auf das Fuellungsende zu. Kein Wert wird gerechnet oder angefasst; danach setzt Lua den Anker auf den aktuellen Wert.
-- "Neuer Schaden" ohne Vergleich secret Werte:
--   lesbare Werte (ausserhalb des Kampfs, Testrahmen): Fallen = Schaden, Steigen = Heilung (Compat.Num liefert bei secret nil).
--   Ereignis UNIT_COMBAT (LiquidFx meldet es, wenn die Treffer-/Heil-Effekte der Roehre an sind): Heal.Hint sagt die Richtung der
--   naechsten Aenderung (oder macht die eben als Schaden gezaehlte Aenderung rueckgaengig).
--   sonst (secret, kein Ereignis): JEDE Aenderung gilt vorsichtig als Schaden, d. h. die Spur bleibt stehen und die Haltezeit
--   beginnt neu. Eine Heilung hinterlaesst so hoechstens eine unsichtbare (Anker unter dem Fuellungsende) Haltezeit. Damit der Anker
--   in einem langen Kampf nicht veraltet, wird die Kette (Haltezeit, die immer neu beginnt) nach chain x Haltezeit gekappt:
--   der Anker rueckt auf den Stand VOR der aktuellen Aenderung.
-- Leistung: je Roehre nur ein paar Felder; ohne laufende Spur (lb.htState = nil) kostet die Roehre je Bild einen nil-Vergleich in
-- Liquid.Step, es gibt keinen Timer und keine Animation.
local _, ns = ...
local Compat = ns.Compat

local Heal = {}
ns.LiquidHeal = Heal

-- base/color/alpha: dunkles Blutrot (Grundtextur, Koerper), leicht durchscheinend, nicht greller als die gruene Fuellung (unabhaengig
-- von Klassenfarbe und Toenung); rim*: feine Oberflaechenlinie (Hoehe x Roehrenhoehe, mindestens 1 px); edge*: weicher hellerer Auslauf
-- am Ende der Spur (Breite x Roehrenhoehe, mindestens 1 px); drain: Dauer des Abfliessens (s); minScale: Endwert der Breite (nie 0);
-- chain: laengste Kette in Haltezeiten (nur unlesbare Werte); hint: so lange (s) gilt eine Ereignismeldung fuer die naechste/letzte
-- Aenderung; hold: erlaubter Bereich der Haltezeit (s), Standard
Heal.TRAIL = { base = { 0.30, 0.03, 0.05 }, baseAlpha = 0.9, color = { 0.62, 0.07, 0.08 }, alpha = 0.72,
    rim = { 0.95, 0.45, 0.40 }, rimAlpha = 0.4, rimH = 0.07, edgeColor = { 0.85, 0.22, 0.20 }, edgeAlpha = 0.5, edgeW = 0.45, drain = 1.0,
    minScale = 0.02, chain = 2, hint = 0.3, holdMin = 1, holdMax = 5, holdDefault = 2 }

local function now() return type(GetTime) == "function" and GetTime() or 0 end

local function free(t)
    if t.SetSnapToPixelGrid then pcall(t.SetSnapToPixelGrid, t, false) end
    if t.SetTexelSnappingBias then pcall(t.SetTexelSnappingBias, t, 0) end
    return t
end

local function newMask(frame, path)
    local ok, m = pcall(frame.CreateMaskTexture, frame)
    if not ok or not m then return nil end
    if not pcall(m.SetTexture, m, path, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") then return nil end
    return m
end

local function addMask(t, m) if t and m then pcall(t.AddMaskTexture, t, m) end end

--- Wert an die Anker-Bar (secret erlaubt, nur durchgereicht); m = Interpolationsmodus oder nil
local function setValue(bar, v, m)
    if m ~= nil and pcall(bar.SetValue, bar, v, m) then return end
    pcall(bar.SetValue, bar, v)
end

--- Anker sofort auf den Wert (kein Gleiten): Abfliessen beendet, Einrasten, Zuruecksetzen
local function anchorNow(lb, value, n)
    setValue(lb.trail, value, ns.Liquid.ImmediateMode())
    lb.htAN = n
end

--- Anker mit demselben Gleiten wie die Fluessigkeit (Heilung ausserhalb einer Spur): beide Bars laufen im Gleichschritt, die
--- Spur blitzt nicht kurz hinter der noch steigenden Fluessigkeit auf
local function anchorGlide(lb, value, n)
    setValue(lb.trail, value, ns.Liquid.GlideMode(lb))
    lb.htAN = n
end

-- Anlegen ---------------------------------------------------------------------------------------------------------------------
--- Abfliess-Animation (Scale in x um den linken Rand + Alpha); nil, wenn der Client keine Animationen kennt (dann verschwindet die
--- Spur nach der Haltezeit sofort)
local function newDrain(hot)
    local T = Heal.TRAIL
    local okG, g = pcall(hot.CreateAnimationGroup, hot)
    if not okG or type(g) ~= "table" then return nil end
    local okA, al = pcall(g.CreateAnimation, g, "Alpha")
    if not okA or type(al) ~= "table" then return nil end
    pcall(al.SetOrder, al, 1)
    pcall(al.SetDuration, al, T.drain)
    pcall(al.SetFromAlpha, al, 1)
    pcall(al.SetToAlpha, al, 0)
    pcall(al.SetSmoothing, al, "IN")
    local okS, sc = pcall(g.CreateAnimation, g, "Scale")
    if okS and type(sc) == "table" then
        pcall(sc.SetOrder, sc, 1)
        pcall(sc.SetDuration, sc, T.drain)
        if type(sc.SetScaleFrom) == "function" and type(sc.SetScaleTo) == "function" then
            pcall(sc.SetScaleFrom, sc, 1, 1)
            pcall(sc.SetScaleTo, sc, T.minScale, 1)
        elseif type(sc.SetFromScale) == "function" and type(sc.SetToScale) == "function" then
            pcall(sc.SetFromScale, sc, 1, 1)
            pcall(sc.SetToScale, sc, T.minScale, 1)
        elseif type(sc.SetScale) == "function" then
            pcall(sc.SetScale, sc, T.minScale, 1)
        end
        pcall(sc.SetOrigin, sc, "LEFT", 0, 0)
        pcall(sc.SetSmoothing, sc, "IN_OUT")
    end
    return g
end

--- Lage und Masken (aus Liquid.Layout und beim Anlegen): Clip vom Fuellungsende bis zum Roehrenende, rote Flaeche am Anker
function Heal.Layout(lb)
    local hot = lb.hot
    if not hot then return end
    local h, root = lb.h or 10, lb.root
    local fill = lb.barTex or root
    local piston = lb.style == "piston"
    hot:ClearAllPoints()
    hot:SetPoint("TOPLEFT", fill, "TOPRIGHT", piston and ns.Liquid.PISTON.piston * h * 0.5 or 0, 0)
    hot:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 0, 0)
    local u = lb.under or 0
    local anchor = lb.trailTex or lb.trail
    local T = Heal.TRAIL
    -- Luftspalt wie die Fluessigkeit (Kolben-Kammer: Oberkante gap x Hoehe unter dem Glas, auch mit eigener Fuellhoehe), sonst bis oben
    local top = lb.style == "piston" and ((lb.PP and lb.PP.gap) or ns.Liquid.PISTON.gap) * h or 0
    local width = (lb.w or 100) + 2 * u + 4
    for _, t in ipairs({ lb.hotBase, lb.hotBody }) do
        t:ClearAllPoints()
        t:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, -top)
        t:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 0, 0)
        t:SetWidth(width)
    end
    lb.hotBody:SetTexCoord(0, width / (ns.Liquid.PISTON.bodyTile * h), 0.2, 0.996)
    lb.hotRim:ClearAllPoints()
    lb.hotRim:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, -top)
    lb.hotRim:SetSize(width, math.max(1, T.rimH * h))
    lb.hotEdge:ClearAllPoints()
    lb.hotEdge:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 0, -top)
    lb.hotEdge:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 0, 0)
    lb.hotEdge:SetWidth(math.max(1, T.edgeW * h))
    local m = lb.hotMask
    if m then
        if lb.maskPath then pcall(m.SetTexture, m, lb.maskPath, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
        m:ClearAllPoints()
        m:SetPoint("TOPLEFT", root, "TOPLEFT", -u, 0)
        m:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", u, 0)
    end
end

--- Bauteile der Heiler-Spur einer Roehre anlegen (beim ersten Einschalten); true, wenn vorhanden
local function ensure(lb)
    if lb.hot then return true end
    local T = Heal.TRAIL
    local okF, hot = pcall(CreateFrame, "Frame", nil, lb.root)
    if not okF or not hot then return false end
    pcall(hot.SetClipsChildren, hot, true)
    lb.hot = hot
    -- wie die Fuellung: Grundtextur + Koerper (Rauchschwaden) in Blutrot statt einer Farbflaeche
    lb.hotBase = free(hot:CreateTexture(nil, "ARTWORK", nil, 0))
    lb.hotBase:SetTexture(ns.Style.FILL_TEX)
    lb.hotBase:SetVertexColor(T.base[1], T.base[2], T.base[3], T.baseAlpha)
    lb.hotBody = free(hot:CreateTexture(nil, "ARTWORK", nil, 1))
    lb.hotBody:SetTexture(ns.Liquid.BODY_TEX, "REPEAT", "REPEAT")
    lb.hotBody:SetVertexColor(T.color[1], T.color[2], T.color[3], T.alpha)
    lb.hotRim = free(hot:CreateTexture(nil, "ARTWORK", nil, 2))
    lb.hotRim:SetColorTexture(T.rim[1], T.rim[2], T.rim[3], T.rimAlpha)
    lb.hotEdge = free(hot:CreateTexture(nil, "ARTWORK", nil, 3))
    lb.hotEdge:SetTexture(ns.Liquid.FADEIN_TEX, "CLAMP", "CLAMP") -- Rampe 0 -> 1 nach rechts: weicher Auslauf am Ende der Spur
    lb.hotEdge:SetVertexColor(T.edgeColor[1], T.edgeColor[2], T.edgeColor[3], T.edgeAlpha)
    lb.hotMask = newMask(hot, ns.Liquid.MASK_TEX)
    for _, t in ipairs({ lb.hotBase, lb.hotBody, lb.hotRim, lb.hotEdge }) do addMask(t, lb.hotMask) end
    lb.hotGroup = newDrain(hot)
    if lb.level then hot:SetFrameLevel(lb.level + 2) end
    hot:Hide()
    if lb.w then Heal.Layout(lb) end
    return true
end

-- Zustand ---------------------------------------------------------------------------------------------------------------------
-- lb.htState: nil (Ruhe: Anker folgt dem Wert, nichts zu sehen) | "hold" (Spur steht bis lb.htDue) | "drain" (fliesst ab bis lb.htDue)
-- lb.htT0: Beginn der Kette, lb.htSeed: Zeit einer unlesbaren Aenderung, die die Kette aus der Ruhe gestartet hat (fuer Heal.Hint),
-- lb.htPrev: letzter lesbarer Wert, lb.htAN: Stand des Ankers, wenn lesbar, lb.htMax: lesbares Maximum, lb.htHint/htHintAt: Ereignis

--- Spur sofort weg (Animation anhalten, Clip verstecken, Zustand Ruhe); der Anker wird NICHT angefasst
local function clear(lb)
    if lb.hotGroup then pcall(lb.hotGroup.Stop, lb.hotGroup) end
    if lb.hot then lb.hot:Hide() end
    lb.htState, lb.htSeed = nil, nil
end

--- Zuruecksetzen; sync = Anker auf den aktuellen Wert setzen (Standard), sonst nur den Zustand loeschen (Einrasten folgt)
function Heal.Reset(lb, sync)
    clear(lb)
    lb.htHint = nil
    if sync ~= false and lb.valueSet then anchorNow(lb, lb.lastValue, Compat.Num(lb.lastValue)) end
end

--- Haltezeit (neu) beginnen: aus der Ruhe (Kette beginnt), nach Abfliessen (Spur steht wieder voll) oder bei weiterem Schaden
local function hold(lb, t)
    local st = lb.htState
    if st == "drain" and lb.hotGroup then pcall(lb.hotGroup.Stop, lb.hotGroup) end
    if st == nil then lb.htT0 = t end
    lb.htState = "hold"
    lb.htDue = t + lb.htHold
    lb.hot:Show()
    ns.Liquid.Wake()
end

--- Maximum (secret erlaubt, nur verglichen als lesbare Zahl): aendert es sich, gilt der gemerkte lesbare Wert nicht mehr und der
--- naechste Wert ist ein neuer Ausgangsstand (kein Schaden: Anker und Fluessigkeit werden mit dem Maximum neu skaliert)
function Heal.OnMax(lb, maxValue)
    local n = Compat.Num(maxValue)
    if n ~= lb.htMax then lb.htPrev, lb.htAN, lb.htResync = nil, nil, true end
    lb.htMax = n
end

--- Einrasten (Einheitenwechsel, Login): alles auf Anfang, der naechste Wert ist der Ausgangswert
function Heal.OnSnap(lb)
    Heal.Reset(lb, false)
    lb.htPrev, lb.htAN, lb.htSeen, lb.htResync = nil, nil, false, nil
end

--- Wert nach dem Einrasten (die Anker-Bar hat ihn schon): lesbaren Ausgangswert merken
function Heal.OnSnapValue(lb, value)
    local n = Compat.Num(value)
    lb.htPrev, lb.htAN, lb.htSeen, lb.htResync = n, n, true, nil
end

--- Neuer Wert der Lebensroehre (aus Liquid.SetValue, VOR dem Merken von lb.lastValue; secret erlaubt, nie verglichen).
--- Richtung nur aus lesbaren Zahlen (n gegen den letzten lesbaren Wert) oder aus einer Ereignismeldung; sonst unbekannt.
function Heal.OnValue(lb, value)
    local n = Compat.Num(value)
    local prev = lb.htPrev
    lb.htPrev = n
    if not lb.htSeen then -- erster Wert: Ausgangsstand, kein Schaden
        lb.htSeen = true
        anchorNow(lb, value, n)
        return
    end
    if lb.htResync then -- Maximum hat sich geaendert: neuer Ausgangsstand
        lb.htResync = nil
        clear(lb)
        anchorNow(lb, value, n)
        return
    end
    local t = now()
    local dir -- "up" | "down" | nil (unbekannt)
    if n ~= nil and prev ~= nil then
        if n == prev then return end -- nichts geaendert
        dir = n > prev and "up" or "down"
    elseif lb.htHint ~= nil and t - lb.htHintAt <= Heal.TRAIL.hint then
        dir = lb.htHint
    end
    lb.htHint = nil
    local st = lb.htState
    if dir == "up" then
        if st == nil then
            anchorGlide(lb, value, n) -- Ruhe: der Anker folgt der steigenden Fluessigkeit
        elseif n ~= nil and lb.htAN ~= nil and n >= lb.htAN then
            clear(lb) -- lesbar: die Heilung reicht ueber die ganze Spur
            anchorGlide(lb, value, n)
        end -- sonst: die steigende Fluessigkeit deckt die Spur von unten zu, der Anker bleibt
        return
    end
    -- Schaden (bekannt) oder unbekannt (zaehlt vorsichtig als Schaden): Anker bleibt beim alten Stand, Haltezeit beginnt neu
    local T = Heal.TRAIL
    if st == "hold" and dir == nil and t - lb.htT0 >= lb.htHold * T.chain then
        -- Kette zu alt (unlesbar, Dauerkampf): Anker auf den Stand VOR dieser Aenderung ziehen, damit er nicht veraltet
        anchorNow(lb, lb.lastValue, prev)
        lb.htT0 = t
    end
    hold(lb, t)
    if st == nil and dir == nil then lb.htSeed = t end
end

--- Ereignis (UNIT_COMBAT der Einheit, LiquidFx.onGroupCombat): up = Heilung, sonst Schaden. Die Menge ist secret und wird nie gelesen.
--- Eine Heilung, die gerade als (unbekannter) Schaden eine Spur aus der Ruhe gestartet hat, nimmt sie zurueck; sonst gilt die
--- Richtung fuer die naechste unlesbare Aenderung.
function Heal.Hint(lb, up)
    if not lb.htOn then return end
    local t = now()
    if up and lb.htSeed ~= nil and t - lb.htSeed <= Heal.TRAIL.hint and lb.htState == "hold" and lb.htT0 == lb.htSeed then
        clear(lb)
        anchorGlide(lb, lb.lastValue, Compat.Num(lb.lastValue))
        return
    end
    lb.htHint, lb.htHintAt = up and "up" or "down", t
end

--- Je Bild, solange eine Spur steht (aus Liquid.Step, nur wenn lb.htState gesetzt ist): Haltezeit abgelaufen => abfliessen, danach
--- Anker auf den aktuellen Wert und Ruhe
function Heal.Step(lb)
    local st = lb.htState
    if st == nil then return end
    local t = now()
    if t < lb.htDue then return end
    if st == "hold" and lb.hotGroup then
        lb.htState = "drain"
        lb.htDue = t + Heal.TRAIL.drain
        pcall(lb.hotGroup.Stop, lb.hotGroup)
        pcall(lb.hotGroup.Play, lb.hotGroup)
        return
    end
    clear(lb) -- Abfliessen beendet (oder keine Animation: sofort weg)
    if lb.valueSet then anchorNow(lb, lb.lastValue, Compat.Num(lb.lastValue)) end
end

--- Spur ein-/ausschalten und Haltezeit (s, 1..5) setzen (aus Liquid.SetHealerTrail; idempotent, laeuft bei jedem apply). Ein: die
--- kurze Glutspur der Roehre ruht (Liquid.SetOptions), der Anker gilt ab sofort fuer diese Spur.
function Heal.Configure(lb, on, holdSecs)
    local T = Heal.TRAIL
    local secs = T.holdDefault
    if type(holdSecs) == "number" and holdSecs == holdSecs then secs = math.max(T.holdMin, math.min(T.holdMax, holdSecs)) end
    lb.htHold = secs
    if on ~= true then
        if lb.htOn then
            lb.htOn = false
            lb.trailAt = nil
            Heal.Reset(lb)
            lb.trail:SetShown(lb.trailOn)
            lb.glow:SetShown(lb.trailOn)
        end
        return
    end
    if lb.htOn then return end
    if not ensure(lb) then return end
    lb.htOn = true
    lb.epoch = lb.epoch + 1 -- offene Auftraege der Glutspur (Timer) verfallen: sie wuerden den Anker verstellen
    lb.trailAt, lb.trailWait = nil, nil
    lb.trail:Show()
    lb.glow:Hide()
    lb.trail:SetAlpha(0)
    lb.glow:SetAlpha(0)
    lb.htSeen = lb.valueSet == true
    lb.htMax, lb.htResync = Compat.Num(lb.lastMax), nil
    lb.htPrev = nil
    if lb.valueSet then
        local n = Compat.Num(lb.lastValue)
        lb.htPrev = n
        Heal.Reset(lb)
    else
        Heal.Reset(lb, false)
    end
end

--- /vials test treffer: der ganze leere Teil gilt als eben verloren (rote Spur steht die Haltezeit, fliesst dann ab). Liefert false,
--- wenn die Roehre keine Heiler-Spur hat oder noch keinen Wert kennt.
function Heal.TestLoss(lb)
    if not (lb.htOn and lb.valueSet) then return false end
    setValue(lb.trail, lb.lastMax, ns.Liquid.ImmediateMode())
    lb.htAN = nil
    hold(lb, now())
    return true
end
