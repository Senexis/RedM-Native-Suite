-- The example's server: it owns everything about a player's abilities. It keeps
-- each player's rank, cards and loadout in this resource's KVP under their
-- license, keeps a wallet in memory, and decides every buy, upgrade, equip and
-- unequip by this server's rules (config.lua). After each change it sends the
-- player's state to their client script, which sets the cards and slots
-- native-abilities shows. A real server would use its own database, money and
-- character rank

local Server <const> = NativeLib.Server
local Config <const> = ExampleAbilities.Config

-- The KVP key of a player's state, by license
local KVP_PREFIX <const> = ExampleAbilities.NAME .. ":"

-- Each loaded player's state, wallet and the server's pricing, kept while the
-- resource runs
local states = {}
local wallets = {}
local pricing = "cash"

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

--- Gets a player's state, loading it from the KVP the first time.
---@param player integer The player's server id.
---@return table state rank, cards (id to { tier, xp }) and loadout (a card id or
--- false per slot).
local function getState(player)
    if states[player] then return states[player] end

    local license = getLicense(player)
    local saved = license and GetResourceKvpString(KVP_PREFIX .. license)
    local ok, decoded = pcall(json.decode, saved or "")
    local state = ok and type(decoded) == "table" and decoded or {}

    state.rank = tonumber(state.rank) or 0
    state.cards = type(state.cards) == "table" and state.cards or {}
    state.loadout = type(state.loadout) == "table" and state.loadout or {}
    for slot = 1, #Config.slotRanks do
        state.loadout[slot] = state.loadout[slot] or false
    end

    states[player] = state
    return state
end

--- Gets a player's wallet, filling it the first time.
---@param player integer The player's server id.
---@return table wallet cash in dollars, gold in bars.
local function getWallet(player)
    wallets[player] = wallets[player] or { cash = Config.startCash, gold = Config.startGold }
    return wallets[player]
end

--- Gets what a player's client is sent: their state, the server's pricing, and
--- their wallet so the cards can show what they can't afford.
---@param player integer The player's server id.
---@param withWallet boolean? Whether to add the wallet; another player's isn't
--- sent.
---@return table view
local function getView(player, withWallet)
    local state = getState(player)
    local wallet = withWallet and getWallet(player) or nil
    return {
        rank = state.rank,
        cards = state.cards,
        loadout = state.loadout,
        pricing = pricing,
        wallet = wallet and { cash = wallet.cash, gold = wallet.gold } or nil,
    }
end

--- Saves a player's state in the KVP and sends it to their client.
---@param player integer The player's server id.
local function saveAndSend(player)
    local license = getLicense(player)
    if license then
        SetResourceKvp(KVP_PREFIX .. license, json.encode(getState(player)))
    end

    TriggerClientEvent(ExampleAbilities.NAME .. ":state", player, getView(player, true))
end

-- ===================================================================
-- Rules
-- ===================================================================

--- Gets a tier's price under the server's pricing.
---@param tier integer The tier's number.
---@return table price { cash = dollars }, { gold = bars }, or {} when free.
local function getPrice(tier)
    if pricing == "free" then return {} end
    if pricing == "gold" then return { gold = Config.goldPrices[tier] } end
    return { cash = Config.tiers[tier].cash }
end

--- Takes a price from a player's wallet.
---@param player integer The player's server id.
---@param price table The price.
---@return boolean paid
local function charge(player, price)
    local wallet = getWallet(player)
    local cash = price.cash or 0
    local gold = price.gold or 0
    if wallet.cash < cash or wallet.gold < gold then return false end

    wallet.cash = wallet.cash - cash
    wallet.gold = wallet.gold - gold
    return true
end

--- Takes cards out of the slots the player's rank no longer unlocks.
---@param state table The player's state.
local function tidyLoadout(state)
    for slot, rank in ipairs(Config.slotRanks) do
        if state.rank < rank then
            state.loadout[slot] = false
        end
    end
end

--- Finds the slot a card is in.
---@param state table The player's state.
---@param id string The card's id.
---@return integer? slot
local function findSlot(state, id)
    for slot = 1, #Config.slotRanks do
        if state.loadout[slot] == id then return slot end
    end
end

-- ===================================================================
-- What Players Do
-- ===================================================================

-- Every callback runs one call per player at a time (queue), so two quick buys
-- can't both pass the wallet check
local CALLBACK_OPTIONS <const> = { queue = true, rateLimit = { count = 10, perMs = 5000 } }

Server.RegisterCallback("getState", function(player)
    return true, getView(player, true)
end, { rateLimit = { count = 5, perMs = 10000 } })

Server.RegisterCallback("viewPlayer", function(_, target)
    if math.type(target) ~= "integer" or not GetPlayerName(tostring(target)) then
        return false, "unknownPlayer"
    end

    return true, getView(target), GetPlayerName(tostring(target))
end, { rateLimit = { count = 5, perMs = 10000 } })

Server.RegisterCallback("buy", function(player, id)
    local card = Config.cards[id]
    local state = getState(player)
    if not card then return false, "unknownCard" end
    if state.cards[id] then return false, "owned" end
    if state.rank < card.rank then return false, "rank", { rank = card.rank } end
    if not charge(player, getPrice(1)) then return false, "money" end

    state.cards[id] = { tier = 1, xp = 0 }
    saveAndSend(player)
    return true
end, CALLBACK_OPTIONS)

