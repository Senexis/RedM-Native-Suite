-- Scenes: the page layouts. Names describe what the scene shows, and we use the
-- game's scene key only here. Per scene: which details it shows, whether it has a
-- tab bar and a list, its view groups, the detail pairs that draw over each other,
-- and the text panels it has no room for all at once

local Util <const> = NativeLib.Util

local Scenes = {}
NativeShop.Scenes = Scenes

--- Creates a set from its arguments.
---@param ... string The values to put in the set.
---@return table<string, boolean> set
local function createSet(...)
    local result = {}
    for _, value in ipairs({ ... }) do
        result[value] = true
    end

    return result
end

local DESCRIPTION_DETAILS <const> = { "description", "info1", "info2", "warmth", "climate" }
local HORSE <const> = { "horseStats", "horseInfo", "price" }
local VEHICLE <const> = { "vehicleStats", "vehicleDescription", "price" }
local STATS <const> = { "saddleStats", "stirrupStats", "horseStats", "price" }

-- The text panels that together overflow the effects and grid scenes: the
-- description, both infos and the warmth or climate (any one of a nested list)
local FOOTER_TEXTS <const> = { "description", "info1", "info2", { "warmth", "climate" } }

--- Copies a list with more values appended.
---@param list string[] The list to copy.
---@param ... string The values to append.
---@return string[]
local function copyWith(list, ...)
    local copy = { table.unpack(list) }
    for _, value in ipairs({ ... }) do
        copy[#copy + 1] = value
    end

    return copy
end

--- Fills in a scene definition: its game key, its details as a set (with the
--- tooltip unless tooltip is false) and defaults for views, list, iconOnly and
--- clashes.
---@param key string The game's scene key.
---@param definition table The scene: details, views, tabs, list, iconOnly,
--- clashes, crowded ({ details, text }: details that together do not fit) and other
--- flags.
---@return table definition The same table, filled in.
local function createScene(key, definition)
    definition.key = key
    definition.details = createSet(table.unpack(definition.details or {}))
    if definition.tooltip ~= false then
        definition.details.tooltip = true
    end

    definition.views = definition.views or {}
    definition.list = definition.list ~= false
    definition.iconOnly = definition.iconOnly or {}
    definition.clashes = definition.clashes or {}

    return definition
end

Scenes.list = {
    menu = createScene("MENU_LIST", {
        details = { "description", "info1", "business" },
        iconOnly = createSet("info1"),
        clashes = {
            { "business", "info1", "the business panel covers the info 1 icon" },
            { "business", "description", "the business panel clashes with the description" },
        },
    }),
    horse_menu = createScene("MENU_LIST_HORSE_STATS", { details = HORSE, views = { "horse" } }),
    weapon_menu = createScene("MENU_LIST_WEAPON_STATS", { details = { "weaponStats" } }),
    weapon_tabs = createScene("WEAPON_MANAGEMENT", { tabs = true, details = { "weaponStats" } }),
    price_list = createScene("MENU_STYLE_SELECTOR", { tabs = true, details = { "price" } }),
    stat_list = createScene("ITEM_LIST", { tabs = true, details = STATS, views = { "stats" } }),
    description = createScene("ITEM_LIST_DESCRIPTION", {
        tabs = true,
        details = copyWith(DESCRIPTION_DETAILS, "price"),
    }),
    description_no_tabs = createScene("COUPON_MANAGEMENT", {
        details = copyWith(DESCRIPTION_DETAILS, "price"),
    }),
    description_no_price = createScene("CLOTHING_MODIFY", { details = DESCRIPTION_DETAILS }),
    description_price = createScene("BOUNTY_MANAGEMENT", { details = { "description", "price" } }),
    image_description = createScene("ITEM_LIST_TEXTURE_DESCRIPTION", {
        tabs = true,
        details = { "description", "info1" },
        iconOnly = createSet("info1"),
    }),
    effects = createScene("ITEM_LIST_RPG_STATS", {
        tabs = true,
        details = copyWith(DESCRIPTION_DETAILS, "price", "effects"),
        views = { "effects" },
        clashes = {
            { "tooltip", "*", "a long tooltip plus every stat pushes the prices off screen" },
        },
        crowded = {
            details = FOOTER_TEXTS,
            text = "with a long list, the description, info 1, info 2 and the warmth or climate push the tabs over the title and the price off screen",
        },
    }),
    recipes = createScene("ITEM_LIST_RECIPES", {
        tabs = true,
        details = copyWith(DESCRIPTION_DETAILS, "recipe"),
        views = { "recipe", "recipeList" },
    }),
    slider = createScene("ITEM_LIST_SLIDER", { tabs = true, details = { "slider", "price" } }),
    palette = createScene("ITEM_LIST_COLOUR_PALETTE", {
        details = STATS,
        views = { "stats" },
        palette = true,
        clashes = {
            { "saddleStats", "palette", "the stats cover the palette strip" },
            { "stirrupStats", "palette", "the stats cover the palette strip" },
        },
    }),
    grid = createScene("ITEM_GRID", {
        tabs = true,
        grid = true,
        details = copyWith(DESCRIPTION_DETAILS, "price"),
        crowded = {
            details = FOOTER_TEXTS,
            text = "the description, info 1, info 2 and the warmth or climate run up into the tiles, under the line below them",
        },
    }),
    horse = createScene("ITEM_LIST_HORSE_STATS", { details = HORSE, views = { "horse" } }),
    horse_sell = createScene("ITEM_SELL_LIST_HORSE_STATS", {
        details = HORSE,
        views = { "horse" },
    }),
    horse_manage = createScene("HORSE_MANAGEMENT", { details = HORSE, views = { "horse" } }),
    vehicle = createScene("ITEM_LIST_VEHICLE_STATS", { details = VEHICLE, views = { "vehicle" } }),
    vehicle_manage = createScene("VEHICLE_MANAGEMENT", {
        details = VEHICLE,
        views = { "vehicle" },
    }),
    weapon = createScene("ITEM_LIST_WEAPON_STATS", {
        tabs = true,
        details = copyWith(DESCRIPTION_DETAILS, "weaponStats", "price"),
        weaponFlag = true,
        clashes = {
            { "description", "weaponStats", "the description covers the weapon bars" },
            { "info1", "weaponStats", "info 1 covers the weapon bars" },
            { "climate", "weaponStats", "the climate covers the weapon bars" },
            { "warmth", "weaponStats", "the warmth covers the weapon bars" },
            { "info2", "weaponStats", "info 2 covers the weapon bars" },
            { "tooltip", "*", "a long tooltip plus every stat pushes the prices off screen" },
        },
    }),
    saddle = createScene("SADDLE_MANAGEMENT", {
        details = { "info2", "saddleStats", "stirrupStats", "horseStats", "price" },
        views = { "stats" },
        clashes = {
            { "saddleStats", "info2", "the stats cover info 2" },
            { "stirrupStats", "info2", "the stats cover info 2" },
        },
    }),
    outfit_infobox = createScene("CLOTHING_STAT_INFO_BOX", {
        list = false,
        infobox = true,
        details = { "infoBoxTitle", "climate", "price" },
    }),
    horse_infobox = createScene("HORSE_STAT_INFO_BOX", {
        list = false,
        infobox = true,
        tooltip = false,
        details = { "infoBoxTitle", "horseStats", "horseInfo", "price" },
        views = { "horse" },
    }),
}

for name, definition in pairs(Scenes.list) do
    definition.name = name
end

-- Which detail keys belong to each view of a group, and the shared data that
-- decides the default. A dotted key ("recipe.buyers") is a field inside a detail:
-- both lists of a recipe show in the same footer, one at a time
Scenes.VIEW_DETAILS = {
    horse = { stats = { "horseStats" }, info = { "horseInfo" } },
    vehicle = { stats = { "vehicleStats" }, description = { "vehicleDescription" } },
    effects = { effects = { "effects" }, info = { "info1", "info2", "warmth", "climate" } },
    stats = { saddle = { "saddleStats" }, stirrup = { "stirrupStats", "horseStats" } },
    recipe = { recipe = { "recipe" }, info = DESCRIPTION_DETAILS },
    recipeList = { entries = { "recipe.entries" }, buyers = { "recipe.buyers" } },
}

--- Gets the scene with a name, or the menu scene when the name is nil.
---@param name string? The scene's name.
---@return table? scene Nil when no scene has the name.
function Scenes.Get(name)
    return Scenes.list[name or "menu"]
end

--- Checks whether a menu's scene has a list that is not a grid, where the core's
--- own rows (Search, Filter, Sort, Loading and Empty) can show.
---@param menu table The menu.
---@return boolean
function Scenes.HasPlainList(menu)
    local scene = Scenes.Get(menu.values.scene)
    return scene.list == true and not scene.grid
end

--- Checks whether a detail shows on a scene given the chosen views. Details of a
--- view that is not chosen are hidden.
---@param sceneDefinition table The scene.
---@param detail string The detail key.
---@param views table<string, string> The chosen view of each view group.
---@return boolean
function Scenes.IsDetailShown(sceneDefinition, detail, views)
    if not sceneDefinition.details[detail] then return false end

    for _, group in ipairs(sceneDefinition.views) do
        local chosen = views[group]
        local byView = Scenes.VIEW_DETAILS[group]
        local inChosen = false
        local inOther = false
        for view, list in pairs(byView) do
            if Util.Contains(list, detail) then
                if view == chosen then
                    inChosen = true
                else
                    inOther = true
                end
            end
        end

        if inOther and not inChosen then return false end
    end

    return true
end
