-- The store of menus and items, per owner resource. Definitions arrive from
-- api.lua already copied, with functions replaced by handler slots. This module
-- checks every key, and a bad key logs one warning and is ignored
--
-- An item is { id, values = { item keys } }; a menu is documented on the Menu
-- class

local Util <const> = NativeLib.Util
local Format <const> = NativeLib.Format
local Keys <const> = NativeShop.Keys
local Styles <const> = NativeShop.Styles
local Scenes <const> = NativeShop.Scenes
local Texts <const> = NativeShop.Texts
local ItemDatabase <const> = NativeShop.ItemDatabase
local Values <const> = NativeShop.Values
local Details <const> = NativeShop.Details
local Config <const> = NativeShop.Config

---@class Menu
---@field key string The full key, "resource:id".
---@field owner string The resource that defined it.
---@field id string The id its owner gave it.
---@field values table The menu's keys, as defined.
---@field items table[] Its items, in order.
---@field byId table<string, table> The items by id.
---@field builder function? The items builder, when the items are built.
---@field lazy boolean? Whether the list is lazy.
---@field tab any The current tab.
---@field focus integer? The focused row.
---@field tabFocus table The focused row of each tab.
---@field contextFocus table The { focus, tabFocus } of each context the menu was
--- left for.
---@field builtAt number? When the builder last returned (builds.lua).
---@field builtInput any What the builder last returned for (builds.lua).
---@field prefetched any The rows kept from the last build (builds.lua).
---@field loading boolean? Whether the menu is loading.
---@field building boolean? Whether the builder is running.
---@field autoId integer? The counter of ids given to items without one.

---@class State
---@field menus table<string, table> Every menu, by its full key ("resource:id").
---@field OnChange fun(menu: table, item: table?, touch: table) Called when
--- something changes, with what it touches on screen. Set by render.lua.
---@field OnTabChange fun(menu: table, previous: any) Called when a menu's tab
--- changes. Set by render.lua.
---@field UNAVAILABLE_TOOLTIP table The tooltip on a row that leads to a resource
--- that is not started.
---@field OWNED_STAMP table The game's stamp on owned tiles.
---@field NUMBER_DICT string The core's texture dictionary of number badges.
---@field NUMBER_MAX integer The highest number badge.
local State = {
    menus = {},
}
NativeShop.State = State

State.OnChange = function() end
State.OnTabChange = function() end

-- Keys whose table values a patch merges into the table already set, key by key
local MERGED_KEYS <const> = {
    price = true,
    quantity = true,
    info1 = true,
    info2 = true,
    horseStats = true,
    horseInfo = true,
    vehicleStats = true,
    weaponStats = true,
    effects = true,
    business = true,
    slider = true,
    prompts = true,
    details = true,
    views = true,
    warmth = true,
    climate = true,
    description = true,
    palette = true,
    range = true,
    input = true,
}

--- Gets the full key of a menu reference: "store" from resource "shop" is
--- "shop:store", and "other:store" stays as it is.
---@param owner string The resource the reference comes from.
---@param ref any The menu reference, such as an id.
---@return string? key Nil when ref is not a string.
function State.GetKey(owner, ref)
    if type(ref) ~= "string" then return nil end
    if ref:find(":", 1, true) then return ref end
    return owner .. ":" .. ref
end

--- Gets the menu with a key, if any.
---@param key string? The menu's full key.
---@return table?
function State.GetMenu(key)
    return key and State.menus[key]
end

-- ===================================================================
-- Checking
-- ===================================================================

