-- The shared sample: one store that every control row of the Scenes, Panels and
-- Row Styles demos writes, and that the panel keys of their rows read. A value set
-- in one demo shows in the others, and a page shows the combined result whatever
-- row has focus. Options rows keep the chosen option's number, toggles true or
-- false and ranges their number

local Demo <const> = BaseDemos.Demo

-- The options of the control rows, by what they choose
Demo.CHOICES = {
    descriptionLength = { "Off", "Short", "Medium", "Long", "Game Text" },
    tooltipLength = { "Short", "Medium", "Long", "Game Text" },
    infoText = { "Off", "Short", "Long" },
    infoIcon = { "None", "Tick", "Sale Stamp" },
    infoAlign = { "Center", "Left" },
    infoColor = { "Plain", "Red", "Yellow", "Green" },
    warmth = { "Off", "0", "1", "2", "3", "4" },
    climate = { "Off", "Hot", "Average", "Cold", "All" },
    currency = { "Cash", "Gold", "Cash & Tokens", "Text", "Free" },
    priceLabel = { "Game's", "Own", "Empty" },
    rank = { "Off", "10", "20", "50" },
    barLevel = { "Off", "1", "2", "3", "4", "Overpowered" },
    coreLevel = { "Off", "1", "2", "3", "4", "Gold" },
    duration = { "None", "1", "2", "3", "4" },
    handling = { "Standard", "Race", "Heavy", "Elite" },
    horseType = { "Riding", "Work", "Draft", "Racing" },
    breed = { "Morgan", "Arabian", "Tennessee Walker", "Nokota" },
    coat = { "Bay", "Black", "Chestnut", "Gray" },
    gender = { "Mare", "Stallion" },
    topSpeed = { "Slow", "Average", "Fast" },
    acceleration = { "Poor", "Average", "Good" },
    steering = { "Heavy", "Responsive", "Nimble" },
    compare = { "None", "Dirty", "Better Part", "Worse Part" },
    statValue = { "Text", "Pips" },
    red = { "Off", "Value", "Row" },
    recipeTitle = { "Default", "Info" },
    businessIcons = { "Own", "Game's" },
    sliderPips = { "5", "10" },
    paletteColors = { "Three", "Six", "Drawn by the Game" },
}

-- The level each effect option stands for: Overpowered is 11 on a bar, Gold 12 on
-- a core
local BAR_LEVELS <const> = { false, 1, 2, 3, 4, 11 }
local CORE_LEVELS <const> = { false, 1, 2, 3, 4, 12 }

-- Each effect, its label, and whether it is a core
Demo.EFFECTS = {
    { key = "health", label = "Health" },
    { key = "stamina", label = "Stamina" },
    { key = "deadeye", label = "Dead Eye" },
    { key = "healthCore", label = "Health Core", core = true },
    { key = "staminaCore", label = "Stamina Core", core = true },
    { key = "deadeyeCore", label = "Dead Eye Core", core = true },
    { key = "healthHorse", label = "Horse Health" },
    { key = "staminaHorse", label = "Horse Stamina" },
    { key = "healthCoreHorse", label = "Horse Health Core", core = true },
    { key = "staminaCoreHorse", label = "Horse Stamina Core", core = true },
}

-- The views of each view group, in the order the View rows list them, with their
-- labels
Demo.VIEWS = {
    horse = { { "stats", "Stats" }, { "info", "Info" } },
    vehicle = { { "stats", "Stats" }, { "description", "Description" } },
    effects = { { "effects", "Effects" }, { "info", "Info" } },
    stats = { { "saddle", "Saddle" }, { "stirrup", "Stirrup" } },
    recipe = { { "recipe", "Recipe" }, { "info", "Info" } },
    recipeList = { { "entries", "Ingredients" }, { "buyers", "Buyers" } },
}

-- The effects' starting levels and durations, as option numbers
local effects = {}
for _, effect in ipairs(Demo.EFFECTS) do
    effects[effect.key] = { level = 1, duration = 1 }
end

effects.health = { level = 3, duration = 3 }
effects.stamina = { level = 2, duration = 1 }
effects.deadeye = { level = 4, duration = 5 }

local views = {}
for group in pairs(Demo.VIEWS) do
    views[group] = 1
end

