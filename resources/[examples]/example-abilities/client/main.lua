-- The example's client: it sets every card and slot native-abilities shows from
-- the state the server sends, one property at a time, and asks the server whenever
-- the player buys, upgrades, equips or unequips. native-abilities changes nothing
-- by itself: the cards change when the server's new state arrives here.
-- "/abilities view <id>" shows another player's loadout by setting the cards to
-- theirs for as long as the app is open

local Server <const> = NativeLib.Server
local Config <const> = ExampleAbilities.Config

-- The player's own state, as the server last sent it
local ownView = nil

--- Gets a tier's price under the server's pricing.
---@param pricing string "cash", "gold" or "free".
---@param tier integer The tier's number.
---@return table|false price
local function getPrice(pricing, tier)
    if pricing == "free" then return false end
    if pricing == "gold" then return { gold = Config.goldPrices[tier] } end
    return { cash = Config.tiers[tier].cash }
end

--- Checks whether a wallet holds a price. Another player's view has no wallet, and
--- reads as able to pay.
---@param wallet table? cash, gold.
---@param price table|false The price.
---@return boolean
local function canPay(wallet, price)
    if not wallet or not price then return true end
    return wallet.cash >= (price.cash or 0) and wallet.gold >= (price.gold or 0)
end

--- Sets one card from a state: ownership, tier, lock, progress, and each tier's
--- price and readiness.
---@param card table The card's handle.
---@param view table The state: rank, cards, pricing, wallet.
local function applyCard(card, view)
    local rules = Config.cards[card.id] or { rank = 0 }
    local owned = view.cards[card.id]
    local nextTier = owned and owned.tier < #Config.tiers and owned.tier + 1 or nil
    local needed = nextTier and Config.tiers[nextTier].xp or 0

    card:SetOwned(owned ~= nil)
    card:SetTier(owned and owned.tier or 1)
    card:SetRank(rules.rank)
    card:SetLocked(owned == nil and view.rank < rules.rank)
    card:SetProgressMin(0)
    card:SetProgressMax(needed)
    card:SetProgress(owned and owned.xp or 0)

    for number = 1, #Config.tiers do
        local tier = card:GetTier(number)
        local lacksXp = number == nextTier and owned.xp < needed
        local price = getPrice(view.pricing, number)
        tier:SetPrice(price)
        tier:SetReady(number == nextTier and not lacksXp)
        tier:SetAffordable(canPay(view.wallet, price))
    end
end

--- Sets every card and slot from a state.
---@param view table rank, cards, loadout, pricing and wallet.
local function apply(view)
    for _, card in ipairs(NativeAbilities.GetCards()) do
        applyCard(card, view)
    end

    -- Empty every slot first, so a card can move between slots
    for number = 1, #Config.slotRanks do
        NativeAbilities.GetSlot(number):SetCard(false)
    end

    for number, rank in ipairs(Config.slotRanks) do
        local slot = NativeAbilities.GetSlot(number)
        slot:SetRank(rank)
        slot:SetLocked(view.rank < rank)
        slot:SetCard(view.loadout[number] or false)
    end
end

--- Asks the server for the player's state and sets the cards and slots from it.
local function loadOwnState()
    local ok, view = Server.Request("getState")
    if not ok then return end

    ownView = view
    apply(view)
end

-- The other player's name while their loadout shows; nil for the player's own
local viewing = nil

RegisterNetEvent(ExampleAbilities.NAME .. ":state", function(view)
    ownView = view
    if not viewing then
        apply(view)
    end
end)

-- Put the player's own cards back once another player's loadout closes
NativeAbilities.AddEventHandler("close", function()
    if viewing and ownView then
        viewing = nil
        apply(ownView)
    end
end)

-- Set everything again whenever native-abilities starts, as a new one starts
-- from the defaults
NativeAbilities.AddEventHandler("start", loadOwnState)

-- ===================================================================
-- What the Player Does
-- ===================================================================

--- Asks the server to do something and shows its refusal in the app's footer. The
--- server sends the new state when it agrees, which sets the cards.
---@param event table The action's event.
---@param name string The server callback.
---@param ... any Its arguments.
local function ask(event, name, ...)
    local ok, reason, values = Server.Request(name, ...)
    if not ok then
        event:Refuse(Server.GetRefusalText(reason, values))
    end
end

NativeAbilities.AddEventHandler("buy", function(event)
    ask(event, "buy", event.card.id)
end)

NativeAbilities.AddEventHandler("upgrade", function(event)
    ask(event, "upgrade", event.card.id, event.tier.number)
end)

NativeAbilities.AddEventHandler("equip", function(event)
    ask(event, "equip", event.card.id, event.slot.number)
end)

NativeAbilities.AddEventHandler("unequip", function(event)
    ask(event, "unequip", event.slot.number)
end)

-- ===================================================================
-- Command
-- ===================================================================

RegisterCommand(Config.command, function(_, arguments)
    CreateThread(function()
        local options = nil
        if arguments[1] == "view" then
            local ok, view, name = Server.Request("viewPlayer", math.tointeger(tonumber(arguments[2])))
            if not ok then
                print(("[ExampleAbilities] That loadout can't be shown: %s"):format(Server.GetRefusalText(view)))
                return
            end

            viewing = name
            apply(view)
            options = { remote = name }
        end

        local ok, reason = NativeAbilities.Open(options)
        if not ok then
            print(("[ExampleAbilities] The abilities app didn't open: %s"):format(tostring(reason)))
            if viewing and ownView then
                viewing = nil
                apply(ownView)
            end
        end
    end)
end, false)

CreateThread(loadOwnState)
