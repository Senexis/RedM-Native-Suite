-- The sort a menu gets with its sort key: a Sort row that steps through what the
-- rows can be sorted by, with Direction to turn the order around and Clear to go
-- back to the menu's own order. A choice reads the rows' sort tables, or one of
-- the rows' own keys, such as price. The core row shows under the search's rows
--
-- With a search, the first choice is Relevance and a search always starts on it;
-- clearing the search puts back the player's previous sort

local Util <const> = NativeLib.Util
local Choices <const> = NativeShop.Choices
local Scenes <const> = NativeShop.Scenes
local Search <const> = NativeShop.Search
local State <const> = NativeShop.State
local Styles <const> = NativeShop.Styles

local Sort = {}
NativeShop.Sort = Sort

-- The id of the row; ids of the menu's own items never start with "__"
Sort.ROW_ID = "__sort"

--- Gets a menu's sort options: its sort table, nil when the menu has no sort.
---@param menu table The menu.
---@return table? options
function Sort.GetOptions(menu)
    return Choices.GetOptions(menu, "sort")
end

--- Checks whether a menu shows its sort: it has one, and its scene has a list that
--- is not a grid. A lazy list's count and item functions do the sorting.
---@param menu table The menu.
---@return boolean
function Sort.IsShown(menu)
    if not Sort.GetOptions(menu) then return false end
    return Scenes.HasPlainList(menu)
end

--- Warns when a menu has a sort it cannot show.
---@param menu table The menu.
function Sort.Lint(menu)
    if not Sort.GetOptions(menu) or Sort.IsShown(menu) then return end

    Util.DebugWarn(menu.owner, ("A sort cannot show on scene '%s'. Not showing it."):format(menu.values.scene or "menu"), Util.GetWhere(menu.key, nil, "sort"))
end

--- Gets one of a menu's sort choices by its id.
---@param menu table The menu.
---@param id any The choice's id.
---@return table? choice
---@return integer? index Its place in the sort's options.
local function getChoice(menu, id)
    return Choices.Find(menu, "sort", id)
end

--- Gets what a menu is sorted by now, leaving out a choice the menu no longer has.
---@param menu table The menu.
---@return table? order { id, descending }; nil for the menu's own order, or
--- Relevance.
function Sort.GetOrder(menu)
    local order = menu.sortOrder
    if order and getChoice(menu, order.id) then return order end
    return nil
end

--- Checks whether a menu's first sort choice is Relevance: it searches, something
--- is searched, and its search puts the best matches first.
---@param menu table The menu.
---@return boolean
local function isRelevance(menu)
    if not Search.IsShown(menu) or menu.searchText == nil then return false end

    local search = Search.GetOptions(menu)
    return search.filter ~= false and search.rank ~= false
end

--- Gets what the menu sorts, as its texts name it: its sort name, its search name,
--- else "items".
---@param menu table The menu.
---@return any name A text.
local function getName(menu)
    local options = Sort.GetOptions(menu) or {}
    local search = Search.GetOptions(menu) or {}
    return options.name or search.name or Util.GetText("search.items")
end

--- Gets the label of a choice's direction: its own directions text, else Ascending
--- or Descending.
---@param choice table The choice.
---@param descending boolean
---@return any label A text.
local function getDirectionLabel(choice, descending)
    local directions = type(choice.directions) == "table" and choice.directions or {}
    if descending then return directions[2] or Util.GetText("sort.descending") end
    return directions[1] or Util.GetText("sort.ascending")
end

