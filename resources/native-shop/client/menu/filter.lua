-- The filter a menu gets with its filter key: a core Filter row that steps through
-- which rows to show, with All first. A choice shows the rows that name it on
-- their filter key, or whose key it reads holds a value. A new search keeps it

local Util <const> = NativeLib.Util
local Choices <const> = NativeShop.Choices
local Scenes <const> = NativeShop.Scenes
local Search <const> = NativeShop.Search
local State <const> = NativeShop.State
local Styles <const> = NativeShop.Styles

local Filter = {}
NativeShop.Filter = Filter

-- The id of the row; ids of the menu's own items never start with "__"
Filter.ROW_ID = "__filter"

--- Gets a menu's filter options: its filter table, nil when the menu has no filter.
---@param menu table The menu.
---@return table? options
function Filter.GetOptions(menu)
    return Choices.GetOptions(menu, "filter")
end

--- Checks whether a menu shows its filter: it has one, and its scene has a list
--- that is not a grid. A lazy list's count and item functions do the filtering.
---@param menu table The menu.
---@return boolean
function Filter.IsShown(menu)
    if not Filter.GetOptions(menu) then return false end
    return Scenes.HasPlainList(menu)
end

--- Warns when a menu has a filter it cannot show.
---@param menu table The menu.
function Filter.Lint(menu)
    if not Filter.GetOptions(menu) or Filter.IsShown(menu) then return end

    Util.DebugWarn(menu.owner, ("A filter cannot show on scene '%s'. Not showing it."):format(menu.values.scene or "menu"), Util.GetWhere(menu.key, nil, "filter"))
end

--- Gets one of a menu's filter choices by its id.
---@param menu table The menu.
---@param id any The choice's id.
---@return table? choice
---@return integer? index Its place in the filter's options.
local function getChoice(menu, id)
    return Choices.Find(menu, "filter", id)
end

--- Gets the choice a menu is filtered by now, leaving out a choice the menu no
--- longer has.
---@param menu table The menu.
---@return table? choice Nil while it shows all its rows.
function Filter.GetChoice(menu)
    return (getChoice(menu, menu.filterChoice))
end

--- Checks whether an item shows under a filter choice: it names the choice on its
--- filter key, or the item key the choice reads holds the choice's value (any value
--- but false without one). Rows with filter = false show under every choice.
---@param item table The item.
---@param choice table The choice.
---@return boolean
function Filter.Matches(item, choice)
    local named = item.values.filter
    if named == false then return true end

    local id = Choices.GetId(choice)
    if type(named) == "table" then
        for _, value in ipairs(named) do
            if value == id then return true end
        end
    elseif named ~= nil and named == id then
        return true
    end

    if choice.key == nil then return false end

    -- Read the row's own key, the way the search and the sort read it
    local value = Search.ReadKey(item, choice.key)
    if choice.value == nil then return value ~= nil and value ~= false end
    if value == choice.value then return true end
    if value == nil or type(value) == "number" or type(value) == "boolean" then return false end
    return type(choice.value) ~= "number" and type(choice.value) ~= "boolean" and Search.GetComparable(value) == Search.GetComparable(choice.value)
end

--- Checks whether a menu leaves out the rows its filter does not show: something is
--- chosen, and the menu does not filter its rows itself (hide = false).
---@param menu table The menu.
---@return table? choice The choice it filters by, nil when it leaves no row out.
function Filter.GetHiding(menu)
    if not Filter.IsShown(menu) then return nil end

    local choice = Filter.GetChoice(menu)
    if not choice or Filter.GetOptions(menu).hide == false then return nil end
    return choice
end

--- Gets what the menu filters, as its texts name it: its filter name, its search
--- name, its sort name, else "items".
---@param menu table The menu.
---@return any name A text.
function Filter.GetName(menu)
    local options = Filter.GetOptions(menu) or {}
    local search = Search.GetOptions(menu) or {}
    local sort = NativeShop.Sort.GetOptions(menu) or {}
    return options.name or search.name or sort.name or Util.GetText("search.items")
end

--- Gets the Filter row of a menu, made once and rewritten with its current texts.
--- It is a stepper on short rows, and shows its choice as text on tall ones.
---@param menu table The menu.
---@return table item
function Filter.GetRow(menu)
    local options = Filter.GetOptions(menu) or {}
    local choice, index = getChoice(menu, menu.filterChoice)
    local name = Filter.GetName(menu)

    local labels = { options.all or Util.GetGameText("FILTER_ALL") }
    for _, entry in ipairs(options.options) do
        labels[#labels + 1] = entry.label
    end

    local value = index and index + 1 or 1

    local prompts = { adjust = Util.GetGameText("IB_ADJUST") }
    if choice then
        prompts.option = Util.GetText("filter.clear")
    end

    local description = options.description
    if description == nil and choice then
        description = choice.description or Util.GetText("filter.active", {
            name = name,
            filter = choice.label,
        })
    elseif description == nil then
        description = Util.GetText("filter.description", { name = name })
    end

    menu.filterItem = menu.filterItem or { id = Filter.ROW_ID, coreRow = "filter" }
    local values = {
        label = options.label or Util.GetText("filter.label"),
        description = description,
        tooltip = options.tooltip or Util.GetText("filter.tooltip", { name = name }),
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

    menu.filterItem.values = values
    return menu.filterItem
end

--- Sets what a menu is filtered by, and shows it when the menu is on screen. Runs
--- onFilter and emits "filter" when it changed.
---@param menu table The menu.
---@param id any The choice's id; nil to show every row.
function Filter.Set(menu, id)
    local choice = getChoice(menu, id)
    local current = Filter.GetChoice(menu)
    if current == choice then return end

    menu.filterChoice = choice and Choices.GetId(choice)
    NativeShop.Render.OnFilter(menu)
end

--- Forgets what a menu was filtered by, without telling anyone, as the player
--- leaves it.
---@param menu table The menu.
function Filter.Forget(menu)
    menu.filterChoice = nil
end

--- Moves the Filter row's choice for left and right.
---@param menu table The menu.
---@param delta integer The direction, -1 or 1.
function Filter.Adjust(menu, delta)
    local options = Filter.GetOptions(menu)
    if not options or not delta or delta == 0 then return end

    local _, index = getChoice(menu, menu.filterChoice)
    local value = Util.Wrap((index or 0) + 1 + (delta > 0 and 1 or -1), #options.options + 1)
    local choice = options.options[value - 1]
    Filter.Set(menu, choice and Choices.GetId(choice))
end

--- Presses a prompt on the Filter row: Clear shows every row again.
---@param menu table The menu.
---@param name string The prompt name.
function Filter.Press(menu, name)
    if name == "option" then
        Filter.Set(menu, nil)
    end
end
