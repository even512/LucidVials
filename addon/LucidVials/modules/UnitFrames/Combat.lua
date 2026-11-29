-- Einheitenrahmen: Kampf-Schimmer (1.2.0, Nutzerwunsch). Option unitframes.combatGlow (Standard aus, gilt "fuer alle", Reiter
-- Fluessigkeit): ein dezenter roter Schimmer im Vials-Stil legt sich um den Portraet-Ring des Spielers, solange er im Kampf ist
-- (PLAYER_REGEN_DISABLED bis PLAYER_REGEN_ENABLED, beim Laden aus InCombatLockdown). Zwei additive, rot getoente Kopien des
-- Rings (etwas groesser, leise pulsierend) liegen hinter dem Ring; nur eigene Texturen, nichts an Blizzards Rahmen -
-- Blizzards eigenes Kampf-Flackern bleibt, wie es ist. Mini-Vorschau (sk.preview): bei eingeschalteter Option dauerhaft zu
-- sehen, damit der Stil ohne Kampf pruefbar ist. Haengt an den Haken Deco.Build/Layout/Refresh/Remove (Deco.lua).
local _, ns = ...
local Compat = ns.Compat
local Skin = ns.UnitFrameSkin

local Combat = {}
ns.UnitFrameCombat = Combat
Skin.Combat = Combat

-- Lagen: Groesse relativ zum Ring, hoechstes Alpha; Farbe Blutrot, Puls (Alpha-Animation von alpha bis alpha x low, hin und
-- zurueck; die Animation setzt das Alpha absolut) in Sekunden
Combat.LAYERS = { { scale = 1.08, alpha = 0.55 }, { scale = 1.2, alpha = 0.24 } }
Combat.COLOR = { 0.95, 0.12, 0.08 }
Combat.PULSE = { low = 0.4, seconds = 1.2 }

local S = { combat = nil, errors = 0 }

local function safe(fn, ...)
    local ok = pcall(fn, ...)
    if not ok then S.errors = S.errors + 1 end
    return ok
end

local function inCombat()
    if S.combat == nil then
        local ok, v = pcall(InCombatLockdown)
        S.combat = ok and not Compat.IsSecret(v) and v == true
    end
    return S.combat
end

local function enabled()
    local ok, c = pcall(Skin.GetConfig)
    return ok and type(c) == "table" and c.combatGlow == true
end

--- soll der Schimmer an diesem Rahmen leuchten?
function Combat.Wanted(sk)
    return sk ~= nil and sk.id == "player" and sk.applied == true and enabled() and (sk.preview == true or inCombat())
end

function Combat.Build(sk)
    if sk.id ~= "player" or not sk.ringFrame or sk.cg then return end
    local C = Combat.COLOR
    local cg = { layers = {} }
    for i, spec in ipairs(Combat.LAYERS) do
        local t = sk.ringFrame:CreateTexture(nil, "ARTWORK", nil, -3 - i) -- hinter dem Ring (uf-ring: Ebene 0)
        t:SetTexture(Skin.RING_TEX)
        t:SetBlendMode("ADD")
        t:SetVertexColor(C[1], C[2], C[3])
        t:SetAlpha(spec.alpha)
        t:Hide()
        local ok, g = pcall(t.CreateAnimationGroup, t)
        local a
        if ok and g then
            pcall(g.SetLooping, g, "BOUNCE")
            local okA, anim = pcall(g.CreateAnimation, g, "Alpha")
            if okA and anim then
                a = anim
                pcall(a.SetFromAlpha, a, spec.alpha)
                pcall(a.SetToAlpha, a, spec.alpha * Combat.PULSE.low)
                pcall(a.SetDuration, a, Combat.PULSE.seconds * (1 + (i - 1) * 0.25))
                pcall(a.SetSmoothing, a, "IN_OUT")
            end
        end
        cg.layers[i] = { tex = t, group = a and g or nil }
    end
    sk.cg = cg
end

function Combat.Layout(sk)
    local cg = sk.cg
    if not cg then return end
    local size = sk.ringSize
    if type(size) ~= "number" then return end
    for i, spec in ipairs(Combat.LAYERS) do
        local t = cg.layers[i].tex
        t:ClearAllPoints()
        t:SetPoint("CENTER", sk.anchor or sk.ringFrame, "CENTER", 0, 0)
        t:SetSize(size * spec.scale, size * spec.scale)
    end
end

local function show(sk, on)
    local cg = sk.cg
    if not cg or cg.on == on then return end
    cg.on = on
    for _, l in ipairs(cg.layers) do
        if on then
            l.tex:Show()
            if l.group then pcall(l.group.Play, l.group) end
        else
            if l.group then pcall(l.group.Stop, l.group) end
            l.tex:Hide()
        end
    end
end

--- Zustand anwenden (Deco.Refresh bei jedem Anwenden, Kampfereignisse)
function Combat.Refresh(sk)
    if sk and sk.cg then show(sk, Combat.Wanted(sk)) end
end

function Combat.Remove(sk)
    if sk and sk.cg then show(sk, false) end
end

--- Kampfzustand wechselt: den echten Spielerrahmen nachziehen (die Vorschau zeigt den Schimmer unabhaengig davon)
local function onCombat(event)
    S.combat = event == "PLAYER_REGEN_DISABLED"
    local sk = Skin.Get("player")
    if sk then safe(Combat.Refresh, sk) end
end
Compat.TryOn("PLAYER_REGEN_DISABLED", onCombat)
Compat.TryOn("PLAYER_REGEN_ENABLED", onCombat)
