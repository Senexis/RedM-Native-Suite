-- The book's four layers, as the game keeps them: two sheets, each a spread of a
-- left and a right page. Layer 0 is the top sheet's left page, 1 its right page,
-- 2 and 3 the bottom sheet's.
-- The layer is the page's index in DynamicCatalogItemsArray, a list in which
-- removing an index moves the pages after it down, so a sheet is only removed
-- right before it is inserted again, as the game does.
-- A turn shifts the spread it turns to into one sheet, and once the page has
-- turned over the other sheet is mirrored, so at rest both sheets show the same
-- spread

local Bind <const> = NativeLib.Bind
local Databinding <const> = NativeLib.Natives.Databinding
local Util <const> = NativeLib.Util
local Pages <const> = NativeCatalog.Pages

---@class Sheets
---@field layers table<integer, integer> The page number each layer (0 to 3) shows.
local Sheets = {
    layers = {},
}
NativeCatalog.Sheets = Sheets

--- Gets the layers of a sheet.
---@param top boolean Whether it is the top sheet, else the bottom one.
---@return integer left The left page's layer.
---@return integer right The right page's layer.
local function getLayers(top)
    if top then return 0, 1 end
    return 2, 3
end

--- Clears the page list for a book that is opening.
function Sheets.Reset()
    Sheets.layers = {}
    Bind.ClearList(Pages.LIST)
end

--- Empties one layer, when it shows a page.
---@param layer integer The layer, 0 to 3.
local function removeLayer(layer)
    if Sheets.layers[layer] == nil then return end

    local list = Bind.GetContainer(Pages.LIST)
    Databinding.RemoveUiItemFromListByIndex(list, layer)
    Sheets.layers[layer] = nil
end

--- Shows a page at a layer, under its template. A page that shows nothing leaves
--- the layer empty.
---@param catalog table The open catalog.
---@param layer integer The layer, 0 to 3.
---@param number integer The page number.
local function insertLayer(catalog, layer, number)
    local template = Pages.GetTemplate(catalog, number)
    if not template then return end

    Sheets.layers[layer] = number

    local path = Pages.GetPath(number, layer >= 2)
    Bind.GetContainer(path)
    Databinding.InsertUiItemToListFromPathStringAlias(Bind.GetContainer(Pages.LIST), layer, template, "ScriptDatastoreRoot." .. path)

    Util.Trace(("Page %d shown at layer %d."):format(number, layer), {
        { "Template", template },
    })
end

--- Checks whether a page is shown on any layer.
---@param number integer The page number.
---@return boolean
local function isShown(number)
    for _, page in pairs(Sheets.layers) do
        if page == number then return true end
    end

    return false
end

--- Puts a spread on one sheet: writes both pages, then replaces the sheet's layers
--- (right first, then left, as the game does) when relayout is set.
---@param catalog table The open catalog.
---@param page integer Any page of the spread.
---@param top boolean The top sheet, else the bottom one.
---@param focus table? The { page, slot } to mark selected.
---@param relayout boolean? False writes the pages without touching the layers.
function Sheets.Shift(catalog, page, top, focus, relayout)
    local left = page - page % 2
    local leftLayer, rightLayer = getLayers(top)
    for number = left, left + 1 do
        Pages.Write(catalog, number, focus and focus.page == number and focus.slot or nil)
    end

    if relayout == false then return end

    removeLayer(rightLayer)
    removeLayer(leftLayer)
    insertLayer(catalog, leftLayer, left)
    insertLayer(catalog, rightLayer, left + 1)
end

--- Drops the entries of pages no layer shows any more, once a turn is done.
---@param catalog table The open catalog.
---@param pages integer[] The pages the turn took off the book.
function Sheets.Prune(catalog, pages)
    for _, number in ipairs(pages) do
        if not isShown(number) then
            Pages.Release(catalog, number)
        end
    end
end

--- Gets the page a layer shows.
---@param layer integer The layer, 0 to 3.
---@return integer? number The page number, or nil for an empty layer.
function Sheets.GetPage(layer)
    return Sheets.layers[layer]
end

--- Empties every layer and drops every page entry.
---@param catalog table? The catalog whose page entries to drop.
function Sheets.Clear(catalog)
    for layer = 3, 0, -1 do
        local number = Sheets.layers[layer]
        removeLayer(layer)
        if catalog and number and not isShown(number) then
            Pages.Release(catalog, number)
        end
    end
end
