-- A moonshiner's business: the still, the flavor and the stock as business rows
-- with progress bars. Buying mash starts a batch that fills its bar while the menu
-- shows; a flavor comes from a recipe and stays until the bottles are sold; buyers
-- take the bottles. The business lives in a store that every row's changing keys
-- read, and a poll of the game timer moves the bars. The times are in seconds so
-- you can try it. /moonshiner opens it (the command, the times, the bottles and
-- the prices are in config.lua)

local Config <const> = ExampleMoonshiner.Config

-- The strengths of mash, mildest first; how long each takes, what it makes and
-- what it costs come from Config.strengths
local STRENGTHS <const> = {
    { id = "weak", label = "Weak Moonshine" },
    { id = "average", label = "Average Moonshine" },
    { id = "strong", label = "Strong Moonshine" },
}

for _, strength in ipairs(STRENGTHS) do
    local settings = Config.strengths[strength.id]
    strength.seconds = settings.seconds
    strength.bottles = settings.bottles
    strength.price = settings.price
end

local FLAVORS <const> = {
    {
        id = "wild_creek",
        label = "Wild Creek Moonshine",
        bonus = 2.5,
        image = { "toast_mp_roles", "moonshiner_workbench_flavoring_quality_02" },
        recipe = {
            entries = {
                {
                    name = "1 x Wild Mint",
                    image = { "inventory_items", "consumable_herb_wild_mint" },
                    count = 13,
                },
                {
                    name = "1 x Vanilla Flower",
                    image = { "inventory_items", "consumable_herb_vanilla_flower" },
                    count = 3,
                },
            },
        },
    },
    {
        id = "tropical",
        label = "Tropical Punch Moonshine",
        bonus = 1.25,
        image = { "toast_mp_roles", "moonshiner_workbench_flavoring_quality_01" },
        recipe = {
            entries = {
                {
                    name = "1 x Canned Pineapples",
                    image = { "inventory_items", "consumable_pineapples_can" },
                    count = 0,
                    enabled = false,
                },
                { name = "1 x Pear", image = { "inventory_items", "consumable_pear" }, count = 6 },
            },
        },
    },
}

local BUYERS <const> = {
    {
        id = "bert",
        label = "Bert Higgins",
        text = "Any flavor",
        each = 10,
        image = { "moonshiner_requests", "mp_u_m_m_buyer_default_01" },
        description = "Pays less, but takes any moonshine.",
    },
    {
        id = "nate",
        label = "Nate Abney",
        text = "Wild Creek only",
        each = 15,
        flavor = "wild_creek",
        image = { "moonshiner_requests", "mp_u_m_m_buyer_regular_01" },
        description = "Pays more, but only for Wild Creek Moonshine.",
    },
}

--- Gets an image from the toast_mp_roles texture dictionary.
---@param name string The texture's name.
---@return table image The texture dictionary and name.
local function getImage(name)
    return { "toast_mp_roles", name }
end

-- The three pictures on every row's business panel
local BUSINESS <const> = {
    materials = getImage("moonshiner_workbench_still_empty"),
    production = getImage("moonshiner_workbench_flavoring"),
    goods = getImage("moonshiner_workbench_moonshine"),
}

--- Gets the business panel of a row: its text and the three pictures shared by
--- every row.
---@param text string The panel's text.
---@return table business The row's business field.
local function getBusinessPanel(text)
    return {
        text = text,
        materials = BUSINESS.materials,
        production = BUSINESS.production,
        goods = BUSINESS.goods,
    }
end

-- The business: the batch on the still as { strength, started } (a STRENGTHS id
-- and the game time it started), the flavor picked for the bottles (a FLAVORS id),
-- the bottles ready for the buyers, and the current game time, which a poll
-- updates while a menu reads it
local state = NativeShop.CreateStore({
    batch = nil,
    flavor = nil,
    bottles = 0,
    now = GetGameTimer(),
})
state:Poll("now", GetGameTimer, 1000)

local strengthsById = {}
for _, strength in ipairs(STRENGTHS) do
    strengthsById[strength.id] = strength
end

local flavorsById = {}
for _, flavorOption in ipairs(FLAVORS) do
    flavorsById[flavorOption.id] = flavorOption
end

--- Gets how far the batch on the still is.
---@return number? done From 0 to 1; nil when the still is empty.
local function getProgress()
    local batch = state.batch
    if not batch then return nil end

    local seconds = strengthsById[batch.strength].seconds
    return math.min(1, (state.now - batch.started) / (seconds * 1000))
