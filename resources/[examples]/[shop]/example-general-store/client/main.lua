-- A general store: goods on tabs, a quantity picked with left and right, stock
-- that runs out, a sale, and a wallet that prices are checked against. Names,
-- descriptions, images and effects come from the game's item database; the prices
-- and the stock are set here. The wallet, the stock and the quantities live in a
-- store, and every row's changing keys read it, so buying one good updates every
-- row by itself. /general_store opens it (the command is in config.lua)

local Config <const> = ExampleGeneralStore.Config

-- How long buying waits, as a server call would
local SERVER_REPLY_MS <const> = 500

local TABS <const> = {
    { id = "canned", label = "Canned Goods" },
    { id = "fresh", label = "Fresh Goods" },
    { id = "dry", label = "Dry Goods" },
    { id = "liquor", label = "Liquor" },
}

--- Creates a good: its item database entry, tab and price, with its stock and sale
--- price.
---@param item string The item's name in the game's item database.
---@param tab string The id of the tab it is on.
---@param price number The price in dollars.
---@param extra table? Optional stock (default Config.defaultStock) and sale price.
---@return table good An entry of GOODS.
local function createGood(item, tab, price, extra)
    extra = extra or {}
    return {
        item = item,
        tab = tab,
        price = price,
        stock = extra.stock or Config.defaultStock,
        sale = extra.sale,
    }
end

local GOODS <const> = {
    createGood("CONSUMABLE_APRICOTS_CAN", "canned", 0.85),
    createGood("CONSUMABLE_BAKED_BEANS_CAN", "canned", 1.20, { stock = 1 }),
    createGood("CONSUMABLE_CORNEDBEEF_CAN", "canned", 1.20),
    createGood("CONSUMABLE_KIDNEYBEANS_CAN", "canned", 0.75),
    createGood("CONSUMABLE_OFFAL", "canned", 0.50),
    createGood("CONSUMABLE_PEACHES_CAN", "canned", 1.00, { sale = 0.80 }),
    createGood("CONSUMABLE_PEAS_CAN", "canned", 0.60),
    createGood("CONSUMABLE_PINEAPPLES_CAN", "canned", 0.90),
    createGood("CONSUMABLE_SALMON_CAN", "canned", 1.50),
    createGood("CONSUMABLE_STRAWBERRIES_CAN", "canned", 0.90),
    createGood("CONSUMABLE_SWEET_CORN_CAN", "canned", 0.60),

    createGood("CONSUMABLE_APPLE", "fresh", 0.40),
    createGood("CONSUMABLE_CARROT", "fresh", 0.30, { stock = 4 }),
    createGood("CONSUMABLE_CHEESE_WEDGE", "fresh", 1.10),
    createGood("CONSUMABLE_CORN", "fresh", 0.35),
    createGood("CONSUMABLE_JERKY", "fresh", 0.95),
    createGood("CONSUMABLE_PEACH", "fresh", 0.45),
    createGood("CONSUMABLE_PEAR", "fresh", 0.45),
    createGood("PROVISION_MATURE_VENISON", "fresh", 2.50),
    createGood("PROVISION_PRIME_BEEF", "fresh", 3.00, { sale = 2.40 }),
    createGood("PROVISION_TENDER_PORK", "fresh", 2.25),

    createGood("CONSUMABLE_BISCUIT_BOX", "dry", 0.80),
    createGood("CONSUMABLE_BREAD_ROLL", "dry", 0.25),
    createGood("CONSUMABLE_CANDY_BAG", "dry", 0.50),
    createGood("CONSUMABLE_CHOCOLATE_BAR", "dry", 0.75),
    createGood("CONSUMABLE_COFFEE_GNDS_REG", "dry", 1.00, { stock = 3 }),
    createGood("CONSUMABLE_CRACKERS", "dry", 0.60),
    createGood("CONSUMABLE_OAT_CAKES", "dry", 0.70),

    createGood("CONSUMABLE_GIN", "liquor", 3.25),
    createGood("CONSUMABLE_RUM", "liquor", 3.50),
    createGood("CONSUMABLE_WHISKEY", "liquor", 3.75, { stock = 0 }),
    createGood("CONSUMABLE_BRANDY", "liquor", 4.50),
}

-- The wallet and, by good, the stock, how many were bought, the quantity picked
-- and whether a purchase is on its way
local state = NativeShop.CreateStore({ wallet = Config.startingCash, goods = {} })

--- Puts the wallet and every good back as the store starts.
local function restock()
    state.wallet = Config.startingCash
    for index, good in ipairs(GOODS) do
        state.goods[index] = { stock = good.stock, bought = 0, quantity = 1, buying = false }
    end
