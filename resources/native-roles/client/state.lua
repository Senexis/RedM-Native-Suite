-- What the app shows: the roles resources added, each with its ranks and kit
-- items and the properties resources set through their handles, and the open
-- session (the page, the role and tab shown and the focus). Every key is checked
-- here before it is stored

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Records <const> = NativeLib.Records
local Styles <const> = NativeRoles.Styles

---@class State
---@field roles table[] The roles, in the order the cards show.
---@field byId table<string, table> The roles, by id.
---@field session table? The open session, nil while closed.
---@field dirty boolean Whether something changed since the screens were last
--- written.
local State = {
    roles = {},
    byId = {},
    session = nil,
    dirty = false,
}
NativeRoles.State = State

-- The ranks one tab of a role's page shows, as the game's tiers have them
State.TAB_SIZE = 5

-- The most ranks a role may have
State.MAX_RANKS = 200

-- The order roles were added in, for roles with the same order
local addCount = 0

--- Checks that a value is a text the suite takes: a string, a number or a text
--- table.
---@param value any
---@return boolean
local function isText(value)
    return Text.IsText(value)
end

--- Checks that a value is a text, or false to clear it.
---@param value any
---@return boolean
local function isTextOrFalse(value)
    return value == false or isText(value)
end

--- Checks that a value is a boolean.
---@param value any
---@return boolean
local function isBoolean(value)
    return type(value) == "boolean"
end

--- Checks that a value is a number.
---@param value any
---@return boolean
local function isNumber(value)
    return type(value) == "number"
end

--- Checks that a value is an image: { dictionary, texture }.
---@param value any
---@return boolean
local function isImage(value)
    return type(value) == "table" and type(value[1]) == "string" and type(value[2]) == "string"
end

--- Checks that a value is an image, or false for none.
---@param value any
---@return boolean
local function isImageOrFalse(value)
    return value == false or isImage(value)
end

--- Checks that a value is a price: {} (free), { cash = dollars } or { gold = bars
--- }.
---@param value any
---@return boolean
local function isPrice(value)
    if type(value) ~= "table" then return false end
    for key, amount in pairs(value) do
        if (key ~= "cash" and key ~= "gold") or type(amount) ~= "number" or amount < 0 then
            return false
        end
    end

    return not (value.cash and value.gold)
end

--- Checks that a value is a price, or false for none.
---@param value any
---@return boolean
local function isPriceOrFalse(value)
    return value == false or isPrice(value)
end

--- Checks that a value is a number of ranks a role may have.
---@param value any
---@return boolean
local function isRankCount(value)
    return math.type(value) == "integer" and value >= 1 and value <= State.MAX_RANKS
end

--- Checks that a value is a rank to show: a whole number of 0 or more.
---@param value any
---@return boolean
local function isRank(value)
    return math.type(value) == "integer" and value >= 0
end

--- Checks that a value is a retail price to show: a number of 0 or more, or false
--- for none.
---@param value any
---@return boolean
local function isRetail(value)
    return value == false or (type(value) == "number" and value >= 0)
end

-- The keys of a role, each with its check and what a wrong value should be
local ROLE_KEYS <const> = {
    style = {
        check = function(value)
            return value == false or Styles.Has(value)
        end,
        want = "one of the game's roles or false",
    },
    name = { check = isTextOrFalse, want = "a text or false" },
    description = { check = isTextOrFalse, want = "a text or false" },
    tooltip = { check = isTextOrFalse, want = "a text or false" },
    lockedTooltip = { check = isTextOrFalse, want = "a text or false" },
    rankUp = { check = isTextOrFalse, want = "a text or false" },
    image = { check = isImageOrFalse, want = "{ dictionary, texture } or false" },
    badge = { check = isImageOrFalse, want = "{ dictionary, texture } or false" },
    order = { check = isNumber, want = "a number" },
    rankCount = {
        check = isRankCount,
        want = ("a whole number from 1 to %d"):format(State.MAX_RANKS),
    },
    tiers = { check = Records.IsTextList, want = "a list of texts or false" },
    kits = { check = Records.IsTextList, want = "a list of texts or false" },
    locked = { check = isBoolean, want = "a boolean" },
    new = { check = isBoolean, want = "a boolean" },
    rank = { check = isRank, want = "a whole number of 0 or more" },
    progress = { check = isNumber, want = "a number" },
    progressMin = { check = isNumber, want = "a number" },
    progressMax = { check = isNumber, want = "a number" },
    progressText = { check = isTextOrFalse, want = "a text or false" },
    totalText = { check = isTextOrFalse, want = "a text or false" },
    unlockPrice = {
        check = isPriceOrFalse,
        want = "{}, { cash = number }, { gold = number } or false",
    },
    unlockText = { check = isTextOrFalse, want = "a text or false" },
    -- A field the game's rules would otherwise work out; nil gives it back to them
    enabled = { check = isBoolean, want = "a boolean", clearable = true },
    levelText = { check = isText, want = "a text", clearable = true },
    lockVisible = { check = isBoolean, want = "a boolean", clearable = true },
    unlockVisible = { check = isBoolean, want = "a boolean", clearable = true },
    unlockEnabled = { check = isBoolean, want = "a boolean", clearable = true },
    submenuVisible = { check = isBoolean, want = "a boolean", clearable = true },
    submenuEnabled = { check = isBoolean, want = "a boolean", clearable = true },
    title = { check = isText, want = "a text", clearable = true },
    tabText = { check = isText, want = "a text", clearable = true },
    totalVisible = { check = isBoolean, want = "a boolean", clearable = true },
    totalEnabled = { check = isBoolean, want = "a boolean", clearable = true },
}

