-- The example's server: it owns everything about a player's roles. It keeps each
-- player's XP, unlocked roles, given rewards, owned kit items and seen roles in
-- this resource's KVP under their license, keeps a wallet (cash, gold, tokens) and
-- an inventory in memory, and decides every unlock and every kit item taken by
-- this server's rules (config.lua). Reaching a rank hands out its reward and tells
-- the player's client to show the rank-up toast. After each change it sends the
-- player's state and wallet to their client script, which sets what native-roles
-- shows. A real server would use its own database, money and items

local Server <const> = NativeLib.Server
local Config <const> = ExampleRoles.Config

-- The KVP key of a player's state, by license
local KVP_PREFIX <const> = ExampleRoles.NAME .. ":"

-- Each loaded player's state, wallet and inventory, kept while the resource runs
local states = {}
local wallets = {}
local inventories = {}

-- ===================================================================
-- Players' States
-- ===================================================================

--- Gets a player's license, the key their state is saved under.
---@param player integer The player's server id.
---@return string? license
local function getLicense(player)
    local license = GetPlayerIdentifierByType(tostring(player), "license")
    if license and license ~= "" then return license end
end

--- Copies the keys marked true in a loaded table.
---@param value any The loaded table.
---@return table<string, boolean> marked
local function cleanMarks(value)
    local marked = {}
    for key, on in pairs(type(value) == "table" and value or {}) do
        if on == true then
            marked[tostring(key)] = true
        end
    end

    return marked
end

--- Gets a player's states, loading them from the KVP the first time.
---@param player integer The player's server id.
---@return table states By role id: xp, unlocked, given (by rank, as a string, so
--- the JSON is an object), owned (by item id), seen.
local function getStates(player)
    if states[player] then return states[player] end

    local license = getLicense(player)
    local saved = license and GetResourceKvpString(KVP_PREFIX .. license)
    local ok, decoded = pcall(json.decode, saved or "")
    decoded = ok and type(decoded) == "table" and decoded or {}

    local loaded = {}
    for _, role in ipairs(Config.roles) do
        local entry = type(decoded[role.id]) == "table" and decoded[role.id] or {}
        loaded[role.id] = {
            xp = math.max(0, math.floor(tonumber(entry.xp) or 0)),
            unlocked = entry.unlocked == true,
            given = cleanMarks(entry.given),
            owned = cleanMarks(entry.owned),
            seen = entry.seen == true,
        }
    end

    states[player] = loaded
    return loaded
end

--- Gets a player's wallet, filling it the first time.
---@param player integer The player's server id.
---@return table wallet cash in dollars, gold in bars, tokens.
local function getWallet(player)
    wallets[player] = wallets[player] or {
        cash = Config.startCash,
        gold = Config.startGold,
        tokens = Config.startTokens,
    }
    return wallets[player]
end

--- Sends a player's states and wallet to their client.
---@param player integer The player's server id.
local function send(player)
    TriggerClientEvent(ExampleRoles.NAME .. ":states", player, getStates(player), getWallet(player))
end

--- Saves a player's states in the KVP and sends them to their client.
---@param player integer The player's server id.
local function saveAndSend(player)
    local license = getLicense(player)
    if license then
        SetResourceKvp(KVP_PREFIX .. license, json.encode(getStates(player)))
    end

    send(player)
end

-- ===================================================================
-- Rules
-- ===================================================================

--- Takes a price from a player's wallet.
---@param player integer The player's server id.
---@param price table cash, gold and tokens.
---@return boolean paid
local function charge(player, price)
    local wallet = getWallet(player)
    for currency, amount in pairs(price) do
        if (wallet[currency] or 0) < amount then return false end
    end

    for currency, amount in pairs(price) do
        wallet[currency] = wallet[currency] - amount
    end

    return true
end

--- Hands something to a player: cash to their wallet, an item to their inventory.
---@param player integer The player's server id.
---@param give table { cash } or { item, count }.
local function hand(player, give)
    if give.cash then
        local wallet = getWallet(player)
        wallet.cash = wallet.cash + give.cash
        return
    end

    inventories[player] = inventories[player] or {}
    table.insert(inventories[player], ("%s x%d"):format(give.item, give.count or 1))
