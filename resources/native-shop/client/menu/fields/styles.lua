-- Item styles: one entry per row template. Each key maps an API key to the game
-- fields it writes. The same table drives building a row, live updates,
-- validation and the generated field reference (docs/reference/fields.md)
--
-- Every write function also writes the blank value when the key is not set,
-- because a shown row is rewritten in place when the item changes
--
-- "seen" is what the field shows in game
-- "overlaps" lists keys of a style that draw over each other on the row, and debug
-- mode warns when an item sets both

local Util <const> = NativeLib.Util
local Format <const> = NativeLib.Format
local Bind <const> = NativeLib.Bind
local Swatches <const> = NativeShop.Swatches

local Styles = {}
NativeShop.Styles = Styles

local RowWrites = {}

--- Writes the label of a row as raw text, with the label key written 0. An empty
--- raw string wipes a label, so the raw text always carries it.
---@param writer table The row's writer (Bind.CreateWriter).
---@param value any The label text.
function RowWrites.WriteRawLabel(writer, value)
    writer:WriteHash("uiItemLabel", 0)
    writer:WriteRaw("uiItemRawText", Util.GetTextString(value))
end

--- Writes whether the row is enabled; anything but false enables it.
---@param writer table The row's writer (Bind.CreateWriter).
---@param value boolean? Whether the row is enabled.
function RowWrites.WriteEnabled(writer, value)
    writer:WriteBool("itemEnabled", value ~= false)
end

--- Creates a write function for a bool field that is on only when the value is
--- true.
---@param field string The game field.
---@return fun(writer: table, value: any) write
function RowWrites.CreateFlagWrite(field)
    return function(writer, value)
        writer:WriteBool(field, value == true)
    end
end

--- Creates a row key entry.
---@param name string The API key.
---@param check string Its check, by name.
---@param game string The game fields it writes, for the reference.
---@param seen string What it shows in game, for the reference.
---@param write fun(writer: table, value: any, item: table)? Nil for keys another
--- key's write reads.
---@return table
local function createKey(name, check, game, seen, write)
    return { name = name, type = check, game = game, seen = seen, write = write }
end

local LABEL_RAW <const> = createKey("label", "text", "uiItemRawText (uiItemLabel 0)", "the row's text", RowWrites.WriteRawLabel)
local ENABLED <const> = createKey("enabled", "bool", "itemEnabled", "grayed out when false", RowWrites.WriteEnabled)
local NEW <const> = createKey("new", "bool", "uiItemNew", "star", RowWrites.CreateFlagWrite("uiItemNew"))
local SALE <const> = createKey("sale", "bool", "uiItemSale", "sale icon on the left", RowWrites.CreateFlagWrite("uiItemSale"))

-- The rank badge's texture in menu_textures, the UI file's own
local RANK_TEXTURE <const> = "STAMP_LOCKED_RANK"

--- Writes a rank badge (the shop_rank widget): rankLocked, rank and rankTexture.
--- Price footers show the same badge (NativeLib.Details.WritePrice).
---@param writer table The writer on the badge's container.
---@param value any The rank, or { level, texture } with a texture of
--- menu_textures; nil hides the badge.
function Styles.WriteRank(writer, value)
    local level = value
    local texture = nil
    if type(value) == "table" then
        level = value.level
        texture = value.texture
    end

    writer:WriteBool("rankLocked", level ~= nil)
    writer:WriteRaw("rank", level ~= nil and tostring(math.floor(level)) or "")
    writer:WriteHash("rankTexture", texture or RANK_TEXTURE)
end

local RANK <const> = createKey("rank", "rank", "rankLocked + rank + rankTexture", "lock badge with the rank on the right; texture swaps the lock", Styles.WriteRank)

-- The number badge draws in the image key the style names as numberKey, unless the
-- item sets that key itself (State.GetRowValues)
local NUMBER <const> = createKey("number", "int", "(the image on the right)", "number badge on the right; 0 or less hides it, above 99 shows 99")

--- Creates a write function for an image key on a row: an image, optionally with a
--- color.
---@param prefix string The game fields' prefix, such as "frontSlotTexture".
---@return fun(writer: table, value: any) write
local function createSlotWrite(prefix)
    return function(writer, value)
        writer:WriteImage(prefix .. "Visible", prefix .. "Dict", prefix, value, prefix .. "Colour")
    end
end

--- Writes the large image of a tall row or a tile: an image, or a swatch the game
--- generates from a clothing or horse item, as the game's own tiles show.
---@param writer table The row's writer (Bind.CreateWriter).
---@param value any The image or swatch.
local function writeBigImage(writer, value)
    writer:WriteImage(nil, "textureDictionary", "texture", Swatches.Resolve(value))