Demo.sample = NativeShop.CreateStore({
    tooltip = { length = 1 },
    description = { length = 3, dimmed = false },
    info1 = { text = 2, icon = 2, align = 1, color = 1 },
    info2 = { text = 2, icon = 2, align = 1 },
    warmth = { level = 5, dimmed = false },
    climate = { rating = 1, dimmed = false },
    price = {
        currency = 1,
        amount = 12.5,
        sale = false,
        label = 1,
        locked = false,
        rank = 1,
        affordable = true,
        dim = false,
        owned = false,
        quantity = false,
    },
    effects = effects,
    horse = {
        speed = 6,
        acceleration = 5,
        gear = 1,
        grow = 2,
        handling = 1,
        type = 1,
        breed = 1,
        coat = 1,
        gender = 1,
    },
    vehicle = { topSpeed = 3, acceleration = 2, steering = 2 },
    weapon = {
        power = 45,
        range = 35,
        accuracy = 55,
        fireRate = 60,
        reload = 40,
        compare = 1,
        difference = 20,
    },
    stats = {
        rows = 3,
        value = 2,
        pips = 60,
        gear = false,
        grow = false,
        icons = false,
        red = 1,
    },
    recipe = {
        ingredients = 3,
        counts = true,
        missing = true,
        imageOut = false,
        buyers = 0,
        title = 1,
    },
    business = { text = true, icons = 1 },
    slider = { value = 4, pips = 2, reachable = 8 },
    palette = { colors = 2, color = 1 },
    views = views,
    -- Which panels each scene shows, by scene name; scenes.lua fills it
    scenes = {},
    -- The marks and texts of the Row Styles demos' Preview rows
    row = {
        new = false,
        sale = false,
        equipped = false,
        onHorse = false,
        locked = false,
        owned = false,
        grayed = false,
        label = 1,
        rightText = 1,
        icon = false,
        stepperIcon = false,
        options = 2,
        wrap = true,
        rank = 1,
        currency = 1,
        slot = false,
        addSlot = false,
        back = false,
        number = 1,
        colors = 2,
    },
    -- The tall rows and tiles of the Row Styles demos, by row id; styles.lua fills it
    rows = {},
})

local sample = Demo.sample

-- The texts each length picks; false is Off
local DESCRIPTIONS <const> = {
    false,
    "Hand-stitched leather.",
    "Hand-stitched leather, oiled against the rain. Holds a week of provisions.",
    "Hand-stitched leather, oiled against the rain. Holds a week of provisions. Lined with wool for the cold months, with brass buckles that will not rust and a strap long enough for any saddle.",
    NativeShop.GetGameText("NFT_VALENTINE_DESC"),
}

local TOOLTIPS <const> = {
    "A short tooltip",
    "A tooltip of a few more words",
    "A longer tooltip that runs on for a while, to show how the footer fits a sentence of some length",
    NativeShop.GetGameText("SHOP_INDEX_CLOSING"),
}

local INFO_TEXTS <const> = {
    info1 = { false, "Made in Valentine", "Made in Valentine by the Hartmann family" },
    info2 = { false, "Fits every saddle", "Fits every saddle, with a strap for the bedroll" },
}

local INFO_ICONS <const> = { false, Demo.TICK, Demo.SALE_STAMP }
local INFO_COLORS <const> = { false, "COLOR_RED", "COLOR_YELLOW", "COLOR_GREEN" }
local CLIMATES <const> = { false, "hot", "average", "cold", "all" }
local PRICE_LABELS <const> = { false, "Your Price", "" }
local RANKS <const> = { false, 10, 20, 50 }

-- The rows of the saddle and stirrup stats, with the text each shows as a text
local SADDLE_ROWS <const> = {
    { "Weight", "Light" },
    { "Comfort", "Soft" },
    { "Durability", "Sturdy" },
    { "Seat", "Deep" },
}

local STIRRUP_ROWS <const> = {
    { "Material", "Brass" },
    { "Grip", "Firm" },
    { "Weight", "Light" },
    { "Fit", "Snug" },
}

local INGREDIENTS <const> = {
    { "Corn", 2 },
    { "Sugar", 1 },
    { "Fruit", 3 },
    { "Yeast", 1 },
}

local BUYERS <const> = { "Saloon", "Trading Post" }

--- Gets a horse bar with what the gear adds and the room it has to grow, from 0 to
--- 10.
---@param value integer The bar's value.
---@return number|table bar
local function getHorseBar(value)
    local horse = sample.horse
    if horse.gear == 0 and horse.grow == 0 then return value end

    local bar = { value }
    if horse.gear > 0 then
        bar.equipment = math.min(value + horse.gear, 10)
    end

    if horse.grow > 0 then
        bar.capacity = math.min((bar.equipment or value) + horse.grow, 10)
    end

    return bar
end

