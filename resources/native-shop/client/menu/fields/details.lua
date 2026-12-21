-- Details: what a scene shows for the focused item around the list (the game's
-- panels). Each entry maps one API key to its game fields, and write(writer,
-- value, context) writes the value, or the hidden state when value is nil. The
-- writer is on GenericShop.Scene. The same table drives building, live updates,
-- validation and the generated field reference

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Types <const> = NativeShop.Types

local Details = {}
NativeShop.Details = Details

local SCENE <const> = "GenericShop.Scene"

local IMAGE <const> = "image"

-- ===================================================================
-- Checks
-- ===================================================================

local barPart = Types.CreateEitherCheck(
    "number",
    Types.CreateShapeCheck({
        value = "number",
        [1] = "number",
        min = "number",
        max = "number",
    })
)

local bar = Types.CreateEitherCheck(
    "number",
    Types.CreateShapeCheck({
        value = "number",
        [1] = "number",
        min = "number",
        max = "number",
        capacity = barPart,
        equipment = barPart,
    })
)

local weaponStat = Types.CreateEitherCheck(
    Types.CreateRangeCheck(0, 100),
    Types.CreateShapeCheck({
        value = Types.CreateRangeCheck(0, 100),
        [1] = Types.CreateRangeCheck(0, 100),
        current = Types.CreateRangeCheck(0, 100),
        preview = Types.CreateRangeCheck(0, 100),
    })
)

local statRow = Types.CreateShapeCheck({
    label = "text",
    text = "text",
    bar = Types.CreateRangeCheck(0, 100),
    icon = IMAGE,
    endIcon = IMAGE,
    red = Types.CreateOneOfCheck("value", "row"),
    equipment = Types.CreateRangeCheck(0, 100),
    capacity = Types.CreateRangeCheck(0, 100),
    rank = "text",
}, {
    need = function(row)
        if row.text ~= nil and row.bar ~= nil then
            return false, "'text' or 'bar' on a row, not both, since they draw in the same spot"
        end

        return true
    end,
})

local recipeEntry = Types.CreateShapeCheck({
    name = "text",
    image = IMAGE,
    count = Types.CreateEitherCheck("int", "bool"),
    enabled = "bool",
    hidden = "bool",
})

local buyer = Types.CreateShapeCheck({ name = "text", image = IMAGE })

local EFFECT_KEYS <const> = {
    "health",
    "stamina",
    "deadeye",
    "healthCore",
    "staminaCore",
    "deadeyeCore",
    "healthHorse",
    "staminaHorse",
    "healthCoreHorse",
    "staminaCoreHorse",
}

local effect = Types.CreateEitherCheck(
    "int",
    Types.CreateShapeCheck({
        level = "int",
        duration = Types.CreateRangeCheck(1, 4, true),
    })
)
local effectShape = {}
for _, effectKey in ipairs(EFFECT_KEYS) do
    effectShape[effectKey] = effect
end

local priceCheck = Types.CreateShapeCheck({
    cash = "number",
    gold = "number",
    was = "number",
    tokens = "int",
    locked = "bool",
    rank = "rank",
    affordable = "bool",
    dim = "bool",
    label = "text",
    text = "text",
    dollarsPerGold = "number",
}, {
    need = function(priceValue)
        if priceValue.cash == nil and priceValue.gold == nil and priceValue.text == nil then
            return false, "'cash', 'gold' or 'text'"
        end

        return true
    end,
})

local CLIMATE <const> = { hot = 0, average = 1, cold = 2, all = 3 }
local climateCheck = Types.CreateOneOfCheck("hot", "average", "cold", "all")

-- ===================================================================
-- Writers
-- ===================================================================

--- Creates the write function of an info line.
---@param lineNumber integer 1 or 2; only info 1 has a color, and only the menu
--- scene draws it (on its icon).
---@return fun(writer: table, value: table?) write
local function createInfoWrite(lineNumber)
    return function(writer, value)
        local lineWriter = writer:GetChild("ItemInfo" .. lineNumber)
        local line = type(value) == "table" and value or nil
        lineWriter:WriteBool("Visible", value ~= nil)
        lineWriter:WriteHash("Text", 0)
        lineWriter:WriteRaw("RawText", line and line.text ~= nil and Util.GetTextString(line.text) or "")
        lineWriter:WriteHash("Style", line and line.align == "left" and "MENU_TEXT_BODY_LEFT" or "MENU_TEXT_BODY_CENTER")
        lineWriter:WriteImage("IconVisible", "TextureDictionary", "Texture", line and line.icon)

        if lineNumber == 1 then
            lineWriter:WriteHash("Color", line and line.color or "COLOR_WHITE")
        end
    end
