-- The trader menu example: /traderdemo opens the butcher table's menu over a small
-- business that runs while it is open. Donating adds materials and restarts
-- production, as does ordering supplies; production turns materials into goods
-- until they run out, and a delivery sells the goods. Production halts only on low
-- materials, so the production row always has the game's footer. Only the public
-- API is used, and every text on the menu is the game's own

-- The business, kept between opens
local business = {
    materials = 20,
    goods = 30,
    halted = true,
}

-- How often production moves on
local PRODUCE_INTERVAL_MS <const> = 1000

-- What a unit of goods sells for, by distance, in dollars
local PRICES <const> = { ["local"] = 0.4, distant = 0.7 }

-- The wagon and what it carries
local WAGON <const> = "medium"
local CAPACITY <const> = 50

-- The menu on screen
local menu = nil

--- Gets the menu's parts for the business as it is now.
---@return table parts
local function getParts()
    local amount = math.min(business.goods, CAPACITY)
    return {
        materials = { value = business.materials, maximum = 100 },
        -- The supplies' price shows under the info panel while production is
        -- focused and halted, with a rank 4 badge
        production = {
            halted = business.halted,
            supplies = { cash = 2, was = 2.5, rank = 4 },
        },
        goods = { value = business.goods, maximum = 100 },
        delivery = {
            wagon = WAGON,
            payout = { ["local"] = amount * PRICES["local"], distant = amount * PRICES.distant },
            worth = {
                ["local"] = business.goods * PRICES["local"],
                distant = business.goods * PRICES.distant,
            },
        },
        board = true,
    }
end

--- Writes the business into the open menu.
local function refresh()
    if menu then
        menu:Update(getParts())
    end
end

-- What each of the menu's prompts does to the business
local ACTIONS <const> = {
    donate = function()
        -- A pelt's worth of materials, standing in for what the player gives from the
        -- satchel the menu opens
        business.materials = math.min(100, business.materials + 15)
        business.halted = false
    end,
    orderSupplies = function()
        business.halted = business.materials == 0
    end,
    resupply = function()
        print("traderdemo: a resupply mission would start here; production restarts")
        business.halted = business.materials == 0
    end,
    deliver = function(details)
        local sold = math.min(business.goods, CAPACITY)
        print(("traderdemo: a %s delivery of %d goods for $%.2f"):format(details.distance, sold, sold * PRICES[details.distance]))
        business.goods = business.goods - sold
    end,
}

--- Turns materials into goods every second while the menu is open: it halts when
--- materials run out and idles while the goods are full.
---@param mine table The menu this run is for.
local function produce(mine)
    while menu == mine and mine:IsOpen() do
        Wait(PRODUCE_INTERVAL_MS)
        if not business.halted then
            if business.materials == 0 then
                business.halted = true
            elseif business.goods < 100 then
                business.materials = business.materials - 1
                business.goods = business.goods + 2
            end

            refresh()
        end
    end
end

RegisterCommand("traderdemo", function(_, arguments)
    if arguments[1] == "reset" then
        business.materials = 20
        business.goods = 30
        business.halted = true
        refresh()
        return
    end

    if menu and menu:IsOpen() then
        menu:Close()
        return
    end

    local reason
    menu, reason = NativeBusiness.OpenTrader(getParts(), {
        onAction = function(action, details)
            ACTIONS[action](details)
            refresh()
        end,
        onClose = function()
            menu = nil
        end,
    })

    if not menu then
        print("traderdemo: the menu didn't open: " .. tostring(reason))
        return
    end

    local mine = menu
    CreateThread(function()
        produce(mine)
    end)
end, false)
