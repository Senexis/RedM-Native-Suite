-- Every key a menu or an item accepts: its check and what changing it touches on
-- screen
--   row      the item's row in the list
--   details  the details shown for the focused item
--   prompts  the prompts shown for the focused item
--   shape    the list itself (which rows, in which order, which template)
--   header   title and subtitle
--   scene    the whole page

local Util <const> = NativeLib.Util
local Types <const> = NativeShop.Types
local Prompts <const> = NativeShop.Prompts
local Values <const> = NativeShop.Values
local Styles <const> = NativeShop.Styles
local Details <const> = NativeShop.Details

local Keys = {}
NativeShop.Keys = Keys

local HANDLER <const> = "handler"

Keys.VIEWS = {
    horse = { "stats", "info" },
    vehicle = { "stats", "description" },
    effects = { "effects", "info" },
    stats = { "saddle", "stirrup" },
    recipe = { "recipe", "info" },
    recipeList = { "entries", "buyers" },
}

local viewChecks = {}
for group, views in pairs(Keys.VIEWS) do
    viewChecks[group] = Types.CreateOneOfCheck(table.unpack(views))
end

local VIEWS <const> = Types.CreateShapeCheck(viewChecks, {
    what = 'a table of views, such as { vehicle = "description" }',
})

-- A swatch is an image, or a texture the game generates from a clothing or horse
-- item (generate = the item's name or hash, see swatches.lua)
local swatch = Types.CreateShapeCheck({
    [1] = "string",
    [2] = "string",
    dict = "string",
    texture = "string",
    color = "color",
    generate = Types.CreateEitherCheck("string", "number"),
    ped = Types.CreateOneOfCheck("male", "female", "horse"),
    name = "text",
    owned = "bool",
    locked = "bool",
    new = "bool",
    equipped = "bool",
    enabled = "bool",
    prompts = Prompts.Check,
}, {
    need = function(value)
        if value.generate == nil and not Util.ReadImage(value) then
            return false, 'a swatch image { "dict", "texture", name = "..." }, or { generate = "<item>", name = "..." }'
        end

        return true
    end,
})

-- A stepper option: a text, or a table whose label shows and whose permission or
-- enabled = false keeps it from use, with its reason as the row's tooltip; its
-- description, tooltip and prompts show in place of the row's while it is chosen
local OPTION <const> = Types.CreateEitherCheck(
    "text",
    Types.CreateShapeCheck({
        label = "text",
        description = "text",
        tooltip = "text",
        prompts = Prompts.Check,
        enabled = "bool",
        reason = "text",
        permission = "string",
    }, {
        need = function(value)
            if value.label == nil then return false, "an option with a label" end
            return true
        end,
    })
)
local OPTIONS <const> = Types.CreateListCheck(OPTION, "a list of texts or { label, description, tooltip, prompts, enabled, reason, permission } options")

-- A value row's value: the chosen option's position, the range's number, the
-- toggle's true or false, or what was typed on an input row (values.lua)
local VALUE <const> = Types.CreateEitherCheck("number", "bool", "text")

-- How a value row remembers its value after the shop closes (values.lua)
local REMEMBER <const> = Types.CreateEitherCheck("bool", Types.CreateOneOfCheck("session", "kvp"))

-- A number stepper: min to max in steps, shown with a format kind or a text with
-- {value} (values.lua)
local RANGE_FORMATS = {}
for name in pairs(Values.RANGE_FORMATS) do
    RANGE_FORMATS[#RANGE_FORMATS + 1] = name
end

table.sort(RANGE_FORMATS)
local RANGE <const> = Types.CreateShapeCheck({
    min = "number",
    max = "number",
    step = function(value)
        if type(value) == "number" and value > 0 then return true end
        return false, "a number above 0"
    end,
    decimals = Types.CreateRangeCheck(0, 6, true),
    format = Types.CreateEitherCheck(Types.CreateOneOfCheck(table.unpack(RANGE_FORMATS)), "text"),
}, {
    need = function(value)
        if type(value.min) ~= "number" or type(value.max) ~= "number" then
            return false, "a range with a min and a max"
        end
        if value.max < value.min then return false, "a range whose max is not below its min" end
        return true
    end,
})

-- A toggle: true, or the texts it shows for on and off
local TOGGLE <const> = Types.CreateEitherCheck(function(value)
    if type(value) == "boolean" then return true end
    return false, "true or false"
end, Types.CreateShapeCheck({ on = "text", off = "text" }))

-- An input row: what the keyboard shows, and what the core checks the text against
local INPUT <const> = Types.CreateShapeCheck({
    title = "text",
    description = "text",
    placeholder = "text",
    maxLength = Types.CreateRangeCheck(1, 255, true),
    type = function(value)
        if NativeShop.Keyboard.TYPES[value] then return true end
        return false, 'a keyboard type, such as "alphabet" or "numeric"'
    end,
    min = "number",
    max = "number",
    required = "bool",
})

-- An input row's check: one of the core's, or a function in the row's resource
-- (handler slots always hold a "|")
local VALIDATE <const> = function(value)
    if Util.Contains(Values.CHECKS, value) then return true end
    if type(value) == "string" and value:find("|", 1, true) then return true end
    return false, '"integer", "number", "coords" or a function'
end

-- A palette row's swatches, and the chosen one's 1-based position
local PALETTE <const> = Types.CreateShapeCheck({
    value = "int",
    swatches = Types.CreateListCheck(swatch),
})

-- An item key the search, the filter and the sort can read on each row, such as
-- "price" (Search.ReadKey); handlers and the search, filter and sort keys
-- themselves aside
local ITEM_KEY <const> = function(value)
    local key = type(value) == "string" and Keys.item[value]
    if key and not key.handler and value ~= "search" and value ~= "filter" and value ~= "sort" then
        return true
    end
    return false, 'an item key, such as "price" or "rightText"'
end

-- A menu's search: true, false for none, "auto" to show it only once the rows do
-- not fit on screen, or a table that names what is searched and changes its texts
-- (search.lua)
local SEARCH <const> = Types.CreateEitherCheck(
    function(value)
        if type(value) == "boolean" or value == "auto" then return true end
        return false, 'true, false or "auto"'
    end,
    Types.CreateShapeCheck({
        name = "text",
        auto = Types.CreateEitherCheck("bool", Types.CreateRangeCheck(0, 100000, true)),
        filter = "bool",
        rank = "bool",
        keys = Types.CreateListCheck(ITEM_KEY, "a list of item keys"),
        label = "text",
        prompt = "text",
        description = "text",
        tooltip = "text",
        noResults = Types.CreateShapeCheck({
            label = "text",
            description = "text",
            tooltip = "text",
        }),
        keyboard = Types.CreateShapeCheck({
            title = "text",
            description = "text",
            maxLength = Types.CreateRangeCheck(1, 255, true),
            type = "string",
        }),
    })
)

-- The texts of a row the core shows in place of a menu's items: Loading while its
-- builder waits, or Empty when it has no rows (list_states.lua)
local STATE_ROW <const> = Types.CreateShapeCheck({
    label = "text",
    description = "text",
    tooltip = "text",
})

-- What a menu's search matches on a row besides its label: a text or a list of
-- texts, or false to show the row whatever is searched
local ITEM_SEARCH <const> = Types.CreateEitherCheck("false", "text", Types.CreateListCheck("text", "a list of texts"))

--- Checks that the choices of a sort or filter have different ids (an id defaults
--- to the choice's key).
---@param choices table[] The choices.
---@param what string "sort" or "filter", for the reason.
---@return boolean ok Whether every id differs.
---@return string? reason What the value should be.
local function checkChoiceIds(choices, what)
    local seen = {}
    for _, choice in ipairs(choices) do
        local id = choice.id
        if id == nil then
            id = choice.key
        end

        if seen[id] then
            return false, ("a %s whose choices have different ids, not '%s' twice"):format(what, tostring(id))
        end

        seen[id] = true
    end

    return true
end

-- One thing a menu's rows can be sorted by: its id names the value on each row's
-- sort table, and key one of the rows' own keys to read when that has none; the id
-- defaults to the key (sort.lua)
local SORT_CHOICE <const> = Types.CreateShapeCheck({
    id = Types.CreateEitherCheck("string", "number"),
    key = ITEM_KEY,
    label = "text",
    description = "text",
    descending = "bool",
    directions = Types.CreateListCheck("text", "a list of two texts"),
}, {
    need = function(value)
        if (value.id == nil and value.key == nil) or value.label == nil then
            return false, "a sort choice with an id or a key, and a label"
        end

        return true
    end,
})

-- A menu's sort: what its rows can be sorted by, and its texts (sort.lua)
local SORT <const> = Types.CreateShapeCheck({
    name = "text",
    options = Types.CreateListCheck(SORT_CHOICE, "a list of sort choices"),
    reorder = "bool",
    label = "text",
    prompt = "text",
    description = "text",
    tooltip = "text",
}, {
    need = function(value)
        if type(value.options) ~= "table" or #value.options == 0 then
            return false, "a sort with at least one choice in options"
        end

        return checkChoiceIds(value.options, "sort")
    end,
})

-- One choice of a menu's filter: its id is what rows name on their filter key, and
-- key one of the rows' own keys that shows the row when it holds value (any value
-- but false without one); the id defaults to the key (filter.lua)
local FILTER_CHOICE <const> = Types.CreateShapeCheck({
    id = Types.CreateEitherCheck("string", "number"),
    key = ITEM_KEY,
    value = Types.CreateEitherCheck("number", "bool", "text"),
    label = "text",
    description = "text",
}, {
    need = function(value)
        if (value.id == nil and value.key == nil) or value.label == nil then
            return false, "a filter choice with an id or a key, and a label"
        end

        return true
    end,
})

-- A menu's filter: which rows it can show, and its texts (filter.lua)
local FILTER <const> = Types.CreateShapeCheck({
    name = "text",
    options = Types.CreateListCheck(FILTER_CHOICE, "a list of filter choices"),
    hide = "bool",
    label = "text",
    all = "text",
    description = "text",
    tooltip = "text",
}, {
    need = function(value)
        if type(value.options) ~= "table" or #value.options == 0 then
            return false, "a filter with at least one choice in options"
        end

        return checkChoiceIds(value.options, "filter")
    end,
})

-- The filter choices a row shows under: a choice id or a list of them, or false
-- to show the row under every choice
local ITEM_FILTER <const> = Types.CreateEitherCheck("false", "string", "number", Types.CreateListCheck(Types.CreateEitherCheck("string", "number"), "a list of filter choice ids"))

-- A row's values for its menu's sort, by choice id: numbers, texts or true and
-- false; or false to keep the row in its place
local ITEM_SORT <const> = Types.CreateEitherCheck("false", function(value)
    if type(value) ~= "table" then return false, "a table of values by sort choice id" end

    for id, entry in pairs(value) do
        if type(entry) ~= "number" and type(entry) ~= "boolean" and not Util.IsText(entry) then
            return false, ("a number, text or true or false as '%s'"):format(tostring(id))
        end
    end

    return true
end)

-- A menu's interrupts: each reason to true or false, idle to a time in ms or
-- false; or false for none (nav.lua)
local INTERRUPTS <const> = Types.CreateEitherCheck("false", function(value)
    if type(value) ~= "table" then
        return false, "a table of interrupts, such as { idle = 10000 }"
    end

    for reason, on in pairs(value) do
        local isTime = reason == "idle" and type(on) == "number" and on > 0
        if type(reason) ~= "string" or (type(on) ~= "boolean" and not isTime) then
            return false, ("true or false as '%s' (idle takes a time in ms)"):format(tostring(reason))
        end
    end

    return true
end)

local ROW_PRICE <const> = Types.CreateShapeCheck({
    cash = "number",
    gold = "number",
    dollarsPerGold = "number",
})
local QUANTITY <const> = Types.CreateShapeCheck({ value = "int", min = "int", max = "int" })

local TAB <const> = Types.CreateShapeCheck({
    id = Types.CreateEitherCheck("string", "number"),
    label = "text",
    all = "bool",
}, {
    need = function(value)
        if value.id == nil then return false, "a tab with an 'id'" end
        return true
    end,
})

local custom = {
    options = OPTIONS,
    value = VALUE,
    palette = PALETTE,
    price = ROW_PRICE,
    progress = Types.CreateRangeCheck(0, 1),
    bigImage = Types.CreateEitherCheck(
        "image",
        Types.CreateShapeCheck({
            generate = Types.CreateEitherCheck("string", "number"),
            ped = Types.CreateOneOfCheck("male", "female", "horse"),
        }, {
            need = function(value)
                if value.generate == nil then
                    return false, 'an image, or { generate = "<item>" }'
                end
                return true
            end,
        })
    ),
    stepperIcon = Types.CreateEitherCheck("image", Types.CreateListCheck("image", "a list of images, one per option")),
}

-- ===================================================================
-- Item Keys
-- ===================================================================

Keys.item = {
    id = { check = Types.CreateEitherCheck("string", "number"), touch = {} },
    label = { check = "text", touch = { row = true } },
    style = {
        check = Types.CreateOneOfCheck(table.unpack(Styles.order)),
        touch = { shape = true },
    },
    -- Disabled items gray out Select, Option and Toggle
    enabled = { check = "bool", touch = { row = true, details = true, prompts = true } },
    -- Why the item is disabled, in red as its tooltip while enabled is false
    reason = { check = "text", touch = { details = true } },
    visible = { check = "bool", touch = { shape = true } },
    -- A permission (NativeShop.SetPermission) that grays the row out while it is
    -- denied, with its reason as the tooltip
    permission = { check = "string", touch = { row = true, details = true, prompts = true } },
    tabs = {
        check = Types.CreateListCheck(Types.CreateEitherCheck("string", "number")),
        touch = { shape = true },
    },
    opens = { check = "menuRef", touch = {} },
    prompts = { check = Prompts.Check, touch = { prompts = true } },
    -- How long every prompt that acts on the row stays grayed out after one was
    -- used, in ms (cooldowns.lua)
    cooldown = { check = Prompts.COOLDOWN, touch = {} },
    -- What a prompt press on the row makes busy while its handler runs, unless the
    -- prompt says otherwise (busy.lua)
    busy = { check = Prompts.BUSY, touch = {} },
    views = { check = VIEWS, touch = { details = true, prompts = true } },
    -- A game item database entry, which fills label, description, image, effects,
    -- weaponStats and warmth unless the item sets them
    itemDatabase = {
        check = Types.CreateEitherCheck("string", "number"),
        touch = { row = true, details = true },
    },
    -- A weapon component the item shows on a weapon customized at a catalog counter
    -- while it has focus, or false to show none of its menu's
    component = { check = Types.CreateEitherCheck("string", "number", "bool"), touch = {} },
    -- The item database shop layout page whose camera the counter uses while the item
    -- has focus
    cameraPage = { check = Types.CreateEitherCheck("string", "number"), touch = {} },
    search = { check = ITEM_SEARCH, touch = { shape = true } },
    filter = { check = ITEM_FILTER, touch = { shape = true } },
    sort = { check = ITEM_SORT, touch = { shape = true } },
    -- Keeps the row first or last in the list, whatever the search, the filter and
    -- the sort do (list.lua)
    pin = { check = Types.CreateOneOfCheck("top", "bottom"), touch = { shape = true } },
    -- On a row that opens a menu: runs that menu's items builder while the row has
    -- focus, so Select opens it with no wait (builds.lua)
    prefetch = { check = "bool", touch = {} },
    -- On a row that opens a menu: shows how many rows that menu has as a number
    -- badge (the right text on styles without one); "deep" counts the rows of the
    -- menus those rows open instead, however deep (state.lua)
    count = {
        check = Types.CreateEitherCheck("bool", Types.CreateOneOfCheck("deep")),
        touch = { row = true },
    },
    -- A key in the resource's texts whose label, description and tooltip fill the
    -- item's when it doesn't set them, with textValues for their placeholders
    -- (texts.lua)
    textKey = { check = "string", touch = { row = true, details = true } },
    textValues = { check = "table", touch = { row = true, details = true } },
}

Keys.ITEM_HANDLERS = {
    "onSelect",
    "onOption",
    "onToggle",
    "onInfo",
    "onModify",
    "onAdjust",
    "onChange",
    "onFocus",
    "onBlur",
    "onPrompt",
}

-- Handlers also decide whether Select and Adjust show
for _, handlerKey in ipairs(Keys.ITEM_HANDLERS) do
    Keys.item[handlerKey] = { check = HANDLER, touch = { prompts = true }, handler = true }
end

Keys.item.opens.touch = { prompts = true }

-- Row keys of every style, each with the check from its style entry
for name, rowKey in pairs(Styles.anyKey) do
    if not Keys.item[name] then
        Keys.item[name] = {
            check = custom[rowKey.type] or rowKey.type,
            touch = { row = true },
            row = true,
        }
    end
end

-- With new = "unseen" the star shows until the player focuses the row, then we set
-- it to false and emit "seen" (render.lua)
Keys.item.new.check = Types.CreateEitherCheck("bool", Types.CreateOneOfCheck("unseen"))

-- Options and palettes also decide the Adjust prompt, and the palette also loads
-- the strip
Keys.item.options.touch = { row = true, details = true, prompts = true, shape = true }
Keys.item.palette.touch = { row = true, prompts = true, details = true, shape = true }

-- Detail keys, where "price" is both a row key (inventory rows) and a detail
for _, detail in ipairs(Details.order) do
    local existing = Keys.item[detail.name]
    if existing then
        existing.check = Types.CreateEitherCheck(existing.check, detail.type)
        existing.touch.details = true
        existing.detail = true
    else
        Keys.item[detail.name] = { check = detail.type, touch = { details = true }, detail = true }
    end
end

Keys.item.price.check = Details.byKey.price.type

-- Keys of every style: owned shows the game's owned price, stamp or tick and hides
-- Select, and a quantity table is stepped with left and right and multiplies the
-- price (render.lua)
Keys.item.owned = { check = "bool", touch = { row = true, details = true, prompts = true } }
-- A cash price can switch to gold with the Use Gold prompt (render.lua); false
-- turns it off
Keys.item.convert = { check = "bool", touch = { row = true, details = true, prompts = true } }
Keys.item.quantity = {
    check = Types.CreateEitherCheck("int", QUANTITY),
    touch = { row = true, details = true, prompts = true },
}
Keys.item.slider.touch = { details = true, prompts = true }

-- Value rows (values.lua): a range or toggle shows as a stepper, an input as its
-- right text; validate checks what is typed on an input, and debounce holds
-- onChange until the player stops changing the value for that many ms
Keys.item.range = {
    check = RANGE,
    touch = { row = true, details = true, prompts = true, shape = true },
}
Keys.item.toggle = {
    check = TOGGLE,
    touch = { row = true, details = true, prompts = true, shape = true },
}
Keys.item.input = { check = INPUT, touch = { row = true, details = true, prompts = true } }
Keys.item.validate = { check = VALIDATE, touch = {} }
Keys.item.debounce = { check = Types.CreateRangeCheck(0, 60000, true), touch = {} }
-- typeIn turns the Type prompt of a range or options row on or off (render.lua)
Keys.item.typeIn = { check = "bool", touch = { prompts = true } }
Keys.item.value.touch = { row = true, details = true, prompts = true }
-- The value Restore Default puts back, and how the value survives the shop
-- closing: true (or "session") for the game session, "kvp" saved on the player's
-- machine
Keys.item.default = { check = VALUE, touch = { prompts = true } }
Keys.item.remember = { check = REMEMBER, touch = {} }

-- ===================================================================
-- Menu Keys
-- ===================================================================

--- Checks a menu's details table: known detail keys, each false, unset or a valid
--- value.
---@param details any The details table.
---@return boolean ok Whether the value is valid.
---@return string? reason What the value should be.
local DETAILS_CHECK <const> = function(details)
    if type(details) ~= "table" then return false, "a table of details" end

    for key, detailValue in pairs(details) do
        local detail = Details.byKey[key]
        if not detail then return false, ("only known details, not '%s'"):format(tostring(key)) end

        if detailValue ~= false and not Util.IsUnset(detailValue) then
            local ok, why = Types.Check(detail.type, detailValue)
            if not ok then return false, ("'%s' as %s"):format(key, why) end
        end
    end

    return true
end

-- A menu's cache: a time in ms, or true to keep the rows until they are cleared
local CACHE_TIME <const> = Types.CreateRangeCheck(0, 3600000, true)
local CACHE <const> = function(value)
    if value == true then return true end

    local ok = CACHE_TIME(value)
    if not ok then return false, "true, or a whole number of ms from 0 to 3600000" end
    return true
end

Keys.menu = {
    id = { check = "string", touch = {} },
    title = { check = "text", touch = { header = true } },
    subtitle = { check = "text", touch = { header = true } },
    scene = {
        check = function(sceneName)
            if NativeShop.Scenes.list[sceneName] then return true end
            return false, "a scene name (see the scene table)"
        end,
        touch = { scene = true },
    },
    style = {
        check = Types.CreateOneOfCheck(table.unpack(Styles.order)),
        touch = { shape = true },
    },
    items = { check = Types.CreateEitherCheck("list", HANDLER), touch = { shape = true } },
    count = {
        check = Types.CreateEitherCheck(Types.CreateRangeCheck(0, 1e9, true), HANDLER),
        touch = { shape = true },
    },
    item = { check = HANDLER, touch = { shape = true } },
    tabs = { check = Types.CreateListCheck(TAB), touch = { shape = true, header = true } },
    tab = { check = Types.CreateEitherCheck("string", "number"), touch = {} },
    prompts = { check = Prompts.Check, touch = { prompts = true } },
    details = { check = DETAILS_CHECK, touch = { details = true } },
    views = { check = VIEWS, touch = { details = true, prompts = true } },
    parent = { check = "string", touch = {} },
    -- The menu Back goes to from this one instead of the previous menu (nav.lua)
    back = { check = "menuRef", touch = { prompts = true } },
    -- Checked while the menu is in the session; closes the shop when it returns a
    -- reason (nav.lua)
    closeWhen = { check = HANDLER, touch = {}, handler = true },
    -- Route guards: asked before the shop goes forward into the menu, and before the
    -- player leaves it for good (guards.lua)
    canEnter = { check = HANDLER, touch = {}, handler = true },
    canLeave = { check = HANDLER, touch = {}, handler = true },
    -- A permission (NativeShop.SetPermission) that grays out every row of the menu,
    -- and the rows that open it, while it is denied, with its reason as the tooltip
    permission = { check = "string", touch = { shape = true, details = true, prompts = true } },
    -- When generated swatches are made: all of the menu's at once when it opens (up to
    -- 40), or the focused item's as it gets focus
    swatches = { check = Types.CreateOneOfCheck("open", "focus"), touch = {} },
    -- How the menu's value rows remember their values, unless a row says otherwise
    -- (values.lua)
    remember = { check = REMEMBER, touch = {} },
    -- With false, holding Back does not close the shop while this menu shows
    holdToClose = { check = "bool", touch = {} },
    -- Whether the player can walk, the orbit camera is on, the shop closes on
    -- interrupts, and which interrupts count, while this menu or a menu gone to from
    -- it shows, over the shop's own (nav.lua)
    allowWalking = { check = "bool", touch = {} },
    orbitCamera = { check = "bool", touch = {} },
    closeOnInterrupt = {
        check = Types.CreateEitherCheck("bool", Types.CreateOneOfCheck("walking")),
        touch = {},
    },
    interrupts = { check = INTERRUPTS, touch = {} },
    -- What a prompt press makes busy while its handler runs, unless the row or the
    -- prompt says otherwise: "menu", "item", false or { scope, text, cancel,
    -- spinner } (busy.lua)
    busy = { check = Prompts.BUSY, touch = {} },
    -- With false, Info and Option do not switch views by themselves (render.lua,
    -- default toggles)
    autoToggle = { check = "bool", touch = { prompts = true } },
    -- The typeIn of every row that doesn't set its own
    typeIn = { check = "bool", touch = { prompts = true } },
    -- How often onTick runs while the menu shows, in ms (0 is every frame, 1000 the
    -- default)
    tickInterval = { check = Types.CreateRangeCheck(0, 3600000, true), touch = {} },
    -- How often the items builder runs again while the menu shows, in ms, as
    -- menu:Refresh() does (render.lua)
    refreshEvery = { check = Types.CreateRangeCheck(100, 3600000, true), touch = {} },
    -- How long the rows the items builder returned are kept, in ms, or true until
    -- menu:Refresh() clears them: entering the menu again within that time with the
    -- same context, search, filter and sort shows them without running the builder
    -- (builds.lua)
    cache = { check = CACHE, touch = {} },
    -- The item database shop layout page whose camera a catalog counter uses while
    -- this menu customizes a weapon
    cameraPage = { check = Types.CreateEitherCheck("string", "number"), touch = {} },
    -- A Search row on top of the list; the Empty row reads No Results when nothing
    -- matches (search.lua)
    search = { check = SEARCH, touch = { shape = true, details = true, prompts = true } },
    -- A Filter row under the search's rows that shows only some of the rows
    -- (filter.lua)
    filter = { check = FILTER, touch = { shape = true, details = true, prompts = true } },
    -- A Sort row under the search's and the filter's rows that orders the list
    -- (sort.lua)
    sort = { check = SORT, touch = { shape = true, details = true, prompts = true } },
    -- The texts of the Loading row, shown while the items builder waits, and of the
    -- Empty row, shown when the open menu has no rows (list_states.lua)
    loading = { check = STATE_ROW, touch = { shape = true, details = true } },
    empty = { check = STATE_ROW, touch = { shape = true, details = true } },
    -- A key in the resource's texts whose title and subtitle fill the menu's when it
    -- doesn't set them, with textValues for their placeholders (texts.lua)
    textKey = { check = "string", touch = { header = true } },
    textValues = { check = "table", touch = { header = true } },
}

Keys.MENU_HANDLERS = {
    "onEnter",
    "onLeave",
    "onFocus",
    "onBlur",
    "onTab",
    "onTick",
    "onSelect",
    "onOption",
    "onToggle",
    "onInfo",
    "onModify",
    "onAdjust",
    "onChange",
    "onPrompt",
    "onSearch",
    "onFilter",
    "onSort",
}

for _, handlerKey in ipairs(Keys.MENU_HANDLERS) do
    Keys.menu[handlerKey] = { check = HANDLER, touch = { prompts = true }, handler = true }
end

--- Checks one key's value. Unknown keys fail here; the caller reports them by name.
---@param kind string "item" or "menu".
---@param key string The key.
---@param value any The value to check.
---@return boolean ok Whether the value is valid.
---@return string? reason What the value should be.
function Keys.Check(kind, key, value)
    local keyEntry = Keys[kind][key]
    if not keyEntry then return false, "unknown key" end

    if Util.IsUnset(value) then return true end
    if value == false and (keyEntry.detail or kind == "item" and key == "prompts") then
        return true
    end
    return Types.Check(keyEntry.check, value)
end