end

--- Reads a horse bar value into { value, min, max, capacity, equipment }. The bar
--- shows the value, then yellow equipment and gray capacity pips; range 0..10.
---@param value any A number or { value, min, max, capacity, equipment }.
---@return table
local function readBarValues(value)
    if type(value) == "number" then return { value = value, min = 0, max = 10 } end

    local source = type(value) == "table" and value or {}
    local result = {
        value = source.value or source[1] or 0,
        min = source.min or 0,
        max = source.max or 10,
    }

    --- Reads the capacity or equipment part of a bar; its range defaults to the bar's.
    ---@param partValue any A number or { value, min, max }.
    ---@return table
    local function readBarPart(partValue)
        if type(partValue) == "number" then
            return { value = partValue, min = result.min, max = result.max }
        end

        if type(partValue) == "table" then
            return {
                value = partValue.value or partValue[1] or 0,
                min = partValue.min or result.min,
                max = partValue.max or result.max,
            }
        end

        return { value = 0, min = result.min, max = result.max }
    end

    result.capacity = readBarPart(source.capacity)
    result.equipment = readBarPart(source.equipment)

    return result
end

--- Writes a horse bar's value, capacity and equipment fields.
---@param writer table A writer.
---@param prefix string The fields' prefix, such as "HorseSpeed".
---@param value any The bar value (see readBarValues).
local function writeBar(writer, prefix, value)
    local values = readBarValues(value)
    values.capacity = values.capacity or { value = 0, min = values.min, max = values.max }
    values.equipment = values.equipment or { value = 0, min = values.min, max = values.max }
    writer:WriteInt(prefix .. "MinValue", values.min)
    writer:WriteInt(prefix .. "MaxValue", values.max)
    writer:WriteInt(prefix .. "Value", values.value)
    writer:WriteInt(prefix .. "CapacityMinValue", values.capacity.min)
    writer:WriteInt(prefix .. "CapacityMaxValue", values.capacity.max)
    writer:WriteInt(prefix .. "CapacityValue", values.capacity.value)
    writer:WriteInt(prefix .. "EquipmentMinValue", values.equipment.min)
    writer:WriteInt(prefix .. "EquipmentMaxValue", values.equipment.max)
    writer:WriteInt(prefix .. "EquipmentValue", values.equipment.value)
end

Details.WriteBar = writeBar

--- Writes the horse stats: speed and acceleration bars and the handling text.
---@param writer table The writer on GenericShop.Scene.
---@param value table? { speed, acceleration, handling }; nil hides them.
local function writeHorseStats(writer, value)
    local stats = type(value) == "table" and value or {}
    writeBar(writer, "HorseSpeed", stats.speed)
    writeBar(writer, "HorseAcc", stats.acceleration)
    writer:WriteLabel("HorseHandling", stats.handling)
end

--- Writes the horse info: type, breed, coat and gender.
---@param writer table The writer on GenericShop.Scene.
---@param value table? { type, breed, coat, gender }; nil hides them.
local function writeHorseInfo(writer, value)
    local horse = type(value) == "table" and value or {}
    writer:WriteLabel("HorseType", horse.type)
    writer:WriteLabel("HorseBreed", horse.breed)
    writer:WriteLabel("HorseCoat", horse.coat)
    writer:WriteLabel("HorseGender", horse.gender)
end

local WEAPON <const> = {
    power = "Power",
    range = "Range",
    accuracy = "Accuracy",
    fireRate = "FireRate",
    reload = "Reload",
}

local WEAPON_ORDER <const> = { "power", "range", "accuracy", "fireRate", "reload" }

--- Gets the game fields of one weapon bar. The game draws white up to New, gray
--- from there up to Value, and red from Value up to Diff.
---@param stat number|table A number (a new weapon) or { value, current, preview }.
---@return integer value The Value field.
---@return integer new The New field.
---@return integer diff The Diff field.
local function getWeaponBar(stat)
    if type(stat) == "number" then return stat, stat, 0 end
    if type(stat) ~= "table" then return 0, 0, 0 end

    local value = stat.value or stat[1] or 0
    local current = math.min(stat.current or value, value)
    local preview = stat.preview
    if preview == nil then return value, current, 0 end

    -- Show a gain in gray, up to the preview
    if preview >= value then return preview, current, 0 end

    -- Show a loss in red, from the preview up to the stat now
    return preview, math.min(current, preview), value
