-- Every row style. A short style's menu has a Preview row on top and control rows
-- under it, one per mark, text and image the style shows; they write the shared
-- sample (sample.lua), so the Preview row follows them. Tall rows and tiles can't
-- share a list with short rows (the list jumps to the top), so their sample rows
-- change in place: Option switches the star, Toggle the style's own mark, and
-- left and right step the style's main value

local Demo <const> = BaseDemos.Demo

local sample = Demo.sample

-- The Preview row's label and right text at each length
local LABELS <const> = {
    "Lantern",
    "Brass Lantern with Glass",
    "Brass Lantern with Glass Panes & a Long Handle",
}
local RIGHT_TEXTS <const> = { false, "x3", "In Stock", "Ships Next Tuesday" }

-- The Preview stepper's options and how many it has
local OPTION_NAMES <const> = { "Small", "Medium", "Large", "Huge", "Giant" }
local OPTION_COUNTS <const> = { 2, 3, 5 }
local RANKS <const> = { false, 12, 50 }

-- The Preview row's number badge, where 120 shows the core clamping it to 99, with
-- a warning in the F8 console
local NUMBERS <const> = { false, 3, 42, 120 }

-- Every control row, by the sample key it writes
local CONTROLS <const> = {
    label = {
        label = "Label",
        options = { "Short", "Long", "Very Long" },
        tooltip = "The row's text",
    },
    rightText = {
        label = "Right Text",
        options = { "Off", "Short", "Long", "Very Long" },
        tooltip = "A text on the right",
    },
    icon = { label = "Icon", toggle = true, tooltip = "An icon on the right" },
    stepperIcon = { label = "Option Icons", toggle = true, tooltip = "Icons for the options" },
    options = {
        label = "Options",
        options = { "Two", "Three", "Five" },
        tooltip = "How many to step",
    },
    wrap = { label = "Wraps Around", toggle = true, tooltip = "Off stops at the ends" },
    rank = {
        label = "Rank Badge",
        options = { "Off", "12", "50" },
        tooltip = "A lock with a rank",
    },
    currency = { label = "Price", options = { "Cash", "Gold", "None" }, tooltip = "On the row" },
    slot = { label = "Slot Image", toggle = true, tooltip = "A colored image on the left" },
    addSlot = { label = "Add Slot", toggle = true, tooltip = "An image over the slot" },
    back = { label = "Back Image", toggle = true, tooltip = "An image on the right" },
    number = {
        label = "Number Badge",
        options = { "Off", "3", "42", "120" },
        tooltip = "A number on the right; 120 shows 99",
    },
    colors = { label = "Colors", options = { "Three", "Six" }, tooltip = "The swatches it steps" },
    new = { label = "Star", toggle = true, tooltip = "The star for something new" },
    sale = { label = "Sale Icon", toggle = true, tooltip = "The sale icon" },
    equipped = { label = "Tick", toggle = true, tooltip = "Something in use" },
    onHorse = { label = "Saddle", toggle = true, tooltip = "Something on your horse" },
    locked = { label = "Lock", toggle = true, tooltip = "Something locked" },
    owned = { label = "Owned", toggle = true, tooltip = "Gray tick; white with Tick" },
    grayed = { label = "Grayed Out", toggle = true, tooltip = "A disabled row" },
}

--- Gets how many options the Preview stepper has for a row's choice.
---@param row table The sample row.
---@return integer count All the names when the row has no choice.
local function optionCount(row)
    return OPTION_COUNTS[row.options] or #OPTION_NAMES
end