end

--- Writes the text of a tall row.
---@param writer table The row's writer (Bind.CreateWriter).
---@param value any The text.
local function writeText(writer, value)
    writer:WriteHash("itemDescription", 0)
    writer:WriteRaw("itemDescriptionRaw", value ~= nil and Util.GetTextString(value) or "")
end

--- Writes the quantity on hair and coupon rows. The field is an int that shows the
--- quantity, or a string that hides it; left out, the UI shows 1.
---@param writer table The row's writer (Bind.CreateWriter).
---@param value integer? The quantity; nil shows the UI's 1.
local function writeQuantity(writer, value)
    if value == nil then
        writer:WriteRaw("not_script_data_int_3", "")
    else
        Bind.Set(writer:GetPath("not_script_data_int_3"), "int", value)
    end
end

--- Gets the stepper icon for the chosen option: stepperIcon is one image, or a list
--- with one image per option.
---@param icon any The item's stepperIcon.
---@param value integer The chosen option.
---@return table?
local function getStepperImage(icon, value)
    if type(icon) ~= "table" or type(icon[1]) ~= "table" then return icon end
    return icon[value]
end

--- Writes the option text of a stepper row, or its icon. A disabled row grays the
--- text too, not only the arrows.
---@param writer table The row's writer (Bind.CreateWriter).
---@param _ any The options value (read from item).
---@param item table The item, for options, value, enabled and stepperIcon, and
--- optionBlocked when the chosen option can't be used (State.GetRowValues).
local function writeStepper(writer, _, item)
    local options = item.options
    local hasOptions = type(options) == "table" and #options > 0
    local value = hasOptions and Util.Clamp(math.floor(item.value or 1), 1, #options) or 1
    local icon = getStepperImage(item.stepperIcon, value)
    writer:WriteBool("uiItemStepperVisible", hasOptions and icon == nil)
    writer:WriteBool("uiItemStepperEnabled", hasOptions and item.enabled ~= false and not item.optionBlocked)

    if hasOptions and icon == nil then
        writer:WriteLabel("uiItemStepperText", NativeShop.State.GetOptionLabel(options[value]))
    else
        writer:WriteHash("uiItemStepperText", 0)
    end

    writer:WriteImage("uiItemTextureStepperVisible", "uiItemTextureStepperTextureDictionary", "uiItemTextureStepperTexture", icon)
end

--- Writes an inventory row's price, in cash or gold. Inventory rows show their
--- price only with forSale on, and a row with forSale on and no price shows a
--- broken "$", so the price is always written.
---@param writer table The row's writer (Bind.CreateWriter).
---@param value table? { cash = number?, gold = number? }
local function writeInventoryPrice(writer, value)
    local cash = type(value) == "table" and type(value.cash) == "number" and value.cash or nil
    local gold = type(value) == "table" and type(value.gold) == "number" and value.gold or nil
    local shown = cash ~= nil or gold ~= nil
    writer:WriteBool("forSale", shown)
    writer:WriteBool("useGoldPrice", gold ~= nil and cash == nil)

    if gold ~= nil and cash == nil then
        writer:WriteInt("price", gold)
    else
        writer:WriteInt("price", Format.ToCents(cash or 0))
    end
end

--- Writes a palette row's color box, which shows the chosen swatch unless the item
--- sets its own icon.
---@param writer table The row's writer (Bind.CreateWriter).
---@param value any The item's icon, if any.
---@param item table The item, for its palette.
local function writePaletteIcon(writer, value, item)
    local image = value
    if image == nil and type(item.palette) == "table" and type(item.palette.swatches) == "table" then
        local swatches = item.palette.swatches
        if #swatches > 0 then
            image = Swatches.Resolve(swatches[Util.Clamp(math.floor(item.palette.value or 1), 1, #swatches)])
        end
    end

    writer:WriteImage("iconVisible", "iconTextureDict", "iconTexture", image)
end

--- Creates a write function for a tile's small image on one side.
---@param side string "left" or "right".
---@return fun(writer: table, value: any) write
local function createTileImageWrite(side)
    return function(writer, value)
        writer:WriteImage(side .. "ImageVisible", side .. "ImageDictionary", side .. "ImageTexture", value)
    end
end

Styles.list = {
    text = {
        template = "GSUI_TEXT_LIST_ITEM",
        height = "short",
        keys = {
            LABEL_RAW,
            ENABLED,
            createKey("rightText", "text", "rightRawText + rightLabelVisible", "text on the right", function(writer, value)
                writer:WriteHash("rightlabel", 0)
                writer:WriteRaw("rightRawText", value ~= nil and Util.GetTextString(value) or "")
                writer:WriteBool("rightLabelVisible", value ~= nil)
            end),
            createKey("icon", "image", "addIconTexture(Dict) + addIconVisible", "icon on the right", function(writer, value)
                writer:WriteImage("addIconVisible", "addIconTextureDict", "addIconTexture", value)
            end),
            createKey("onHorse", "bool", "onHorse", "saddle icon on the right", RowWrites.CreateFlagWrite("onHorse")),
            SALE,
            NEW,
            createKey("equipped", "bool", "equipped", "tick", RowWrites.CreateFlagWrite("equipped")),
            NUMBER,
        },
        numberKey = "icon",
        overlaps = {
            { "new", "sale", "the star and the sale icon draw over each other" },
            { "rightText", "icon", "the right text and the icon draw over each other" },
            { "rightText", "number", "the right text and the number badge draw over each other" },
            { "rightText", "onHorse", "the right text and the saddle icon draw over each other" },
            { "rightText", "equipped", "the right text and the tick draw over each other" },
            { "onHorse", "equipped", "the saddle icon and the tick draw over each other" },
        },
    },
    stepper = {
        template = "GSUI_STEPPER_LIST_ITEM",
        height = "short",
        keys = {
            LABEL_RAW,
            ENABLED,
            createKey("options", "options", "uiItemStepperText + uiItemStepperVisible", "stepper text", writeStepper),
            createKey("value", "value", "(with options, range or toggle)", "the chosen option, 1-based; the range's number; the toggle's true or false"),
            createKey("wrap", "bool", "(with options or range)", "false stops options at the ends; true wraps a range"),
            createKey("stepperIcon", "stepperIcon", "uiItemTextureStepper*", "icon in the stepper's spot, one image or one per option; replaces the option text"),
            createKey("icon", "image", "iconTexture(Dict) + iconVisible", "icon", function(writer, value)
                writer:WriteImage("iconVisible", "iconTextureDict", "iconTexture", value)
            end),
            RANK,
            SALE,
            NEW,
            NUMBER,
        },
        numberKey = "icon",
    },
    palette = {
        template = "GSUI_PALETTE_LIST_ITEM",
        height = "short",
        keys = {
            -- Palette rows have no raw text field, so the name is a label key
            createKey("label", "text", "uiItemLabel", "the row's text", function(writer, value)
                writer:WriteLabel("uiItemLabel", value)
            end),
            ENABLED,
            createKey("palette", "palette", "strip", "the screen's palette strip, loaded on focus"),
            createKey("icon", "image", "iconTexture(Dict) + iconVisible", "the color box; follows the chosen swatch unless set", writePaletteIcon),
            createKey("equipped", "bool", "equipped", "tick", RowWrites.CreateFlagWrite("equipped")),
            SALE,
            NEW,
        },
    },
    inventory = {
        template = "GSUI_INVENTORY_LIST_ITEM",
        height = "short",
        keys = {
            LABEL_RAW,
            ENABLED,
            createKey("price", "price", "price + useGoldPrice + forSale", "price", writeInventoryPrice),
            createKey("locked", "bool", "locked", "lock", RowWrites.CreateFlagWrite("locked")),
            createKey("owned", "bool", "owned", "grayed tick; with equipped the tick turns white", RowWrites.CreateFlagWrite("owned")),
            createKey("equipped", "bool", "equipped", "only with owned", RowWrites.CreateFlagWrite("equipped")),
            createKey("slot", "image", "frontSlotTexture*", "colored tick", createSlotWrite("frontSlotTexture")),
            RANK,
            SALE,
            NEW,
        },
    },
    stable = {
        template = "GSUI_STABLE_LIST_ITEM",
        height = "short",
        keys = {
            LABEL_RAW,
            ENABLED,
            createKey("slot", "image", "frontSlotTexture*", "image on the left", createSlotWrite("frontSlotTexture")),
            createKey("addSlot", "image", "frontAddSlotTexture*", "image on the left, over slot", createSlotWrite("frontAddSlotTexture")),
            createKey("back", "image", "backTexture*", "image on the right", createSlotWrite("backTexture")),
            SALE,
            NEW,
            NUMBER,
        },
        numberKey = "back",
    },
    hair = {
        template = "GSUI_HAIR_LIST_ITEM",
        height = "tall",
        keys = {
            LABEL_RAW,
            ENABLED,
            createKey("image", "bigImage", "texture(Dictionary)", "large icon; an image or a generated swatch", writeBigImage),
            createKey("text", "text", "itemDescriptionRaw", "text right of the label", writeText),
            createKey("tick", "bool", "tickVisible", "owned tick", RowWrites.CreateFlagWrite("tickVisible")),
            createKey("quantity", "int", "not_script_data_int_3", "quantity on the image", writeQuantity),
            createKey("full", "bool", "maxCount", "quantity in red", RowWrites.CreateFlagWrite("maxCount")),
            NEW,
        },
    },
    coupon = {
        template = "GSUI_COUPON_LIST_ITEM",
        height = "tall",
        keys = {
            LABEL_RAW,
            ENABLED,
            createKey("image", "bigImage", "texture(Dictionary)", "large icon; an image or a generated swatch", writeBigImage),
            createKey("text", "text", "itemDescriptionRaw", "text under the label", writeText),
            createKey("quantity", "int", "not_script_data_int_3", "quantity on the image; draws over the timer clock", writeQuantity),
            createKey("full", "bool", "maxCount", "quantity in red", RowWrites.CreateFlagWrite("maxCount")),
            createKey("timer", "bool", "timeIconVisible", "clock", RowWrites.CreateFlagWrite("timeIconVisible")),
            createKey("color", "color", "textColor", "label color", function(writer, value)
                writer:WriteHash("textColor", value or "COLOR_WHITE")
            end),
            NEW,
        },
    },
    business = {
        template = "GSUI_BUSINESS_LIST_ITEM",
        height = "tall",
        keys = {
            LABEL_RAW,
            ENABLED,
            createKey("image", "bigImage", "texture(Dictionary)", "large icon; an image or a generated swatch", writeBigImage),
            createKey("text", "text", "itemDescriptionRaw", "text under the label", writeText),
            createKey("timer", "bool", "timeIconVisible", "clock", RowWrites.CreateFlagWrite("timeIconVisible")),
            createKey("color", "color", "textColor", "label color", function(writer, value)
                writer:WriteHash("textColor", value or "COLOR_WHITE")
            end),
            createKey("progress", "progress", "Progress", "background bar", function(writer, value)
                writer:WriteFloat("Progress", value or 0)
            end),
            NEW,
        },
    },
    tile = {
        template = "GSUI_GRID_ITEM",
        height = "grid",
        keys = {
            createKey("label", "text", "(none)", "tiles have no text; the label shows nowhere"),
            createKey("visible", "bool", "visible", "", function(writer)
                writer:WriteBool("visible", true)
            end),
            createKey("image", "bigImage", "texture(Dictionary)", "tile image; an image or a generated swatch", writeBigImage),
            createKey("locked", "bool", "locked", "lock (bottom right)", RowWrites.CreateFlagWrite("locked")),
            createKey("equipped", "bool", "equipped", "tick (bottom right)", RowWrites.CreateFlagWrite("equipped")),
            createKey("onHorse", "bool", "onHorse", "saddle (bottom right)", RowWrites.CreateFlagWrite("onHorse")),
            createKey("leftImage", "image", "leftImage*", "small image on the left", createTileImageWrite("left")),
            createKey("rightImage", "image", "rightImage*", "big image bottom middle", createTileImageWrite("right")),
            NEW,
        },
    },
}

-- The saddle row is the stable row under another template
Styles.list.saddle = {
    template = "GSUI_SADDLE_LIST_ITEM",
    height = "short",
    keys = Styles.list.stable.keys,
    numberKey = "back",
    overlaps = { { "new", "slot", "the star draws over the image on the left" } },
}

Styles.order = {
    "text",
    "stepper",
    "palette",
    "inventory",
    "stable",
    "saddle",
    "hair",
    "coupon",
    "business",
    "tile",
}

-- Every row key of any style, so a key of another style is known (and only noted
-- in debug mode)
Styles.anyKey = {}
for _, name in ipairs(Styles.order) do
    local style = Styles.list[name]
    style.name = name
    style.byKey = {}
    for _, rowKey in ipairs(style.keys) do
        style.byKey[rowKey.name] = rowKey
        Styles.anyKey[rowKey.name] = Styles.anyKey[rowKey.name] or rowKey
    end
end

--- Gets the style with a name.
---@param name string The style's name.
---@return table? style Nil when no style has the name.
function Styles.Get(name)
    return Styles.list[name]
end

--- Writes every field of a row for an item.
---@param style table The row's style.
---@param base string The row's container path.
---@param item table The values to write the row from.
---@param fresh integer? The handle of the row's container, when it was just made
--- (Bind.CreateWriter).
function Styles.Write(style, base, item, fresh)
    local writer = Bind.CreateWriter(base, true, fresh)

    for _, rowKey in ipairs(style.keys) do
        if rowKey.write then
            rowKey.write(writer, item[rowKey.name], item)
        end
    end
end