end

--- Writes the weapon bars. A stat is a number (a white bar) or { value, current,
--- preview }: full potential, what is left as it wears, and a previewed change.
---@param writer table The writer on GenericShop.Scene.
---@param value table? { power, range, accuracy, fireRate, reload }; nil empties
--- the bars.
local function writeWeaponStats(writer, value)
    local stats = type(value) == "table" and value or {}
    for _, statKey in ipairs(WEAPON_ORDER) do
        local statValue, current, loss = getWeaponBar(stats[statKey])
        local fieldPrefix = "Weapon" .. WEAPON[statKey]
        writer:WriteInt(fieldPrefix .. "Value", statValue)
        writer:WriteInt(fieldPrefix .. "New", current)
        writer:WriteInt(fieldPrefix .. "Diff", loss)
    end
end

--- Creates the write function of saddle or stirrup stat rows, which go into their
--- UI list.
---@param listName string "SaddleStats" or "StirrupStats".
---@return fun(writer: table, rows: table[]?) write
local function createStatRowsWrite(listName)
    return function(_, rows)
        local listPath = SCENE .. "." .. listName
        Bind.ClearList(listPath)
        if type(rows) ~= "table" then return end

        for rowIndex, row in ipairs(rows) do
            local entryPath = listPath .. ".stat_" .. rowIndex
            Bind.GetContainer(entryPath)
            local entryWriter = Bind.CreateWriter(entryPath)
            local hasBar = row.bar ~= nil
            entryWriter:WriteRaw("label", Util.GetTextString(row.label))
            entryWriter:WriteRaw("value", row.text ~= nil and Util.GetTextString(row.text) or "")
            entryWriter:WriteBool("barVisible", hasBar)
            entryWriter:WriteInt("statValue", row.bar or 0)
            entryWriter:WriteInt("statEquipmentValue", row.equipment or 0)
            entryWriter:WriteFloat("statCapacityValue", (row.capacity or 0) / 100) -- 0..1
            entryWriter:WriteImage("isIconVisible", "iconTXD", "iconTexture", row.icon)
            entryWriter:WriteImage("isEndIconVisible", "endIconTXD", "endIconTexture", row.endIcon, "endIconColor")
            entryWriter:WriteBool("isActive", row.red == "value")
            entryWriter:WriteBool("isRowActive", row.red == "row")
            entryWriter:WriteRaw("rank", row.rank ~= nil and Util.GetTextString(row.rank) or "")
            entryWriter:WriteBool("rankVisible", row.rank ~= nil)
            Bind.Insert(listPath, entryPath, "stat_attribute_item")
        end
    end
end

-- The footer's title: the UI file turns RecipeTitle into SHOP_INGREDIENTS_TITLE
-- (0), SHOP_INFO (1) or SHOP_BUYER_TITLE (2)
local RECIPE_TITLES <const> = { ingredients = 0, info = 1, buyers = 2 }