--- Gets a weapon bar, compared as the Compare row says.
---@param value integer The bar's value, from 0 to 100.
---@return number|table bar
local function getWeaponBar(value)
    local compare = sample.weapon.compare
    local difference = sample.weapon.difference
    if compare == 2 then return { value = value, current = math.max(value - difference, 0) } end
    if compare == 3 then return { value = value, preview = math.min(value + difference, 100) } end
    if compare == 4 then return { value = value, preview = math.max(value - difference, 0) } end

    return value
end

--- Gets saddle or stirrup stat rows, as the stat rows' controls set them.
---@param rows table[] The rows' labels and texts.
---@return table[] stats
local function getStatRows(rows)
    local values = sample.stats
    local stats = {}
    for index = 1, values.rows do
        local stat = { label = rows[index][1] }
        if values.value == 1 then
            stat.text = rows[index][2]
        else
            stat.bar = values.pips
            if values.gear then
                stat.equipment = math.min(values.pips + 20, 100)
            end

            if values.grow then
                stat.capacity = math.min(values.pips + 40, 100)
            end
        end

        if values.icons then
            stat.icon = Demo.TICK
            stat.endIcon = Demo.YELLOW_TICK
        end

        stats[index] = stat
    end

    if values.red > 1 then
        stats[1].red = values.red == 2 and "value" or "row"
    end

    return stats
end