-- What a role's keys start as
local ROLE_DEFAULTS <const> = {
    style = false,
    name = false,
    description = false,
    tooltip = false,
    lockedTooltip = false,
    rankUp = false,
    image = false,
    badge = false,
    order = 0,
    rankCount = State.TAB_SIZE,
    tiers = false,
    kits = false,
    locked = false,
    new = false,
    rank = 0,
    progress = 0,
    progressMin = 0,
    progressMax = 0,
    progressText = false,
    totalText = false,
    unlockPrice = false,
    unlockText = false,
}

-- The keys of a rank on a role's page
local RANK_KEYS <const> = {
    label = { check = isTextOrFalse, want = "a text or false" },
    description = { check = isTextOrFalse, want = "a text or false" },
    tooltip = { check = isTextOrFalse, want = "a text or false" },
    icon = { check = isImageOrFalse, want = "{ dictionary, texture } or false" },
    image = { check = isImageOrFalse, want = "{ dictionary, texture } or false" },
    retail = { check = isRetail, want = "a number of 0 or more, or false" },
    status = {
        check = function(value)
            return value == "complete" or value == "current" or value == "locked"
        end,
        want = '"complete", "current" or "locked"',
    },
    progress = { check = isNumber, want = "a number" },
    progressMin = { check = isNumber, want = "a number" },
    progressMax = { check = isNumber, want = "a number" },
    progressText = { check = isTextOrFalse, want = "a text or false" },
    given = { check = isBoolean, want = "a boolean" },
    -- A field the game's rules would otherwise work out; nil gives it back to them
    enabled = { check = isBoolean, want = "a boolean", clearable = true },
    unlocked = { check = isBoolean, want = "a boolean", clearable = true },
    promptVisible = { check = isBoolean, want = "a boolean", clearable = true },
    promptEnabled = { check = isBoolean, want = "a boolean", clearable = true },
    lineVisible = { check = isBoolean, want = "a boolean", clearable = true },
    lineEnabled = { check = isBoolean, want = "a boolean", clearable = true },
    lockVisible = { check = isBoolean, want = "a boolean", clearable = true },
    retailText = { check = isText, want = "a text", clearable = true },
}

-- What a rank's keys start as
local RANK_DEFAULTS <const> = {
    label = false,
    description = false,
    tooltip = false,
    icon = false,
    image = false,
    retail = false,
    status = "locked",
    progress = 0,
    progressMin = 0,
    progressMax = 0,
    progressText = false,
    given = false,
}

