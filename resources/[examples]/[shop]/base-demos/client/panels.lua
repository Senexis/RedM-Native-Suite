-- Each panel with a control row for every option it has, on a scene that shows it
-- clearly. The controls write the shared sample (sample.lua), and every row of the
-- menu shows the sample's panels, so the page shows what the controls set
-- whatever row has focus. Panels a row draws itself, the slider and the palette,
-- show on the Preview row

local Demo <const> = BaseDemos.Demo

local sample = Demo.sample

--- Creates a stepper control row bound to a key of the sample.
---@param label string The row's label.
---@param choices string The options' key in Demo.CHOICES.
---@param bind string The sample's key.
---@param tooltip string The row's tooltip.
---@return table row The row's definition.
local function createOptions(label, choices, bind, tooltip)
    return { label = label, options = Demo.CHOICES[choices], bind = bind, tooltip = tooltip }
end

--- Creates a toggle control row bound to a key of the sample.
---@param label string The row's label.
---@param bind string The sample's key.
---@param tooltip string The row's tooltip.
---@return table row The row's definition.
local function createToggle(label, bind, tooltip)
    return { label = label, toggle = true, bind = bind, tooltip = tooltip }
end

--- Creates a range control row bound to a key of the sample.
---@param label string The row's label.
---@param bind string The sample's key.
---@param range table The range: min, max, step and format.
---@param tooltip string The row's tooltip.
---@return table row The row's definition.
local function createRange(label, bind, range, tooltip)
    return { label = label, range = range, bind = bind, tooltip = tooltip }
end

