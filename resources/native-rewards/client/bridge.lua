-- The exports client/api.lua calls, the server's open and close requests, and
-- forgetting a resource that stopped, with the pass and the tile it set. Events
-- reach each resource through its dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local RewardsApp <const> = NativeRewards.RewardsApp
local State <const> = NativeRewards.State
local Events <const> = NativeRewards.Events
local Toasts <const> = NativeRewards.Toasts

Consumers.AddExports()

--- Adds an export that prints its errors; a failed call returns false and
--- "failed".
---@param name string The export's name.
---@param handler function What the export runs.
local function export(name, handler)
    Consumers.AddExport(name, handler, false, "failed")
end

export("SetListening", function(name, on)
    Consumers.SetListening(Consumers.GetCaller(), name, "after", false, on == true)
end)

export("Open", function(options)
    return RewardsApp.Open(options)
end)

export("Close", function()
    RewardsApp.Close("script")
end)

export("IsOpen", function()
    return RewardsApp.IsOpen()
end)

export("SetPass", function(definition)
    return State.SetPass(definition, Consumers.GetCaller())
end)

export("ClearPass", State.ClearPass)

export("HasPass", function()
    return State.pass ~= nil
end)

export("GetRankCount", function()
    return State.pass and State.GetRankCount(State.pass) or 0
end)

export("SetPassKey", State.SetPassKey)
export("GetPassKey", State.GetPassKey)
export("SetRankKey", State.SetRankKey)
export("GetRankKey", State.GetRankKey)
export("SetRewardKey", State.SetRewardKey)
export("GetRewardKey", State.GetRewardKey)

export("SetTileKey", function(key, value)
    local ok, problem = State.SetTileKey(key, value, Consumers.GetCaller())
    if ok then
        RewardsApp.TileChanged()
    end

    return ok, problem
end)

export("GetTileKey", State.GetTileKey)
export("Refuse", Events.Refuse)

export("ShowNewPass", function(options)
    return Toasts.NewPass(type(options) == "table" and options or {})
end)

export("ShowRankUp", function(rank, options)
    if math.type(rank) ~= "integer" then return false end
    return Toasts.RankUp(rank, type(options) == "table" and options or {})
end)

export("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

-- The server's NativeRewards.OpenFor and CloseFor
RegisterNetEvent(NativeRewards.NAME .. ":open", function(options)
    CreateThread(function()
        local ok, reason = RewardsApp.Open(type(options) == "table" and options or nil)
        if not ok then
            Util.DebugWarn("rewards", "The server's OpenFor didn't open the rewards app:", {
                { "Reason", tostring(reason) },
            })
        end
    end)
end)

RegisterNetEvent(NativeRewards.NAME .. ":close", function()
    RewardsApp.Close("script")
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        RewardsApp.CloseNow()
        return
    end

    Consumers.Forget(resource)
    State.ClearOwned(resource)
    if State.tileDirty then
        RewardsApp.TileChanged()
    end
end)

-- Close a rewards app a stopped copy of the resource left open, as nothing would
-- handle it
RewardsApp.CloseNow()
