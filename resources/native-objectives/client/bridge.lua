-- The core's side of the API, with one export for each call api.lua makes. The
-- owner of a call is the resource that invoked it; an objective's id names which
-- objective a call is for, so a call for an objective that was hidden or
-- replaced does nothing

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local State <const> = NativeObjectives.State
local Render <const> = NativeObjectives.Render

---@class Bridge
local Bridge = {}
NativeObjectives.Bridge = Bridge

--- Gets the objective on screen when the caller owns it, warning in debug mode when
--- it doesn't.
---@param id integer The objective's id.
---@param call string The call's name, for the warning.
---@return table? objective
local function getOwned(id, call)
    local objective = State.Get(id)
    if Consumers.CheckOwner(objective, call, "An objective call was for an objective that was hidden or replaced, so it does nothing:", { { "Objective", tostring(id) } }) then
        return objective
    end
end

exports("Show", function(definition)
    if type(definition) ~= "table" then
        Util.Warn("An objective needs a definition table, so it doesn't show:", {
            { "Resource", Consumers.GetCaller() },
        })
        return nil
    end

    return State.Show(Consumers.GetCaller(), definition)
end)

exports("SetText", function(id, text)
    if not getOwned(id, "SetText") then return false end
    return State.SetText(id, text)
end)

exports("SetStep", function(id, step, failed)
    if not getOwned(id, "SetStep") then return false end
    return State.SetStep(id, step, failed)
end)

exports("SetSteps", function(id, steps, step)
    if not getOwned(id, "SetSteps") then return false end
    return State.SetSteps(id, steps, step)
end)

exports("SetDuration", function(id, durationMs)
    if not getOwned(id, "SetDuration") then return false end
    return State.SetDuration(id, durationMs)
end)

exports("SetPostKey", function(id, key, value)
    if not getOwned(id, "SetPostKey") then return false end
    return State.SetPostKey(id, key, value)
end)

exports("SetPauseMenu", function(id, value)
    if not getOwned(id, "SetPauseMenu") then return false end
    return State.SetPauseMenu(id, value)
end)

exports("Get", function(id, key)
    local objective = State.Get(id)
    if not objective then return nil end
    return State.GetKey(objective, key)
end)

exports("GetStep", function(id)
    local objective = State.Get(id)
    if not objective then return nil end
    return { step = objective.step, count = objective.count }
end)

exports("Hide", function(id)
    if id == nil then return State.HideOwnedBy(Consumers.GetCaller()) end
    if not getOwned(id, "Hide") then return false end
    return State.Hide(id, "hidden")
end)

exports("IsShown", function(id)
    if id == nil then return State.current ~= nil end
    return State.Get(id) ~= nil
end)

-- A resource's objective goes when the resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        if State.current then
            State.current = nil
            Render.Clear()
        end

        return
    end

    State.HideOwnedBy(resource)
end)
