-- Every page layout, with a toggle per panel it can show and a View row where two
-- panels share a spot. The panels show the shared sample (sample.lua), so what
-- Panels sets shows here too. Scenes with tabs split the toggles from a few
-- sample rows in the style the game uses there. The grid's tiles have no label,
-- so each tile switches one panel with Select, and the info boxes have no list,
-- so Toggle steps through what they show

local Demo <const> = BaseDemos.Demo

local sample = Demo.sample

-- What each panel is, in its toggle's label and tooltip
local PANEL_NAMES <const> = {
    description = { "Description", "The text under the list" },
    info1 = { "Info 1", "A line with an icon" },
    info2 = { "Info 2", "A second line with an icon" },
    warmth = { "Warmth", "How warm clothing is" },
    climate = { "Climate", "The weather an outfit suits" },
    price = { "Price", "The price in the footer" },
    horseStats = { "Horse Stats", "Bars and handling" },
    horseInfo = { "Horse Info", "Type, breed, coat and gender" },
    vehicleStats = { "Vehicle Stats", "Speed, acceleration & steering" },
    vehicleDescription = { "Vehicle Description", "A text in the stats' place" },
    weaponStats = { "Weapon Stats", "Five bars" },
    saddleStats = { "Saddle Stats", "Stat rows" },
    stirrupStats = { "Stirrup Stats", "Stat rows under horse bars" },
    recipe = { "Recipe", "Ingredients and buyers" },
    effects = { "Effects", "Cores and bars" },
    business = { "Business", "Three stages with a text" },
}