end

--- Gets the bottles ready, counting a batch whose time is up, which is done even
--- while the shop is closed.
---@return integer bottles
local function getBottles()
    local done = getProgress()
    if done == nil or done < 1 then return state.bottles end

    return math.min(Config.maxBottles, state.bottles + strengthsById[state.batch.strength].bottles)
end

--- Takes a batch whose time is up off the still and into the bottles.
local function finishBatch()
    state.now = GetGameTimer()
    local done = getProgress()
    if done ~= nil and done >= 1 then
        state.bottles = getBottles()
        state.batch = nil
    end
end

--- Checks whether a batch is on the still and not done yet.
---@return boolean
local function isBusy()
    local done = getProgress()
    return done ~= nil and done < 1
end

--- Gets the flavor picked, an entry of FLAVORS.
---@return table? flavor
local function getFlavor()
    return state.flavor and flavorsById[state.flavor]
end

--- Gets the still row: the batch's progress, or a call for mash when there is none.
---@return table state The row's changing fields.
local function getStillRow()
    -- Call for mash when the still is empty
    if not isBusy() then
        return {
            text = "Mash required",
            progress = 0,
            timer = false,
            image = getImage("moonshiner_workbench_still_empty"),
            tooltip = "Buy mash to start a batch",
        }
    end

    -- Show the batch's progress
    local done = getProgress()
    local strength = strengthsById[state.batch.strength]
    return {
        text = NativeShop.GetText("moonshiner.progress", {
            strength = strength.label,
            percent = NativeShop.FormatPercent(done),
        }),
        progress = done,
        timer = true,
        image = getImage("moonshiner_workbench_still_" .. strength.id),
        tooltip = NativeShop.GetText("moonshiner.makes", { count = strength.bottles }),
    }
end

--- Gets the flavor row: the recipe's picture once one is picked, and no Select
--- until the bottles are sold, since a batch has one flavor.
---@return table state The row's changing fields.
local function getFlavorRow()
    local flavor = getFlavor()
    if not flavor then
        return {
            text = "Unflavored",
            image = getImage("moonshiner_workbench_flavoring"),
            -- Spell the prompt out, as unset would bring back the default "Select"
            tooltip = "Pick a recipe",
            prompts = { select = "Recipes" },
        }
    end

    return {
        text = flavor.label,
        image = flavor.image,
        tooltip = "Sell the bottles to pick another flavor",
        prompts = { select = false },
    }
end

--- Gets the bottles row: how many are ready for the buyers.
---@return table state The row's changing fields.
local function getBottlesRow()
    local bottles = getBottles()
    return {
        text = NativeShop.GetText("moonshiner.bottles", {
            count = bottles,
            max = Config.maxBottles,
        }),
        progress = bottles / Config.maxBottles,
        tooltip = bottles > 0 and "Ready for the buyers" or "No bottles yet",
    }
end

--- Binds a row's changing keys to one of the getters above: each key becomes a
--- function that reads it, so the row follows the store by itself.
---@param row table The row's fixed fields.
---@param getState function One of the getters above.
---@param keys string[] The keys the getter gives.
---@return table row The row, with its keys bound.
local function bindState(row, getState, keys)
    for _, key in ipairs(keys) do
        row[key] = function()
            return getState()[key]
        end
    end

    return row
end

local strengths = {}
for index, strength in ipairs(STRENGTHS) do
    local duration = NativeShop.FormatDuration(strength.seconds)
    strengths[index] = {
        id = strength.id,
        label = strength.label,
        image = getImage("moonshiner_workbench_still_" .. strength.id),
        text = NativeShop.GetText("moonshiner.mash", {
            duration = duration,
            count = strength.bottles,
        }),
        price = { cash = strength.price, label = "Mash Price" },
        description = "Buys the mash and starts the still.",
        tooltip = NativeShop.GetText("moonshiner.readyIn", { duration = duration }),
        -- Allow one batch at a time
        enabled = function()
            return not isBusy()
        end,
        reason = "The still is busy",
        prompts = { select = "Buy" },
        onSelect = function()
            finishBatch()
            state.batch = { strength = strength.id, started = GetGameTimer() }
            NativeShop.GoBack()
        end,
    }
end

