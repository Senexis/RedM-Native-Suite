-- The example's server: it owns everything about a player's pass. It keeps each
-- player's XP, VIP track and claimed rewards in this resource's KVP under their
-- license, keeps a wallet (cash, gold) and an inventory in memory, runs the pass's
-- dates, and decides every claim, rank bought and VIP track bought by this
-- server's rules (config.lua). Reaching a rank hands out the rewards that need no
-- claim and tells the player's client to show the rank-up toast. After each change
-- it sends the player's state to their client script, which sets what
-- native-rewards shows. A real server would use its own database, money and items

local Server <const> = NativeLib.Server
local Config <const> = ExampleRewards.Config

-- The KVP key of a player's state, by license
local KVP_PREFIX <const> = ExampleRewards.NAME .. ":"

local DAY <const> = 86400

-- The pass's dates, in POSIX seconds
local startsAt = os.time() - math.floor(Config.startedDaysAgo * DAY)
local endsAt = os.time() + math.floor(Config.endsInDays * DAY)

-- The KVP key of the pass's number, which goes up each time a new pass is set to
-- start; players' states are for one pass number
local PASS_KVP <const> = ExampleRewards.NAME .. "/pass"
local passNumber = GetResourceKvpInt(PASS_KVP)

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

--- Gets a player's state, loading it from the KVP the first time.
---@param player integer The player's server id.
---@return table state xp, vip, claimed (by reward id), seen (whether they were
--- told the pass started), pass (the pass number it is for).
local function getState(player)
    -- A state from an earlier pass starts over
    local state = states[player]
    if state and state.pass ~= passNumber then
        state.xp = 0
        state.vip = false
        state.claimed = {}
        state.seen = false
        state.pass = passNumber
    end

    if state then return state end

    local license = getLicense(player)
    local saved = license and GetResourceKvpString(KVP_PREFIX .. license)
    local ok, decoded = pcall(json.decode, saved or "")
    decoded = ok and type(decoded) == "table" and decoded or {}

    local claimed = {}
    for id, on in pairs(type(decoded.claimed) == "table" and decoded.claimed or {}) do
        if on == true then
            claimed[tostring(id)] = true
        end
    end

    states[player] = {
        xp = math.max(0, math.floor(tonumber(decoded.xp) or 0)),
        vip = decoded.vip == true,
        claimed = claimed,
        seen = decoded.seen == true,
        pass = math.tointeger(decoded.pass) or 0,
    }
    return getState(player)
end

--- Gets a player's wallet, filling it the first time.
---@param player integer The player's server id.
---@return table wallet cash in dollars, gold in bars.
local function getWallet(player)
    wallets[player] = wallets[player] or { cash = Config.startCash, gold = Config.startGold }
    return wallets[player]
end

--- Gets what a player's client needs: their state, and the pass's dates with the
--- server's clock.
---@param player integer The player's server id.
---@return table view
local function getView(player)
    local state = getState(player)
    local wallet = getWallet(player)
    return {
        xp = state.xp,
        vip = state.vip,
        claimed = state.claimed,
        cash = wallet.cash,
        gold = wallet.gold,
        now = os.time(),
        startsAt = startsAt,
        endsAt = endsAt,
        ends = os.date("!%b %d, %Y", endsAt),
    }
end

--- Saves a player's state in the KVP and sends it to their client.
---@param player integer The player's server id.
local function saveAndSend(player)
    local license = getLicense(player)
    if license then
        SetResourceKvp(KVP_PREFIX .. license, json.encode(getState(player)))
    end

    TriggerClientEvent(ExampleRewards.NAME .. ":state", player, getView(player))
end

-- ===================================================================
-- Rules
-- ===================================================================

--- Checks whether the pass runs now.
---@return boolean
local function isRunning()
    local now = os.time()
    return now >= startsAt and now < endsAt
end

--- Takes a price from a player's wallet.
---@param player integer The player's server id.
---@param price table cash and gold.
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

--- Hands out the rewards that need no claim on every rank a player reached, once
--- they have the track.
---@param player integer The player's server id.
local function giveAutomatic(player)
    local state = getState(player)
    local rank = ExampleRewards.GetRank(state.xp)
    for number = 1, rank do
        for _, place in ipairs(ExampleRewards.TRACKS) do
            local track = place[1]
            local slot = place[2]
            local reward = ExampleRewards.GetReward(number, track, slot)
            local id = ExampleRewards.GetId(number, track, slot)
            if reward and reward.claim == false and not state.claimed[id] and (track == "free" or state.vip) then
                hand(player, reward.give)
                state.claimed[id] = true
            end
        end
    end
end

--- Sets a player's XP, hands out the rewards it reaches, and shows the rank-up
--- toast when it reached a new rank.
---@param player integer The player's server id.
---@param xp integer The XP.
local function setXp(player, xp)
    local state = getState(player)
    local before = ExampleRewards.GetRank(state.xp)
    state.xp = math.max(0, math.min(math.floor(xp), ExampleRewards.GetTotal(Config.pass.rankCount)))
    giveAutomatic(player)
    saveAndSend(player)

    local rank = ExampleRewards.GetRank(state.xp)
    if rank > before then
        TriggerClientEvent(ExampleRewards.NAME .. ":rankUp", player, rank)
    end
end

-- ===================================================================
-- What Players Do
-- ===================================================================

-- Every callback runs one call per player at a time (queue), so two quick buys
-- can't both pass the wallet check
local CALLBACK_OPTIONS <const> = { queue = true, rateLimit = { count = 10, perMs = 5000 } }