-- The keys of a kit item
local ITEM_KEYS <const> = {
    rank = {
        check = function(value)
            return math.type(value) == "integer" and value >= 1 and value <= State.MAX_RANKS
        end,
        want = ("a rank from 1 to %d"):format(State.MAX_RANKS),
    },
    label = { check = isTextOrFalse, want = "a text or false" },
    description = { check = isTextOrFalse, want = "a text or false" },
    tooltip = { check = isTextOrFalse, want = "a text or false" },
    icon = { check = isImageOrFalse, want = "{ dictionary, texture } or false" },
    image = { check = isImageOrFalse, want = "{ dictionary, texture } or false" },
    retail = { check = isRetail, want = "a number of 0 or more, or false" },
    unlocked = { check = isBoolean, want = "a boolean" },
    owned = { check = isBoolean, want = "a boolean" },
    price = { check = isPriceOrFalse, want = "{}, { cash = number }, { gold = number } or false" },
    tokens = {
        check = function(value)
            return value == false or (math.type(value) == "integer" and value >= 1)
        end,
        want = "a whole number above 0, or false",
    },
    -- A field the game's rules would otherwise work out; nil gives it back to them
    enabled = { check = isBoolean, want = "a boolean", clearable = true },
    tokenText = { check = isText, want = "a text", clearable = true },
    tokenVisible = { check = isBoolean, want = "a boolean", clearable = true },
    tokenEnabled = { check = isBoolean, want = "a boolean", clearable = true },
    takeText = { check = isText, want = "a text", clearable = true },
    takeVisible = { check = isBoolean, want = "a boolean", clearable = true },
    takeEnabled = { check = isBoolean, want = "a boolean", clearable = true },
    tokenPromptText = { check = isText, want = "a text", clearable = true },
    tokenPromptVisible = { check = isBoolean, want = "a boolean", clearable = true },
    tokenPromptEnabled = { check = isBoolean, want = "a boolean", clearable = true },
    lockVisible = { check = isBoolean, want = "a boolean", clearable = true },
    retailText = { check = isText, want = "a text", clearable = true },
}

-- What a kit item's keys start as
local ITEM_DEFAULTS <const> = {
    rank = 1,
    label = false,
    description = false,
    tooltip = false,
    icon = false,
    image = false,
    retail = false,
    unlocked = false,
    owned = false,
    price = {},
    tokens = false,
}

--- Marks the screens to be written again.
local function changed()
    State.dirty = true
end

--- Checks that a value is an id: a string of 1 to 64 characters.
---@param value any
---@return boolean
local function isId(value)
    return type(value) == "string" and value ~= "" and #value <= 64
end

--- Rounds a rank count up to a full tab, as the game's page always shows five.
---@param rankCount integer The role's rank count.
---@return integer count
local function roundToTabs(rankCount)
    return math.ceil(rankCount / State.TAB_SIZE) * State.TAB_SIZE
end

--- Gets the number of ranks a role's page shows: its rank count, rounded up to a
--- full tab.
---@param role table The role.
---@return integer count
function State.GetRankCount(role)
    return roundToTabs(role.rankCount)
end

--- Gets the number of tabs of a role's page.
---@param role table The role.
---@return integer count
function State.GetTabCount(role)
    return State.GetRankCount(role) // State.TAB_SIZE
end

--- Gets the tab a rank shows on.
---@param rank integer The rank, from 1.
---@return integer tab From 1.
function State.GetTab(rank)
    return (math.max(rank, 1) - 1) // State.TAB_SIZE + 1
end

--- Gets the first rank of a tab.
---@param tab integer The tab, from 1.
---@return integer rank
function State.GetFirstRank(tab)
    return (tab - 1) * State.TAB_SIZE + 1
end

--- Makes sure a role has a rank for every rank its page shows.
---@param role table The role.
local function fillRanks(role)
    for rank = 1, State.GetRankCount(role) do
        role.ranks[rank] = role.ranks[rank] or Records.Create(RANK_DEFAULTS, {})
    end
end

--- Sorts the roles by their order, then the order they were added in.
local function sort()
    table.sort(State.roles, function(left, right)
        if left.order ~= right.order then return left.order < right.order end
        return left.added < right.added
    end)
end

--- Checks a kit item definition.
---@param role table The role it goes in.
---@param definition any The item.
---@return string? problem
local function checkItem(role, definition)
    if type(definition) ~= "table" then return "a kit item is a table" end
    if not isId(definition.id) then return "its id isn't a string of 1 to 64 characters" end

    local problem = Records.Check(definition, ITEM_KEYS, { id = true })
    if problem then return problem end

    local rank = definition.rank or 1
    if rank > State.GetRankCount(role) then
        return ("its rank is past the role's last (%d)"):format(State.GetRankCount(role))
    end
end