--- Gets the Sort row of a menu, made once and written again with current texts.
--- It is a stepper on short rows, and shows its choice as text on tall ones.
---@param menu table The menu.
---@return table item
function Sort.GetRow(menu)
    local options = Sort.GetOptions(menu) or {}
    local order = Sort.GetOrder(menu)
    local name = getName(menu)
    local relevance = isRelevance(menu)
    local labels = { Util.GetText(relevance and "sort.relevance" or "sort.standard") }
    for _, choice in ipairs(options.options) do
        labels[#labels + 1] = choice.label
    end

    local choice, index = getChoice(menu, order and order.id)
    local value = index and index + 1 or 1
    local prompts = { adjust = Util.GetGameText("IB_ADJUST") }
    if order then
        prompts.select = options.prompt or Util.GetText("sort.direction")
        prompts.option = Util.GetText("sort.clear")
    end

    local description = options.description
    local tooltip = options.tooltip
    if order then
        local direction = getDirectionLabel(choice, order.descending)
        if description == nil then
            description = choice.description or Util.GetText("sort.active", {
                name = name,
                sort = choice.label,
                order = direction,
            })
        end

        tooltip = tooltip or direction
    elseif description == nil then
        description = relevance and Util.GetText("sort.relevanceDescription", { name = name, search = menu.searchText }) or Util.GetText("sort.description", { name = name })
    end

    menu.sortItem = menu.sortItem or { id = Sort.ROW_ID, coreRow = "sort" }
    local values = {
        label = options.label or Util.GetText("sort.label"),
        description = description,
        tooltip = tooltip or Util.GetText("sort.tooltip", { name = name }),
        prompts = prompts,
    }

    -- Tall rows have no stepper, so they show the choice as their text
    local style = State.GetStyle(menu, { values = {} })
    if Styles.Get(style).height == "tall" then
        values.style = style
        values.text = labels[value]
    else
        values.options = labels
        values.value = value
    end

    menu.sortItem.values = values
    return menu.sortItem
end

--- Gets a row's value for a sort choice: its sort table's, else the item key the
--- choice reads (Search.ReadKey), as a number or as text the way the search
--- compares it.
---@param item table The item.
---@param choice table The choice.
---@return any value Nil when the row has none.
local function getValue(item, choice)
    local values = type(item.values.sort) == "table" and item.values.sort or {}
    local value = values[Choices.GetId(choice)]
    if value == nil and choice.key then
        value = Search.ReadKey(item, choice.key)
    end

    if value == nil or type(value) == "number" then return value end
    if type(value) == "boolean" then return value and 1 or 0 end
    return Search.GetComparable(value)
end

--- Puts results in the order a menu is sorted by: rows without a value last, ties
--- as they were. Does nothing in the menu's own order.
---@param menu table The menu.
---@param results table[] The results, { item, position } each, in the order they
--- are now.
---@return boolean sorted Whether they were sorted.
function Sort.Order(menu, results)
    local order = Sort.GetOrder(menu)
    if not order or Sort.GetOptions(menu).reorder == false then return false end

    local choice = getChoice(menu, order.id)
    for index, result in ipairs(results) do
        result.value = getValue(result.item, choice)
        result.rank = index
    end

    table.sort(results, function(first, second)
        local firstValue = first.value
        local secondValue = second.value
        if firstValue ~= nil and secondValue ~= nil and type(firstValue) == type(secondValue) and firstValue ~= secondValue then
            if order.descending then return firstValue > secondValue end
            return firstValue < secondValue
        end

        -- Put rows without a value last and numbers before texts, else keep them as they
        -- were
        if (firstValue == nil) ~= (secondValue == nil) then return firstValue ~= nil end
        if firstValue ~= nil and type(firstValue) ~= type(secondValue) then
            return type(firstValue) == "number"
        end
        return first.rank < second.rank
    end)

    return true
end

--- Sets what a menu is sorted by, and shows it when the menu is on screen. Runs
--- onSort and emits "sort" when it changed.
---@param menu table The menu.
---@param id any The choice's id; nil for the menu's own order, or Relevance.
---@param descending boolean? Whether it goes from high to low; the choice's
--- descending by default.
function Sort.Set(menu, id, descending)
    local choice = getChoice(menu, id)
    local order = nil
    if choice then
        if descending == nil then
            descending = choice.descending == true
        end

        order = { id = Choices.GetId(choice), descending = descending == true }
    end

    local current = Sort.GetOrder(menu)
    if (current and current.id) == (order and order.id) and (current and current.descending) == (order and order.descending) then
        return
    end

    menu.sortOrder = order
    NativeShop.Render.OnSort(menu)
end

--- Notes a search starting, changing or clearing: a search starts on Relevance,
--- keeping what the player sorted by before, and clearing it puts that back.
---@param menu table The menu.
---@param previous string? What was searched before.
function Sort.OnSearch(menu, previous)
    if not Sort.GetOptions(menu) then return end

    if menu.searchText then
        if previous == nil then
            menu.sortBefore = { order = menu.sortOrder }
        end

        menu.sortOrder = nil
    elseif menu.sortBefore then
        menu.sortOrder = menu.sortBefore.order
        menu.sortBefore = nil
    end
end

--- Forgets what a menu was sorted by, without telling anyone, as the player leaves
--- it.
---@param menu table The menu.
function Sort.Forget(menu)
    menu.sortOrder = nil
    menu.sortBefore = nil
end

--- Moves the Sort row's choice for left and right.
---@param menu table The menu.
---@param delta integer The direction, -1 or 1.
function Sort.Adjust(menu, delta)
    local options = Sort.GetOptions(menu)
    if not options or not delta or delta == 0 then return end

    local order = Sort.GetOrder(menu)
    local _, index = getChoice(menu, order and order.id)
    local value = Util.Wrap((index or 0) + 1 + (delta > 0 and 1 or -1), #options.options + 1)
    local choice = options.options[value - 1]
    Sort.Set(menu, choice and Choices.GetId(choice))
end

--- Presses a prompt on the Sort row: Select turns the order around, and Clear goes
--- back to the menu's own order, or Relevance.
---@param menu table The menu.
---@param name string The prompt name.
function Sort.Press(menu, name)
    local order = Sort.GetOrder(menu)
    if not order then return end

    if name == "option" then
        Sort.Set(menu, nil)
    elseif name == "select" then
        Sort.Set(menu, order.id, not order.descending)
    end
end