Server.RegisterCallback("upgrade", function(player, id, tier)
    local state = getState(player)
    local owned = state.cards[id]
    if not Config.cards[id] then return false, "unknownCard" end
    if not owned then return false, "notOwned" end
    if owned.tier >= #Config.tiers then return false, "maxTier" end
    if tier ~= owned.tier + 1 then return false, "wrongTier" end

    local needed = Config.tiers[tier].xp
    if owned.xp < needed then return false, "xp", { xp = needed - owned.xp } end
    if not charge(player, getPrice(tier)) then return false, "money" end

    state.cards[id] = { tier = tier, xp = 0 }
    saveAndSend(player)
    return true
end, CALLBACK_OPTIONS)

Server.RegisterCallback("equip", function(player, id, slot)
    local state = getState(player)
    local card = Config.cards[id]
    local slotRank = Config.slotRanks[slot]
    if not card then return false, "unknownCard" end
    if not state.cards[id] then return false, "notOwned" end
    if not slotRank then return false, "unknownSlot" end
    if state.rank < slotRank then return false, "slotLocked", { rank = slotRank } end

    local kind = slot == 1 and "active" or "passive"
    if card.kind ~= kind then return false, "slotKind" end

    local from = findSlot(state, id)
    if from then
        state.loadout[from] = false
    end

    state.loadout[slot] = id
    saveAndSend(player)
    return true
end, CALLBACK_OPTIONS)

Server.RegisterCallback("unequip", function(player, slot)
    local state = getState(player)
    if not Config.slotRanks[slot] then return false, "unknownSlot" end
    if not state.loadout[slot] then return false, "emptySlot" end

    state.loadout[slot] = false
    saveAndSend(player)
    return true
end, CALLBACK_OPTIONS)

AddEventHandler("playerDropped", function()
    states[source] = nil
    wallets[source] = nil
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
        TriggerClientEvent("chat:addMessage", player, { args = { "abilities", text } })
        print(("[ExampleAbilities] To %d: %s"):format(player, text))
    end
end

-- The admin command's subcommands: each gets the target player and the rest of the
-- arguments, and returns whether it changed something, and what to print
local subcommands = {
    rank = function(target, arguments)
        local state = getState(target)
        state.rank = math.max(0, math.floor(tonumber(arguments[1]) or 0))
        tidyLoadout(state)
        return true
    end,

    -- Adds XP to one card, or to every equipped card. A card's XP stops at what its
    -- next tier needs, and a card at its last tier gets none
    xp = function(target, arguments)
        local state = getState(target)
        local amount = math.floor(tonumber(arguments[1]) or 0)
        local ids = arguments[2] and { arguments[2] } or state.loadout
        for _, id in ipairs(ids) do
            local owned = id and state.cards[id]
            local nextTier = owned and Config.tiers[owned.tier + 1]
            if nextTier then
                owned.xp = math.min(nextTier.xp, owned.xp + amount)
            end
        end

        return true
    end,

    money = function(target, arguments)
        local wallet = getWallet(target)
        wallet.cash = tonumber(arguments[1]) or wallet.cash
        wallet.gold = tonumber(arguments[2]) or wallet.gold
        return true
    end,

    give = function(target, arguments)
        if not Config.cards[arguments[1]] then return false, "no such card" end

        local tier = math.floor(tonumber(arguments[2]) or 1)
        getState(target).cards[arguments[1]] = {
            tier = math.max(1, math.min(tier, #Config.tiers)),
            xp = 0,
        }
        return true
    end,

    take = function(target, arguments)
        local state = getState(target)
        local slot = findSlot(state, arguments[1])
        state.cards[arguments[1]] = nil
        if slot then
            state.loadout[slot] = false
        end

        return true
    end,

    tier = function(target, arguments)
        local owned = getState(target).cards[arguments[1]]
        if not owned then return false, "not owned" end

        owned.tier = math.max(1, math.min(math.floor(tonumber(arguments[2]) or 1), #Config.tiers))
        owned.xp = 0
        return true
    end,

    free = function()
        pricing = "free"
        return true
    end,

    gold = function()
        pricing = "gold"
        return true
    end,

    cash = function()
        pricing = "cash"
        return true
    end,

    show = function(target)
        local state = getState(target)
        local wallet = getWallet(target)
        local owned = {}
        for id, card in pairs(state.cards) do
            owned[#owned + 1] = ("%s (tier %d, %d XP)"):format(id, card.tier, card.xp)
        end

        table.sort(owned)
        return false, ("rank %d, $%.2f, %d gold; cards: %s"):format(state.rank, wallet.cash, wallet.gold, #owned > 0 and table.concat(owned, ", ") or "none")
    end,
}

-- /abilities_admin <subcommand> [player] ...: the player defaults to whoever runs
-- it
RegisterCommand(Config.adminCommand, function(player, arguments)
    local name = arguments[1]
    local handler = subcommands[name]
    if not handler then
        reply(player, "Use: rank <n> | xp <n> [card] | money <cash> [gold] | give <card> [tier] | take <card> | tier <card> <n> | free | gold | cash | show, each followed by @<player id> to target another player")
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

    local changed, text = handler(target, rest)
    if changed then
        if name == "free" or name == "gold" or name == "cash" then
            for loaded in pairs(states) do
                saveAndSend(loaded)
            end
        else
            saveAndSend(target)
        end
    end

    reply(player, ("%s: %s"):format(name, text or "done"))
end, true)
