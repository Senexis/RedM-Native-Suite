-- A tailor: hats and shirts, two styles each, eight colors per style. Each style
-- opens a grid of its colors, one tile per color, with the color's swatch as the
-- tile's picture as the game's tailors show it. Names, descriptions and warmth
-- come from the game's item database. Select buys a color and puts it on; colors
-- already bought carry the game's owned stamp and are worn for free, and the one
-- worn has a tick. Items follow the player's ped, male or female. /tailor opens it
-- (the command is in config.lua)

local Config <const> = ExampleTailor.Config

-- How many colors each clothing style comes in, as the game has them
local TINTS <const> = 8

-- The icon on style rows, as the game's tailors show it
local STYLE_ICON <const> = { "itemtype_textures", "itemtype_upgrades" }

local CLOTHES <const> = {
    {
        id = "hats",
        label = "Hats",
        kind = "HAT",
        styles = 2,
        price = 4.00,
        tooltip = "Two hat styles",
        description = "Hats in eight colors each",
    },
    {
        id = "shirts",
        label = "Shirts",
        kind = "SHIRT",
        styles = 2,
        price = 3.50,
        tooltip = "Two shirt styles",
        description = "Shirts in eight colors each",
    },
}

-- The clothing items bought, by item name
local bought = {}

-- The item name worn, by clothes id
local worn = {}

--- Checks whether a native's boolean result is true; natives return true or 1.
---@param value any The native's result.
---@return boolean
local function isTrue(value)
    return value == true or value == 1
end

--- Gets the player's sex as the game's clothing names write it.
---@return string sex "M" or "F".
local function getSex()
    return isTrue(IsPedMale(PlayerPedId())) and "M" or "F"
end

--- Gets the game's name for a clothing style, e.g. CLOTHING_STYLE_M_HAT_000.
---@param kind string The kind of clothing, such as "HAT".
---@param style integer The style, from 0.
---@return string name The style's name.
local function getStyleName(kind, style)
    return ("CLOTHING_STYLE_%s_%s_%03d"):format(getSex(), kind, style)
end

--- Gets the game's clothing item for a style and tint, e.g.
--- CLOTHING_ITEM_M_HAT_000_TINT_002.
---@param kind string The kind of clothing, such as "HAT".
---@param style integer The style, from 0.
---@param tint integer The tint, from 1.
---@return string name The item's name.
local function getItemName(kind, style, tint)
    return ("CLOTHING_ITEM_%s_%s_%03d_TINT_%03d"):format(getSex(), kind, style, tint)
end

--- Puts a clothing item on the player, as the game's shops do.
---@param name string The clothing item's name.
local function wear(name)
    local ped = PlayerPedId()
    local hash = joaat(name)
    ApplyShopItemToPed(ped, hash, false, true, true)
    UpdateShopItemWearableState(ped, hash, `base`, 0, true, 1)
    Citizen.InvokeNative(0xAAB86462966168CE, ped, true) -- _SET_ACTIVE_META_PED_COMPONENTS_UPDATED
    UpdatePedVariation(ped, false, true, true, true, false)
    Citizen.InvokeNative(0x704C908E9C405136, ped) -- _0x704C908E9C405136
end

--- Gets a tile's Select prompt: none on the color worn, Wear on one bought, Buy on
--- the rest.
---@param isWorn boolean Whether the player wears the color.
---@param owned boolean Whether the player bought the color.
---@return string|false label The prompt's label, or false to hide it.
local function getSelectPrompt(isWorn, owned)
    if isWorn then
        return false
    elseif owned then
        return "Wear"
    end

    return "Buy"
end