--- Checks whether a key is known and its value valid, and warns when it is not.
---@param kind string "menu" or "item".
---@param menuKey string The menu's full key.
---@param itemId any? The item's id, for an item key.
---@param key string The key.
---@param value any The value to check.
---@return boolean
local function checkKey(kind, menuKey, itemId, key, value)
    if Keys[kind][key] == nil then
        Util.Warn(("Key '%s' is unknown. Ignoring it."):format(tostring(key)), Util.GetWhere(menuKey, itemId))
        return false
    end

    local ok, why = Keys.Check(kind, key, value)
    if not ok then
        local details = Util.GetWhere(menuKey, itemId)
        details[#details + 1] = { "Expected", why or "a valid value" }
        Util.Warn(("Key '%s' has an invalid value. Ignoring it."):format(tostring(key)), details)
        return false
    end

    return true
end

--- Gets the value a key takes when a patch sets it, merged key by key into the
--- table already set when asked. NativeShop.unset inside it removes that entry.
---@param values table The record's current values.
---@param key string The key the patch sets.
---@param value any The value in the patch.
---@param merge boolean Whether to merge into the table already set.
---@param fresh boolean? Whether the value is a copy no one else holds, so it needs
--- no copying.
---@return any value The value to check and apply.
local function getMergedValue(values, key, value, merge, fresh)
    if MERGED_KEYS[key] and type(value) == "table" and not Util.IsUnset(value) and value[1] == nil and not Util.IsTextValue(value) then
        local old = values[key]
        local result = merge and type(old) == "table" and old[1] == nil and Util.Copy(old) or {}
        for name, entry in pairs(value) do
            if Util.IsUnset(entry) then
                result[name] = nil
            elseif fresh then
                result[name] = entry
            else
                result[name] = Util.Copy(entry)
            end
        end

        return result
    end

    return value
end

--- Applies one checked value to a record's values.
---@param values table The record's values.
---@param key string The key to set.
---@param value any The checked value; NativeShop.unset removes the key.
---@param fresh boolean? Whether the value is a copy no one else holds, so it needs
--- no copying.
local function applyValue(values, key, value, fresh)
    if Util.IsUnset(value) then
        values[key] = nil
    elseif fresh then
        values[key] = value
    else
        values[key] = Util.Copy(value)
    end
end

-- ===================================================================
-- Items
-- ===================================================================

--- Checks whether an item has a cash or gold price.
---@param values table The item's values.
---@return boolean
local function hasAmount(values)
    local price = values.price
    return type(price) == "table" and (type(price.cash) == "number" or type(price.gold) == "number")
end

--- Checks whether the inventory row draws every row key an item sets, so a priced
--- item can show its price on an inventory row without losing anything. An input
--- row shows its value as the right text, which the inventory row lacks.
---@param values table The item's values.
---@return boolean
function State.FitsInventory(values)
    if values.input ~= nil then return false end

    local inventory = Styles.Get("inventory")
    for name in pairs(values) do
        local spec = Keys.item[name]
        if spec and spec.row and not spec.detail and not inventory.byKey[name] then return false end
    end

    return true
end

--- Gets the style an item's row uses on its menu's scene. A priced row the
--- inventory row can draw whole is an inventory row, so its price shows on the row
--- as well as in the footer.
---@param menu table The menu the item is on.
---@param item table The item.
---@return string style A row style name, such as "tile" or "stepper".
function State.GetStyle(menu, item)
    local scene = Scenes.Get(menu.values.scene)
    if scene.grid then return "tile" end

    local values = item.values
    if values.style then return values.style end
    if values.options or values.range or (values.toggle ~= nil and values.toggle ~= false) then
        return "stepper"
    end
    if values.palette then return "palette" end
    if menu.values.style then return menu.values.style end
    if hasAmount(values) and State.FitsInventory(values) then return "inventory" end
    return "text"
end

--- Builds an item from a definition, checking every key. Items without an id get
--- "_1", "_2" and so on.
---@param menu table The menu the item goes on.
---@param definition table The item definition.
---@param defaultId any? The id to use when the definition has none.
---@param fresh boolean? Whether the definition is a copy no one else holds, so it
--- needs no copying.
---@return table
local function createItem(menu, definition, defaultId, fresh)
    local item = { values = {} }

    local id = definition.id
    if id == nil then
        id = defaultId
    end

    if id == nil then
        menu.autoId = (menu.autoId or 0) + 1
        id = "_" .. menu.autoId
    end

    item.id = id

    for name, definedValue in pairs(definition) do
        if name ~= "id" then
            local value = getMergedValue(item.values, name, definedValue, false, fresh)
            if checkKey("item", menu.key, id, name, value) then
                applyValue(item.values, name, value, fresh)
            end
        end
    end

    -- Fill in the texts under its textKey, then what the item database entry gives
    if item.values.textKey ~= nil then
        Texts.Fill("item", menu, item)
    end

    if item.values.itemDatabase ~= nil then
        ItemDatabase.Fill(menu, item)
    end

    Values.Restore(menu, item)
    return item
end

--- Checks whether an item clashes with another detail on its scene.
---@param item table The item.
---@param second string The other key of the clash, or "*" for a long tooltip with
--- every stat.
---@return boolean
local function hasClashPartner(item, second)
    if second ~= "*" then return item.values[second] ~= nil end

    local detailCount = 0
    for name in pairs(item.values) do
        if Details.byKey[name] then
            detailCount = detailCount + 1
        end
    end

    return detailCount >= 6 and type(item.values.tooltip) == "string" and #item.values.tooltip > 60
end

--- Checks whether an item sets every one of a list of details. A nested list
--- counts as set when any one of its details is.
---@param item table The item.
---@param names (string|string[])[] The details.
---@return boolean
local function isEverySet(item, names)
    for _, name in ipairs(names) do
        local found = false
        for _, choice in ipairs(type(name) == "table" and name or { name }) do
            if item.values[choice] ~= nil then
                found = true
            end
        end

        if not found then return false end
    end

    return true
end

--- Checks whether an item sets a key to something other than false or unset.
---@param item table The item.
---@param name string The key.
---@return boolean
local function isKeySet(item, name)
    local value = item.values[name]
    return value ~= nil and value ~= false and not Util.IsUnset(value)
end

--- Warns about an item's keys its style or scene does not show.
---@param menu table The menu the item is on.
---@param item table The item.
---@param scene table The menu's scene.
---@param style table The item's style.
local function lintShownKeys(menu, item, scene, style)
    local kind = Values.GetKind(item)
    for name in pairs(item.values) do
        local spec = Keys.item[name]
        if spec and spec.row and not spec.detail and not style.byKey[name] and not (name == "value" and kind) then
            Util.DebugWarn(menu.owner, ("Style '%s' does not show key '%s'."):format(style.name, name), Util.GetWhere(menu.key, item.id))
        end

        if spec and spec.detail and not style.byKey[name] and not scene.details[name] and name ~= "palette" then
            Util.DebugWarn(menu.owner, ("Scene '%s' does not show this detail."):format(scene.name), Util.GetWhere(menu.key, item.id, name))
        end
    end
end

--- Warns about prices an item could show but doesn't: a text row the inventory
--- row could draw whole, a dollar amount written as text, and a row that offers to
--- buy something without a price.
---@param menu table The menu the item is on.
---@param item table The item.
---@param style table The item's style.
local function lintPrices(menu, item, style)
    -- Warn about a text row the inventory row could draw whole, and a dollar
    -- amount written as text on the row
    if style.name == "text" and hasAmount(item.values) and State.FitsInventory(item.values) then
        Util.DebugWarn(menu.owner, 'A text row shows its price only in the footer. Leave out style = "text" (on the row and the menu) so the core shows it as an inventory row, with the price on the row.', Util.GetWhere(menu.key, item.id, "style"))
    end

    for _, name in ipairs({ "rightText", "text" }) do
        local text = item.values[name]
        if type(text) == "string" and text:find("%$%s*%d") then
            Util.DebugWarn(menu.owner, "A price is written as text. Set the price key instead, and the core shows it on an inventory row and in the footer.", Util.GetWhere(menu.key, item.id, name))
        end
    end

    -- Warn about a row that offers to buy something without a price to show; a
    -- palette row buys the swatch picked, which has no price key
    local prompts = item.values.prompts
    local select = type(prompts) == "table" and prompts.select or nil
    local selectLabel = type(select) == "table" and select.label or select
    local price = item.values.price
    local offersBuy = type(selectLabel) == "string" and selectLabel:lower():find("^buy") ~= nil
    if offersBuy and item.values.owned ~= true and item.values.palette == nil and not hasAmount(item.values) and not (type(price) == "table" and price.text ~= nil) then
        Util.DebugWarn(menu.owner, "The row offers Buy but has no price, so neither the row nor the footer shows what it costs. Set the price key (the item database entry has none).", Util.GetWhere(menu.key, item.id, "price"))
    end
end

--- Warns about an item's keys that draw over each other: a number badge the row's
--- own image hides, keys on the style, details on the scene, and text panels the
--- scene has no room for all at once.
---@param menu table The menu the item is on.
---@param item table The item.
---@param scene table The menu's scene.
---@param style table The item's style.
local function lintOverlaps(menu, item, scene, style)
    -- Warn about a number badge the row's own image hides
    if style.numberKey and isKeySet(item, "number") and isKeySet(item, style.numberKey) then
        Util.DebugWarn(menu.owner, ("The row sets both number and %s, which draw in the same place, so %s shows."):format(style.numberKey, style.numberKey), Util.GetWhere(menu.key, item.id, "number"))
    end

    -- Warn about keys that draw over each other on the style
    for _, overlap in ipairs(style.overlaps or {}) do
        if isKeySet(item, overlap[1]) and isKeySet(item, overlap[2]) then
            local details = Util.GetWhere(menu.key, item.id)
            details[#details + 1] = { "Overlap", overlap[3] }
            Util.DebugWarn(menu.owner, ("Style '%s' draws two keys over each other."):format(style.name), details)
        end
    end

    -- Warn about details that draw over each other on the scene
    for _, clash in ipairs(scene.clashes) do
        if item.values[clash[1]] ~= nil and hasClashPartner(item, clash[2]) then
            local details = Util.GetWhere(menu.key, item.id)
            details[#details + 1] = { "Clash", clash[3] }
            Util.DebugWarn(menu.owner, ("Scene '%s' draws two details over each other."):format(scene.name), details)
        end
    end

    -- Warn about text panels the scene has no room for all at once
    if scene.crowded and isEverySet(item, scene.crowded.details) then
        local details = Util.GetWhere(menu.key, item.id)
        details[#details + 1] = { "Overflow", scene.crowded.text }
        Util.DebugWarn(menu.owner, ("Scene '%s' has no room for every text panel the row sets."):format(scene.name), details)
    end
end

--- Warns about an item's keys that do not work together or on its scene, and value
--- rows that set more than one value or keys only a value row reads.
---@param menu table The menu the item is on.
---@param item table The item.
---@param scene table The menu's scene.
---@param style table The item's style.
local function lintCombinations(menu, item, scene, style)
    -- Warn about keys that do not work together or on this scene
    if type(item.values.info1) == "table" and item.values.info1.color ~= nil and scene.name ~= "menu" then
        Util.DebugWarn(menu.owner, "Only the menu scene draws the info 1 color, on its icon.", Util.GetWhere(menu.key, item.id, "info1"))
    end

    if isKeySet(item, "warmth") and isKeySet(item, "climate") then
        Util.DebugWarn(menu.owner, "The warmth and climate never show together. Showing the warmth.", Util.GetWhere(menu.key, item.id))
    end

    if item.values.recipe and item.values.recipe.entries and #item.values.recipe.entries > 4 then
        Util.DebugWarn(menu.owner, "The recipe footer has room for 4 entries. The rest fall off screen.", Util.GetWhere(menu.key, item.id, "recipe"))
    end

    -- Warn about value rows that set more than one value, or keys only a value row
    -- reads
    local kinds = {}
    for _, name in ipairs({ "options", "range", "toggle", "input", "palette", "quantity" }) do
        if isKeySet(item, name) then
            kinds[#kinds + 1] = name
        end
    end

    if #kinds > 1 then
        Util.DebugWarn(menu.owner, ("A row has one value to change, but this one sets %s."):format(table.concat(kinds, ", ")), Util.GetWhere(menu.key, item.id))
    end

    local kind = Values.GetKind(item)
    if isKeySet(item, "validate") and kind ~= "input" then
        Util.DebugWarn(menu.owner, "Only input rows check what is typed. Ignoring validate.", Util.GetWhere(menu.key, item.id, "validate"))
    end

    if kind == "input" and style.name ~= "text" then
        Util.DebugWarn(menu.owner, ("Style '%s' has no right text to show the input's value."):format(style.name), Util.GetWhere(menu.key, item.id, "input"))
    end

    if item.values.prompts and item.values.prompts.modify and scene.tabs then
        Util.DebugWarn(menu.owner, ("Modify cannot work on scene '%s'. The tabs take its buttons."):format(scene.name), Util.GetWhere(menu.key, item.id, "prompts"))
    end
end

--- Warns in debug mode about keys the item's style does not show, details the scene
--- does not show, and keys that clash on the style or scene.
---@param menu table The menu the item is on.
---@param item table The item.
function State.LintItem(menu, item)
    if not Util.IsDebug(menu.owner) then return end

    local scene = Scenes.Get(menu.values.scene)
    local style = Styles.Get(State.GetStyle(menu, item))
    lintShownKeys(menu, item, scene, style)
    lintPrices(menu, item, style)
    lintOverlaps(menu, item, scene, style)
    lintCombinations(menu, item, scene, style)
end

State.CreateItem = createItem

local getMenuMark

--- Checks whether an item shows its own star: new = true, or new = "unseen" until
--- the player focuses it (render.lua then sets it to false).
---@param _ table The menu.
---@param item table The item.
---@return boolean
function State.IsNew(_, item)
    local new = item.values.new
    return new == true or new == "unseen"
end

--- Gets the sale or new mark a row shows, carried up from the menus it opens,
--- however deep. A row that sets sale or new itself (true or false) keeps its own.
---@param menu table The menu the row is on.
---@param item table The row's item.
---@param seen table<string, boolean>? Menu keys already counted, to stop loops.
---@return string? mark "sale", "new" or nil.
function State.GetRowMark(menu, item, seen)
    local values = item.values
    if values.sale ~= nil or values.new ~= nil then
        if values.sale then
            return "sale"
        elseif State.IsNew(menu, item) then
            return "new"
        end

        return nil
    end

    local target = type(values.opens) == "string" and State.GetMenu(State.GetKey(menu.owner, values.opens))
    if not target then return nil end
    return getMenuMark(target, seen or {})
end

--- Gets the mark a menu carries up to the rows that open it: "sale" when a visible
--- row is on sale, else "new" when one is new.
---@param menu table The menu.
---@param seen table<string, boolean> Menu keys already counted, to stop loops.
---@return string? mark "sale", "new" or nil.
getMenuMark = function(menu, seen)
    if seen[menu.key] then return nil end

    seen[menu.key] = true
    local anyNew = false
    for _, item in ipairs(menu.items) do
        if item.values.visible ~= false then
            local mark = State.GetRowMark(menu, item, seen)
            if mark == "sale" then return "sale" end
            if mark == "new" then
                anyNew = true
            end
        end
    end

    return anyNew and "new" or nil
end

--- Gets how many items a lazy list has: its count, or what its count function
--- gives. The answer is kept until its inputs or menu.lazyGeneration change.
---@param menu table The lazy menu.
---@param context any? The context it opens with; else its context when it shows.
---@param whole boolean? Whether to count every item, before the search and filter,
--- as an automatic search does so that its row stays while they narrow the list.
---@return integer count
function State.GetLazyCount(menu, context, whole)
    local count = menu.values.count
    if type(count) == "number" then return math.floor(count) end
    if type(count) ~= "string" then return 0 end

    local event = NativeShop.Bridge.GetLazyEvent(menu, context)
    if whole and (event.search ~= nil or event.filter ~= nil) then
        event.search = nil
        event.filter = nil
        local key = tostring(menu.lazyGeneration or 0) .. "\0" .. Util.GetValueKey(event.context)
        if menu.lazyWholeKey ~= key then
            menu.lazyWholeKey = key
            menu.lazyWholeCount = NativeShop.Bridge.CountLazy(menu, event)
        end

        return menu.lazyWholeCount
    end

    local key = table.concat({
        tostring(menu.lazyGeneration or 0),
        Util.GetValueKey(event.context),
        tostring(event.search),
        tostring(event.filter),
        Util.GetValueKey(event.sort),
    }, "\0")
    if menu.lazyCountKey ~= key then
        menu.lazyCountKey = key
        menu.lazyCount = NativeShop.Bridge.CountLazy(menu, event)
    end

    return menu.lazyCount
end

local countMenuRows

--- Gets how many rows a row with count shows for the menu it opens: its visible
--- rows, or with count = "deep" the rows of the menus those open, however deep.
---@param menu table The menu the row is on.
---@param item table The row's item.
---@return integer? total Nil when the row has no count, or a menu on the way has
--- none yet.
function State.GetRowCount(menu, item)
    local values = item.values
    if not values.count or type(values.opens) ~= "string" then return nil end

    local target = State.GetMenu(State.GetKey(menu.owner, values.opens))
    if not target then return nil end
    return countMenuRows(target, values.count == "deep", { [menu.key] = true })
end

--- Counts a menu's visible rows, or with deep the rows of the menus they open.
---@param menu table The menu.
---@param deep boolean Whether rows that open menus count those menus' rows.
---@param seen table<string, boolean> The menu keys on the way down, to stop loops.
---@return integer? total Nil when a menu on the way has no rows to count yet.
countMenuRows = function(menu, deep, seen)
    if menu.lazy then return State.GetLazyCount(menu) end
    if menu.builder and not menu.builtAt then return nil end

    seen[menu.key] = true
    local total = 0
    for _, item in ipairs(menu.items) do
        if item.values.visible ~= false then
            local opens = item.values.opens
            local target = deep and type(opens) == "string" and State.GetMenu(State.GetKey(menu.owner, opens))
            if target and not seen[target.key] then
                local below = countMenuRows(target, true, seen)
                if below == nil then
                    seen[menu.key] = nil
                    return nil
                end

                total = total + below
            else
                total = total + 1
            end
        end
    end

    seen[menu.key] = nil
    return total
end

-- The game's "This option is not available right now." tooltip, in red, on a row
-- whose menu belongs to a resource that is not started
State.UNAVAILABLE_TOOLTIP = Util.GetGameText("MPC_ACTION_NOT_AVAILABLE")

-- The game's stamp on owned tiles
State.OWNED_STAMP = { "elements_stamps_text_en", "stamp_owned" }

-- The core's number badges: texture "1" to "99" in its own streamed dictionary
State.NUMBER_DICT = "menu_numbers"
State.NUMBER_MAX = 99

--- Gets the number a row's badge shows: none for 0 or less, and at most 99, with a
--- warning when it had to lower it.
---@param menu table The menu the row is on.
---@param item table The row's item.
---@param number integer The row's number.
---@return integer? number Nil when no badge shows.
function State.ClampNumber(menu, item, number)
    if number <= 0 then return nil end
    if number <= State.NUMBER_MAX then return number end

    local details = Util.GetWhere(menu.key, item.id, "number")
    details[#details + 1] = { "Number", number }
    Util.Warn(("A number badge shows at most %d, so the row shows %d instead."):format(State.NUMBER_MAX, State.NUMBER_MAX), details)
    return State.NUMBER_MAX
end

--- Gets the image of a number badge.
---@param number integer The number, 1-99.
---@return table image { dict, texture }
function State.GetNumberImage(number)
    return { State.NUMBER_DICT, tostring(number) }
end

-- The hash of the game's "Owned" price text, whose name is not known
local OWNED_TEXT <const> = 0xEE3167CA

--- Gets the quantity the player picks on an item with left and right, kept within
--- its range.
---@param item table? The item.
---@return table? quantity { value, min, max }; nil when the item has no quantity
--- table.
function State.GetQuantity(item)
    local quantity = item and item.values.quantity
    if type(quantity) ~= "table" then return nil end

    local min = math.floor(quantity.min or 1)
    local max = math.max(min, math.floor(quantity.max or 99))
    return { value = Util.Clamp(math.floor(quantity.value or min), min, max), min = min, max = max }
end

--- Gets the gold bars a cash amount converts to at an item's rate, rounded up to
--- whole bars as the game shows gold.
---@param cash number The amount in dollars.
---@param price table The item's price, for its own dollarsPerGold.
---@return integer gold
local function toGold(cash, price)
    local rate = type(price.dollarsPerGold) == "number" and price.dollarsPerGold > 0 and price.dollarsPerGold or Config.dollarsPerGold
    return math.ceil(cash / rate - 1e-9)
end

--- Gets an item's price in one currency: the item's own amount in it, or its cash
--- converted to gold. The old price (was) is in the item's cash when it has cash,
--- and converts with it.
---@param price table The item's price.
---@param currency string "cash" or "gold".
---@return table price A copy with only that currency's amounts.
local function getPriceIn(price, currency)
    local result = Util.Assign({}, price)
    result.dollarsPerGold = nil
    if currency == "gold" then
        result.cash = nil
        result.gold = price.gold or toGold(price.cash, price)
        if price.was and price.cash then
            result.was = toGold(price.was, price)
        end
    else
        result.gold = nil
    end

    return result
end

--- Checks whether the player can switch an item's price between cash and gold: a
--- cash total over Config.convertOverCash, or a price that sets both amounts. Off
--- with convert = false and on owned items.
---@param item table? The item.
---@return boolean
function State.CanConvert(item)
    if not item then return false end

    local values = item.values
    local price = values.price
    if type(price) ~= "table" or type(price.cash) ~= "number" then return false end
    if values.convert == false or values.owned == true then return false end
    if type(price.gold) == "number" then return true end

    local quantity = State.GetQuantity(item)
    return price.cash * (quantity and quantity.value or 1) > Config.convertOverCash
end

--- Gets the currency an item's price shows in: gold when it has only gold or the
--- player switched it to gold, else cash.
---@param item table? The item.
---@return string? currency "cash" or "gold"; nil when the item has no cash or gold
--- price.
function State.GetCurrency(item)
    local price = item and item.values.price
    if type(price) ~= "table" then return nil end
    if type(price.cash) ~= "number" then return type(price.gold) == "number" and "gold" or nil end

    return item.currency == "gold" and State.CanConvert(item) and "gold" or "cash"
end

--- Switches an item's price between cash and gold, when it can convert.
---@param item table The item.
---@return boolean switched
function State.SwitchCurrency(item)
    if not State.CanConvert(item) then return false end

    item.currency = State.GetCurrency(item) == "gold" and "cash" or "gold"
    return true
end

--- Gets the price an item costs in the currency it shows, with every amount
--- multiplied by its quantity.
---@param item table The item.
---@param value any The price as set; nil when hidden.
---@return any price
function State.GetTotalPrice(item, value)
    if type(value) ~= "table" then return value end

    local currency = State.GetCurrency(item)
    local total = currency and getPriceIn(value, currency) or Util.Assign({}, value)
    total.dollarsPerGold = nil

    local quantity = State.GetQuantity(item)
    if not quantity or quantity.value == 1 then return total end

    for _, amount in ipairs({ "cash", "gold", "was" }) do
        if total[amount] then
            total[amount] = total[amount] * quantity.value
        end
    end

    return total
end

--- Gets what an item costs, for Select's event and the hold: the currency and the
--- total amount.
---@param item table? The item.
---@return string? currency "cash" or "gold"; nil without a cash or gold price.
---@return number? amount The total in that currency, with the quantity.
function State.GetCost(item)
    local currency = State.GetCurrency(item)
    if not currency then return nil end

    local total = State.GetTotalPrice(item, item.values.price)
    return currency, total[currency]
end

--- Checks whether Select on an item has to be held so nothing is bought by
--- accident: a gold price, or a cash total over Config.holdToBuyOverCash. Owned
--- items buy nothing.
---@param item table? The item.
---@return boolean
function State.IsCostly(item)
    if not item or item.values.owned == true then return false end

    local currency, amount = State.GetCost(item)
    if currency == "gold" then return true end
    return currency == "cash" and amount > Config.holdToBuyOverCash
end

--- Gets the price an item shows: the game's "Owned" on owned items, else the total
--- for its quantity in the currency it shows.
---@param item table? The item.
---@param value any The price detail as set, nil when hidden.
---@return any price The price detail to write.
function State.GetShownPrice(item, value)
    if not item then return value end

    if item.values.owned == true then
        return {
            text = GetStringFromHashKey(OWNED_TEXT),
            label = type(value) == "table" and value.label or nil,
        }
    end

    return State.GetTotalPrice(item, value)
end

--- Gets the resource an item's row leads to when it is another resource that is not
--- started: the row then shows grayed, with State.UNAVAILABLE_TOOLTIP, and Select
--- does nothing.
---@param menu table The menu the row is on.
---@param item table? The row's item.
---@return string? resource Nil when the row opens nothing, opens its own
--- resource's menu, or the other resource is started.
function State.GetUnavailableResource(menu, item)
    local opens = item and item.values.opens
    if type(opens) ~= "string" then return nil end

    local resource = State.GetKey(menu.owner, opens):match("^(.-):")
    if resource == menu.owner or GetResourceState(resource) == "started" then return nil end
    return resource
end

--- Gets a permission's full key when the player doesn't have it.
---@param owner string The resource the permission is named in.
---@param permission any The permission, as a key sets it.
---@return string? key Nil when there is none or the player has it.
local function getDenied(owner, permission)
    if type(permission) ~= "string" then return nil end

    local key = State.GetKey(owner, permission)
    if not NativeShop.Permissions.IsAllowed(key) then return key end
end

--- Gets the denied permission that grays out an item's row: the item's own, its
--- menu's, or the one of the menu the row opens.
---@param menu table The menu the row is on.
---@param item table? The row's item.
---@return string? key The permission's full key; nil when the row needs none that
--- is denied.
function State.GetDeniedPermission(menu, item)
    if not item then return nil end

    local denied = getDenied(menu.owner, item.values.permission) or getDenied(menu.owner, menu.values.permission)
    if denied or type(item.values.opens) ~= "string" then return denied end

    local target = State.GetMenu(State.GetKey(menu.owner, item.values.opens))
    return target and getDenied(target.owner, target.values.permission)
end

--- Gets a row's prompts with each value taken from the item, else its menu.
---@param menu table The menu the row is on.
---@param item table? The row's item.
---@return table<string, any> prompts The value of each prompt, by name; empty when
--- the item hides its prompts.
local function getRowPrompts(menu, item)
    local itemPrompts = item and item.values.prompts
    if itemPrompts == false then return {} end

    local prompts = {}
    if type(menu.values.prompts) == "table" then
        Util.Assign(prompts, menu.values.prompts)
    end

    if type(itemPrompts) == "table" then
        Util.Assign(prompts, itemPrompts)
    end

    return prompts
end

--- Gets the denied permission of one of a row's prompts: the item's prompts over
--- its menu's. The row's tooltip then gives its reason, as the prompt shows grayed.
---@param menu table The menu the row is on.
---@param item table? The row's item.
---@return string? key The permission's full key; nil when no prompt needs one that
--- is denied.
function State.GetDeniedPromptPermission(menu, item)
    for _, value in pairs(getRowPrompts(menu, item)) do
        local key = type(value) == "table" and value.visible ~= false and State.GetKey(menu.owner, value.permission)
        if key and not NativeShop.Permissions.IsAllowed(key) then return key end
    end

    return nil
end

--- Gets the option a stepper row has chosen.
---@param item table? The row's item.
---@return any? option A text, or an option table { label, enabled, reason,
--- permission }; nil without options.
function State.GetOption(item)
    local options = item and item.values.options
    if type(options) ~= "table" or #options == 0 then return nil end

    return options[Util.Clamp(math.floor(item.values.value or 1), 1, #options)]
end

--- Gets the label of a stepper option: the option itself when it is a text, else
--- its label.
---@param option any A text or an option table.
---@return any label
function State.GetOptionLabel(option)
    if type(option) == "table" and not Util.IsText(option) then return option.label end
    return option
end

--- Gets why a stepper row's chosen option can't be used: its permission is denied,
--- or it is disabled. The row's arrows keep working, so the player can step to
--- another option.
---@param menu table The menu the row is on.
---@param item table? The row's item.
---@return boolean blocked Whether the option can't be used.
---@return string? tooltip Why, in red.
function State.GetBlockedOption(menu, item)
    local option = State.GetOption(item)
    if type(option) ~= "table" or Util.IsText(option) then return false end

    local key = State.GetKey(menu.owner, option.permission)
    if key and not NativeShop.Permissions.IsAllowed(key) then
        return true, NativeShop.Permissions.GetTooltip(key)
    end

    if option.enabled == false then
        return true, option.reason ~= nil and Util.GetErrorText(Util.GetTextString(option.reason)) or nil
    end

    return false
end

--- Gets why a row, or one of its prompts, is grayed out, for the row's tooltip: the
--- row's own reason while it sets enabled = false, its chosen option's, then a
--- grayed prompt's. Permissions and resources that are not started give their own
--- reasons first.
---@param menu table The menu the row is on.
---@param item table? The row's item.
---@return string? tooltip The reason, in red; nil when nothing that is grayed
--- gives one.
function State.GetDisabledReason(menu, item)
    if not item then return nil end

    if item.values.enabled == false and item.values.reason ~= nil then
        return Util.GetErrorText(Util.GetTextString(item.values.reason))
    end

    local blocked, tooltip = State.GetBlockedOption(menu, item)
    if blocked and tooltip then return tooltip end

    for _, value in pairs(getRowPrompts(menu, item)) do
        if type(value) == "table" and value.visible ~= false and value.enabled == false and value.reason ~= nil then
            return Util.GetErrorText(Util.GetTextString(value.reason))
        end
    end

    return nil
end

local isEmptyBelow

--- Checks whether an item's row is disabled: by its own enabled = false, by a
--- denied permission, because it leads to a resource that is not started, or
--- because nothing in the menu it opens is available.
---@param menu table The menu the row is on.
---@param item table? The row's item.
---@param seen table<string, boolean>? The menu keys on the way down, to stop
--- loops.
---@return boolean
function State.IsDisabled(menu, item, seen)
    if not item then return false end
    if item.values.enabled == false or State.GetDeniedPermission(menu, item) then return true end

    return State.GetUnavailableResource(menu, item) ~= nil or isEmptyBelow(menu, item, seen)
end

--- Checks whether a row opens a plain list whose visible rows are all disabled,
--- however deep. Builder, lazy, onEnter and empty menus count as available, and a
--- row that sets enabled itself keeps its own.
---@param menu table The menu the row is on.
---@param item table The row's item.
---@param seen table<string, boolean>? The menu keys on the way down, to stop
--- loops.
---@return boolean
isEmptyBelow = function(menu, item, seen)
    local values = item.values
    if values.enabled ~= nil or type(values.opens) ~= "string" then return false end

    -- Look only at plain lists we have not passed on the way down
    local target = State.GetMenu(State.GetKey(menu.owner, values.opens))
    if not target or target.builder or target.lazy or target.values.onEnter ~= nil or NativeShop.Search.IsShown(target) then
        return false
    end

    seen = seen or { [menu.key] = true }
    if seen[target.key] then return false end

    -- Look for a visible row that is available
    seen[target.key] = true
    local any = false
    local available = false
    for _, child in ipairs(target.items) do
        if child.values.visible ~= false then
            any = true
            if not State.IsDisabled(target, child, seen) then
                available = true
                break
            end
        end
    end

    seen[target.key] = nil
    return any and not available
end

--- Shows the star of an unseen row, and an owned row's stamp or tick as the
--- game's rows do.
---@param menu table The menu the row is on.
---@param item table The row's item.
---@param getChangedValues fun(): table Gets the row's values to change.
local function fillMarks(menu, item, getChangedValues)
    local values = item.values
    if values.new == "unseen" then
        getChangedValues().new = State.IsNew(menu, item)
    end

    if values.owned ~= true then return end

    local style = State.GetStyle(menu, item)
    if style == "tile" and values.rightImage == nil then
        getChangedValues().rightImage = State.OWNED_STAMP
    elseif style == "hair" and values.tick == nil then
        getChangedValues().tick = true
    end
end

--- Shows a row's number badge in the image key its style draws it in, unless the
--- item sets that key itself, and how many rows the menu it opens has: as a
--- number badge where the style has one and as the right text elsewhere, unless
--- the row sets its own.
---@param menu table The menu the row is on.
---@param item table The row's item.
---@param getChangedValues fun(): table Gets the row's values to change.
local function fillNumbers(menu, item, getChangedValues)
    -- Show the number badge
    local values = item.values
    local numberKey = values.number ~= nil and Styles.Get(State.GetStyle(menu, item)).numberKey
    if numberKey and values[numberKey] == nil then
        local number = State.ClampNumber(menu, item, values.number)
        getChangedValues()[numberKey] = number and State.GetNumberImage(number) or nil
    end

    -- Show the row count
    if not values.count or values.number ~= nil or values.rightText ~= nil then return end

    local total = State.GetRowCount(menu, item)
    local style = State.GetStyle(menu, item)
    numberKey = Styles.Get(style).numberKey
    if total and numberKey and values[numberKey] == nil then
        getChangedValues()[numberKey] = total > 0 and State.GetNumberImage(math.min(total, State.NUMBER_MAX)) or nil
    elseif total and NativeShop.Busy.HasStyleKey(style, "rightText") then
        getChangedValues().rightText = Format.Number(total)
    end
end

--- Shows a busy row's progress once it has one: as the right text, over what draws
--- in its place, and as a business row's bar. Until then, and on a busy row with
--- the spinner, the spinner shows it instead.
---@param menu table The menu the row is on.
---@param item table The row's item.
---@param busy table? The row's busy.
---@param getChangedValues fun(): table Gets the row's values to change.
local function fillProgress(menu, item, busy, getChangedValues)
    local progress = busy and not busy.spinner and NativeShop.Busy.GetProgressText(busy)
    if not progress then return end

    local style = State.GetStyle(menu, item)
    if NativeShop.Busy.HasStyleKey(style, "rightText") then
        local changed = getChangedValues()
        changed.rightText = progress
        changed.icon = nil
        changed.onHorse = nil
        changed.equipped = nil
    end

    local fraction = NativeShop.Busy.GetFraction(busy)
    if fraction and NativeShop.Busy.HasStyleKey(style, "progress") then
        getChangedValues().progress = fraction
    end
end

--- Shows a row's price in the currency picked, as the total for the quantity, and
--- the picked quantity in the label. An owned row shows its tick without a price,
--- as the footer shows "Owned".
---@param menu table The menu the row is on.
---@param item table The row's item.
---@param getChangedValues fun(): table Gets the row's values to change.
---@param hasRightText boolean Whether the row shows a right text already.
local function fillPrice(menu, item, getChangedValues, hasRightText)
    -- Show the price, and a text price ("Sold Out") as the right text of a row that
    -- has one, as the footer does
    local values = item.values
    if values.owned == true and values.price ~= nil then
        getChangedValues().price = nil
    elseif type(values.price) == "table" then
        getChangedValues().price = State.GetTotalPrice(item, values.price)
        if values.price.text ~= nil and not hasRightText and values.owned ~= true and Styles.Get(State.GetStyle(menu, item)).byKey.rightText then
            getChangedValues().rightText = values.price.text
        end
    end

    -- Show the picked quantity in the label
    local quantity = State.GetQuantity(item)
    if not quantity then return end

    getChangedValues().quantity = quantity.value
    if quantity.value > 1 and values.label ~= nil then
        getChangedValues().label = ("%dx %s"):format(quantity.value, Util.GetTextString(values.label))
    end
end

--- Grays out a row that can't be used: a chosen option that is blocked, a busy row
--- or menu, a denied permission, or a row that leads nowhere available. A row that
--- opens a menu carries up its sale or new otherwise.
---@param menu table The menu the row is on.
---@param item table The row's item.
---@param busy table? The row's busy.
---@param getChangedValues fun(): table Gets the row's values to change.
local function fillAvailability(menu, item, busy, getChangedValues)
    -- Gray out a chosen option that can't be used, arrows and text, as on a disabled
    -- row
    if State.GetBlockedOption(menu, item) then
        getChangedValues().optionBlocked = true
    end

    -- Gray out a busy row, or every row of a busy menu, while it can't be canceled,
    -- once it has lasted its showDelayMs (as the spinner)
    local waiting = NativeShop.Busy.GetMenu(menu.key) or busy
    if waiting and not waiting.cancel and NativeShop.Busy.IsShown(waiting) then
        getChangedValues().enabled = false
    end

    -- Gray out rows a denied permission keeps from use
    if State.GetDeniedPermission(menu, item) then
        getChangedValues().enabled = false
        return
    end

    -- Gray out rows that lead nowhere available
    local values = item.values
    if type(values.opens) ~= "string" then return end
    if State.GetUnavailableResource(menu, item) or isEmptyBelow(menu, item) then
        getChangedValues().enabled = false
        return
    end

    -- Carry up sale or new from the menu the row opens
    if values.sale ~= nil or values.new ~= nil then return end

    local mark = State.GetRowMark(menu, item)
    if mark then
        getChangedValues()[mark] = true
    end
end

--- Gets the values a row is written from: the item's own, plus a carried-up sale or
--- new, a row count, and grayed when a permission is denied, or it leads to a
--- resource that is not started or to a menu with nothing available.
---@param menu table The menu the row is on.
---@param item table The row's item.
---@return table values The item's own values, or a changed copy.
function State.GetRowValues(menu, item)
    local values = item.values
    local rowValues = values

    --- Gets the values to change, copied once so the item's own stay as they are.
    ---@return table
    local function getChangedValues()
        if rowValues == values then
            rowValues = Util.Assign({}, values)
        end

        return rowValues
    end

    -- Show the marks, a value row's value (in the stepper's place, or as the right
    -- text), the number badges and a busy row's progress
    fillMarks(menu, item, getChangedValues)
    Values.FillRow(item, getChangedValues)
    fillNumbers(menu, item, getChangedValues)
    local busy = NativeShop.Busy.GetRow(menu, item)
    fillProgress(menu, item, busy, getChangedValues)

    -- Show the price and quantity, then gray out what can't be used
    fillPrice(menu, item, getChangedValues, rowValues.rightText ~= nil)
    fillAvailability(menu, item, busy, getChangedValues)
    return rowValues
end

--- Warns in debug mode when a menu has more rows than Config.rowWarningCount, once
--- per menu.
---@param menu table The menu.
local function checkRowCount(menu)
    local limit = Config.rowWarningCount
    if not limit or #menu.items <= limit then return end

    local message = ("The menu has more than %d rows. Every row is copied and kept on each build; a lazy list (count and item) builds only the rows on screen, and can search, filter and sort too."):format(limit)
    Util.DebugWarn(menu.owner, message, Util.GetWhere(menu.key))
end

--- Replaces a menu's items with ones built from definitions. Duplicate ids are
--- warned about and dropped.
---@param menu table The menu.
---@param definitions table[]? The item definitions.
---@param fresh boolean? Whether the definitions are copies no one else holds (see
--- createItem).
local function setItemList(menu, definitions, fresh)
    menu.items = {}
    menu.byId = {}
    for _, definition in ipairs(definitions or {}) do
        if type(definition) == "table" then
            local item = createItem(menu, definition, nil, fresh)
            if menu.byId[item.id] then
                Util.Warn(("Item id '%s' is used twice. Ignoring the second one."):format(tostring(item.id)), Util.GetWhere(menu.key))
            else
                table.insert(menu.items, item)
                menu.byId[item.id] = item
            end
        end
    end

    checkRowCount(menu)
end

State.SetItemList = setItemList

-- ===================================================================
-- Menus
-- ===================================================================

--- Makes a menu lazy when it builds its items one at a time, with a count of 0
--- until it sets one.
---@param menu table The menu.
local function updateLazy(menu)
    if not menu.values.item then
        menu.lazy = nil
        return
    end

    menu.lazy = true
    if menu.values.count == nil then
        menu.values.count = 0
    end
end

--- Defines or replaces a menu. A replaced menu keeps its focus, search, sort and
--- filter.
---@param owner string The resource that defines the menu.
---@param definition table The menu definition.
---@return string key The menu's full key.
function State.Define(owner, definition)
    local id = definition.id
    local key = State.GetKey(owner, id)
    local old = State.menus[key]
    local menu = {
        key = key,
        owner = owner,
        id = id,
        values = {},
        items = {},
        byId = {},
        tabFocus = {},
        contextFocus = {},
    }

    -- Keep the focus, search, sort and filter of the menu we replace
    if old then
        menu.focus = old.focus
        menu.tabFocus = old.tabFocus
        menu.contextFocus = old.contextFocus
        menu.autoId = old.autoId
        menu.searchText = old.searchText
        menu.sortOrder = old.sortOrder
        menu.sortBefore = old.sortBefore
        menu.filterChoice = old.filterChoice
    end

    for name, definedValue in pairs(definition) do
        if name ~= "id" and name ~= "items" then
            local value = getMergedValue(menu.values, name, definedValue, false)
            if checkKey("menu", key, nil, name, value) then
                applyValue(menu.values, name, value)
            end
        end
    end

    if menu.values.textKey ~= nil then
        Texts.Fill("menu", menu, menu)
    end

    if definition.items ~= nil and checkKey("menu", key, nil, "items", definition.items) then
        if type(definition.items) == "string" then
            menu.builder = definition.items
        else
            setItemList(menu, definition.items)
        end
    end

    -- Make the menu lazy when it builds its items one at a time
    updateLazy(menu)

    if menu.values.tabs and not Scenes.Get(menu.values.scene).tabs then
        Util.DebugWarn(owner, ("Scene '%s' has no tab bar. Ignoring the tabs."):format(menu.values.scene or "menu"), Util.GetWhere(key))
    end

    State.menus[key] = menu
    NativeShop.Search.Lint(menu)
    NativeShop.Filter.Lint(menu)
    NativeShop.Sort.Lint(menu)
    for _, item in ipairs(menu.items) do
        State.LintItem(menu, item)
    end

    NativeShop.List.CheckHeights(menu, menu.items)
    State.OnChange(menu, nil, { scene = true, replaced = old ~= nil })
    return key
end

--- Removes a menu.
---@param key string The menu's full key.
function State.Remove(key)
    local menu = State.menus[key]
    if not menu then return end

    State.menus[key] = nil
    State.OnChange(menu, nil, { removed = true })
end

--- Removes every menu a resource defined.
---@param owner string The resource name.
function State.RemoveOwner(owner)
    for key, menu in pairs(State.menus) do
        if menu.owner == owner then
            State.Remove(key)
        end
    end
end

--- Gets what changing some keys touches on screen, as a set.
---@param kind string "menu" or "item".
---@param keys string[] The keys that changed.
---@return table<string, boolean> touched
local function getTouched(kind, keys)
    local touched = {}
    for _, name in ipairs(keys) do
        local spec = Keys[kind][name]
        if spec then
            for what in pairs(spec.touch) do
                touched[what] = true
            end
        end
    end

    return touched
end

--- Checks and applies one key of a patch to a menu; items and tab have their own
--- handling, and the id can't change.
---@param menu table The menu.
---@param name string The key.
---@param patchValue any The value in the patch.
---@param merge boolean Whether table values merge into the tables already set.
---@return boolean changed Whether the key changed what the menu shows.
local function applyMenuPatch(menu, name, patchValue, merge)
    local key = menu.key
    if name == "id" then
        Util.Warn("The id of a menu cannot change. Ignoring it.", Util.GetWhere(key))
        return false
    end

    -- Happens when the patch sets the items, or the builder that makes them
    if name == "items" then
        if not checkKey("menu", key, nil, name, patchValue) then return false end

        NativeShop.Bridge.CancelBuild(menu)
        if type(patchValue) == "string" then
            menu.builder = patchValue
            menu.items = {}
            menu.byId = {}
        else
            menu.builder = nil
            setItemList(menu, patchValue)
        end

        return true
    end

    -- Happens when the patch switches the tab
    if name == "tab" then
        if checkKey("menu", key, nil, name, patchValue) then
            State.SetTab(menu, patchValue)
        end

        return false
    end

    -- Happens for any other key
    local value = getMergedValue(menu.values, name, patchValue, merge)
    if not checkKey("menu", key, nil, name, value) then return false end

    applyValue(menu.values, name, value)
    return true
end

--- Applies a patch to a menu's keys.
---@param key string The menu's full key.
---@param patch table The keys to change.
---@param merge boolean Whether table values merge into the tables already set.
function State.UpdateMenu(key, patch, merge)
    local menu = State.menus[key]
    if not menu then return end

    -- Check and apply every key
    local changed = {}
    for name, patchValue in pairs(patch) do
        if applyMenuPatch(menu, name, patchValue, merge) then
            changed[#changed + 1] = name
        end
    end

    -- Refill the texts under its textKey
    if #changed > 0 and (menu.values.textKey ~= nil or menu.textFilled) then
        local set = {}
        for _, name in ipairs(changed) do
            set[name] = true
        end

        for _, name in ipairs(Texts.Fill("menu", menu, menu, set)) do
            changed[#changed + 1] = name
        end
    end

    -- Make the menu lazy when it builds its items one at a time
    updateLazy(menu)

    -- Refill item database entries, since what they fill depends on scene and style
    if patch.scene ~= nil or patch.style ~= nil then
        for _, item in ipairs(menu.items) do
            if item.values.itemDatabase ~= nil then
                ItemDatabase.Fill(menu, item)
            end
        end
    end

    if #changed > 0 then
        State.OnChange(menu, nil, getTouched("menu", changed))
    end
end

--- Gets a copy of one of a menu's keys. "items" reads the builder name, "tab" the
--- current tab.
---@param key string The menu's full key.
---@param name string The key to read.
---@return any
function State.GetMenuValue(key, name)
    local menu = State.menus[key]
    if not menu then return nil end
    if name == "items" then return menu.builder end
    if name == "tab" then return State.GetCurrentTab(menu) end
    if name == "id" then return menu.id end
    return Util.Copy(menu.values[name])
end

-- ===================================================================
-- Item Changes
-- ===================================================================

--- Gets an item and its menu.
---@param key string The menu's full key.
---@param id any The item's id.
---@return table? item Nil when the menu or the item does not exist.
---@return table? menu Nil when the menu does not exist.
function State.GetItemAndMenu(key, id)
    local menu = State.menus[key]
    if not menu then return nil end
    return menu.byId[id], menu
end

--- Applies a patch to an item's keys, refilling item database values it depends on.
---@param key string The menu's full key.
---@param id any The item's id.
---@param patch table The keys to change.
---@param merge boolean Whether table values merge into the tables already set.
function State.UpdateItem(key, id, patch, merge)
    local item, menu = State.GetItemAndMenu(key, id)
    if not item then
        Util.Warn(("Item '%s' does not exist. Ignoring the update."):format(tostring(id)), Util.GetWhere(key))
        return
    end

    local changed = {}
    local set = {}
    for name, patchValue in pairs(patch) do
        if name == "id" then
            Util.Warn("The id of an item cannot change. Ignoring it.", Util.GetWhere(key, id))
        else
            local value = getMergedValue(item.values, name, patchValue, merge)
            if checkKey("item", key, id, name, value) then
                applyValue(item.values, name, value)
                changed[#changed + 1] = name
                set[name] = true
            end
        end
    end

    -- Refill the texts under its textKey, then what the item database entry gives
    if #changed > 0 and (item.values.textKey ~= nil or item.textFilled) then
        for _, name in ipairs(Texts.Fill("item", menu, item, set)) do
            changed[#changed + 1] = name
        end
    end

    if #changed > 0 and (item.values.itemDatabase ~= nil or item.filled) then
        for _, name in ipairs(ItemDatabase.Fill(menu, item, set)) do
            changed[#changed + 1] = name
        end
    end

    if set.value then
        Values.Remember(menu, item)
    end

    if #changed > 0 then
        State.LintItem(menu, item)
        State.OnChange(menu, item, getTouched("item", changed))
    end
end

--- Applies patches to several items of a menu.
---@param key string The menu's full key.
---@param patches table<any, table> The patch of each item, by item id.
---@param merge boolean Whether table values merge into the tables already set.
function State.UpdateItems(key, patches, merge)
    for id, patch in pairs(patches) do
        State.UpdateItem(key, id, patch, merge)
    end
end

--- Gets a copy of one of an item's keys.
---@param key string The menu's full key.
---@param id any The item's id.
---@param name string The key to read.
---@return any
function State.GetItemValue(key, id, name)
    local item = State.GetItemAndMenu(key, id)
    if not item then return nil end
    if name == "id" then return item.id end
    return Util.Copy(item.values[name])
end

--- Replaces a menu's items, dropping its builder and anything it still has to
--- return.
---@param key string The menu's full key.
---@param definitions table[] The item definitions.
function State.SetItems(key, definitions)
    local menu = State.menus[key]
    if not menu then return end

    NativeShop.Bridge.CancelBuild(menu)
    menu.builder = nil
    setItemList(menu, definitions)
    for _, item in ipairs(menu.items) do
        State.LintItem(menu, item)
    end

    NativeShop.List.CheckHeights(menu, menu.items)
    State.OnChange(menu, nil, { shape = true, details = true, prompts = true })
end

--- Adds an item to a menu. With a maximum, rows past it are removed: the first rows
--- when the item goes at the end, the last rows when it goes anywhere else.
---@param key string The menu's full key.
---@param definition table The item definition.
---@param position integer? Where to insert it; the end when nil.
---@param max integer? How many rows the menu keeps.
---@return any? id Nil when the menu does not exist or the id is in use.
---@return any[]? removed The ids of the rows the maximum removed.
function State.AddItem(key, definition, position, max)
    local menu = State.menus[key]
    if not menu then return nil end

    local item = createItem(menu, definition)
    if menu.byId[item.id] then
        Util.Warn(("Item id '%s' is already in use. Not adding the item."):format(tostring(item.id)), Util.GetWhere(key))
        return nil
    end

    local count = #menu.items
    position = math.floor(Util.Clamp(position or (count + 1), 1, count + 1))
    table.insert(menu.items, position, item)
    menu.byId[item.id] = item

    -- Remove the rows past the maximum, never the new one
    local removed = {}
    local appended = position == count + 1
    max = type(max) == "number" and math.max(1, math.floor(max)) or nil
    while max and #menu.items > max do
        local index = appended and 1 or #menu.items
        local dropped = table.remove(menu.items, index)
        menu.byId[dropped.id] = nil
        removed[#removed + 1] = dropped.id
    end

    State.LintItem(menu, item)
    checkRowCount(menu)
    if #removed > 0 then
        State.OnChange(menu, nil, { shape = true, details = true, prompts = true })
    else
        State.OnChange(menu, item, { shape = true })
    end

    return item.id, removed
end

--- Removes an item from a menu.
---@param key string The menu's full key.
---@param id any The item's id.
function State.RemoveItem(key, id)
    local menu = State.menus[key]
    if not menu or not menu.byId[id] then return end

    for index, item in ipairs(menu.items) do
        if item.id == id then
            table.remove(menu.items, index)
            break
        end
    end

    menu.byId[id] = nil
    State.OnChange(menu, nil, { shape = true, details = true, prompts = true })
end

--- Moves an item to another position in its menu.
---@param key string The menu's full key.
---@param id any The item's id.
---@param position integer? The new position; the first when nil.
function State.MoveItem(key, id, position)
    local menu = State.menus[key]
    if not menu or not menu.byId[id] then return end

    local item
    for index, candidate in ipairs(menu.items) do
        if candidate.id == id then
            item = table.remove(menu.items, index)
            break
        end
    end

    position = math.floor(Util.Clamp(position or 1, 1, #menu.items + 1))
    table.insert(menu.items, position, item)
    State.OnChange(menu, nil, { shape = true })
end

--- Puts a menu's items in the order of a list of ids; nothing changes on screen
--- when the order is the same. Items the list leaves out keep their order, after
--- the listed ones.
---@param key string The menu's full key.
---@param ids any[] The item ids in their new order.
function State.OrderItems(key, ids)
    local menu = State.menus[key]
    if not menu then return end

    local ordered = {}
    local placed = {}
    for _, id in ipairs(ids) do
        local item = menu.byId[id]
        if item and not placed[item] then
            ordered[#ordered + 1] = item
            placed[item] = true
        end
    end

    for _, item in ipairs(menu.items) do
        if not placed[item] then
            ordered[#ordered + 1] = item
        end
    end

    -- Tell the screen only when the order changed
    for index, item in ipairs(ordered) do
        if menu.items[index] ~= item then
            menu.items = ordered
            State.OnChange(menu, nil, { shape = true })
            return
        end
    end
end

--- Gets the ids of a menu's items, in order.
---@param key string The menu's full key.
---@return any[]
function State.GetItemIds(key)
    local menu = State.menus[key]
    if not menu then return {} end

    local ids = {}
    for index, item in ipairs(menu.items) do
        ids[index] = item.id
    end

    return ids
end

-- ===================================================================
-- Tabs
-- ===================================================================

--- Checks whether an item shows on a tab: it lists the tab, has no tabs, or the tab
--- is an "all" tab.
---@param item table The item.
---@param tab table The tab.
---@return boolean
local function isShownOnTab(item, tab)
    if tab.all then return true end

    local list = item.values.tabs
    if type(list) ~= "table" or #list == 0 then return true end
    return Util.Contains(list, tab.id)
end

--- Checks whether a tab has a visible item of its own: one that lists the tab, or
--- any item for an "all" tab. Items without tabs do not count.
---@param menu table The menu.
---@param tab table The tab.
---@return boolean
local function hasTabItems(menu, tab)
    for _, item in ipairs(menu.items) do
        if item.values.visible ~= false then
            local list = item.values.tabs
            if tab.all or (type(list) == "table" and Util.Contains(list, tab.id)) then
                return true
            end
        end
    end

    return false
end

--- Gets a menu's tabs, or nil when it has none or its scene has no tab bar.
---@param menu table The menu.
---@return table[]?
function State.GetTabs(menu)
    if not Scenes.Get(menu.values.scene).tabs then return nil end

    local tabs = menu.values.tabs
    if type(tabs) ~= "table" or #tabs == 0 then return nil end
    if menu.lazy then return tabs end

    -- Leave out tabs without items of their own, unless that leaves none
    local shown = {}
    for _, tab in ipairs(tabs) do
        if hasTabItems(menu, tab) then
            shown[#shown + 1] = tab
        end
    end

    if #shown == 0 then return tabs end
    return shown
end

--- Gets the ids of the tabs a menu shows, in order, as one string: it changes when
--- a tab is left out or comes back.
---@param menu table The menu.
---@return string
function State.GetTabSignature(menu)
    local tabs = State.GetTabs(menu)
    if not tabs then return "" end

    local ids = {}
    for index, tab in ipairs(tabs) do
        ids[index] = tostring(tab.id)
    end

    return table.concat(ids, "\0")
end

--- Gets the index of the current tab; the first when none is set or it no longer
--- exists.
---@param menu table The menu.
---@return integer? index Nil when the menu shows no tabs.
function State.GetTabIndex(menu)
    local tabs = State.GetTabs(menu)
    if not tabs then return nil end

    return Util.FindIndex(tabs, "id", menu.tab) or 1
end

--- Gets the id of the current tab.
---@param menu table The menu.
---@return any? id Nil when the menu shows no tabs.
function State.GetCurrentTab(menu)
    local tabs = State.GetTabs(menu)
    if not tabs then return nil end
    return tabs[State.GetTabIndex(menu)].id
end

--- Switches tab from script.
---@param menu table The menu.
---@param tab any A tab id or index.
function State.SetTab(menu, tab)
    local tabs = State.GetTabs(menu)
    if not tabs then
        Util.Warn("The menu shows no tabs on its scene. Ignoring the tab.", Util.GetWhere(menu.key))
        return
    end

    local index
    for position, candidate in ipairs(tabs) do
        if candidate.id == tab or position == tab then
            index = position
        end
    end

    if not index then
        Util.Warn(("Tab '%s' does not exist. Ignoring it."):format(tostring(tab)), Util.GetWhere(menu.key))
        return
    end

    local previous = State.GetCurrentTab(menu)
    menu.tab = tabs[index].id
    if previous ~= menu.tab then
        State.OnChange(menu, nil, { tab = true })
        State.OnTabChange(menu, previous)
    end
end

--- Checks whether an item shows on the menu's current tab: it lists the tab, has no
--- tabs, or the tab is an "all" tab.
---@param menu table The menu.
---@param item table The item.
---@param tab table|false? The current tab from State.GetCurrentTabEntry, to look
--- it up only once for a whole list; false when the menu has no tab bar.
---@return boolean
function State.IsOnTab(menu, item, tab)
    if tab == false then return true end
    if tab == nil then
        local tabs = State.GetTabs(menu)
        if not tabs then return true end

        tab = tabs[State.GetTabIndex(menu)]
    end

    return isShownOnTab(item, tab)
end

--- Gets the tab a menu shows now, for State.IsOnTab over a whole list.
---@param menu table The menu.
---@return table|false tab False when the menu has no tab bar.
function State.GetCurrentTabEntry(menu)
    local tabs = State.GetTabs(menu)
    if not tabs then return false end
    return tabs[State.GetTabIndex(menu)]
end

-- ===================================================================
-- Views
-- ===================================================================

--- Gets the view an item shows for a group: its own, the menu's, else the first
--- view with data.
---@param menu table The menu.
---@param item table? The item; nil for the menu's own.
---@param group string The view group, such as "horse".
---@return string
function State.GetView(menu, item, group)
    local own = item and item.values.views and item.values.views[group]
    if own then return own end

    local menuView = menu.values.views and menu.values.views[group]
    if menuView then return menuView end

    local views = Keys.VIEWS[group]
    for _, view in ipairs(views) do
        if State.HasViewData(menu, item, group, view) then return view end
    end

    return views[1]
end

--- Gets the view that fills a group's spot: the chosen view (State.GetView), or,
--- when it has no data and another view of the group has, that other view, so a
--- panel left alone in a shared spot shows whichever view is chosen.
---@param menu table The menu.
---@param item table? The item; nil for the menu's own.
---@param group string The view group, such as "horse".
---@return string
function State.GetShownView(menu, item, group)
    local chosen = State.GetView(menu, item, group)
    if State.HasViewData(menu, item, group, chosen) then return chosen end

    for _, view in ipairs(Keys.VIEWS[group]) do
        if view ~= chosen and State.HasViewData(menu, item, group, view) then return view end
    end

    return chosen
end

--- Checks whether an item has data for one view of a group: a detail of that view,
--- its own or the menu's. Stirrup stats need their own rows; the horse bars they
--- show alone do not count.
---@param menu table The menu.
---@param item table? The item; nil for the menu's own.
---@param group string The view group, such as "horse".
---@param view string The view, such as "stats".
---@return boolean
function State.HasViewData(menu, item, group, view)
    local values = item and item.values or {}
    local fallback = menu.values.details or {}
    for _, detail in ipairs(Scenes.VIEW_DETAILS[group][view]) do
        -- Read the detail, or the field inside it for a dotted key
        local detailKey, field = detail:match("^([^.]+)%.?(.*)$")
        local detailValue = values[detailKey]
        if detailValue == nil then
            detailValue = fallback[detailKey]
        end

        if field ~= "" then
            detailValue = type(detailValue) == "table" and detailValue[field] or nil
        end

        if detailValue ~= nil and detailValue ~= false and not Util.IsUnset(detailValue) and not (group == "stats" and detail == "horseStats") then
            return true
        end
    end

    return false
end

--- Sets the view of an item, or of the menu when item is nil.
---@param menu table The menu.
---@param item table? The item; nil for the menu's own.
---@param group string The view group, such as "horse".
---@param view string The view to show.
---@return string? previous The view before; nil when the group or view is unknown.
---@return string? view The view now.
function State.SetView(menu, item, group, view)
    local views = Keys.VIEWS[group]
    if not views then
        Util.Warn(("View group '%s' does not exist. Ignoring it."):format(tostring(group)), Util.GetWhere(menu.key, item and item.id))
        return
    end

    if not Util.Contains(views, view) then
        Util.Warn(("View group '%s' has no view '%s'. Ignoring it."):format(group, tostring(view)), Util.GetWhere(menu.key, item and item.id))
        return
    end

    local previous = State.GetView(menu, item, group)
    local target = item and item.values or menu.values
    target.views = target.views or {}
    target.views[group] = view
    State.OnChange(menu, item, { details = true, prompts = true })
    return previous, view
end

--- Switches an item's view for a group between the group's two views.
---@param menu table The menu.
---@param item table? The item; nil for the menu's own.
---@param group string The view group, such as "horse".
---@return string? previous The view before; nil when the group is unknown.
---@return string? view The view now.
function State.ToggleView(menu, item, group)
    local views = Keys.VIEWS[group]
    if not views then
        Util.Warn(("View group '%s' does not exist. Ignoring it."):format(tostring(group)), Util.GetWhere(menu.key, item and item.id))
        return
    end

    local current = State.GetView(menu, item, group)
    local nextView = current == views[1] and views[2] or views[1]
    return State.SetView(menu, item, group, nextView)
end
