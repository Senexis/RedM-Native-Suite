-- The core's side of the API, with one export for each call api.lua makes. A
-- call's owner is the resource that invoked it; a call for a HUD id that was
-- hidden or replaced does nothing

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local State <const> = NativeHud.State
local Timer <const> = NativeHud.Timer
local Render <const> = NativeHud.Render
local Config <const> = NativeHud.Config
local Screen <const> = NativeHud.Screen
local Overlays <const> = NativeHud.Overlays
local Bait <const> = NativeHud.Bait

---@class Bridge
local Bridge = {}
NativeHud.Bridge = Bridge

--- Says, in debug mode, that a call was for a HUD that is no longer on screen.
---@param id integer The HUD's id.
---@param call string The call's name.
local function warnStale(id, call)
    Util.DebugWarn(Consumers.GetCaller(), "A HUD call was for a HUD that was hidden or replaced, so it does nothing:", { { "Call", call }, { "HUD", id } }, "stale:" .. call)
end

--- Gets the HUD on screen when the caller owns it and it has an id.
---@param id integer The HUD's id.
---@param call string The call's name, for the warning.
---@return table? hud
local function getOwned(id, call)
    local hud = State.Get(id)
    if not hud or hud.owner ~= Consumers.GetCaller() then
        warnStale(id, call)
        return nil
    end

    return hud
end

exports("Show", function(definition)
    if type(definition) ~= "table" then
        Util.Warn("A HUD needs a definition table, so it doesn't show:", {
            { "Resource", Consumers.GetCaller() },
        })
        return nil
    end

    return State.Show(Consumers.GetCaller(), definition)
end)

exports("Update", function(id, patch)
    if not getOwned(id, "Update") then return false end
    return State.Update(id, type(patch) == "table" and patch or {})
end)

exports("SetLayout", function(id, layout, patch)
    if not getOwned(id, "SetLayout") then return false end
    return State.SetLayout(id, layout, type(patch) == "table" and patch or nil)
end)

exports("PauseTimer", function(id, paused)
    local hud = getOwned(id, "PauseTimer")
    local timer = hud and hud.parts.timer
    if not timer then return false end

    if paused then
        Timer.Pause(timer)
    else
        Timer.Resume(timer)
    end

    Render.WriteTimer(hud)
    Timer.Refresh()
    return true
end)

exports("Get", function(id, key)
    local hud = State.Get(id)
    if not hud then return nil end
    return State.GetPart(hud, key)
end)

exports("GetTimeMs", function(id)
    local hud = State.Get(id)
    local timer = hud and hud.parts.timer
    return timer and Timer.GetMs(timer) or nil
end)

exports("Pulse", function(id, index)
    local hud = getOwned(id, "Pulse")
    local meter = hud and hud.parts.meters[index]
    if not meter then return false end

    meter.pulse = true
    Render.Apply(hud)
    CreateThread(function()
        Wait(0)
        if State.current == hud then
            meter.pulse = false
            Render.Apply(hud)
        end
    end)

    return true
end)

exports("PlayCountdown", function(id)
    local hud = getOwned(id, "PlayCountdown")
    if not hud then return false end

    if not State.GetLayoutParts(hud.entry).countdown then
        Util.DebugWarn(hud.owner, "The HUD's layout has no 3-2-1 countdown, so it doesn't play:", { { "Layout", State.GetLayoutName(hud.entry) } })
        return false
    end

    Render.WriteCountdown(false)
    Render.WriteCountdown(true)
    CreateThread(function()
        Wait(Config.countdownMs)
        if State.current == hud then
            Render.WriteCountdown(false)
        end
    end)

    return true
end)

exports("Hide", function(id)
    if id == nil then return State.HideOwnedBy(Consumers.GetCaller()) end
    if not getOwned(id, "Hide") then return false end
    return State.Hide(id)
end)

exports("IsShown", function(id)
    if id == nil then return State.current ~= nil end
    return State.Get(id) ~= nil
end)

exports("GetLayouts", function()
    return State.GetLayouts()
end)

-- ===================================================================
-- Bait Counter
-- ===================================================================

exports("SetBaitKey", function(key, value)
    return Bait.Set(key, value, Consumers.GetCaller())
end)

exports("GetBaitKey", function(key)
    return Bait.Get(key)
end)

exports("ShowBait", function()
    Bait.Show(Consumers.GetCaller())
    return true
end)

exports("HideBait", function()
    Bait.Hide()
    return true
end)

exports("IsBaitShown", function()
    return Bait.IsShown()
end)

-- A resource's HUD goes when the resource does, and so do the bait counter's
-- keys it set and the counter when it showed it
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        local hud = State.current
        if hud then
            State.current = nil
            Render.Clear(hud)
        end

        Screen.Release()
        Overlays.Release()
        Bait.Hide()
        return
    end

    State.HideOwnedBy(resource)
    Bait.Forget(resource)
end)