-- Each scene: what the game uses it for, its panels, the panels that start off
-- (they cover others), its view groups, and for scenes with tabs the sample rows'
-- goods ({ label, price }). Palette and slider scenes get a Preview row with them
local SCENES <const> = {
    {
        "menu",
        "A plain list: most stores' first page",
        panels = { "description", "info1", "business" },
        off = { business = true },
        iconOnly = { info1 = true },
    },
    {
        "horse_menu",
        "A list with horse stats",
        panels = { "horseStats", "horseInfo", "price" },
        groups = { "horse" },
    },
    { "weapon_menu", "A list with weapon stats", panels = { "weaponStats" } },
    {
        "weapon_tabs",
        "Gunsmiths: your stored weapons, on tabs",
        panels = { "weaponStats" },
        goods = { { "Cattleman Revolver" }, { "Springfield Rifle" } },
    },
    {
        "price_list",
        "Tailors: picking a style, with its price",
        panels = { "price" },
        goods = { { "Bowler Hat", 9 }, { "Cavalry Hat", 15 } },
    },
    {
        "stat_list",
        "Horse gear, with saddle and stirrup stats",
        panels = { "saddleStats", "stirrupStats", "horseStats", "price" },
        groups = { "stats" },
        goods = { { "Hunter Saddle", 45 }, { "Ranch Saddle", 60 } },
    },
    {
        "description",
        "The usual store list: a description and a price",
        panels = { "description", "info1", "info2", "warmth", "climate", "price" },
        goods = { { "Canned Beans", 0.75 }, { "Coffee", 0.5 }, { "Lantern", 6 } },
    },
    {
        "description_no_tabs",
        "As 'description', without tabs",
        panels = { "description", "info1", "info2", "warmth", "climate", "price" },
    },
    {
        "description_no_price",
        "Tailors: changing an outfit, with no price",
        panels = { "description", "info1", "info2", "warmth", "climate" },
    },
    {
        "description_price",
        "Post offices: paying off bounties",
        panels = { "description", "price" },
    },
    {
        "image_description",
        "A list with a description and an icon",
        panels = { "description", "info1" },
        iconOnly = { info1 = true },
        goods = { { "Canned Beans" }, { "Coffee" } },
    },
    {
        "effects",
        "Food, drink and tonics with their effects",
        panels = { "description", "price", "effects", "info1", "info2", "warmth", "climate" },
        -- With a long list, the text panels and the warmth do not fit (debug mode warns)
        off = { warmth = true, climate = true },
        groups = { "effects" },
        goods = { { "Canned Beans", 0.75 }, { "Coffee", 0.5 }, { "Health Tonic", 3 } },
    },
    {
        "recipes",
        "Trappers and moonshiners: crafting with a recipe",
        panels = { "description", "info1", "info2", "warmth", "climate", "recipe" },
        groups = { "recipe", "recipeList" },
        goods = { { "Corn Mash" }, { "Fruit Brandy" } },
    },
    {
        "slider",
        "Barbers: hair length on a slider",
        panels = { "price" },
        preview = "slider",
        goods = { { "Beard Length", 2 }, { "Hair Length", 3 } },
    },
    {
        "palette",
        "Picking a color from a strip",
        panels = { "price", "saddleStats", "stirrupStats" },
        off = { saddleStats = true, stirrupStats = true },
        groups = { "stats" },
        preview = "palette",
    },
    {
        "grid",
        "Tiles, as tailors show colors",
        panels = { "description", "info1", "info2", "warmth", "climate", "price" },
        -- The text panels and the warmth run up into the tiles (debug mode warns)
        off = { warmth = true, climate = true },
        goods = { { "Color 1", 3 }, { "Color 2", 3 }, { "Color 3", 4 } },
    },
    {
        "horse",
        "Stables: buying a horse",
        panels = { "horseStats", "horseInfo", "price" },
        groups = { "horse" },
    },
    {
        "horse_sell",
        "Stables: selling a horse",
        panels = { "horseStats", "horseInfo", "price" },
        groups = { "horse" },
    },
    {
        "horse_manage",
        "Stables: your horses",
        panels = { "horseStats", "horseInfo", "price" },
        groups = { "horse" },
    },
    {
        "vehicle",
        "Stables: buying a wagon or a buggy",
        panels = { "vehicleStats", "vehicleDescription", "price" },
        groups = { "vehicle" },
    },
    {
        "vehicle_manage",
        "Stables: your wagons and buggies",
        panels = { "vehicleStats", "vehicleDescription", "price" },
        groups = { "vehicle" },
    },
    {
        "weapon",
        "Gunsmiths: buying a weapon",
        panels = { "weaponStats", "price", "description", "info1", "info2", "warmth", "climate" },
        -- The text panels cover the weapon bars
        off = { description = true, info1 = true, info2 = true, warmth = true, climate = true },
        goods = { { "Cattleman Revolver", 50 }, { "Springfield Rifle", 130 } },
    },
    {
        "saddle",
        "Stables: your saddles",
        panels = { "saddleStats", "stirrupStats", "horseStats", "price", "info2" },
        off = { info2 = true },
        groups = { "stats" },
    },
    {
        "outfit_infobox",
        "An info box for an outfit, with no list",
        box = {
            { "Everything", { "infoBoxTitle", "climate", "price" } },
            { "Title & Climate", { "infoBoxTitle", "climate" } },
            { "Title & Price", { "infoBoxTitle", "price" } },
        },
    },
    {
        "horse_infobox",
        "An info box for a horse, with no list",
        box = {
            { "Stats & Price", { "infoBoxTitle", "horseStats", "price" }, "stats" },
            { "Info & Price", { "infoBoxTitle", "horseInfo", "price" }, "info" },
            { "Stats", { "infoBoxTitle", "horseStats" }, "stats" },
            { "Info", { "infoBoxTitle", "horseInfo" }, "info" },
        },
    },
}

-- The tabs of scenes with tabs: the panel toggles, then the sample rows
local TABS <const> = {
    { id = "panels", label = "Panels" },
    { id = "samples", label = "Sample Rows" },
}

-- What a panel shows on the scene pages when the sample turns it off: the climate
-- starts Off in the sample (Panels > Warmth & Climate sets it), so a scene shows
-- cold until then and its Climate toggle has something to show
local SCENE_FALLBACKS <const> = { climate = "cold" }