-- How the Preview row gets each key from the sample, by the control's sample key
local PREVIEW_KEYS <const> = {
    label = function(row)
        return "label", LABELS[row.label]
    end,
    rightText = function(row)
        return "rightText", RIGHT_TEXTS[row.rightText] or nil
    end,
    icon = function(row)
        return "icon", row.icon and Demo.TICK or nil
    end,
    stepperIcon = function(row)
        if not row.stepperIcon then return "stepperIcon", nil end

        local icons = {}
        for index = 1, optionCount(row) do
            icons[index] = index % 2 == 1 and Demo.HOT or Demo.COLD
        end

        return "stepperIcon", icons
    end,
    options = function(row)
        return "options", { table.unpack(OPTION_NAMES, 1, optionCount(row)) }
    end,
    wrap = function(row)
        return "wrap", row.wrap
    end,
    rank = function(row)
        return "rank", RANKS[row.rank] or nil
    end,
    currency = function(row)
        if row.currency == 1 then return "price", { cash = 4.25 } end
        if row.currency == 2 then return "price", { gold = 3 } end

        return "price", nil
    end,
    slot = function(row)
        return "slot", row.slot and Demo.YELLOW_TICK or nil
    end,
    addSlot = function(row)
        return "addSlot", row.addSlot and Demo.TICK or nil
    end,
    back = function(row)
        return "back", row.back and Demo.TICK or nil
    end,
    number = function(row)
        return "number", NUMBERS[row.number] or nil
    end,
    colors = function(row)
        local swatches = row.colors == 1 and {
            Demo.SWATCHES[1],
            Demo.SWATCHES[2],
            Demo.SWATCHES[3],
        } or Demo.SWATCHES
        return "palette", { value = 1, swatches = swatches }
    end,
    grayed = function(row)
        return "enabled", not row.grayed
    end,
}

--- Creates a short style's menu: a Preview row on top, then its controls.
---@param definition table id, label, style, about, controls (sample keys, in
--- order) and tooltips (optional: a control's tooltip for this style, by key).
---@return table row The Row Styles row that opens it.
local function createShortStyle(definition)
    local preview = {
        id = "preview",
        label = "Preview",
        style = definition.style,
        description = "The rows below change this row.",
        tooltip = "The row the controls change",
    }

    local rows = { preview }
    for _, key in ipairs(definition.controls) do
        local getKey = PREVIEW_KEYS[key]
        if getKey then
            local name = getKey(sample.row)
            preview[name] = function()
                return select(2, getKey(sample.row))
            end
        else
            preview[key] = function()
                return sample.row[key] or nil
            end
        end

        local control = CONTROLS[key]
        rows[#rows + 1] = {
            id = key,
            label = control.label,
            options = control.options,
            toggle = control.toggle,
            bind = "row." .. key,
            tooltip = definition.tooltips and definition.tooltips[key] or control.tooltip,
        }
    end

    NativeShop.CreateMenu({
        id = definition.id,
        title = "ROW STYLES",
        subtitle = definition.label,
        scene = "description_no_price",
        parent = "styles",
        store = sample,
        items = rows,
    })

    return {
        id = definition.style,
        label = definition.label,
        opens = definition.id,
        sale = false,
        description = definition.about,
        tooltip = #definition.controls == 1 and "1 control" or ("%d controls"):format(#definition.controls),
    }
end

--- Creates a tall row or tile that changes in place: Option switches its star,
--- Toggle steps its mark and left and right step its main value, each a list of
--- keys to show.
---@param definition table The row's own keys, plus toggle and adjust: { label,
--- values }.
---@return table row The row's definition.
local function createInPlaceRow(definition)
    local id = definition.id
    sample.rows[id] = { new = false, toggle = 1, adjust = 1 }

    local row = { prompts = { option = "Star" } }
    for key, value in pairs(definition) do
        if key ~= "toggle" and key ~= "adjust" then
            row[key] = value
        end
    end

    row.new = function()
        return sample.rows[id].new or nil
    end

    row.onOption = function()
        sample.rows[id].new = not sample.rows[id].new
    end

    --- Binds the keys one of the row's steps sets, and the handler that steps it.
    ---@param name string "toggle" or "adjust".
    ---@param step table { label, values }: values are the keys each step shows.
    local function bindStep(name, step)
        row.prompts[name] = step.label
        for _, values in ipairs(step.values) do
            for key in pairs(values) do
                row[key] = function()
                    return step.values[sample.rows[id][name]][key]
                end
            end
        end

        row[name == "toggle" and "onToggle" or "onAdjust"] = function(event)
            local state = sample.rows[id]
            state[name] = (state[name] - 1 + (event.direction or 1)) % #step.values + 1
        end
    end

    if definition.toggle then
        bindStep("toggle", definition.toggle)
    end

    if definition.adjust then
        bindStep("adjust", definition.adjust)
    end

    return row