--- Writes the recipe footer: its entries or its buyers, whichever list is chosen,
--- into the recipe text and image lists, under the list's title.
---@param writer table The writer on GenericShop.Scene.
---@param value table? { entries, buyers, title }, plus list ("entries" or
--- "buyers"), the chosen view of the recipeList group (render.lua).
local function writeRecipe(writer, value)
    local textList = "GenericShop.ItemRecipeTextList"
    local imageList = "GenericShop.ItemRecipeImageList"
    Bind.ClearList(textList)
    Bind.ClearList(imageList)

    local footer = type(value) == "table" and value or {}
    local buyers = footer.buyers ~= nil and (footer.list == "buyers" or footer.entries == nil)
    local rows = footer.entries
    if buyers and footer.buyers then
        rows = footer.buyers
    end

    rows = rows or {}

    local title = RECIPE_TITLES[footer.title]
    if title == nil then
        title = buyers and RECIPE_TITLES.buyers or RECIPE_TITLES.ingredients
    end

    writer:WriteBool("RecipeFooterVisible", value ~= nil)
    writer:WriteBool("RecipeInfoVisible", value ~= nil)
    writer:WriteInt("RecipeTitle", title)

    for index, entry in ipairs(rows) do
        local textPath = textList .. ".txt_" .. index
        Bind.GetContainer(textPath)
        local textWriter = Bind.CreateWriter(textPath)
        textWriter:WriteRaw("itemName", Util.GetTextString(entry.name))
        textWriter:WriteBool("enabled", entry.enabled ~= false)
        Bind.Insert(textList, textPath, "recipeListItem")

        local imagePath = imageList .. ".img_" .. index
        Bind.GetContainer(imagePath)
        local imageWriter = Bind.CreateWriter(imagePath)
        imageWriter:WriteImage(nil, "textureDictionary", "texture", entry.image)

        if buyers then
            Bind.Insert(imageList, imagePath, "buyerImageItem")
        else
            imageWriter:WriteRaw("count", type(entry.count) == "number" and tostring(entry.count) or "")
            imageWriter:WriteBool("visible", entry.count ~= false and entry.count ~= nil)
            imageWriter:WriteBool("enabled", entry.enabled ~= false)
            imageWriter:WriteBool("inUse", entry.hidden ~= true)
            Bind.Insert(imageList, imagePath, "recipeImageItem")
        end
    end
end

-- The effect and price writers are the library's, shared with native-catalog
Details.WriteEffects = NativeLib.Details.WriteEffects
Details.WritePrice = NativeLib.Details.WritePrice

--- Writes the RPG effects.
---@param _ table The scene writer (unused; effects live under
--- GenericShop.Effects).
---@param value table? The level of each effect, by effect key; nil empties them.
local function writeEffects(_, value)
    Details.WriteEffects(Bind.CreateWriter("GenericShop.Effects"), value)
end

--- Writes the price footer.
---@param writer table The writer on GenericShop.Scene.
---@param value table? The price detail; nil hides the footer.
local function writePrice(writer, value)
    Details.WritePrice(writer:GetChild("price_details"), value)
end

-- The business footer's own images, which the UI file sets (menu_list:
-- toast_mp_roles, a dictionary of the UI's that script cannot stream). Once
-- written, an image field keeps its value, so leaving an image out writes the
-- game's names back as they are
local BUSINESS_IMAGES <const> = {
    { "materials", "Materials", "BUTCHER_TABLE_RAW_MATERIALS" },
    { "production", "Production", "BUTCHER_TABLE_PRODUCTION" },
    { "goods", "Goods", "BUTCHER_TABLE_GOODS" },
}