--- Creates the effects' control rows on one tab: a stepper per effect.
---@param tab string "levels" or "durations".
---@return table[] rows
local function createEffectRows(tab)
    local rows = {}
    for _, effect in ipairs(Demo.EFFECTS) do
        local row
        if tab == "levels" then
            row = createOptions(effect.label, effect.core and "coreLevel" or "barLevel", ("effects.%s.level"):format(effect.key), effect.core and "Gold is level 12" or "Overpowered is level 11")
        else
            row = createOptions(effect.label, "duration", ("effects.%s.duration"):format(effect.key), "Shows while it has a level")
        end

        row.id = ("%s_%s"):format(effect.key, tab)
        row.tabs = { tab }
        rows[#rows + 1] = row
    end

    return rows
end

local effectRows = createEffectRows("levels")
for _, row in ipairs(createEffectRows("durations")) do
    effectRows[#effectRows + 1] = row
end

-- One menu per panel: its scene, the panels its rows show and its control rows
local PANELS <const> = {
    {
        id = "panel_tooltip",
        label = "Tooltip",
        scene = "description_no_price",
        about = "The line in the footer, on every page",
        panels = { "tooltip" },
        rows = {
            createOptions("Length", "tooltipLength", "tooltip.length", ""),
        },
    },
    {
        id = "panel_description",
        label = "Description",
        scene = "description_no_price",
        about = "The text under the list",
        panels = { "description" },
        rows = {
            createOptions("Length", "descriptionLength", "description.length", "Game Text is one of the game's own"),
            createToggle("Dimmed", "description.dimmed", "The text grayed"),
        },
    },
    {
        id = "panel_info",
        label = "Info 1 & 2",
        scene = "description_no_price",
        about = "Lines of text with an icon, under the description",
        panels = { "info1", "info2" },
        rows = {
            createOptions("Info 1 Text", "infoText", "info1.text", "The first line's text"),
            createOptions("Info 1 Icon", "infoIcon", "info1.icon", "The first line's icon"),
            createOptions("Info 1 Align", "infoAlign", "info1.align", "Centered or on the left"),
            createOptions("Info 2 Text", "infoText", "info2.text", "The second line's text"),
            createOptions("Info 2 Icon", "infoIcon", "info2.icon", "The second line's icon"),
            createOptions("Info 2 Align", "infoAlign", "info2.align", "Centered or on the left"),
            {
                label = "Info 1 Color",
                opens = "panel_info_color",
                sale = false,
                tooltip = "Only the menu scene colors it",
            },
        },
    },
    {
        id = "panel_outfit",
        label = "Warmth & Climate",
        scene = "description_no_price",
        about = "How warm a piece of clothing is, or the weather an outfit suits",
        panels = { "warmth", "climate" },
        rows = {
            createOptions("Warmth", "warmth", "warmth.level", "Levels 0 to 4"),
            createToggle("Warmth Dimmed", "warmth.dimmed", "The text grayed, the icon faded"),
            createOptions("Climate", "climate", "climate.rating", "Turn the warmth off to see it"),
            createToggle("Climate Dimmed", "climate.dimmed", "The text grayed; the icons don't fade"),
        },
    },
    {
        id = "panel_price",
        label = "Price",
        scene = "description_price",
        about = "The price in the footer: a label on the left, the price or a text on the right. The Preview row shows it on the row too",
        panels = { "description", "price" },
        rows = {
            {
                id = "preview",
                label = "Saddlebag",
                owned = function()
                    return sample.price.owned or nil
                end,
                quantity = function()
                    return sample.price.quantity and { value = 1, max = 5 } or nil
                end,
                tooltip = "The price on the row and in the footer",
            },
            createOptions("Currency", "currency", "price.currency", "Text shows Sold Out"),
            createRange("Amount", "price.amount", {
                min = 0.25,
                max = 50,
                step = 0.25,
                format = "money",
            }, "Cash, or gold rounded up"),
            createToggle("On Sale", "price.sale", "The old price struck through"),
            createOptions("Label", "priceLabel", "price.label", "The text left of the price"),
            createToggle("Locked", "price.locked", "A lock next to the price"),
            createOptions("Rank", "rank", "price.rank", "Unlocks at a rank"),
            createToggle("Can Afford", "price.affordable", "Off grays every part of the price"),
            createToggle("Amount Dimmed", "price.dim", "The amount grayed, the tokens not"),
            createToggle("Owned", "price.owned", "The game's Owned on the Preview row"),
            createToggle("Quantity", "price.quantity", "Left & right on the Preview row"),
        },
    },
    {
        id = "panel_effects",
        label = "Effects",
        scene = "effects",
        about = "What eating or drinking does to the player's and the horse's cores and bars",
        panels = { "description", "price", "effects" },
        tabs = {
            { id = "levels", label = "Levels" },
            { id = "durations", label = "Durations" },
        },
        rows = effectRows,
    },
    {
        id = "panel_horse",
        label = "Horse",
        scene = "horse",
        about = "Bars for speed and acceleration, or the horse's details",
        panels = { "horseStats", "horseInfo", "price" },
        rows = {
            Demo.CreateViewRow("horse"),
            createRange("Speed", "horse.speed", { min = 0, max = 10 }, "White pips"),
            createRange("Acceleration", "horse.acceleration", { min = 0, max = 10 }, "White pips"),
            createRange("Gear", "horse.gear", {
                min = 0,
                max = 10,
            }, "Yellow pips: what its gear adds"),
            createRange("Room to Grow", "horse.grow", {
                min = 0,
                max = 10,
            }, "Gray pips: the most it can reach"),
            createOptions("Handling", "handling", "horse.handling", "Under the bars"),
            createOptions("Type", "horseType", "horse.type", "On the Info view"),
            createOptions("Breed", "breed", "horse.breed", "On the Info view"),
            createOptions("Coat", "coat", "horse.coat", "On the Info view"),
            createOptions("Gender", "gender", "horse.gender", "On the Info view"),
        },
    },
    {
        id = "panel_vehicle",
        label = "Vehicle",
        scene = "vehicle",
        about = "A vehicle's stats, or a text in their place",
        panels = { "vehicleStats", "vehicleDescription", "price" },
        rows = {
            Demo.CreateViewRow("vehicle"),
            createOptions("Top Speed", "topSpeed", "vehicle.topSpeed", "On the Stats view"),
            createOptions("Acceleration", "acceleration", "vehicle.acceleration", "On the Stats view"),
            createOptions("Steering", "steering", "vehicle.steering", "On the Stats view"),
        },
    },
    {
        id = "panel_weapon",
        label = "Weapon",
        scene = "weapon_menu",
        about = "Five bars from 0 to 100, compared with a part or a clean weapon",
        panels = { "weaponStats" },
        rows = {
            createRange("Power", "weapon.power", {
                min = 0,
                max = 100,
                step = 5,
            }, "At 0 its name grays"),
            createRange("Range", "weapon.range", {
                min = 0,
                max = 100,
                step = 5,
            }, "At 0 its name grays"),
            createRange("Accuracy", "weapon.accuracy", {
                min = 0,
                max = 100,
                step = 5,
            }, "At 0 its name grays"),
            createRange("Fire Rate", "weapon.fireRate", {
                min = 0,
                max = 100,
                step = 5,
            }, "At 0 its name grays"),
            createRange("Reload", "weapon.reload", {
                min = 0,
                max = 100,
                step = 5,
            }, "At 0 its name grays"),
            createOptions("Compare", "compare", "weapon.compare", "Gray gains, red losses"),
            createRange("Difference", "weapon.difference", {
                min = 5,
                max = 50,
                step = 5,
            }, "How far the compare goes"),
        },
    },
    {
        id = "panel_stats",
        label = "Saddle & Stirrup",
        scene = "stat_list",
        about = "Rows of stats with a text or pips; stirrups show the horse's bars above them",
        panels = { "saddleStats", "stirrupStats", "horseStats", "price" },
        rows = {
            Demo.CreateViewRow("stats"),
            createRange("Stat Rows", "stats.rows", { min = 1, max = 4 }, "How many rows"),
            createOptions("Value", "statValue", "stats.value", "A text or ten pips"),
            createRange("Pips", "stats.pips", {
                min = 0,
                max = 100,
                step = 10,
            }, "The bar, from 0 to 100"),
            createToggle("Gear", "stats.gear", "Yellow pips after the bar"),
            createToggle("Room to Grow", "stats.grow", "Faded pips after the bar"),
            createToggle("Icons", "stats.icons", "An icon before & after"),
            createOptions("Red", "red", "stats.red", "On the first row"),
        },
    },
    {
        id = "panel_recipe",
        label = "Recipe & Buyers",
        scene = "recipes",
        about = "Ingredients with counts, who buys the goods, or both",
        panels = { "recipe", "description" },
        rows = {
            Demo.CreateViewRow("recipe"),
            Demo.CreateViewRow("recipeList", "List"),
            createRange("Ingredients", "recipe.ingredients", {
                min = 0,
                max = 4,
            }, "Four fit in the footer"),
            createToggle("Counts", "recipe.counts", "How many of each"),
            createToggle("One Missing", "recipe.missing", "The last one faded"),
            createToggle("Image Left Out", "recipe.imageOut", "The second one's image"),
            createRange("Buyers", "recipe.buyers", { min = 0, max = 2 }, "Who buys the goods"),
            createOptions("Title", "recipeTitle", "recipe.title", "The footer's title"),
        },
    },
    {
        id = "panel_business",
        label = "Business",
        scene = "menu",
        about = "The three stages of a business",
        panels = { "business" },
        rows = {
            createToggle("Text", "business.text", "A text with the stages"),
            createOptions("Icons", "businessIcons", "business.icons", "Left out, the game's show"),
        },
    },
    {
        id = "panel_slider",
        label = "Slider",
        scene = "slider",
        about = "A slider moved with left and right, on the row it belongs to",
        panels = { "price" },
        rows = {
            {
                id = "preview",
                label = "Hair Length",
                slider = function()
                    return Demo.GetPanel("slider")
                end,
                tooltip = "Left & right move it",
                onChange = function(event)
                    sample.slider.value = event.value
                end,
            },
            createOptions("Pips", "sliderPips", "slider.pips", "The slider's length"),
            createRange("Reachable", "slider.reachable", {
                min = 1,
                max = 10,
            }, "Pips past it stay gray"),
        },
    },
    {
        id = "panel_palette",
        label = "Palette",
        scene = "palette",
        about = "A strip of colors, on the row it belongs to",
        panels = { "price" },
        rows = {
            {
                id = "preview",
                label = "Bandana",
                palette = function()
                    return Demo.GetPanel("palette")
                end,
                tooltip = "Color 2 owned, 5 locked, 6 new",
                onChange = function(event)
                    sample.palette.color = event.value
                end,
            },
            createOptions("Colors", "paletteColors", "palette.colors", "The game draws its own"),
            {
                label = "Color",
                range = function()
                    return { min = 1, max = sample.palette.colors == 1 and 3 or 6 }
                end,
                bind = "palette.color",
                tooltip = "The one picked",
            },
        },
    },
}

-- The info 1 color: only the menu scene colors info 1, on its large icon
NativeShop.CreateMenu({
    id = "panel_info_color",
    title = "PANELS",
    subtitle = "Info 1 Color",
    scene = "menu",
    parent = "panel_info",
    store = sample,
    items = {
        Demo.BindPanels(createOptions("Icon", "infoIcon", "info1.icon", "Only its icon shows here"), { "info1" }, "menu"),
        Demo.BindPanels(createOptions("Color", "infoColor", "info1.color", "The icon's color"), { "info1" }, "menu"),
    },
})

local list = {}
for _, panel in ipairs(PANELS) do
    for _, row in ipairs(panel.rows) do
        Demo.BindPanels(row, panel.panels, panel.scene)
    end

    NativeShop.CreateMenu({
        id = panel.id,
        title = "PANELS",
        subtitle = panel.label,
        scene = panel.scene,
        parent = "panels",
        store = sample,
        tabs = panel.tabs,
        views = Demo.GetViews,
        autoToggle = false,
        items = panel.rows,
    })
    list[#list + 1] = {
        id = panel.id:gsub("^panel_", ""),
        label = panel.label,
        opens = panel.id,
        sale = false,
        description = panel.about,
        tooltip = #panel.rows == 1 and "1 control" or ("%d controls"):format(#panel.rows),
    }
end

NativeShop.CreateMenu({
    id = "panels",
    title = "PANELS",
    subtitle = "Every Panel & Its Options",
    scene = "menu",
    parent = "layout",
    items = list,
})
