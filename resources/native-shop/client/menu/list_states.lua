-- The rows a list shows in place of its items: Loading while the menu's items
-- builder waits, and Empty (No Results while searched or filtered) when it has no
-- rows. Both are core rows kept on the menu, never part of its items, and go
-- under the Search, Filter and Sort rows; grids and lazy lists show neither
--
-- A menu with no rows does not open (nav.lua), so Empty only shows on a menu that
-- empties while open

local Util <const> = NativeLib.Util
local Scenes <const> = NativeShop.Scenes
local Search <const> = NativeShop.Search
local Filter <const> = NativeShop.Filter

local ListStates = {}
NativeShop.ListStates = ListStates

-- The ids of the two rows; ids of the menu's own items never start with "__"
ListStates.LOADING_ID = "__loading"
ListStates.EMPTY_ID = "__empty"

--- Checks whether a menu's list can show Loading and Empty: a list scene that is
--- not a grid, on a menu that is not lazy.
---@param menu table The menu.
---@return boolean
local function isShown(menu)
    return Scenes.HasPlainList(menu) and not menu.lazy
end

--- Gets the Loading row of a menu, made once and written again with its texts now.
---@param menu table The menu.
---@return table item
function ListStates.GetLoadingRow(menu)
    local options = menu.values.loading or {}
    menu.loadingItem = menu.loadingItem or { id = ListStates.LOADING_ID, coreRow = "loading" }
    menu.loadingItem.values = {
        label = options.label or Util.GetGameText("UI_SCF_PENDING_MESSAGE"),
        description = options.description or Util.GetText("lists.loading.description"),
        tooltip = options.tooltip or Util.GetText("lists.loading.tooltip"),
        enabled = false,
    }

    return menu.loadingItem
end

--- Gets the Empty row of a menu, made once and written again with its texts now:
--- the menu's empty texts, or No Results while it is searched or filtered.
---@param menu table The menu.
---@param searched boolean Whether the menu is searched or filtered.
---@return table item
function ListStates.GetEmptyRow(menu, searched)
    local values
    if searched then
        values = Search.GetNoResultsValues(menu)
    else
        local options = menu.values.empty or {}
        values = {
            label = options.label or Util.GetText("lists.empty.label"),
            description = options.description or Util.GetText("lists.empty.description"),
            tooltip = options.tooltip or Util.GetText("lists.empty.tooltip"),
        }
    end

    values.enabled = false
    menu.emptyItem = menu.emptyItem or { id = ListStates.EMPTY_ID, coreRow = "empty" }
    menu.emptyItem.values = values

    return menu.emptyItem
end

--- Gets the row a list shows in place of its items, if any: Loading while the
--- menu's builder waits, else Empty when no row counts as a result.
---@param menu table The menu.
---@param results integer How many of the list's rows count as results.
---@return table? item
function ListStates.GetRow(menu, results)
    if not isShown(menu) then return nil end
    if menu.loading then return ListStates.GetLoadingRow(menu) end
    if results > 0 then return nil end

    local searched = Search.IsShown(menu) and menu.searchText ~= nil
    local filtered = Filter.IsShown(menu) and Filter.GetChoice(menu) ~= nil
    return ListStates.GetEmptyRow(menu, searched or filtered)
end