end

restock()

--- Gets what a good costs each, and in total for the quantity picked.
---@param index integer The good's index in GOODS.
---@return number each The price of one, sale included.
---@return number total The price of the quantity picked.
local function getCost(index)
    local good = GOODS[index]
    local each = good.sale or good.price
    return each, each * state.goods[index].quantity
end

--- Gets why a good can't be bought.
---@param index integer The good's index in GOODS.
---@return table? reason A text, or nil when it can be bought.
local function getReason(index)
    local _, total = getCost(index)
    if state.goods[index].stock == 0 then return NativeShop.GetText("store.outOfStock") end
    if total > state.wallet then
        return NativeShop.GetText("store.short", { cash = NativeShop.FormatMoney(state.wallet) })
    end

    return nil
end

--- Gets the tooltip of a good's row: its stock, how many were bought and the
--- wallet.
---@param index integer The good's index in GOODS.
---@return string tooltip
local function getTooltip(index)
    local goodState = state.goods[index]
    return NativeShop.GetText("store.tooltip", {
        stock = goodState.stock,
        bought = goodState.bought,
        cash = NativeShop.FormatMoney(state.wallet),
    })
end

--- Gets the price of a good's row: each, the price it was on sale from, and whether
--- the wallet covers the quantity picked.
---@param index integer The good's index in GOODS.
---@return table price
local function getPrice(index)
    local good = GOODS[index]
    local each, total = getCost(index)
    return {
        cash = each,
        was = good.sale and good.price or nil,
        affordable = total <= state.wallet,
    }
end

--- Gets the quantity of a good's row: the one picked, up to what is left.
---@param index integer The good's index in GOODS.
---@return table quantity
local function getQuantity(index)
    local goodState = state.goods[index]
    return { value = goodState.quantity, max = math.max(1, goodState.stock) }
end

--- Gets the prompts of a good's row: Buy, which is off while buying, and Quantity.
---@param index integer The good's index in GOODS.
---@return table prompts
local function getPrompts(index)
    local goodState = state.goods[index]
    return {
        select = {
            label = goodState.buying and "Buying..." or NativeShop.GetText("store.buy", {
                count = goodState.quantity,
            }),
            enabled = not goodState.buying,
        },
        adjust = goodState.stock > 1 and "Quantity" or false,
    }
end

--- Gets a good's row, whose changing keys are functions that read the store.
--- Goods are used up, so they are never owned; the tooltip counts them.
---@param index integer The good's index in GOODS.
---@return table row
local function createRow(index)
    local good = GOODS[index]
    return {
        id = good.item,
        -- Take the label, description, image and effects from the game
        itemDatabase = good.item,
        tabs = { good.tab },
        data = { good = index },
        sale = good.sale ~= nil,
        -- A disabled row still takes left and right, so you can pick a smaller quantity
        enabled = function()
            return getReason(index) == nil
        end,
        -- While the row is disabled, its reason shows in red in place of its tooltip
        reason = function()
            return getReason(index)
        end,
        tooltip = function()
            return getTooltip(index)
        end,
        price = function()
            return getPrice(index)
        end,
        quantity = function()
            return getQuantity(index)
        end,
        prompts = function()
            return getPrompts(index)
        end,
    }
end

local items = {}
for index in ipairs(GOODS) do
    items[index] = createRow(index)
end

local tabs = { { id = "all", label = "All", all = true }, table.unpack(TABS) }

local store = NativeShop.CreateMenu({
    id = "store",
    title = "GENERAL STORE",
    scene = "effects",
    store = state,
    tabs = tabs,
    items = items,
    -- One handler on the menu serves every row, and event.data says which good it is
    onChange = function(event)
        state.goods[event.data.good].quantity = event.quantity
    end,
    onSelect = function(event)
        local index = event.data.good
        local goodState = state.goods[index]
        local reason = getReason(index)
        if reason then return false, reason end

        -- Handlers may wait, as a server call would, so show it at once, then the result
        local _, total = getCost(index)
        local count = goodState.quantity
        goodState.buying = true
        Wait(SERVER_REPLY_MS)

        -- Take the money and the stock: every row reads them, and follows
        state.wallet = state.wallet - total
        goodState.stock = goodState.stock - count
        goodState.bought = goodState.bought + count
        goodState.quantity = 1
        goodState.buying = false
        return true, NativeShop.GetText("store.bought", { count = count })
    end,
})

-- The command refills the wallet and the shelves, so you can try the store again
NativeShop.RegisterCommand(Config.command, {
    help = "Opens the general store",
    run = function()
        restock()
        store:Open({ allowWalking = true, orbitCamera = true })
    end,
})
