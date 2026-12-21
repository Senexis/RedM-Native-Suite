-- The example's client: it sets native-rewards' pass with what never changes (its
-- names, ranks and rewards), then sets every property of the pass, its ranks, its
-- rewards and the pause menu's tile from the state the server sends, one at a
-- time, and asks the server whenever the player claims a reward, buys ranks or
-- buys the VIP track. native-rewards changes nothing by itself: the page changes
-- when the server's new state arrives here. The server's rank-ups show the game's
-- toast

local Server <const> = NativeLib.Server
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Config <const> = ExampleRewards.Config

local DAY <const> = 86400

-- The player's state and the pass's dates, as the server last sent them, and the
-- game timer when they arrived
local view = nil
local viewAt = 0

-- Whether the pass ran when the state was last applied: nil before the first
-- state, so a pass that starts while the player plays shows the new pass's toast
local wasRunning = nil

--- Gets the server's clock now, counted on from the time it last sent.
---@return integer seconds The POSIX time.
local function getNow()
    return view.now + (GetGameTimer() - viewAt) // 1000
end

--- Gets a price as text: money as the game writes it, or gold bars.
---@param price table { cash = dollars } or { gold = bars }.
---@return string text
local function getPrice(price)
    if price.gold then return Text.Translate("gold", { amount = Format.Number(price.gold, 0) }) end
    return Format.Money(price.cash or 0)
end

--- Checks whether the player's wallet, as the server last sent it, holds a price.
---@param price table { cash = dollars } or { gold = bars }.
---@return boolean
local function canAfford(price)
    for currency, amount in pairs(price) do
        if (view[currency] or 0) < amount then return false end
    end

    return true
end

--- Multiplies a price, as for buying several ranks at once.
---@param price table
---@param count integer
---@return table price
local function multiply(price, count)
    local total = {}
    for currency, amount in pairs(price) do
        total[currency] = amount * count
    end

    return total
end

--- Gets what a reward shows that never changes.
---@param reward table? The reward, from Config.pass.
---@return table keys
local function getRewardKeys(reward)
    if not reward then return {} end

    return {
        label = reward.label,
        description = reward.description or false,
        icon = reward.icon,
        image = reward.image or false,
    }
end

--- Sets the pass in native-rewards with what never changes: its names, ranks and
--- rewards.
---@return table? pass The pass's handle.
local function setPass()
    local ranks = {}
    for number, entry in pairs(Config.pass.ranks) do
        ranks[number] = {
            free = getRewardKeys(entry.free),
            vip = { getRewardKeys(entry.vip[1]), getRewardKeys(entry.vip[2]) },
        }
    end

    return NativeRewards.SetPass({
        name = Config.pass.name,
        vipName = Config.pass.vipName,
        rankCount = Config.pass.rankCount,
        ranks = ranks,
    })
end

--- Sets the page-wide properties of the pass: the VIP track, the title, the total
--- line, the purchase page and the toasts' color.
---@param pass table The pass's handle.
---@param rank integer The player's rank.
local function applyPass(pass, rank)
    local maxXp = ExampleRewards.GetTotal(Config.pass.rankCount)
    local xp = math.min(view.xp, maxXp)
    local name = view.vip and Config.pass.vipName or Config.pass.name

    pass:Update({
        vip = view.vip,
        title = Text.Translate("title", { name = name, rank = rank }),
        tooltip = Text.Translate("tooltip"),
        totalText = Text.Translate(xp >= maxXp and "totalComplete" or "total", {
            name = name,
            xp = xp,
            max = maxXp,
        }),
        ends = view.ends,
        buyText = Text.Translate("buy", {
            vipName = Config.pass.vipName,
            price = getPrice(Config.pass.vipPrice),
        }),
        buyEnabled = not view.vip and canAfford(Config.pass.vipPrice),
        color = view.vip and "COLOR_VIP" or "COLOR_WHITE",
    })
end

