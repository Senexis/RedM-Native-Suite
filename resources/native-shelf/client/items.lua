-- The shelf items resources add, by item hash, and the store mode. Each item's
-- keys say what the game's prompts show when the player looks at it (its price,
-- which prompts show and which are dimmed) and what the examine card adds to the
-- game's own (the ammo line and the price footer). An item no resource added gets
-- no answer, so the game shows no prompt on it

local Util <const> = NativeLib.Util
local OwnedKeys <const> = NativeLib.OwnedKeys

---@class Items
---@field list table<integer, table> Each item by unsigned hash: id, name, owner
--- and keys.
---@field mode string? The store mode a resource set: "buy" or "steal".
---@field modeOwner string? The resource that set the mode.
---@field changed boolean Whether an item or the mode changed since the game's
--- prompts were last asked again.
local Items = {
    list = {},
    mode = nil,
    modeOwner = nil,
    changed = false,
}
NativeShelf.Items = Items

-- The store modes, as the value the game's shop scripts give the player's ped each
-- frame: Buy and Browse prompts, or Steal. Without one the game shows Take
Items.MODES = {
    buy = 21,
    steal = 18,
}

-- The answer's flag bits, as the game reads them: the buy prompt, the examine
-- prompt (it needs both of its bits), each one dimmed, and a gold price
Items.FLAG_BUY = 1
Items.FLAG_EXAMINE = 2 | 16
Items.FLAG_BUY_DIMMED = 4
Items.FLAG_EXAMINE_DIMMED = 8
Items.FLAG_GOLD = 32

--- Checks a price: a number from 0.
---@param value any
---@return boolean ok
---@return string want
local function checkPrice(value)
    return type(value) == "number" and value >= 0, "a number from 0"
end

--- Checks an image: { dictionary, texture }.
---@param value any
---@return boolean
local function isImage(value)
    return type(value) == "table" and type(value[1]) == "string" and type(value[2]) == "string"
end

--- Checks the ammo line: false, or { current, max, image }.
---@param value any
---@return boolean ok
---@return string want
local function checkAmmo(value)
    local want = "false or { current, max, image = { dictionary, texture } }"
    if value == false then return true, want end
    if type(value) ~= "table" then return false, want end

    local countsOk = type(value.current) == "number" and type(value.max) == "number"
    return countsOk and (value.image == nil or isImage(value.image)), want
end

--- Checks the price footer: false, or a price detail as native-shop's details
--- take it.
---@param value any
---@return boolean ok
---@return string want
local function checkFooter(value)
    return value == false or type(value) == "table", "false or a price detail table"
end

-- The keys of an item
local KEYS <const> = {
    price = { check = checkPrice, default = 0 },
    gold = { check = OwnedKeys.CheckBoolean, default = false },
    buy = { check = OwnedKeys.CheckBoolean, default = true },
    buyEnabled = { check = OwnedKeys.CheckBoolean, default = true },
    examine = { check = OwnedKeys.CheckBoolean, default = true },
    examineEnabled = { check = OwnedKeys.CheckBoolean, default = true },
    ammo = { check = checkAmmo, default = false },
    footer = { check = checkFooter, default = nil },
}

-- The key names, for the problem texts
local KEY_NAMES <const> = "price, gold, buy, buyEnabled, examine, examineEnabled, ammo or footer"

--- Gets an item's id: the unsigned hash of its name or hash.
---@param item any The item's name, such as "consumable_bread_roll", or hash.
---@return integer? id Nil when it is neither.
function Items.ToId(item)
    if type(item) == "string" and item ~= "" then return Util.GetHash(item) end
    if math.type(item) == "integer" and item ~= 0 then return Util.ToUnsigned(item) end
    return nil
end

--- Marks the game's prompts as out of date, so they are asked again.
function Items.MarkChanged()
    Items.changed = true
end

