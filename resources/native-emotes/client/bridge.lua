-- The exports api.lua calls, and the calls back into each consumer through its
-- dispatcher (NativeLib.Consumers), which runs that resource's handlers: onUse and
-- event listeners. Everything else crosses as plain tables

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Wheel <const> = NativeEmotes.Wheel
local Emotes <const> = NativeEmotes.Emotes
local Checks <const> = NativeEmotes.Checks
local Slots <const> = NativeEmotes.Slots
local Categories <const> = NativeEmotes.Categories

---@class Bridge
local Bridge = {}
NativeEmotes.Bridge = Bridge

--- Runs an emote's onUse handler in its resource.
---@param record EmoteRecord The emote.
---@param event table The use event.
function Bridge.RunUse(record, event)
    Consumers.Call(record.resource, { call = "use", id = record.id, event = event })
end

--- Redraws the wheel when it is open; when it is shut, puts every slot back on its
--- favorite, so the slot buttons use what the wheel would show.
local function redraw()
    if Wheel.isOpen then
        Wheel.Draw()
    elseif Wheel.isReady and not Wheel.isOpening then
        Emotes.ResetShown()
    end
end

--- Forgets everything a resource gave us.
---@param resource string The resource.
local function forgetResource(resource)
    Consumers.Forget(resource)
    Checks.SetEnabled(resource, true)
    Slots.Forget(resource)
    Emotes.RemoveResource(resource)
    redraw()
end

-- ===================================================================
-- Exports
-- ===================================================================

Consumers.AddExports()

exports("AddEmote", function(definition)
    local ok = Emotes.Add(Consumers.GetCaller(), definition)
    redraw()
    return ok
end)

exports("UpdateEmote", function(id, patch)
    local ok = Emotes.Update(Consumers.GetCaller(), id, patch)
    redraw()
    return ok
end)

exports("RemoveEmote", function(id)
    local ok = Emotes.Remove(Consumers.GetCaller(), id)
    redraw()
    return ok
end)

exports("ClearEmotes", function()
    Emotes.RemoveResource(Consumers.GetCaller())
    redraw()
end)

exports("GetEmoteIds", function(category)
    local resource = Consumers.GetCaller()
    local ids = {}
    for name, list in pairs(Emotes.lists) do
        if category == nil or category == name then
            for _, record in ipairs(list) do
                if record.resource == resource then
                    ids[#ids + 1] = record.id
                end
            end
        end
    end

    return ids
end)

exports("Open", function()
    return Wheel.Open(false)
end)

exports("Close", function()
    Wheel.Close("closed")
end)

exports("IsOpen", function()
    return Wheel.isOpen
end)

exports("GetShown", function(category)
    if type(category) ~= "string" or not Categories:HasName(category) then return nil end

    local record = Emotes.GetShown(category)
    if not record then return nil end

    return { record.resource, record.id, record.emote, not record.disabled }
end)

exports("SetWheelKey", function(key, value)
    local ok, problem = Slots.SetWheelKey(key, value, Consumers.GetCaller())
    redraw()
    return ok, problem
end)

exports("SetSlotKey", function(category, key, value)
    local ok, problem = Slots.SetSlotKey(category, key, value, Consumers.GetCaller())
    redraw()
    return ok, problem
end)

exports("AddToInventory", function(emote, slot)
    if type(slot) == "string" and Categories:HasName(slot) then
        slot = Categories:GetSlotId(Categories[slot])
    end

    return Wheel.AddToInventory(Util.ToUnsigned(type(emote) == "string" and joaat(emote) or emote), slot)
end)

exports("Equip", function(category, emote)
    if type(category) ~= "string" or not Categories:HasName(category) then return false end
    if emote ~= nil and emote ~= 0 then
        emote = Util.ToUnsigned(type(emote) == "string" and joaat(emote) or emote)
    end

    return Wheel.Equip(category, emote)
end)

exports("SetEnabled", function(on)
    Checks.SetEnabled(Consumers.GetCaller(), on ~= false)
    if Wheel.isOpen and not Checks.IsEnabled() then
        Wheel.Close("interrupted", "disabled")
    end
end)

exports("IsEnabled", function()
    return Checks.IsEnabled()
end)

exports("SetListening", function(name, phase, all, on)
    Consumers.SetListening(Consumers.GetCaller(), name, phase, all == true, on == true)
end)

exports("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

AddEventHandler("onClientResourceStop", function(resource)
    if resource == GetCurrentResourceName() then return end

    forgetResource(resource)
end)
