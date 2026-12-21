-- The exports client/api.lua calls, the server's open and close requests, and
-- forgetting a resource that stopped; when this one stops, the HUD and wheel
-- loadout are cleared. Events reach each resource through its dispatcher
-- (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local AbilitiesApp <const> = NativeAbilities.AbilitiesApp
local State <const> = NativeAbilities.State
local Events <const> = NativeAbilities.Events
local Render <const> = NativeAbilities.Render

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
    return AbilitiesApp.Open(options)
end)

export("Close", function()
    AbilitiesApp.Close("script")
end)

export("IsOpen", function()
    return AbilitiesApp.IsOpen()
end)

export("AddCard", State.AddCard)
export("RemoveCard", State.RemoveCard)

export("GetCardIds", function()
    local ids = {}
    for _, card in ipairs(State.cards) do
        ids[#ids + 1] = card.id
    end

    return ids
end)

export("HasCard", function(id)
    return State.byId[id] ~= nil
end)

export("GetTierCount", function(id)
    local card = State.byId[id]
    return card and #card.tiers or 0
end)

export("SetCardKey", State.SetCardKey)
export("GetCardKey", State.GetCardKey)
export("SetTierKey", State.SetTierKey)
export("GetTierKey", State.GetTierKey)
export("SetSlotKey", State.SetSlotKey)
export("GetSlotKey", State.GetSlotKey)
export("Reset", State.Reset)
export("Refuse", Events.Refuse)

export("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

-- The server's NativeAbilities.OpenFor and CloseFor
RegisterNetEvent(NativeAbilities.NAME .. ":open", function(options)
    local ok, reason = AbilitiesApp.Open(type(options) == "table" and options or nil)
    if not ok then
        Util.DebugWarn("abilities", "The server's OpenFor didn't open the abilities app:", {
            { "Reason", tostring(reason) },
        })
    end
end)

RegisterNetEvent(NativeAbilities.NAME .. ":close", function()
    AbilitiesApp.Close("script")
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        AbilitiesApp.CloseNow()
        Render.Clear()
        return
    end

    Consumers.Forget(resource)
end)

-- Close an abilities app a stopped copy of the resource left open, as nothing
-- would handle it
AbilitiesApp.CloseNow()
