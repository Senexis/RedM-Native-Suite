-- The player's game inventory, as the game's scripts reach it: every item has a
-- GUID under its parent's (the CHARACTER at the root, then e.g. EMOTE_ITEM in
-- SLOTID_EMOTE_ITEM, then each kit emote in its SLOTID_EMOTE_* slot). In Red Dead
-- Online the server fills it; on RedM a resource adds what the game's own systems
-- look for (emotes it equips, gun spinning kits)

local Util <const> = NativeLib.Util
local DataView <const> = NativeLib.DataView

---@class NativeLibInventory
local Inventory = {}
NativeLib.Inventory = Inventory

-- The size of an inventory GUID, as the game's scripts hold it (4 fields of 8
-- bytes)
local GUID_SIZE <const> = 4 * 8

-- The inventory used when the player's ped has none of the player inventories
-- (eInventories)
local DEFAULT_INVENTORY <const> = 1
local MAX_PLAYER_INVENTORY <const> = 9

--- Gets a hash from an item or slot name, or keeps a hash.
---@param value string|integer
---@return integer hash
local function toHash(value)
    return type(value) == "string" and joaat(value) or value
end

--- Gets the player's inventory id (eInventories: 1 story, 2 online, ...).
---@return integer inventory
function Inventory.GetId()
    local id = Citizen.InvokeNative(0x13D234A2A3F66E63, PlayerPedId(), Citizen.ResultAsInteger()) -- _INVENTORY_GET_INVENTORY_ID_FROM_PED
    if type(id) ~= "number" or id < 1 or id > MAX_PLAYER_INVENTORY then return DEFAULT_INVENTORY end
    return id
end

--- Makes an empty GUID: the root, as the parent of the CHARACTER.
---@return DataView guid
function Inventory.NewGuid()
    return DataView.ArrayBuffer(GUID_SIZE)
end

--- Checks whether a GUID points at an item.
---@param guid DataView
---@return boolean
function Inventory.IsValid(guid)
    return Util.IsTrue(Citizen.InvokeNative(0xB881CA836CC4B6D4, guid:Buffer(), Citizen.ResultAsInteger())) -- _INVENTORY_IS_GUID_VALID
end

--- Gets the GUID an item has, or would have, under a parent in a slot.
---@param parent DataView The parent's GUID.
---@param item string|integer The item's name or hash.
---@param slot string|integer The slot's name or hash.
---@param inventory integer? The inventory; the player's when left out.
---@return DataView guid
function Inventory.GetGuid(parent, item, slot, inventory)
    local guid = Inventory.NewGuid()
    Citizen.InvokeNative(0x886DFD3E185C8A89, inventory or Inventory.GetId(), parent:Buffer(), toHash(item), toHash(slot), guid:Buffer(), Citizen.ResultAsInteger()) -- INVENTORY_GET_GUID_FROM_ITEMID
    return guid
end

--- Gets the player's CHARACTER item, the root of everything they carry.
---@param inventory integer? The inventory; the player's when left out.
---@return DataView guid
function Inventory.GetCharacter(inventory)
    return Inventory.GetGuid(Inventory.NewGuid(), "CHARACTER", "SLOTID_NONE", inventory)
end

--- Adds an item under a parent in a slot, as the game's scripts add items
--- (ADD_REASON_DEFAULT).
---@param parent DataView The parent's GUID.
---@param item string|integer The item's name or hash.
---@param slot string|integer The slot's name or hash.
---@param options table? Takes quantity (1) and inventory (the player's).
---@return DataView guid The item's GUID.
---@return boolean added Whether the game took it.
function Inventory.Add(parent, item, slot, options)
    options = options or {}
    local inventory = options.inventory or Inventory.GetId()
    local guid = Inventory.GetGuid(parent, item, slot, inventory)
    local added = Citizen.InvokeNative(0xCB5D11F9508A928D, inventory, guid:Buffer(), parent:Buffer(), toHash(item), toHash(slot), options.quantity or 1, `ADD_REASON_DEFAULT`, Citizen.ResultAsInteger()) -- _INVENTORY_ADD_ITEM_WITH_GUID
    return guid, Util.IsTrue(added)
end

--- Equips or unequips an item.
---@param guid DataView The item's GUID.
---@param equipped boolean
---@param inventory integer? The inventory; the player's when left out.
---@return boolean done
function Inventory.Equip(guid, equipped, inventory)
    return Util.IsTrue(Citizen.InvokeNative(0x734311E2852760D0, inventory or Inventory.GetId(), guid:Buffer(), equipped, Citizen.ResultAsInteger())) -- _INVENTORY_EQUIP_ITEM_WITH_GUID
end
