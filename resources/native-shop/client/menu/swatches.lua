-- Generated swatches: the game draws a swatch from a clothing or horse item into
-- one of the 40 slots of the swatch dictionary (SwatchTxd, slot00..slot39) that
-- nav.lua creates when the shop opens, as the game's own shops do
-- (GenerateSwatchTexture). A swatch { generate = item } resolves to that slot's
-- texture
--
-- We keep slots by item and ped type and reuse the least recently used first. A
-- batch (one strip, one menu at open) never takes back a slot it handed out itself

local Util <const> = NativeLib.Util

---@class Swatches
---@field slots table<integer, table> The item key and the batch that last used
--- each slot, { key, used }, by 0-based slot.
---@field byKey table<string, integer> The slot of each generated swatch, by
--- "hash:ped".
---@field clock integer The current batch.
---@field full boolean Whether we have warned that every slot is taken.
local Swatches = {
    slots = {},
    byKey = {},
    clock = 0,
    full = false,
}
NativeShop.Swatches = Swatches

local SLOT_COUNT <const> = 40
local SWATCH_DICT <const> = "SwatchTxd"
local PED_TYPES <const> = { male = 0, female = 1, horse = 3 }

--- Checks whether a swatch is one the game generates ({ generate = item }).
---@param swatch any The swatch.
---@return boolean
function Swatches.IsGenerated(swatch)
    return type(swatch) == "table" and swatch.generate ~= nil
end

--- Gets the ped type a swatch is generated for: its own, else the player's sex.
---@param swatch table The swatch.
---@return integer? pedType 0 for male, 1 for female, 3 for a horse.
local function getPedType(swatch)
    if swatch.ped then return PED_TYPES[swatch.ped] end

    return Util.IsTrue(IsPedMale(PlayerPedId())) and 0 or 1
end

--- Takes a free slot, else the least recently used one not handed out in this
--- batch.
---@return integer? slot Nil when every slot is in use by this batch.
local function takeSlot()
    for slot = 0, SLOT_COUNT - 1 do
        if not Swatches.slots[slot] then return slot end
    end

    -- Take back the least recently used slot from an earlier batch
    local oldest
    for slot = 0, SLOT_COUNT - 1 do
        local entry = Swatches.slots[slot]
        if entry.used < Swatches.clock and (not oldest or entry.used < Swatches.slots[oldest].used) then
            oldest = slot
        end
    end

    if oldest then
        Swatches.byKey[Swatches.slots[oldest].key] = nil
    end

    return oldest
end

--- Starts a batch: the swatches resolved until the next batch keep their slots.
function Swatches.StartBatch()
    Swatches.clock = Swatches.clock + 1
end

--- Gets the image to write for a swatch: its own, or the slot generated for it.
---@param swatch any The swatch.
---@return any? image Nil when every slot is taken by this batch.
function Swatches.Resolve(swatch)
    if not Swatches.IsGenerated(swatch) then return swatch end

    -- Find the slot of this item and ped type, else generate it into a new one
    local hash = joaat(swatch.generate)
    local ped = getPedType(swatch)
    local key = hash .. ":" .. ped
    local slot = Swatches.byKey[key]
    if slot == nil then
        slot = takeSlot()
        if slot == nil then
            if not Swatches.full then
                Util.Warn(("More than %d generated swatches show at once. The rest show no texture."):format(SLOT_COUNT))
                Swatches.full = true
            end

            return nil
        end

        GenerateSwatchTexture(slot, hash, ped, true)
        Swatches.byKey[key] = slot
        Swatches.slots[slot] = { key = key }
    end

    -- Mark the slot as used by this batch
    Swatches.slots[slot].used = Swatches.clock
    return { SWATCH_DICT, ("slot%02d"):format(slot), color = swatch.color }
end

--- Generates every swatch of a menu's items at once (swatches = "open").
---@param menu table The menu.
---@return integer count How many generated swatches got a slot.
function Swatches.Preload(menu)
    Swatches.StartBatch()
    local count = 0
    for _, item in ipairs(menu.items) do
        local palette = item.values.palette
        if type(palette) == "table" and type(palette.swatches) == "table" then
            for _, swatch in ipairs(palette.swatches) do
                if Swatches.IsGenerated(swatch) and Swatches.Resolve(swatch) then
                    count = count + 1
                end
            end
        end
    end

    return count
end

--- Forgets every slot. The dictionary is destroyed when the shop closes, and its
--- slots go with it.
function Swatches.Reset()
    Swatches.slots = {}
    Swatches.byKey = {}
    Swatches.full = false
end