--- Gets a tile's state: bought or not, worn or not.
---@param clothing table An entry of CLOTHES.
---@param name string The clothing item's name.
---@param tint integer The tint, from 1.
---@return table state The tile's changing fields.
local function getTileState(clothing, name, tint)
    local isWorn = worn[clothing.id] == name
    local owned = bought[name] == true
    return {
        owned = owned,
        equipped = isWorn,
        price = { cash = clothing.price },
        tooltip = isWorn and "You are wearing this" or NativeShop.GetText("tailor.colorOf", {
            tint = tint,
            count = TINTS,
        }),
        prompts = { select = getSelectPrompt(isWorn, owned) },
    }
end

-- The colors of one style, as tiles. The style row says which style in the context
-- it opens the menu with, as { clothing, style, label }: an entry of CLOTHES, the
-- style from 0 and the style's name
local colors = NativeShop.CreateMenu({
    id = "colors",
    title = "TAILOR",
    subtitle = "Colors",
    scene = "grid",
    swatches = "open",
    items = function(event)
        local clothing = event.context.clothing
        local style = event.context.style
        local tiles = {}
        for tint = 1, TINTS do
            local name = getItemName(clothing.kind, style, tint)
            local tile = getTileState(clothing, name, tint)
            tile.id = name
            tile.data = { clothes = clothing, tint = tint }
            -- Take the label, description and warmth from the game
            tile.itemDatabase = name
            -- Show the color's swatch, drawn by the game
            tile.image = { generate = name }
            tiles[#tiles + 1] = tile
        end

        return tiles
    end,
    onEnter = function(event)
        event.menu:Set("subtitle", event.context.label)
    end,
    onSelect = function(event)
        local clothing = event.data.clothes
        local name = event.item.id
        local previous = worn[clothing.id]
        local owned = bought[name] == true
        bought[name] = true
        worn[clothing.id] = name
        wear(name)
        print(("[ExampleTailor] Wearing '%s'."):format(name))
        event.item:Update(getTileState(clothing, name, event.data.tint))

        if previous and previous ~= name then
            local before = event.menu:GetItem(previous)
            if before then
                before:Update(getTileState(clothing, previous, before:GetData().tint))
            end
        end

        return true, owned and "Wearing" or "Bought"
    end,
})

--- Opens the colors of the focused style, on the color worn when it is one of them.
---@param event table The style row's Select event.
local function openColors(event)
    local clothing = event.data.clothes
    local style = event.data.style
    local focus = 1
    for tint = 1, TINTS do
        if worn[clothing.id] == getItemName(clothing.kind, style, tint) then
            focus = tint
        end
    end

    NativeShop.GoTo(colors, {
        focus = focus,
        context = { clothing = clothing, style = style, label = event.item:Get("label") },
    })
end

local rows = {}
for index, clothing in ipairs(CLOTHES) do
    -- The styles of one kind of clothing, one row each, built each time it is entered
    -- so the styles match the ped
    local styles = NativeShop.CreateMenu({
        id = clothing.id,
        title = "TAILOR",
        subtitle = clothing.label,
        scene = "effects",
        items = function()
            local items = {}
            for style = 0, clothing.styles - 1 do
                items[#items + 1] = {
                    id = getStyleName(clothing.kind, style),
                    -- Take the label and description from the game
                    itemDatabase = getStyleName(clothing.kind, style),
                    tooltip = NativeShop.GetText("tailor.colors", { count = TINTS }),
                    icon = STYLE_ICON,
                    -- What each color costs; the icon keeps the row's style, so the footer shows it
                    price = { cash = clothing.price },
                    data = { clothes = clothing, style = style },
                    onSelect = openColors,
                }
            end

            return items
        end,
    })

    rows[index] = {
        id = clothing.id,
        label = clothing.label,
        description = clothing.description,
        tooltip = clothing.tooltip,
        opens = styles,
    }
end

local store = NativeShop.CreateMenu({
    id = "store",
    title = "TAILOR",
    subtitle = "Clothing",
    scene = "menu",
    items = rows,
})

NativeShop.RegisterCommand(Config.command, {
    help = "Opens the tailor",
    run = function()
        store:Open({ allowWalking = true, orbitCamera = true })
    end,
})