--- Adds a kit item to a role, or replaces the one with its id.
---@param role table The role.
---@param definition table id, rank and any kit item key.
---@return boolean ok
---@return string? problem
local function addItem(role, definition)
    local problem = checkItem(role, definition)
    if problem then return false, problem end

    local item = Records.Create(ITEM_DEFAULTS, definition)
    item.id = definition.id

    Records.Put(role.kit, item, role.kitById[item.id])
    role.kitById[item.id] = item
    changed()
    return true
end

--- Checks a role definition.
---@param definition any The role.
---@return string? problem Nil when it is fine.
local function checkRole(definition)
    if type(definition) ~= "table" then return "a role is a table" end
    if not isId(definition.id) then return "its id isn't a string of 1 to 64 characters" end

    local problem = Records.Check(definition, ROLE_KEYS, { id = true, ranks = true, kit = true })
    if problem then return problem end

    if definition.ranks ~= nil and type(definition.ranks) ~= "table" then
        return "its ranks isn't a table of [rank] = { rank keys }"
    end

    if definition.kit ~= nil and type(definition.kit) ~= "table" then
        return "its kit isn't a list of kit items"
    end
end

--- Sets the keys a role's definition gave its ranks.
---@param role table The role, with its ranks filled.
---@param ranks table The definition's rank keys, by rank.
---@return string? problem What was wrong, when a rank wasn't set.
local function applyRanks(role, ranks)
    for rank, keys in pairs(ranks) do
        if math.type(rank) ~= "integer" or not role.ranks[rank] then
            return ("role %q: rank %s isn't one of its ranks"):format(role.id, tostring(rank))
        end

        local problem = "isn't a table"
        if type(keys) == "table" then
            problem = Records.Check(keys, RANK_KEYS, {})
        end

        if problem then return ("role %q: rank %d: %s"):format(role.id, rank, problem) end
        role.ranks[rank] = Records.Create(RANK_DEFAULTS, keys)
    end
end

--- Adds the kit items a role's definition gave.
---@param role table The role.
---@param kit table The definition's kit items.
---@return string? problem What was wrong, when an item wasn't added.
local function applyKit(role, kit)
    for _, item in ipairs(kit) do
        local ok, problem = addItem(role, item)
        if not ok then
            return ("role %q: kit item %s: %s"):format(role.id, tostring(type(item) == "table" and item.id), problem)
        end
    end
end

--- Adds a role, or replaces the one with its id, from a definition: id, any role
--- key, ranks ([rank] = rank keys) and kit (a list of kit items).
---@param definition table The role.
---@param owner string The resource that added it, which removes it when it stops.
---@return boolean ok
---@return string? problem What was wrong, when nothing was added.
function State.AddRole(definition, owner)
    local problem = checkRole(definition)
    if problem then
        return false, ("role %q: %s"):format(tostring(type(definition) == "table" and definition.id), problem)
    end

    local role = Records.Create(ROLE_DEFAULTS, definition)
    role.id = definition.id
    role.owner = owner
    role.ranks = {}
    role.kit = {}
    role.kitById = {}
    fillRanks(role)

    problem = applyRanks(role, definition.ranks or {})
    if problem then return false, problem end

    problem = applyKit(role, definition.kit or {})
    if problem then return false, problem end

    local old = State.byId[role.id]
    if old then
        role.added = old.added
    else
        addCount = addCount + 1
        role.added = addCount
    end

    Records.Put(State.roles, role, old)
    State.byId[role.id] = role
    sort()
    changed()
    return true
end

--- Removes a role.
---@param id string The role's id.
---@return boolean removed
function State.RemoveRole(id)
    local role = State.byId[id]
    if not role then return false end

    Records.Remove(State.roles, role)
    State.byId[id] = nil
    changed()
    return true
end

--- Removes every role a resource added.
---@param owner string The resource.
---@return boolean removed Whether any was.
function State.RemoveOwned(owner)
    local removed = false
    for index = #State.roles, 1, -1 do
        local role = State.roles[index]
        if role.owner == owner then
            table.remove(State.roles, index)
            State.byId[role.id] = nil
            removed = true
        end
    end

    if removed then
        changed()
    end

    return removed
end

--- Sets one key of a value after checking it against its rule.
---@param target table The role, rank or item.
---@param rules table The keys and their rules.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
local function setKey(target, rules, key, value)
    local ok, problem = Records.Set(target, rules, key, value)
    if ok then
        changed()
    end

    return ok, problem
end