--- Writes the business footer: its text and the materials, production and goods
--- images (the game's own for any left out).
---@param writer table The writer on GenericShop.Scene.
---@param value table? { text, materials, production, goods }; nil hides the
--- footer.
local function writeBusiness(writer, value)
    local businessWriter = writer:GetChild("Business")
    local footer = type(value) == "table" and value or {}

    -- The stat lines (TotalGoods, WagonSize, WagonCapacity, DeliveryAmount) and
    -- Business.Price draw nothing in game, and ShowDeliveryStats true hides the
    -- whole footer, so it stays false
    businessWriter:WriteBool("FooterVisible", value ~= nil)
    businessWriter:WriteBool("ShowDeliveryStats", false)
    businessWriter:WriteLabel("Description", footer.text)
    for _, image in ipairs(BUSINESS_IMAGES) do
        local key, field, texture = table.unpack(image)
        if footer[key] ~= nil then
            businessWriter:WriteImage(nil, field .. "TextureDictionary", field .. "Texture", footer[key])
        else
            businessWriter:WriteHash(field .. "TextureDictionary", "toast_mp_roles")
            businessWriter:WriteHash(field .. "Texture", texture)
        end
    end
end

--- Writes the slider. Values past reachable are shown but cannot be chosen.
---@param writer table The writer on GenericShop.Scene.
---@param value table? { value, max, reachable, enabled }; nil hides the slider.
local function writeSlider(writer, value)
    local settings = type(value) == "table" and value or {}
    local max = math.floor(settings.max or 10)
    local reachable = math.floor(Util.Clamp(settings.reachable or max, 1, max))
    local current = math.floor(Util.Clamp(settings.value or 1, 1, reachable))
    writer:WriteBool("SliderVisible", value ~= nil)
    writer:WriteBool("SliderEnabled", value ~= nil and settings.enabled ~= false)
    writer:WriteInt("SliderMin", 0)
    writer:WriteInt("SliderMax", max)
    writer:WriteInt("SliderInputMax", reachable)
    writer:WriteInt("SliderInputRange", reachable - 1)
    writer:WriteInt("SliderCurrent", current)
    writer:WriteBool("SliderLeftArrowEnabled", current > 1)
    writer:WriteBool("SliderRightArrowEnabled", current < reachable)
end

--- Writes the description: a text, or { text, dimmed }.
---@param writer table The writer on GenericShop.Scene.
---@param value any The description; nil hides it.
local function writeDescription(writer, value)
    local descriptionWriter = writer:GetChild("ItemDescription")
    local settings = type(value) == "table" and not Util.IsTextValue(value) and value or {
        text = value,
    }
    descriptionWriter:WriteBool("Visible", value ~= nil)
    descriptionWriter:WriteBool("Enabled", settings.dimmed ~= true)
    descriptionWriter:WriteLabel("Text", settings.text)
end

--- Writes the warmth rating: a level 0..4, or { level, dimmed }. Dimmed grays the
--- text and fades the icon.
---@param writer table The writer on GenericShop.Scene.
---@param value any The warmth level; nil hides it.
local function writeWarmth(writer, value)
    local weatherWriter = writer:GetChild("ItemWeather")
    local settings = type(value) == "table" and value or { level = value }
    weatherWriter:WriteBool("Visible", value ~= nil)
    weatherWriter:WriteBool("Enabled", settings.dimmed ~= true)
    weatherWriter:WriteInt("Opacity", settings.dimmed == true and 0 or 1) -- 0 = 40%, 1 = 100%
    weatherWriter:WriteInt("Warmth", settings.level or 0) -- CLOTHING_WARMTH_0..4
end

--- Writes the climate rating: a rating name, or { rating, dimmed, opacity }. Dimmed
--- grays the text only: the climate icons have no faded look.
---@param writer table The writer on GenericShop.Scene.
---@param value any The climate rating; nil hides it.
local function writeClimate(writer, value)
    local weatherWriter = writer:GetChild("OutfitWeather")
    local settings = type(value) == "table" and value or { rating = value }
    weatherWriter:WriteBool("Visible", value ~= nil)
    weatherWriter:WriteBool("Enabled", settings.dimmed ~= true)
    weatherWriter:WriteInt("Opacity", math.tointeger(settings.opacity) or 1)
    weatherWriter:WriteInt("Effectiveness", CLIMATE[settings.rating] or 0)
end

-- ===================================================================
-- The Map
-- ===================================================================

--- Creates a detail entry.
---@param name string The API key.
---@param check string|function Its check.
---@param game string The game fields it writes, for the reference.
---@param write fun(writer: table, value: any, context: any) Writes the value, or
--- the hidden state for nil.
---@param doc string The value's shape, for the reference.
---@return table
local function createDetail(name, check, game, write, doc)
    return { name = name, type = check, game = game, write = write, doc = doc }
end

Details.order = {
    createDetail("tooltip", "text", "Scene.ItemTooltip + ItemTooltipVisible", function(writer, value)
        writer:WriteRaw("ItemTooltip", value ~= nil and Util.GetTextString(value) or "")
        writer:WriteBool("ItemTooltipVisible", value ~= nil)
    end, "text"),
    createDetail("description", Types.CreateEitherCheck("text", Types.CreateShapeCheck({ text = "text", dimmed = "bool" })), "Scene.ItemDescription", writeDescription, 'text, or { text = "...", dimmed = true }'),
    createDetail("info1", Types.CreateShapeCheck({ text = "text", icon = IMAGE, align = Types.CreateOneOfCheck("left", "center"), color = "color" }), "Scene.ItemInfo1", createInfoWrite(1), '{ text, icon = image, align = "left"|"center", color = "COLOR_..." }'),
    createDetail("info2", Types.CreateShapeCheck({ text = "text", icon = IMAGE, align = Types.CreateOneOfCheck("left", "center") }), "Scene.ItemInfo2", createInfoWrite(2), '{ text, icon = image, align = "left"|"center" }'),
    createDetail("warmth", Types.CreateEitherCheck(Types.CreateRangeCheck(0, 4, true), Types.CreateShapeCheck({ level = Types.CreateRangeCheck(0, 4, true), dimmed = "bool" })), "Scene.ItemWeather", writeWarmth, "0..4, or { level = 2, dimmed = true }"),
    createDetail("climate", Types.CreateEitherCheck(climateCheck, Types.CreateShapeCheck({ rating = climateCheck, dimmed = "bool", opacity = "int" })), "Scene.OutfitWeather", writeClimate, '"hot", "average", "cold" or "all", or { rating = "cold", dimmed = true }'),
    createDetail("price", priceCheck, "Scene.price_details", writePrice, "see Price"),
    createDetail("horseStats", Types.CreateShapeCheck({ speed = bar, acceleration = bar, handling = "text" }), "Scene.HorseSpeed*, HorseAcc*, HorseHandling", writeHorseStats, "{ speed = bar, acceleration = bar, handling = text }"),
    createDetail("horseInfo", Types.CreateShapeCheck({ type = "text", breed = "text", coat = "text", gender = "text" }), "Scene.HorseType/Breed/Coat/Gender", writeHorseInfo, "{ type, breed, coat, gender }"),
    createDetail("vehicleStats", Types.CreateShapeCheck({ maxSpeed = "text", acceleration = "text", steering = "text" }), "Scene.VehicleMaxSpeed/Acceleration/Steering", function(writer, value)
        local stats = type(value) == "table" and value or {}
        writer:WriteLabel("VehicleMaxSpeed", stats.maxSpeed)
        writer:WriteLabel("VehicleAcceleration", stats.acceleration)
        writer:WriteLabel("VehicleSteering", stats.steering)
    end, "{ maxSpeed, acceleration, steering }"),
    createDetail("vehicleDescription", "text", "Scene.VehicleDescription", function(writer, value)
        writer:WriteLabel("VehicleDescription", value)
    end, "text"),
    createDetail("weaponStats", Types.CreateShapeCheck({ power = weaponStat, range = weaponStat, accuracy = weaponStat, fireRate = weaponStat, reload = weaponStat }), "Scene.Weapon*", writeWeaponStats, "{ power, range, accuracy, fireRate, reload }"),
    createDetail("saddleStats", Types.CreateListCheck(statRow), "Scene.SaddleStats list", createStatRowsWrite("SaddleStats"), "list of stat rows"),
    createDetail("stirrupStats", Types.CreateListCheck(statRow), "Scene.StirrupStats list", createStatRowsWrite("StirrupStats"), "list of stat rows"),
    createDetail(
        "recipe",
        Types.CreateShapeCheck({
            entries = Types.CreateListCheck(recipeEntry),
            buyers = Types.CreateListCheck(buyer),
            title = Types.CreateOneOfCheck("ingredients", "info", "buyers"),
        }),
        "recipe lists + Scene.Recipe*",
        writeRecipe,
        '{ entries = {...}, buyers = {...}, title = "ingredients" }'
    ),
    createDetail("effects", Types.CreateShapeCheck(effectShape), "GenericShop.Effects", writeEffects, "{ health = effect, ... }"),
    createDetail(
        "business",
        Types.CreateShapeCheck({
            text = "text",
            materials = IMAGE,
            production = IMAGE,
            goods = IMAGE,
        }),
        "Scene.Business",
        writeBusiness,
        "{ text, materials = image, production = image, goods = image }"
    ),
    createDetail("slider", Types.CreateShapeCheck({ value = "int", max = Types.CreateRangeCheck(1, 10, true), reachable = "int", enabled = "bool" }), "Scene.Slider*", writeSlider, "{ value = 4, max = 10, reachable = 8 }"),
    createDetail("infoBoxTitle", "text", "GenericShop.InfoBoxName + InfoBoxVisible", function(_, value)
        Bind.Set("GenericShop.InfoBoxName", "label", Bind.GetLabel(value))
        Bind.Set("GenericShop.InfoBoxVisible", "bool", value ~= nil)
    end, "text"),
}

Details.byKey = {}
for _, entry in ipairs(Details.order) do
    Details.byKey[entry.name] = entry
end

Details.EFFECT_KEYS = EFFECT_KEYS

--- Writes one detail on the scene.
---@param name string The detail key.
---@param value any Nil hides the detail.
---@param context any Passed to the detail's write function.
function Details.Write(name, value, context)
    local entry = Details.byKey[name]
    entry.write(Bind.CreateWriter(SCENE), value, context)
end