end

-- The steps a tall row's text takes, from short to very long
local TEXT_LENGTHS <const> = {
    label = "Length",
    values = {
        { text = "Short and neat" },
        { text = "Short and neat, parted on the left" },
        { text = "Short and neat, parted on the left and combed back with pomade" },
    },
}

-- The steps of a quantity, up to full
local QUANTITIES <const> = {
    label = "Quantity",
    values = { { quantity = 1 }, { quantity = 3 }, { quantity = 9, full = true } },
}

-- The steps of a label's color
local COLORS <const> = {
    label = "Color",
    values = { {}, { color = "COLOR_YELLOW" }, { color = "COLOR_RED" } },
}

--- Creates a tall style's menu of rows that change in place.
---@param definition table id, label, about, scene and rows.
---@return table row The Row Styles row that opens it.
local function createInPlaceStyle(definition)
    local rows = {}
    for index, row in ipairs(definition.rows) do
        rows[index] = createInPlaceRow(row)
    end

    NativeShop.CreateMenu({
        id = definition.id,
        title = "ROW STYLES",
        subtitle = definition.label,
        scene = definition.scene or "description_no_price",
        parent = "styles",
        store = sample,
        items = rows,
    })

    return {
        id = definition.id:gsub("^style_", ""),
        label = definition.label,
        opens = definition.id,
        sale = false,
        description = definition.about,
        tooltip = "Prompts change the rows",
    }
end

local list = {}

list[#list + 1] = createShortStyle({
    id = "style_text",
    style = "text",
    label = "Text",
    about = "The plain row, used almost everywhere",
    controls = {
        "label",
        "rightText",
        "icon",
        "number",
        "equipped",
        "onHorse",
        "new",
        "sale",
        "grayed",
    },
})

list[#list + 1] = createShortStyle({
    id = "style_stepper",
    style = "stepper",
    label = "Stepper",
    about = "A row with options to step through with left and right",
    controls = {
        "label",
        "options",
        "stepperIcon",
        "icon",
        "number",
        "wrap",
        "rank",
        "new",
        "sale",
        "grayed",
    },
})

list[#list + 1] = createShortStyle({
    id = "style_palette_row",
    style = "palette",
    label = "Palette Row",
    about = "A color box that follows left and right; the strip shows on the palette scene",
    controls = { "label", "colors", "icon", "equipped", "new", "sale", "grayed" },
})

list[#list + 1] = createShortStyle({
    id = "style_inventory",
    style = "inventory",
    label = "Inventory",
    about = "A row with a price, for things to buy or own",
    controls = {
        "label",
        "currency",
        "owned",
        "equipped",
        "locked",
        "slot",
        "rank",
        "new",
        "sale",
        "grayed",
    },
    tooltips = { equipped = "Something in use; needs Owned on this row" },
})

list[#list + 1] = createShortStyle({
    id = "style_stable",
    style = "stable",
    label = "Stable",
    about = "A row with images on the left and right, for horses and gear",
    controls = { "label", "slot", "addSlot", "back", "number", "new", "sale", "grayed" },
})

list[#list + 1] = createShortStyle({
    id = "style_saddle",
    style = "saddle",
    label = "Saddle",
    about = "As the stable row, used for saddles; the star draws over the slot",
    controls = { "label", "slot", "addSlot", "back", "number", "new", "sale", "grayed" },
})

list[#list + 1] = createInPlaceStyle({
    id = "style_hair",
    label = "Hair",
    about = "A tall row with a large image, used at barbers",
    rows = {
        {
            id = "hair_style",
            label = "Side Part",
            style = "hair",
            image = Demo.ITEM,
            toggle = { label = "Tick", values = { {}, { tick = true } } },
            adjust = TEXT_LENGTHS,
            tooltip = "Left & right: the text",
        },
        {
            id = "hair_pomade",
            label = "Pomade",
            style = "hair",
            image = Demo.ITEM,
            toggle = { label = "Tick", values = { {}, { tick = true } } },
            adjust = QUANTITIES,
            tooltip = "Left & right: the number",
        },
    },
})

