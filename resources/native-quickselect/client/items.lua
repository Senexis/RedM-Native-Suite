-- Items resources put in the wheels: the item wheels and the fishing wheel show
-- the player's game inventory, so each item is added to (or taken out of) the game
-- inventory under the CHARACTER, in SLOTID_UPGRADE when the item fits it (fishing
-- tackle) and SLOTID_SATCHEL otherwise. The resource that set an item owns it and
-- hears what the player does with it

local Util <const> = NativeLib.Util
local Inventory <const> = NativeLib.Inventory

---@class QuickSelectItem
---@field resource string The resource that set it.
---@field id string|integer The item as that resource named it.
---@field count integer Its count in the wheel.

---@class Items
---@field byHash table<integer, QuickSelectItem> Every resource's items, by the
--- item's unsigned hash.
local Items = {
    byHash = {},
}
NativeQuickSelect.Items = Items

--- Gets an item's unsigned hash from its name or hash.
---@param item any
---@return integer? hash Nil when the item is neither.
local function toHash(item)
    if type(item) == "string" and item ~= "" then return Util.GetHash(item) end
    if math.type(item) == "integer" and item ~= 0 then return Util.ToUnsigned(item) end
    return nil
end

--- Gets the slot an item is added in: SLOTID_UPGRADE for an item that fits it, such
--- as fishing bait and lures, else SLOTID_SATCHEL.
---@param item integer The item's signed hash.
---@return integer slot The slot's hash.
local function getSlot(item)
    if Util.IsTrue(Citizen.InvokeNative(0x780C5B9AE2819807, item, `SLOTID_UPGRADE`, Citizen.ResultAsInteger())) then -- _INVENTORY_FITS_SLOT_ID
        return `SLOTID_UPGRADE`
    end

    return `SLOTID_SATCHEL`
end

--- Makes the game inventory hold an item's count: adds what is missing, takes out
--- what is over.
---@param hash integer The item's unsigned hash.
---@param count integer The count it should have.
local function apply(hash, count)
    local inventory = Inventory.GetId()
    local item = Util.ToSigned(hash)
    local have = InventoryGetInventoryItemCountWithItemid(inventory, item, false) or 0
    if count > have then
        local _, added = Inventory.Add(Inventory.GetCharacter(inventory), item, getSlot(item), {
            quantity = count - have,
            inventory = inventory,
        })
        if not added then
            Util.DebugWarn(NativeLib.RESOURCE, "The game didn't take an item into the inventory, so the wheels won't show it:", {
                { "Item", Util.ToHex(hash) },
            })
        end
    elseif count < have then
        InventoryRemoveInventoryItemWithItemid(inventory, item, have - count, `REMOVE_REASON_DEFAULT`)
    end
end

--- Sets a resource's item's count in the item wheel; 0 takes it out. An item
--- another resource set becomes this resource's.
---@param resource string The resource.
---@param item string|integer The item's name or hash.
---@param count any The count.
---@return boolean ok False when the item or count isn't valid.
function Items.Set(resource, item, count)
    local hash = toHash(item)
    count = tonumber(count)
    if not hash or not count or count < 0 then
        Util.Warn("An item wheel item is an item name or hash, with a count of 0 or more. Ignoring it.", {
            { "Resource", resource },
            { "Item", tostring(item) },
            { "Count", tostring(count) },
        })
        return false
    end

    count = math.floor(count)
    if count == 0 then
        local record = Items.byHash[hash]
        if record and record.resource == resource then
            Items.byHash[hash] = nil
            apply(hash, 0)
        end

        return true
    end

    Items.byHash[hash] = { resource = resource, id = item, count = count }
    apply(hash, count)
    return true
end

--- Gets a resource's items and their counts.
---@param resource string The resource.
---@return table<string|integer, integer> counts By the item as the resource named
--- it.
function Items.GetAll(resource)
    local counts = {}
    for _, record in pairs(Items.byHash) do
        if record.resource == resource then
            counts[record.id] = record.count
        end
    end

    return counts
end

--- Takes every item of a resource out of the wheel, as when it stops; nil takes
--- everyone's.
---@param resource string? The resource.
function Items.RemoveResource(resource)
    for hash, record in pairs(Items.byHash) do
        if resource == nil or record.resource == resource then
            Items.byHash[hash] = nil
            apply(hash, 0)
        end
    end
end

--- Puts every item's count back in the game inventory, in case something else
--- changed it.
function Items.Sync()
    for hash, record in pairs(Items.byHash) do
        apply(hash, record.count)
    end
end

--- Gets who owns an item, for an event: { resource, id } for a resource's item,
--- else the hash.
---@param hash integer? The item's hash, signed or unsigned; nil or 0 for none.
---@return any item
---@return string? owner The resource that owns it.
function Items.Describe(hash)
    if not hash or hash == 0 then return nil, nil end

    hash = Util.ToUnsigned(hash)
    local record = Items.byHash[hash]
    if not record then return hash, nil end
    return { record.resource, record.id }, record.resource
end