--- Adds an item, or sets keys on one already added.
---@param item any The item's name or hash.
---@param keys table? Any item key.
---@param resource string The resource that adds it, which owns it.
---@return integer? id Nil when the item or a key was refused.
---@return string? problem
function Items.Add(item, keys, resource)
    local id = Items.ToId(item)
    if not id then return nil, "the item should be its name or hash" end
    if keys ~= nil and type(keys) ~= "table" then return nil, "the keys should be a table" end

    local entry = Items.list[id]
    if not entry then
        entry = {
            id = id,
            name = type(item) == "string" and item or nil,
            owner = resource,
            keys = OwnedKeys.New(KEYS, "a shelf item", KEY_NAMES),
        }
        Items.list[id] = entry
    end

    for key, value in pairs(keys or {}) do
        local ok, problem = entry.keys:Set(key, value, resource)
        if not ok then return nil, problem end
    end

    Items.MarkChanged()
    return id
end

--- Gets an item.
---@param id integer The item's id.
---@return table? entry
function Items.Get(id)
    return Items.list[id]
end

--- Sets one key of an item.
---@param id integer The item's id.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Items.SetKey(id, key, value, resource)
    local entry = Items.list[id]
    if not entry then return false, "the item was removed" end

    local ok, problem = entry.keys:Set(key, value, resource)
    if not ok then return false, problem end

    Items.MarkChanged()
    Util.Trace("A shelf item key was set:", {
        { "Item", entry.name or Util.ToHex(id) },
        { "Key", key },
        { "Resource", resource },
    })
    return true
end

--- Gets one key of an item, as it shows.
---@param id integer The item's id.
---@param key string The key.
---@return any value Nil when the item was removed.
function Items.GetKey(id, key)
    local entry = Items.list[id]
    return entry and entry.keys:Get(key)
end

--- Removes an item, so the game shows no prompt on it.
---@param id integer The item's id.
---@return boolean removed False when it was removed already.
function Items.Remove(id)
    if not Items.list[id] then return false end

    Items.list[id] = nil
    Items.MarkChanged()
    return true
end

--- Gets the ids of every item, in order.
---@return integer[] ids
function Items.GetIds()
    local ids = {}
    for id in pairs(Items.list) do
        ids[#ids + 1] = id
    end

    table.sort(ids)
    return ids
end

--- Removes every item a resource added.
---@param resource string The resource.
---@return integer count How many were removed.
function Items.Clear(resource)
    local count = 0
    for _, id in ipairs(Items.GetIds()) do
        if Items.list[id].owner == resource then
            Items.Remove(id)
            count = count + 1
        end
    end

    return count
end

--- Sets the store mode.
---@param mode string? "buy", "steal", or nil for the game's own.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Items.SetMode(mode, resource)
    if mode ~= nil and not Items.MODES[mode] then
        return false, 'the mode should be "buy", "steal" or nil'
    end

    Items.mode = mode
    Items.modeOwner = mode and resource or nil
    Items.MarkChanged()
    Util.Trace("The store mode was set:", {
        { "Mode", mode or "the game's" },
        { "Resource", resource },
    })
    return true
end

--- Checks whether anything needs the worker: an item or a mode.
---@return boolean
function Items.IsActive()
    return next(Items.list) ~= nil or Items.mode ~= nil
end

--- Gives back what a resource set: the items it added go, its keys on other items
--- go back to their defaults, and so does the mode when it set it.
---@param resource string The resource.
function Items.Forget(resource)
    Items.Clear(resource)
    for _, entry in pairs(Items.list) do
        if #entry.keys:Forget(resource) > 0 then
            Items.MarkChanged()
        end
    end

    if Items.modeOwner == resource then
        Items.SetMode(nil, resource)
    end
end

--- Works out the game's answer for an item: its flags and its price, in cents or
--- whole gold.
---@param id integer The item's id.
---@return integer? flags Nil when the item wasn't added.
---@return integer price
function Items.BuildAnswer(id)
    local entry = Items.list[id]
    if not entry then return nil, 0 end

    local keys = entry.keys
    local gold = keys:Get("gold")
    local flags = 0
    if keys:Get("buy") then
        flags = flags | Items.FLAG_BUY
        if not keys:Get("buyEnabled") then
            flags = flags | Items.FLAG_BUY_DIMMED
        end
    end

    if keys:Get("examine") then
        flags = flags | Items.FLAG_EXAMINE
        if not keys:Get("examineEnabled") then
            flags = flags | Items.FLAG_EXAMINE_DIMMED
        end
    end

    if gold then
        flags = flags | Items.FLAG_GOLD
    end

    local price = keys:Get("price")
    return flags, gold and math.floor(price + 0.5) or math.floor(price * 100 + 0.5)
end