--- Gets the recipe panel, as the recipe's controls set it.
---@return table? recipe
local function getRecipe()
    local values = sample.recipe
    local entries = {}
    for index = 1, values.ingredients do
        entries[index] = {
            name = INGREDIENTS[index][1],
            image = Demo.ITEM,
            count = values.counts and INGREDIENTS[index][2] or false,
        }
    end

    if values.missing and #entries > 0 then
        entries[#entries].enabled = false
    end

    if values.imageOut and #entries > 1 then
        entries[2].hidden = true
    end

    local buyers = {}
    for index = 1, values.buyers do
        buyers[index] = { name = BUYERS[index], image = Demo.ITEM }
    end

    if #entries == 0 and #buyers == 0 then return nil end

    return {
        entries = #entries > 0 and entries or nil,
        buyers = #buyers > 0 and buyers or nil,
        title = values.title == 2 and "info" or nil,
    }
end

--- Gets the effects panel, as the effects' controls set it.
---@return table? effects
local function getEffects()
    local panel = {}
    local any = false
    for _, effect in ipairs(Demo.EFFECTS) do
        local values = sample.effects[effect.key]
        local level = (effect.core and CORE_LEVELS or BAR_LEVELS)[values.level]
        if level then
            panel[effect.key] = values.duration > 1 and {
                level = level,
                duration = values.duration - 1,
            } or level
            any = true
        end
    end

    return any and panel or nil
end

--- Gets the price panel, as the price's controls set it.
---@return table price
local function getPrice()
    local values = sample.price
    local price
    if values.currency == 4 then
        price = { text = "Sold Out" }
    elseif values.currency == 5 then
        price = { cash = 0 }
    elseif values.currency == 2 then
        local gold = math.max(math.ceil(values.amount), 1)
        price = { gold = gold, was = values.sale and gold + 1 or nil }
    else
        price = { cash = values.amount, was = values.sale and values.amount * 1.5 or nil }
        if values.currency == 3 then
            price.tokens = 2
        end
    end

    price.locked = values.locked or nil
    price.rank = RANKS[values.rank] or nil
    if not values.affordable then
        price.affordable = false
    end

    price.dim = values.dim or nil
    price.label = PRICE_LABELS[values.label] or nil
    return price
end

--- Gets an info line, as its controls set it. The menu scene alone colors info 1.
---@param line string "info1" or "info2".
---@param scene string? The scene it shows on.
---@return table? info
local function getInfo(line, scene)
    local values = sample[line]
    local text = INFO_TEXTS[line][values.text]
    local icon = INFO_ICONS[values.icon]
    if not text and not icon then return nil end

    local info = {
        text = text or nil,
        icon = icon or nil,
        align = values.align == 2 and "left" or nil,
    }
    if line == "info1" and scene == "menu" then
        info.color = INFO_COLORS[values.color] or nil
    end

    return info
end

-- How to get each panel from the sample, by panel key
local GETTERS <const> = {
    tooltip = function()
        return TOOLTIPS[sample.tooltip.length]
    end,
    description = function()
        local text = DESCRIPTIONS[sample.description.length]
        if not text then return nil end
        if sample.description.dimmed then return { text = text, dimmed = true } end

        return text
    end,
    info1 = function(scene)
        return getInfo("info1", scene)
    end,
    info2 = function(scene)
        return getInfo("info2", scene)
    end,
    warmth = function()
        local level = sample.warmth.level - 2
        if level < 0 then return nil end
        if sample.warmth.dimmed then return { level = level, dimmed = true } end

        return level
    end,
    climate = function()
        local rating = CLIMATES[sample.climate.rating]
        if not rating then return nil end
        if sample.climate.dimmed then return { rating = rating, dimmed = true } end

        return rating
    end,
    price = getPrice,
    horseStats = function()
        local horse = sample.horse
        return {
            speed = getHorseBar(horse.speed),
            acceleration = getHorseBar(horse.acceleration),
            handling = Demo.CHOICES.handling[horse.handling],
        }
    end,
    horseInfo = function()
        local horse = sample.horse
        return {
            type = Demo.CHOICES.horseType[horse.type],
            breed = Demo.CHOICES.breed[horse.breed],
            coat = Demo.CHOICES.coat[horse.coat],
            gender = Demo.CHOICES.gender[horse.gender],
        }
    end,
    vehicleStats = function()
        local vehicle = sample.vehicle
        return {
            maxSpeed = Demo.CHOICES.topSpeed[vehicle.topSpeed],
            acceleration = Demo.CHOICES.acceleration[vehicle.acceleration],
            steering = Demo.CHOICES.steering[vehicle.steering],
        }
    end,
    vehicleDescription = function()
        return "A light buggy for two, quick on town roads."
    end,
    weaponStats = function()
        local weapon = sample.weapon
        return {
            power = getWeaponBar(weapon.power),
            range = getWeaponBar(weapon.range),
            accuracy = getWeaponBar(weapon.accuracy),
            fireRate = getWeaponBar(weapon.fireRate),
            reload = getWeaponBar(weapon.reload),
        }
    end,
    saddleStats = function()
        return getStatRows(SADDLE_ROWS)
    end,
    stirrupStats = function()
        return getStatRows(STIRRUP_ROWS)
    end,
    recipe = getRecipe,
    effects = getEffects,
    business = function()
        local values = sample.business
        local business = { text = values.text and "Materials, production and goods" or nil }
        if values.icons == 1 then
            business.materials = Demo.ITEM
            business.production = Demo.ITEM
            business.goods = Demo.ITEM
        end

        return business
    end,
    slider = function()
        local values = sample.slider
        local max = values.pips == 1 and 5 or 10
        return {
            value = math.min(values.value, max),
            max = max,
            reachable = math.min(values.reachable, max),
        }
    end,
    palette = function()
        local values = sample.palette
        local swatches = values.colors == 3 and Demo.GENERATED or Demo.SWATCHES
        if values.colors == 1 then
            swatches = { Demo.SWATCHES[1], Demo.SWATCHES[2], Demo.SWATCHES[3] }
        end

        return { value = math.min(values.color, #swatches), swatches = swatches }
    end,
    infoBoxTitle = function()
        return "Winter Coat"
    end,
}

--- Gets one panel's value from the sample.
---@param key string The panel key, as in Demo.PANEL_NAMES.
---@param scene string? The scene it shows on; info 1 is colored on the menu scene
--- only.
---@return any value Nil when the sample turns it off.
function Demo.GetPanel(key, scene)
    return GETTERS[key](scene)
end

--- Binds panel keys of a row to the sample, so the row shows what the controls set.
---@param row table The row's definition; it gets the keys.
---@param keys string[] The panel keys.
---@param scene string? The scene the row shows on.
---@param isShown (fun(key: string): boolean)? Whether a panel shows; every panel
--- when nil.
---@return table row The row.
function Demo.BindPanels(row, keys, scene, isShown)
    for _, key in ipairs(keys) do
        row[key] = function()
            if isShown and not isShown(key) then return nil end

            return GETTERS[key](scene)
        end
    end

    return row
end

--- Gets the views the View rows picked, for a menu's views key.
---@return table views The view of each group.
function Demo.GetViews()
    local picked = {}
    for group, list in pairs(Demo.VIEWS) do
        picked[group] = list[sample.views[group]][1]
    end

    return picked
end

--- Creates the View row of a view group, bound to the sample.
---@param group string The view group, as in Demo.VIEWS.
---@param label string? The row's label; "View" by default.
---@return table row The row's definition.
function Demo.CreateViewRow(group, label)
    local labels = {}
    for index, view in ipairs(Demo.VIEWS[group]) do
        labels[index] = view[2]
    end

    return {
        id = "view_" .. group,
        label = label or "View",
        options = labels,
        bind = "views." .. group,
        tooltip = "What shares the spot shows",
    }
end