end

--- Hands out the rewards of every rank a player reached in a role and hasn't got
--- yet, once they have the role.
---@param player integer The player's server id.
---@param role table The role.
local function giveRewards(player, role)
    local state = getStates(player)[role.id]
    if not ExampleRoles.HasRole(role, state) then return end

    local rank = ExampleRoles.GetRank(role, state.xp)
    for number, reward in pairs(role.rewards) do
        local key = tostring(number)
        if number <= rank and not state.given[key] then
            hand(player, reward.give)
            state.given[key] = true
        end
    end
end

--- Sets a player's XP in a role, hands out the rewards it reaches, and shows the
--- rank-up toast when it reached a new rank.
---@param player integer The player's server id.
---@param role table The role.
---@param xp integer The XP.
local function setXp(player, role, xp)
    local state = getStates(player)[role.id]
    local before = ExampleRoles.GetRank(role, state.xp)
    state.xp = math.max(0, math.min(math.floor(xp), ExampleRoles.GetTotal(role, role.rankCount)))
    giveRewards(player, role)
    saveAndSend(player)

    local rank = ExampleRoles.GetRank(role, state.xp)
    if rank > before and ExampleRoles.HasRole(role, state) then
        TriggerClientEvent(ExampleRoles.NAME .. ":rankUp", player, role.id, rank)
    end
end

-- ===================================================================
-- What Players Do
-- ===================================================================

-- Every callback runs one call per player at a time (queue), so two quick buys
-- can't both pass the wallet check
local CALLBACK_OPTIONS <const> = { queue = true, rateLimit = { count = 10, perMs = 5000 } }

Server.RegisterCallback("getStates", function(player)
    return true, getStates(player), getWallet(player)
end, { rateLimit = { count = 5, perMs = 10000 } })

Server.RegisterCallback("seen", function(player, roleId)
    local role = ExampleRoles.Get(roleId)
    if not role then return false, "unknownRole" end

    getStates(player)[role.id].seen = true
    saveAndSend(player)
    return true
end, CALLBACK_OPTIONS)

Server.RegisterCallback("unlock", function(player, roleId)
    local role = ExampleRoles.Get(roleId)
    if not role then return false, "unknownRole" end

    local state = getStates(player)[role.id]
    if ExampleRoles.HasRole(role, state) then return false, "unlocked" end
    if not role.unlock then return false, "noUnlock" end
    if not charge(player, role.unlock.price) then return false, "money" end

    state.unlocked = true
    giveRewards(player, role)
    saveAndSend(player)
    return true
end, CALLBACK_OPTIONS)

Server.RegisterCallback("take", function(player, roleId, itemId, how)
    local role = ExampleRoles.Get(roleId)
    if not role then return false, "unknownRole" end

    local item = ExampleRoles.GetItem(role, itemId)
    local state = getStates(player)[role.id]
    if not item then return false, "unknownItem" end
    if state.owned[item.id] then return false, "owned" end
    if not ExampleRoles.HasRole(role, state) then return false, "roleLocked" end
    if ExampleRoles.GetRank(role, state.xp) < item.rank then
        return false, "rank", { rank = item.rank }
    end

    local price
    if how == "tokens" then
        if not item.tokens then return false, "noTokens" end
        price = { tokens = item.tokens }
    else
        if not item.price then return false, "tokensOnly" end
        price = item.price
    end

    if not charge(player, price) then return false, how == "tokens" and "tokens" or "money" end

    state.owned[item.id] = true
    hand(player, item.give)
    saveAndSend(player)
    return true
end, CALLBACK_OPTIONS)

AddEventHandler("playerDropped", function()
    states[source] = nil
    wallets[source] = nil
    inventories[source] = nil
end)

-- ===================================================================
-- Admin Command
-- ===================================================================

