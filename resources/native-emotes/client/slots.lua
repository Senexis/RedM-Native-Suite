-- The keys of the wheel and of its four slots that aren't an emote's: each is a
-- field the wheel's UI reads, and nil leaves the field to the wheel (the game's
-- own text, or what the wheel shows for its focus and the slot's emotes). The last
-- resource to set a key wins; when it stops, the key goes back to nil

local OwnedKeys <const> = NativeLib.OwnedKeys
local Categories <const> = NativeEmotes.Categories

--- Checks that a value is an image: { dictionary, texture }.
---@param value any The value.
---@return boolean ok
---@return string want
local function checkImage(value)
    return type(value) == "table" and type(value[1]) == "string" and (type(value[2]) == "string" or type(value[2]) == "number"), "{ dictionary, texture }"
end

-- The kinds of value the keys take, each with its check. No key has a default:
-- nil leaves the field to the wheel
local TEXT <const> = { check = OwnedKeys.CheckText }
local BOOLEAN <const> = { check = OwnedKeys.CheckBoolean }
local IMAGE <const> = { check = checkImage }

-- The wheel's keys
local WHEEL_KEYS <const> = {
    manage = BOOLEAN, -- canOpenManageEmotes: the Manage prompt; nil shows it
    hint = TEXT, -- bottom_info_text while no slot is focused
}

-- Each slot's keys
local SLOT_KEYS <const> = {
    name = TEXT, -- center_display_slot.focusedSlotName while the slot is focused
    emptyImage = IMAGE, -- main_dictionary and main_image while the slot is empty
    emptyLabel = TEXT, -- center_display_slot.focusedPrimaryItemName while it is empty
    emptyText = TEXT, -- bottom_info_text while it is empty and focused
    cycler = BOOLEAN, -- slotCyclerVisible; nil shows it while focused with 2+ emotes
    counter = TEXT, -- center_display_slot.focusedEntryCount; nil for "1 of 3"
    counterVisible = BOOLEAN, -- center_display_slot.focusedEntryCountVisible
    labelVisible = BOOLEAN, -- center_display_slot.focusedPrimaryItemVisible
}

---@class Slots
---@field wheel NativeLibOwnedKeysInstance The wheel's keys.
---@field slots table<string, NativeLibOwnedKeysInstance> Each slot's keys, by
--- category.
local Slots = {
    wheel = OwnedKeys.New(WHEEL_KEYS, "the wheel"),
    slots = {},
}
NativeEmotes.Slots = Slots

for _, category in pairs(Categories:GetCases()) do
    Slots.slots[category] = OwnedKeys.New(SLOT_KEYS, "a slot")
end

--- Sets one of the wheel's keys.
---@param key string The key.
---@param value any The value; nil clears it.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Slots.SetWheelKey(key, value, resource)
    return Slots.wheel:Set(key, value, resource)
end

--- Sets one of a slot's keys.
---@param category string The slot's category.
---@param key string The key.
---@param value any The value; nil clears it.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Slots.SetSlotKey(category, key, value, resource)
    local slot = Slots.slots[category]
    if not slot then return false, 'a slot is "actions", "taunts", "reactions" or "greets"' end

    return slot:Set(key, value, resource)
end

--- Gets one of a slot's keys.
---@param category string The slot's category.
---@param key string The key.
---@return any value
function Slots.GetSlotKey(category, key)
    local slot = Slots.slots[category]
    return slot and slot:Get(key)
end

--- Clears every key a resource set, as when it stops.
---@param resource string The resource.
---@return boolean any Whether it had set any.
function Slots.Forget(resource)
    local any = #Slots.wheel:Forget(resource) > 0
    for _, slot in pairs(Slots.slots) do
        if #slot:Forget(resource) > 0 then
            any = true
        end
    end

    return any
end