--- Sets one rank: its ruler, the bar of its rewards and its line.
---@param entry table The rank's handle.
---@param number integer The rank.
---@param rank integer The player's rank.
local function applyRank(entry, number, rank)
    local key = "rankLocked"
    if number <= rank then
        key = "rankComplete"
    elseif number == rank + 1 then
        key = "rankProgress"
    end

    local min = ExampleRewards.GetTotal(number - 1)
    local max = ExampleRewards.GetTotal(number)
    entry:Update({
        rulerEnabled = number <= rank,
        progressMin = min,
        progressMax = max,
        progress = view.xp,
        progressText = Text.Translate(key, {
            rank = number,
            xp = math.max(0, math.min(view.xp, max) - min),
            max = max - min,
        }),
        progressEnabled = number <= rank + 1,
    })
end

--- Gets what one reward's slot shows: its lock, its prompt and the lines while it
--- is focused.
---@param number integer The rank.
---@param track string "free" or "vip".
---@param slot integer 1, or 2 for the second VIP reward.
---@param rank integer The player's rank.
---@return table keys
local function getRewardState(number, track, slot, rank)
    local reward = ExampleRewards.GetReward(number, track, slot)
    local claimed = view.claimed[ExampleRewards.GetId(number, track, slot)] == true
    local needsVip = track == "vip" and not view.vip
    local locked = reward ~= nil and (number > rank or needsVip)
    local vipName = Config.pass.vipName

    local keys = {
        locked = locked,
        owned = claimed,
        enabled = not locked,
        prompt = false,
        promptText = false,
        promptEnabled = true,
        tooltip = false,
        priceText = reward and reward.retail and Text.Translate("retail", {
            price = Format.Money(reward.retail),
        }) or "",
        priceColor = "COLOR_WHITE",
        priceLock = locked,
    }

    -- One prompt per reward: the VIP track while a VIP reward is locked to it,
    -- claiming an unclaimed reward, or skipping to a rank still ahead
    if needsVip and reward then
        keys.prompt = "buyVip"
        keys.promptText = Text.Translate("prompts.buyVip", { vipName = vipName })
    elseif reward and not locked and not claimed and reward.claim ~= false then
        keys.prompt = "claim"
    elseif number > rank then
        local price = multiply(Config.pass.skipPrice, number - rank)
        keys.prompt = "skip"
        keys.promptText = Text.Translate("prompts.skip", { price = getPrice(price) })
        keys.promptEnabled = canAfford(price)
    end

    if not reward then return keys end

    if needsVip then
        keys.tooltip = Text.Translate("reward.vip", { vipName = vipName })
        keys.priceText = Text.Translate("reward.vipPrice", { vipName = vipName })
        keys.priceColor = "COLOR_VIP"
    elseif number > rank then
        keys.tooltip = Text.Translate("reward.locked", { rank = number })
        keys.priceText = Text.Translate("reward.rankPrice", { rank = number })
    elseif claimed then
        keys.tooltip = Text.Translate(reward.claim == false and "reward.given" or "reward.claimed")
    else
        keys.tooltip = Text.Translate("reward.claimable")
    end

    return keys
end

--- Gets the tile's keys for where the pass is.
---@return table keys
local function getTileKeys()
    local now = getNow()
    local image = { "pm_tiles_progress_mp", "prog_mp_quickdraw_coming_soon" }
    local keys = { image = image, overlay = image, overlayVisible = false, vip = false }
    local name = Config.pass.name

    if now < view.startsAt then
        keys.enabled = false
        keys.text = Text.Translate("tile.soon")
        keys.color = "COLOR_WHITE"
        keys.tooltip = Text.Translate("tile.opensIn", {
            name = name,
            time = Format.Duration(math.max(view.startsAt - now, 60)),
        })
        return keys
    end

    if now >= view.endsAt then
        keys.enabled = false
        keys.text = Text.Translate("tile.closed")
        keys.color = "COLOR_RED"
        keys.tooltip = Text.Translate("tile.ended", { name = name })
        return keys
    end

    local left = view.endsAt - now
    keys.enabled = true
    keys.vip = view.vip
    keys.overlayVisible = view.vip
    keys.text = Text.Translate("tile.rank", { rank = ExampleRewards.GetRank(view.xp) })
    keys.color = view.vip and "COLOR_VIP" or "COLOR_WHITE"
    if left <= Config.expiringSoonDays * DAY then
        keys.tooltip = Text.Translate("tile.expiring", {
            name = name,
            time = Format.Duration(math.max(left, 60)),
        })
    else
        keys.tooltip = Text.Translate(view.vip and "tile.vipActive" or "tile.vipUpsell", {
            vipName = Config.pass.vipName,
        })
    end

    return keys