--- Gets a panel's value on a scene page: the sample's, or the scene fallback.
---@param key string The panel key.
---@param scene string The scene's name.
---@return any value
local function getScenePanel(key, scene)
    local value = Demo.GetPanel(key, scene)
    if value == nil then return SCENE_FALLBACKS[key] end

    return value
end

--- Binds panel keys of a scene page's row to the sample, as Demo.BindPanels, with
--- the scene fallbacks.
---@param row table The row's definition; it gets the keys.
---@param keys string[] The panel keys.
---@param scene string The scene's name.
---@param isShown fun(key: string): boolean Whether a panel's toggle is on.
---@return table row The row.
local function bindScenePanels(row, keys, scene, isShown)
    for _, key in ipairs(keys) do
        row[key] = function()
            if not isShown(key) then return nil end

            return getScenePanel(key, scene)
        end
    end

    return row
end

--- Creates the menu keys of an info box scene: Toggle steps through what the box
--- shows, and the footer names it (the horse box has no footer).
---@param scene table The scene's entry in SCENES.
---@param menu table The menu's definition, to fill.
local function fillBox(scene, menu)
    local name = scene[1]
    sample.scenes[name] = { mode = 1 }

    menu.items = {}
    menu.prompts = { toggle = "Next" }
    menu.onToggle = function()
        local shown = sample.scenes[name]
        shown.mode = shown.mode % #scene.box + 1
    end

    menu.views = function()
        return { horse = scene.box[sample.scenes[name].mode][3] }
    end

    menu.details = function()
        local mode = scene.box[sample.scenes[name].mode]
        local details = {}
        for _, key in ipairs(mode[2]) do
            details[key] = getScenePanel(key, name)
        end

        if name == "outfit_infobox" then
            details.tooltip = mode[1] .. ": Toggle shows the next"
        end

        return details
    end
end