local flavors = {}
for index, flavorOption in ipairs(FLAVORS) do
    -- Check for a faded ingredient, one the player lacks, which makes the recipe
    -- unusable
    local missing = false
    for _, entry in ipairs(flavorOption.recipe.entries) do
        if entry.enabled == false then
            missing = true
        end
    end

    flavors[index] = {
        id = flavorOption.id,
        label = flavorOption.label,
        image = flavorOption.image,
        text = NativeShop.GetText("moonshiner.bonus", {
            amount = NativeShop.FormatMoney(flavorOption.bonus),
        }),
        recipe = flavorOption.recipe,
        tooltip = "Every ingredient in stock",
        prompts = {
            select = { label = "Use", enabled = not missing, reason = "Missing ingredients" },
        },
        onSelect = function()
            state.flavor = flavorOption.id
            NativeShop.GoBack()
        end,
    }
end

--- Gets what a buyer pays for all bottles.
---@param buyer table An entry of BUYERS.
---@return number? offer The offer in dollars; nil when they refuse the flavor.
local function getOffer(buyer)
    local flavor = getFlavor()
    if buyer.flavor and (not flavor or flavor.id ~= buyer.flavor) then return nil end

    return getBottles() * (buyer.each + (flavor and flavor.bonus or 0))
end

--- Gets a buyer's row: the offer for every bottle, or why there is none.
---@param buyer table An entry of BUYERS.
---@return table state The row's changing fields.
local function getBuyerRow(buyer)
    local bottles = getBottles()
    if bottles == 0 then
        -- Show no offer at all when there is nothing to sell, rather than "Free"
        return { enabled = false, price = false, reason = "No bottles to sell" }
    end

    local total = getOffer(buyer)
    return {
        enabled = total ~= nil,
        price = total and {
            cash = total,
            label = "Buyer Offer",
        } or {
            text = "Wants another flavor",
        },
        tooltip = NativeShop.GetText("moonshiner.takes", { count = bottles }),
        reason = "Only buys Wild Creek Moonshine",
    }
end

local buyers = {}
for index, buyer in ipairs(BUYERS) do
    buyers[index] = bindState({
        id = buyer.id,
        label = buyer.label,
        image = buyer.image,
        text = buyer.text,
        description = buyer.description,
        prompts = { select = { label = "Sell", hold = true } },
        onSelect = function()
            -- Sell every bottle, and start the next batch unflavored
            finishBatch()
            local bottles = getBottles()
            local total = getOffer(buyer)
            if bottles == 0 or not total then return false end

            state.bottles = 0
            state.flavor = nil
            return true, NativeShop.GetText("moonshiner.sold", {
                count = bottles,
                amount = NativeShop.FormatMoney(total),
            })
        end,
    }, function()
        return getBuyerRow(buyer)
    end, { "enabled", "price", "tooltip", "reason" })
end

local store = NativeShop.CreateMenu({
    id = "store",
    title = "MOONSHINER",
    subtitle = "Moonshine Production",
    scene = "menu",
    style = "business",
    store = state,
    items = {
        bindState({
            id = "still",
            label = "Moonshine Still",
            business = getBusinessPanel("Mash starts a batch. The stronger the mash, the longer it takes."),
            menu = {
                id = "still_menu",
                title = "MOONSHINER",
                subtitle = "Mash",
                scene = "description_price",
                style = "coupon",
                items = strengths,
            },
        }, getStillRow, { "text", "progress", "timer", "image", "tooltip" }),
        bindState({
            id = "flavor",
            label = "Flavoring",
            business = getBusinessPanel("A flavor from a recipe makes every bottle worth more."),
            menu = {
                id = "flavor_menu",
                title = "MOONSHINER",
                subtitle = "Recipes",
                scene = "recipes",
                style = "coupon",
                items = flavors,
            },
        }, getFlavorRow, { "text", "image", "tooltip", "prompts" }),
        bindState({
            id = "bottles",
            label = "Moonshine",
            image = getImage("moonshiner_workbench_moonshine"),
            business = getBusinessPanel("Buyers take every bottle at once."),
            menu = {
                id = "buyers_menu",
                title = "MOONSHINER",
                subtitle = "Buyers",
                scene = "description_price",
                style = "coupon",
                items = buyers,
            },
        }, getBottlesRow, { "text", "progress", "tooltip" }),
    },
})

NativeShop.RegisterCommand(Config.command, {
    help = "Opens the moonshiner's business",
    run = function()
        store:Open({ allowWalking = true, orbitCamera = true })
    end,
})