Server.RegisterCallback("getState", function(player)
    local state = getState(player)
    local view = getView(player)
    view.newPass = isRunning() and not state.seen
    if view.newPass then
        state.seen = true
        saveAndSend(player)
    end

    return true, view
end, { rateLimit = { count = 5, perMs = 10000 } })

Server.RegisterCallback("claim", function(player, rank, track, slot)
    if not isRunning() then return false, "noPass" end

    local reward = math.type(rank) == "integer" and ExampleRewards.GetReward(rank, track, slot)
    if not reward then return false, "unknownReward" end
    if reward.claim == false then return false, "automatic" end

    local state = getState(player)
    local id = ExampleRewards.GetId(rank, track, slot)
    if state.claimed[id] then return false, "claimed" end
    if track == "vip" and not state.vip then return false, "vip" end
    if ExampleRewards.GetRank(state.xp) < rank then return false, "rank", { rank = rank } end

    hand(player, reward.give)
    state.claimed[id] = true
    saveAndSend(player)
    return true
end, CALLBACK_OPTIONS)

Server.RegisterCallback("skip", function(player, rank)
    if not isRunning() then return false, "noPass" end
    if math.type(rank) ~= "integer" or rank < 1 or rank > Config.pass.rankCount then
        return false, "unknownRank"
    end

    local state = getState(player)
    local count = rank - ExampleRewards.GetRank(state.xp)
    if count <= 0 then return false, "rankReached" end

    local price = {}
    for currency, amount in pairs(Config.pass.skipPrice) do
        price[currency] = amount * count
    end

    if not charge(player, price) then return false, "money" end

    setXp(player, ExampleRewards.GetTotal(rank))
    return true
end, CALLBACK_OPTIONS)

Server.RegisterCallback("buyVip", function(player)
    if not isRunning() then return false, "noPass" end

    local state = getState(player)
    if state.vip then return false, "vipOwned" end
    if not charge(player, Config.pass.vipPrice) then return false, "money" end

    state.vip = true
    giveAutomatic(player)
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
        TriggerClientEvent("chat:addMessage", player, { args = { "rewards", text } })
        print(("[ExampleRewards] To %d: %s"):format(player, text))
    end
end

--- Sends every loaded player their state again, as after the pass's dates changed.
local function sendAll()
    for player in pairs(states) do
        saveAndSend(player)
    end
end

-- The admin command's subcommands: each gets the target player and the rest of the
-- arguments, and may return text to print after its name
local subcommands = {
    -- Adds XP; a negative amount takes it away
    xp = function(target, arguments)
        setXp(target, getState(target).xp + (tonumber(arguments[1]) or 0))
    end,

    -- Sets the rank: the XP becomes what completes it
    rank = function(target, arguments)
        local rank = math.max(0, math.min(math.floor(tonumber(arguments[1]) or 0), Config.pass.rankCount))
        setXp(target, ExampleRewards.GetTotal(rank))
    end,

    vip = function(target, arguments)
        getState(target).vip = arguments[1] ~= "off"
        giveAutomatic(target)
        saveAndSend(target)
    end,

    money = function(target, arguments)
        local wallet = getWallet(target)
        wallet.cash = tonumber(arguments[1]) or wallet.cash
        wallet.gold = tonumber(arguments[2]) or wallet.gold
        saveAndSend(target)
    end,

    -- Takes back a claim, by its id (rank_track_slot, such as 3_free_1), or every
    -- claim and the pass's new-pass notice
    reset = function(target, arguments)
        local state = getState(target)
        if arguments[1] then
            state.claimed[arguments[1]] = nil
        else
            state.claimed = {}
            state.seen = false
        end

        saveAndSend(target)
    end,

    -- Moves the pass's end, in days from now: 1 shows the tile's countdown, a
    -- negative number ends the pass
    ends = function(_, arguments)
        endsAt = os.time() + math.floor((tonumber(arguments[1]) or Config.endsInDays) * DAY)
        sendAll()
    end,

    -- Moves the pass's start, in days from now: a positive number hasn't started
    -- yet, and makes it a new pass, so every player's progress starts over
    starts = function(_, arguments)
        local days = tonumber(arguments[1]) or -Config.startedDaysAgo
        startsAt = os.time() + math.floor(days * DAY)
        if days > 0 then
            passNumber = passNumber + 1
            SetResourceKvpInt(PASS_KVP, passNumber)
        end

        sendAll()
    end,

    show = function(target)
        local state = getState(target)
        local wallet = getWallet(target)
        local claimed = {}
        for id in pairs(state.claimed) do
            claimed[#claimed + 1] = id
        end

        table.sort(claimed)
        local items = inventories[target] or {}
        return ("rank %d of %d, %d XP, VIP %s, $%.2f, %d gold; claimed: %s; inventory: %s"):format(ExampleRewards.GetRank(state.xp), Config.pass.rankCount, state.xp, state.vip and "yes" or "no", wallet.cash, wallet.gold, #claimed > 0 and table.concat(claimed, ", ") or "none", #items > 0 and table.concat(items, ", ") or "empty")
    end,
}

-- /rewards_admin <subcommand> ... [@player]: the player defaults to whoever runs
-- it
RegisterCommand(Config.adminCommand, function(player, arguments)
    local name = arguments[1]
    local handler = subcommands[name]
    if not handler then
        reply(player, "Use: xp <n> | rank <n> | vip [off] | money <cash> [gold] | reset [reward id] | ends <days> | starts <days> | show, each followed by @<player id> to target another player")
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

    if target == 0 and name ~= "ends" and name ~= "starts" then
        reply(player, "From the console, name a player: @<player id>")
        return
    end

    reply(player, ("%s: %s"):format(name, handler(target, rest) or "done"))
end, true)