--- Prints a line to whoever ran the admin command: the server console or the
--- player's.
---@param player integer The player's server id, 0 for the console.
---@param text string
local function reply(player, text)
    if player == 0 then
        print(text)
    else
        TriggerClientEvent("chat:addMessage", player, { args = { "roles", text } })
        print(("[ExampleRoles] To %d: %s"):format(player, text))
    end
end

--- Lists the keys marked true, sorted.
---@param marked table<string, boolean>
---@return string list
local function listMarks(marked)
    local list = {}
    for key in pairs(marked) do
        list[#list + 1] = tostring(key)
    end

    table.sort(list)
    return #list > 0 and table.concat(list, ", ") or "none"
end

-- The admin command's subcommands: each gets the target player, the role named
-- first (nil for those that take none) and the rest of the arguments, and returns
-- what to print
local subcommands = {
    -- Adds XP; a negative amount takes it away
    xp = function(target, role, arguments)
        local state = getStates(target)[role.id]
        setXp(target, role, state.xp + (tonumber(arguments[1]) or 0))
    end,

    -- Sets the rank: the XP becomes what completes it
    rank = function(target, role, arguments)
        local rank = math.max(0, math.min(math.floor(tonumber(arguments[1]) or 0), role.rankCount))
        setXp(target, role, ExampleRoles.GetTotal(role, rank))
    end,

    unlock = function(target, role, arguments)
        getStates(target)[role.id].unlocked = arguments[1] ~= "off"
        giveRewards(target, role)
        saveAndSend(target)
    end,

    own = function(target, role, arguments)
        if not ExampleRoles.GetItem(role, arguments[1]) then return "no such kit item" end

        getStates(target)[role.id].owned[arguments[1]] = arguments[2] ~= "off" or nil
        saveAndSend(target)
    end,

    -- Marks the role as looked at, or not (off) so its card shows the star again
    seen = function(target, role, arguments)
        getStates(target)[role.id].seen = arguments[1] ~= "off"
        saveAndSend(target)
    end,

    money = function(target, _, arguments)
        local wallet = getWallet(target)
        wallet.cash = tonumber(arguments[1]) or wallet.cash
        wallet.gold = tonumber(arguments[2]) or wallet.gold
        wallet.tokens = tonumber(arguments[3]) or wallet.tokens
        send(target)
    end,

    show = function(target, role)
        local state = getStates(target)[role.id]
        local wallet = getWallet(target)
        local items = inventories[target] or {}
        return ("rank %d of %d, %d XP, has the role: %s, seen: %s, $%.2f, %d gold, %d tokens; rewards given at ranks: %s; owned: %s; inventory: %s"):format(ExampleRoles.GetRank(role, state.xp), role.rankCount, state.xp, ExampleRoles.HasRole(role, state) and "yes" or "no", state.seen and "yes" or "no", wallet.cash, wallet.gold, wallet.tokens, listMarks(state.given), listMarks(state.owned), #items > 0 and table.concat(items, ", ") or "empty")
    end,
}

-- The subcommands that don't name a role first
local WITHOUT_ROLE <const> = { money = true }

-- /roles_admin <subcommand> [role] ... [@player]: the player defaults to whoever
-- runs it
RegisterCommand(Config.adminCommand, function(player, arguments)
    local name = arguments[1]
    local handler = subcommands[name]
    if not handler then
        reply(player, "Use: xp <role> <n> | rank <role> <n> | unlock <role> [off] | own <role> <item> [off] | seen <role> [off] | money <cash> [gold] [tokens] | show <role>, each followed by @<player id> to target another player")
        return
    end

    local target = player
    local rest = {}
    for index = 2, #arguments do
        local id = arguments[index]:match("^@(%d+)$")
        if id then
            target = tonumber(id)
        else
            rest[#rest + 1] = arguments[index]
        end
    end

    if target == 0 then
        reply(player, "From the console, name a player: @<player id>")
        return
    end

    local role = nil
    if not WITHOUT_ROLE[name] then
        role = ExampleRoles.Get(table.remove(rest, 1))
        if not role then
            reply(player, ("%s: no such role"):format(name))
            return
        end
    end

    reply(player, ("%s: %s"):format(name, handler(target, role, rest) or "done"))
end, true)
