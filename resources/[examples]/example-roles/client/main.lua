-- The example's client: it adds this server's roles to native-roles, sets every
-- property of their cards, ranks and kit items from the states the server sends,
-- one at a time, and asks the server whenever the player unlocks a role or takes a
-- kit item. native-roles changes nothing by itself: the roles change when the
-- server's new states arrive here. The server's rank-ups show the game's toast

local Server <const> = NativeLib.Server
local Text <const> = NativeLib.Text
local Config <const> = ExampleRoles.Config

-- The player's states and wallet, as the server last sent them
local states = nil
local wallet = nil

--- Adds one role to native-roles with what never changes: its texts, pictures,
--- ranks' rewards and kit items.
---@param role table The role, from Config.roles.
---@return table? handle
local function addRole(role)
    local ranks = {}
    for number, reward in pairs(role.rewards) do
        ranks[number] = {
            label = reward.label,
            description = reward.description or false,
            icon = reward.icon,
            image = reward.image or false,
        }
    end

    local kit = {}
    for _, item in ipairs(role.kit) do
        kit[#kit + 1] = {
            id = item.id,
            rank = item.rank,
            label = item.label,
            description = item.description or false,
            icon = item.icon,
            image = item.image or false,
            retail = item.retail or false,
            price = item.price or false,
            tokens = item.tokens or false,
        }
    end

    return NativeRoles.AddRole({
        id = role.id,
        style = role.style,
        name = role.name,
        description = role.description,
        tooltip = role.tooltip,
        lockedTooltip = role.unlock and role.unlock.hint or false,
        image = role.image,
        badge = role.badge,
        tiers = role.tiers,
        rankCount = role.rankCount,
        ranks = ranks,
        kit = kit,
    })
end

--- Checks whether the wallet holds a price.
---@param price table cash, gold and tokens.
---@return boolean
local function canAfford(price)
    for currency, amount in pairs(price) do
        if (wallet and wallet[currency] or 0) < amount then return false end
    end

    return true
end

--- Gets a rank's status from the player's rank.
---@param number integer The rank.
---@param rank integer The player's rank.
---@return string status
local function getStatus(number, rank)
    if number <= rank then return "complete" end
    if number == rank + 1 then return "current" end
    return "locked"
end

--- Sets one role's card, ranks and kit items from the player's state in it.
---@param handle table The role's handle.
---@param role table The role, from Config.roles.
---@param state table The player's state in it.
local function applyRole(handle, role, state)
    local has = ExampleRoles.HasRole(role, state)
    local rank = ExampleRoles.GetRank(role, state.xp)
    local last = role.rankCount
    local maxXp = ExampleRoles.GetTotal(role, last)

    handle:SetLocked(not has)
    handle:SetNew(has and not state.seen)
    handle:SetRank(rank)
    handle:SetUnlockPrice(not has and role.unlock and role.unlock.price or false)

    -- The unlock prompt is greyed out while the wallet can't pay for it
    local price = not has and role.unlock and role.unlock.price
    if price and not canAfford(price) then
        handle:Set("unlockEnabled", false)
    else
        handle:Set("unlockEnabled", nil)
    end

    -- The card's bar: the next rank's XP, or full once every rank is complete
    if rank < last then
        handle:SetProgressMin(0)
        handle:SetProgressMax(ExampleRoles.GetCost(role, rank + 1))
        handle:SetProgress(state.xp - ExampleRoles.GetTotal(role, rank))
        handle:SetProgressText(false)
    else
        handle:SetProgressMin(0)
        handle:SetProgressMax(1)
        handle:SetProgress(1)
        handle:SetProgressText(Text.Translate("complete", { rank = rank }))
    end

    local xp = math.min(state.xp, maxXp)
    handle:SetTotalText(Text.Translate(xp >= maxXp and "totalComplete" or "total", {
        name = role.label,
        xp = xp,
        max = maxXp,
    }))

    for number = 1, last do
        local entry = handle:GetRank(number)
        entry:SetStatus(getStatus(number, rank))
        entry:SetProgressMin(ExampleRoles.GetTotal(role, number - 1))
        entry:SetProgressMax(ExampleRoles.GetTotal(role, number))
        entry:SetProgress(state.xp)
        entry:SetGiven(state.given[tostring(number)] == true)
    end

    for _, item in ipairs(role.kit) do
        local entry = handle:GetKitItem(item.id)
        entry:SetUnlocked(has and rank >= item.rank)
        entry:SetOwned(state.owned[item.id] == true)
    end
end

--- Sets every role from the player's states.
local function apply()
    if not states then return end

    for _, role in ipairs(Config.roles) do
        local handle = NativeRoles.GetRole(role.id)
        if handle and states[role.id] then
            applyRole(handle, role, states[role.id])
        end
    end
end

--- Adds the roles and asks the server for the player's states. Runs in a thread.
local function load()
    for _, role in ipairs(Config.roles) do
        if not addRole(role) then
            print(("[ExampleRoles] The role %s wasn't added."):format(role.id))
        end
    end

    local ok, loaded, loadedWallet = Server.Request("getStates")
    if ok then
        states = loaded
        wallet = loadedWallet
    end

    apply()
end

RegisterNetEvent(ExampleRoles.NAME .. ":states", function(loaded, loadedWallet)
    states = loaded
    wallet = loadedWallet
    apply()
end)

RegisterNetEvent(ExampleRoles.NAME .. ":rankUp", function(roleId, rank)
    local handle = NativeRoles.GetRole(roleId)
    if handle then
        handle:ShowRankUp(rank)
    end
end)

-- Add the roles again whenever native-roles starts, as a new one starts with none
NativeRoles.AddEventHandler("start", load)

-- ===================================================================
-- What the Player Does
-- ===================================================================

--- Asks the server to do something and shows its refusal as the app's tooltip.
--- The server sends the new states when it agrees, which set the roles.
---@param event table The action's event.
---@param name string The server callback.
---@param ... any Its arguments.
local function ask(event, name, ...)
    local ok, reason, values = Server.Request(name, ...)
    if not ok then
        event:Refuse(Server.GetRefusalText(reason, values))
    end
end

-- Opening a role's page takes its card's star off. Focusing the card doesn't, as
-- the first card has the focus when the app opens
NativeRoles.AddEventHandler("page", function(event)
    if event.role:GetNew() then
        Server.Request("seen", event.role.id)
    end
end)

NativeRoles.AddEventHandler("unlock", function(event)
    ask(event, "unlock", event.role.id)
end)

NativeRoles.AddEventHandler("claim", function(event)
    ask(event, "take", event.role.id, event.item.id, "price")
end)

NativeRoles.AddEventHandler("buy", function(event)
    ask(event, "take", event.role.id, event.item.id, "price")
end)

NativeRoles.AddEventHandler("tokens", function(event)
    ask(event, "take", event.role.id, event.item.id, "tokens")
end)

-- ===================================================================
-- Command
-- ===================================================================

RegisterCommand(Config.command, function(_, arguments)
    CreateThread(function()
        local ok, reason = NativeRoles.Open({ role = arguments[1] })
        if not ok then
            print(("[ExampleRoles] The role progression app didn't open: %s"):format(tostring(reason)))
        end
    end)
end, false)

CreateThread(load)