--- Creates a scene's sample rows: goods in the style the game uses there, with
--- their own price and the scene's other panels.
---@param scene table The scene's entry in SCENES.
---@param isShown fun(key: string): boolean Whether a panel shows.
---@return table[] rows
local function createSampleRows(scene, isShown)
    local name = scene[1]
    local keys = {}
    for _, key in ipairs(scene.panels) do
        if key ~= "price" then
            keys[#keys + 1] = key
        end
    end

    local rows = {}
    for index, good in ipairs(scene.goods) do
        local row = bindScenePanels({
            id = "sample_" .. index,
            label = good[1],
            tabs = { "samples" },
            price = good[2] and { cash = good[2] } or nil,
            tooltip = good[2] and "Its own price, on the row too" or "A row the game shows here",
        }, keys, name, isShown)

        if scene.preview == "slider" then
            row.slider = { value = index + 2, max = 10 }
        end

        if name == "grid" then
            row.image = Demo.GetTile(index + 4)
        end

        rows[#rows + 1] = row
    end

    return rows
end

--- Gets which of a scene's panels start on: all but those it turns off. The
--- warmth and climate never show together (debug mode warns when both are on), so
--- the climate starts off beside the warmth.
---@param scene table The scene's entry in SCENES.
---@return table<string, boolean> shown By panel key.
local function getStartingPanels(scene)
    local shown = {}
    for _, key in ipairs(scene.panels) do
        shown[key] = not (scene.off and scene.off[key])
    end

    if shown.warmth and shown.climate then
        shown.climate = false
    end

    return shown
end

--- Creates the Preview row of a scene that previews a slider or a palette.
---@param preview string? The scene's preview: "slider", "palette" or nil.
---@return table? row Nil when the scene has no preview.
local function createPreviewRow(preview)
    if preview == "slider" then
        return {
            id = "preview",
            label = "Preview",
            slider = function()
                return Demo.GetPanel("slider")
            end,
            tooltip = "Left & right move it",
            onChange = function(event)
                sample.slider.value = event.value
            end,
        }
    end

    if preview == "palette" then
        return {
            id = "preview",
            label = "Preview",
            palette = function()
                return Demo.GetPanel("palette")
            end,
            tooltip = "Left & right pick a color",
            onChange = function(event)
                sample.palette.color = event.value
            end,
        }
    end

    return nil
end

--- Creates a tile of the grid scene: Select switches its panel, and its tooltip
--- says which. Tiles have no label.
---@param name string The scene's name.
---@param key string The panel key.
---@param tileIndex integer Which tile image the row shows.
---@param isShown fun(key: string): boolean Whether the scene's toggle is on.
---@return table row
local function createPanelTile(name, key, tileIndex, isShown)
    local names = PANEL_NAMES[key]
    return {
        id = key,
        label = names[1],
        image = Demo.GetTile(tileIndex),
        prompts = function()
            return { select = isShown(key) and "Hide" or "Show" }
        end,
        tooltip = function()
            return ("%s: %s"):format(names[1], isShown(key) and "On" or "Off")
        end,
        onSelect = function()
            sample.scenes[name][key] = not isShown(key)
        end,
    }
end

--- Creates the toggle that switches one of a scene's panels.
---@param scene table The scene's entry in SCENES.
---@param key string The panel key.
---@return table row
local function createPanelToggle(scene, key)
    local names = PANEL_NAMES[key]
    local tooltip = names[2]
    if scene.iconOnly and scene.iconOnly[key] then
        tooltip = "Only its icon shows here"
    end

    return {
        id = key,
        label = names[1],
        toggle = true,
        bind = ("scenes.%s.%s"):format(scene[1], key),
        tooltip = tooltip,
    }
end

--- Creates a scene's rows: a toggle per panel (a tile that switches it on the
--- grid), the View rows of its groups, and its Preview and sample rows.
---@param scene table The scene's entry in SCENES.
---@return table[] rows
local function createRows(scene)
    local name = scene[1]
    sample.scenes[name] = getStartingPanels(scene)

    --- Checks whether the scene's toggle for a panel is on.
    ---@param key string The panel key.
    ---@return boolean
    local function isShown(key)
        return sample.scenes[name][key] == true
    end

    local rows = { createPreviewRow(scene.preview) }
    for _, key in ipairs(scene.panels) do
        if name == "grid" then
            rows[#rows + 1] = createPanelTile(name, key, #rows + 1, isShown)
        else
            rows[#rows + 1] = createPanelToggle(scene, key)
        end
    end

    if name ~= "grid" then
        for _, group in ipairs(scene.groups or {}) do
            rows[#rows + 1] = Demo.CreateViewRow(group, group == "recipeList" and "List" or nil)
        end
    end

    for _, row in ipairs(rows) do
        bindScenePanels(row, scene.panels, name, isShown)
        row.tabs = scene.goods and { "panels" } or nil
    end

    for _, row in ipairs(scene.goods and createSampleRows(scene, isShown) or {}) do
        rows[#rows + 1] = row
    end

    return rows
end

local list = {}
for _, scene in ipairs(SCENES) do
    local name = scene[1]

    -- Turn "horse_menu" into "Horse Menu" for the subtitle and the row's label
    local words = name:gsub("_", " ")
    local label = words:gsub("(%a)(%a*)", function(first, rest)
        return first:upper() .. rest
    end)

    local menu = {
        id = "scene_" .. name,
        title = "SCENES",
        subtitle = label,
        scene = name,
        parent = "scenes",
        store = sample,
        views = Demo.GetViews,
        autoToggle = false,
    }

    if scene.box then
        fillBox(scene, menu)
    else
        menu.items = createRows(scene)
        menu.tabs = scene.goods and TABS or nil
    end

    NativeShop.CreateMenu(menu)
    list[#list + 1] = {
        id = name,
        label = label,
        opens = menu.id,
        sale = false,
        description = scene[2],
        tooltip = ("The %s scene"):format(name),
    }
end

NativeShop.CreateMenu({
    id = "scenes",
    title = "SCENES",
    subtitle = "Every Page Layout",
    scene = "menu",
    parent = "layout",
    items = list,
})