list[#list + 1] = createInPlaceStyle({
    id = "style_coupon",
    label = "Coupon",
    about = "A tall row for coupons and offers",
    rows = {
        {
            id = "coupon_offer",
            label = "Provisions Offer",
            style = "coupon",
            image = Demo.ITEM,
            text = "10% off provisions",
            toggle = { label = "Timer", values = { {}, { timer = true } } },
            adjust = COLORS,
            tooltip = "Left & right: the color",
        },
        {
            id = "coupon_bulk",
            label = "Bulk Offer",
            style = "coupon",
            image = Demo.ITEM,
            toggle = { label = "Timer", values = { {}, { timer = true } } },
            adjust = QUANTITIES,
            tooltip = "The number covers the clock",
        },
    },
})

list[#list + 1] = createInPlaceStyle({
    id = "style_business",
    label = "Business",
    about = "A tall row with a progress bar, for businesses",
    rows = {
        {
            id = "business_shack",
            label = "Moonshine Shack",
            style = "business",
            image = Demo.ITEM,
            text = "Ready to sell",
            toggle = { label = "Timer", values = { {}, { timer = true } } },
            adjust = {
                label = "Progress",
                values = {
                    { progress = 0.25 },
                    { progress = 0.5 },
                    { progress = 0.75 },
                    { progress = 1 },
                },
            },
            tooltip = "Left & right: the bar",
        },
        {
            id = "business_post",
            label = "Trading Post",
            style = "business",
            image = Demo.ITEM,
            toggle = { label = "Timer", values = { {}, { timer = true } } },
            adjust = COLORS,
            tooltip = "Left & right: the color",
        },
    },
})

-- The marks a tile shows bottom right, in turn
local TILE_MARKS <const> = {
    label = "Mark",
    values = { {}, { locked = true }, { equipped = true }, { onHorse = true } },
}

list[#list + 1] = createInPlaceStyle({
    id = "style_tile",
    label = "Tiles",
    about = "Tiles on a grid with images the game draws; they show no label, so the tooltip names them",
    scene = "grid",
    rows = {
        {
            id = "tile_plain",
            label = "Plain",
            image = Demo.GetTile(1),
            toggle = TILE_MARKS,
            tooltip = "Toggle: lock, tick, saddle",
        },
        {
            id = "tile_small",
            label = "Small Image",
            image = Demo.GetTile(2),
            leftImage = Demo.TICK,
            toggle = TILE_MARKS,
            tooltip = "A small image on the left",
        },
        {
            id = "tile_big",
            label = "Big Image",
            image = Demo.GetTile(3),
            rightImage = Demo.OWNED_STAMP,
            toggle = TILE_MARKS,
            tooltip = "The game's owned stamp",
        },
        {
            id = "tile_priced",
            label = "Priced",
            image = Demo.GetTile(4),
            price = { cash = 1 },
            description = "A tile with a price below it.",
            toggle = TILE_MARKS,
            tooltip = "With a description & price",
        },
    },
})

-- Every color of both rows drawn as the menu opens, rather than as a row gets
-- focus
NativeShop.CreateMenu({
    id = "style_generated",
    title = "ROW STYLES",
    subtitle = "Drawn Colors",
    scene = "palette",
    parent = "styles",
    swatches = "open",
    items = {
        {
            label = "Bandolier 1",
            palette = { value = 1, swatches = Demo.GENERATED },
            price = { cash = 3 },
            tooltip = "Drawn when the menu opened",
        },
        {
            label = "Bandolier 2",
            palette = { value = 2, swatches = Demo.GENERATED_B },
            price = { cash = 3 },
            tooltip = "Another bandolier's tints",
        },
    },
})

list[#list + 1] = {
    id = "generated",
    label = "Drawn Colors",
    opens = "style_generated",
    sale = false,
    description = "Palette rows whose colors the game draws as the menu opens",
    tooltip = 'swatches = "open"',
}

NativeShop.CreateMenu({
    id = "styles",
    title = "ROW STYLES",
    subtitle = "Every Row Type",
    scene = "menu",
    parent = "layout",
    items = list,
})