--- Sets one key of a role.
---@param id string The role's id.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function State.SetRoleKey(id, key, value)
    local role = State.byId[id]
    if not role then return false, "the role doesn't exist" end

    if key == "rankCount" and isRankCount(value) then
        local count = roundToTabs(value)
        for _, item in ipairs(role.kit) do
            if item.rank > count then
                return false, ("kit item %s is on rank %d, past the new last rank"):format(item.id, item.rank)
            end
        end
    end

    local wasLocked = role.locked
    local ok, problem = setKey(role, ROLE_KEYS, key, value)
    if not ok then return false, problem end

    if key == "rankCount" then
        fillRanks(role)
        if State.session and State.session.role == id then
            State.session.tab = Util.Clamp(State.session.tab, 1, State.GetTabCount(role))
        end
    elseif key == "order" then
        sort()
    elseif key == "locked" and wasLocked and not value then
        NativeRoles.Events.OnUnlocked(id)
    end

    return true
end

--- Gets one key of a role.
---@param id string The role's id.
---@param key string The key.
---@return any value
function State.GetRoleKey(id, key)
    local role = State.byId[id]
    if not role or not ROLE_KEYS[key] then return nil end
    return Util.Copy(role[key])
end

--- Sets one key of one of a role's ranks.
---@param id string The role's id.
---@param rank integer The rank.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function State.SetRankKey(id, rank, key, value)
    local role = State.byId[id]
    local entry = role and role.ranks[rank]
    if not entry then return false, "the role or rank doesn't exist" end
    return setKey(entry, RANK_KEYS, key, value)
end

--- Gets one key of one of a role's ranks.
---@param id string The role's id.
---@param rank integer The rank.
---@param key string The key.
---@return any value
function State.GetRankKey(id, rank, key)
    local role = State.byId[id]
    local entry = role and role.ranks[rank]
    if not entry then return nil end
    return Util.Copy(entry[key])
end

--- Adds a kit item to a role, or replaces the one with its id.
---@param id string The role's id.
---@param definition table id, rank and any kit item key.
---@return boolean ok
---@return string? problem
function State.AddKitItem(id, definition)
    local role = State.byId[id]
    if not role then return false, "the role doesn't exist" end
    return addItem(role, definition)
end

--- Removes a kit item from a role.
---@param id string The role's id.
---@param itemId string The item's id.
---@return boolean removed
function State.RemoveKitItem(id, itemId)
    local role = State.byId[id]
    local item = role and role.kitById[itemId]
    if not item then return false end

    Records.Remove(role.kit, item)
    role.kitById[itemId] = nil
    changed()
    return true
end

--- Sets one key of a kit item.
---@param id string The role's id.
---@param itemId string The item's id.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function State.SetItemKey(id, itemId, key, value)
    local role = State.byId[id]
    local item = role and role.kitById[itemId]
    if not item then return false, "the role or kit item doesn't exist" end

    if key == "rank" and ITEM_KEYS.rank.check(value) and value > State.GetRankCount(role) then
        return false, ("rank is past the role's last (%d)"):format(State.GetRankCount(role))
    end

    local wasOwned = item.owned
    local ok, problem = setKey(item, ITEM_KEYS, key, value)
    if ok and key == "owned" and value and not wasOwned then
        NativeRoles.Events.OnOwned(id, itemId)
    end

    return ok, problem
end

--- Gets one key of a kit item.
---@param id string The role's id.
---@param itemId string The item's id.
---@param key string The key.
---@return any value
function State.GetItemKey(id, itemId, key)
    local role = State.byId[id]
    local item = role and role.kitById[itemId]
    if not item then return nil end
    return Util.Copy(item[key])
end

--- Gets a role by its id.
---@param id string? The role's id.
---@return table? role
function State.Get(id)
    return id and State.byId[id] or nil
end

--- Gets the kit items a tab shows: those on its ranks, in rank order, then the
--- order they were added in.
---@param role table The role.
---@param tab integer The tab, from 1.
---@return table[] items
function State.GetTabKit(role, tab)
    local items = {}
    local first = State.GetFirstRank(tab)
    for rank = first, first + State.TAB_SIZE - 1 do
        for _, item in ipairs(role.kit) do
            if item.rank == rank then
                items[#items + 1] = item
            end
        end
    end

    return items
end

--- Starts a session.
---@return table session
function State.Start()
    State.session = {
        role = nil,
        tab = 1,
        focus = nil,
        warning = nil,
        serials = {},
    }

    return State.session
end

--- Ends the session.
function State.Stop()
    State.session = nil
end
