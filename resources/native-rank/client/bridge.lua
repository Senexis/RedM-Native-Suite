-- The client's side of the API, with one export for each call client/api.lua
-- makes, and the server's events for what server/api.lua sets. The owner of the
-- bar is the resource that set a key last, on either side: its keys from before
-- stay, another resource's go. Clear only acts on the caller's own rank

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Values <const> = NativeRank.Values
local Bar <const> = NativeRank.Bar

---@class Bridge
---@field owner string? The resource whose rank is on the bar.
local Bridge = { owner = nil }
NativeRank.Bridge = Bridge

--- Checks keys and puts them on the bar for an owner. The owner's own keys from
--- before stay; another resource's go, as the bar becomes this owner's.
---@param owner string The resource setting them.
---@param patch any The keys it gave.
---@param replace boolean? Whether the keys replace every key set before, as the
--- server sends them.
---@return boolean ok
---@return string? problem
local function apply(owner, patch, replace)
    local checked, problem = Values.Check(patch)
    local merged
    if checked then
        local current = nil
        if not replace and Bridge.owner == owner then
            current = Bar.values
        end

        merged, problem = Values.Merge(current, checked)
    end

    if not merged then
        Util.DebugWarn(owner, "A rank's keys are wrong, so the bar doesn't change:", {
            { "Problem", problem },
        })
        return false, problem
    end

    Bridge.owner = owner
    Bar.Write(merged)
    return true
end

--- Puts the bar back on its defaults when an owner's rank is on it.
---@param owner string The resource clearing it.
---@return boolean cleared
local function clear(owner)
    if Bridge.owner ~= owner then return false end

    Bridge.owner = nil
    Bar.Default()
    return true
end

exports("Set", function(patch)
    return apply(Consumers.GetCaller(), patch)
end)

exports("Clear", function()
    local owner = Consumers.GetCaller()
    if clear(owner) then return true end

    Util.DebugWarn(owner, "A rank clear was for a bar this resource doesn't own, so it does nothing:", { { "Owner", Bridge.owner or "none" } })
    return false
end)

exports("Get", function(key)
    if not Bar.values then return nil end
    if key ~= nil then
        if not Values.IsKey(key) then return nil end
        return Util.Copy(Values.Read(Bar.values, key))
    end

    local copy = Util.Copy(Bar.values)
    copy.owner = Bridge.owner
    return copy
end)

-- What the server set or cleared for this player, by the resource that did it
RegisterNetEvent(NativeRank.NAME .. ":set", function(owner, values)
    apply(owner, values, true)
end)

RegisterNetEvent(NativeRank.NAME .. ":name", function(name)
    Bar.SetPlayerName(name)
end)

RegisterNetEvent(NativeRank.NAME .. ":clear", function(owner)
    clear(owner)
end)

-- A resource's rank goes when the resource does; the bar goes when this resource
-- does
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Bar.Clear()
        return
    end

    clear(resource)
end)

-- The wheel shows the defaults from the start, until a resource sets a rank
Bar.Default()

-- Ask the server for this player's rank: it sends again what resources set for
-- them, after a join or after native-rank restarted
CreateThread(function()
    TriggerServerEvent(NativeRank.NAME .. ":ready")
end)