end

--- Sets everything native-rewards shows from the player's state: the pass while it
--- runs (cleared while it doesn't), and the tile.
local function apply()
    if not view then return end

    NativeRewards.GetTile():Update(getTileKeys())

    local now = getNow()
    if now < view.startsAt or now >= view.endsAt then
        NativeRewards.ClearPass()
        wasRunning = false
        return
    end

    local pass = NativeRewards.GetPass() or setPass()
    if not pass then return end

    -- The pass started while the player plays
    if wasRunning == false then
        pass:ShowNewPass({ page = not view.vip and "vip" or nil })
    end

    wasRunning = true

    local rank = ExampleRewards.GetRank(view.xp)
    applyPass(pass, rank)
    for number = 1, Config.pass.rankCount do
        local entry = pass:GetRank(number)
        applyRank(entry, number, rank)
        for _, place in ipairs(ExampleRewards.TRACKS) do
            local track = place[1]
            local slot = place[2]
            entry:GetReward(track, slot):Update(getRewardState(number, track, slot, rank))
        end
    end
end

--- Takes the state the server sent.
---@param loaded table
local function take(loaded)
    view = loaded
    viewAt = GetGameTimer()
    apply()
end

--- Sets the pass and asks the server for the player's state. Runs in a thread.
local function load()
    local ok, state = Server.Request("getState")
    if not ok then return end

    take(state)
    local pass = NativeRewards.GetPass()
    if state.newPass and pass then
        pass:ShowNewPass({ page = not state.vip and "vip" or nil })
    end
end

RegisterNetEvent(ExampleRewards.NAME .. ":state", take)

RegisterNetEvent(ExampleRewards.NAME .. ":rankUp", function(rank)
    local pass = NativeRewards.GetPass()
    if pass then
        pass:ShowRankUp(rank)
    end
end)

-- Set the pass again whenever native-rewards starts, as a new one has no pass
NativeRewards.AddEventHandler("start", function()
    apply()
end)

-- The tile's countdown, and the pass starting or ending while the player plays
CreateThread(function()
    while true do
        Wait(Config.tileIntervalMs)
        apply()
    end
end)

-- ===================================================================
-- What the Player Does
-- ===================================================================

--- Asks the server to do something and shows its refusal on the page. The server
--- sends the new state when it agrees, which sets the page.
---@param event table The action's event.
---@param name string The server callback.
---@param ... any Its arguments.
local function ask(event, name, ...)
    local ok, reason, values = Server.Request(name, ...)
    if not ok then
        event:Refuse(Server.GetRefusalText(reason, values))
    end
end

NativeRewards.AddEventHandler("claim", function(event)
    ask(event, "claim", event.reward.rank, event.reward.track, event.reward.slot)
end)

NativeRewards.AddEventHandler("skip", function(event)
    ask(event, "skip", event.rank.number)
end)

NativeRewards.AddEventHandler("buyVip", function(event)
    ask(event, "buyVip")
end)

-- ===================================================================
-- Command
-- ===================================================================

RegisterCommand(Config.command, function(_, arguments)
    CreateThread(function()
        local options = {}
        for _, argument in ipairs(arguments) do
            if tonumber(argument) then
                options.rank = math.tointeger(tonumber(argument))
            else
                options.page = argument
            end
        end

        local ok, reason = NativeRewards.Open(options)
        if not ok then
            print(("[ExampleRewards] The rewards page didn't open: %s"):format(tostring(reason)))
        end
    end)
end, false)

CreateThread(load)
