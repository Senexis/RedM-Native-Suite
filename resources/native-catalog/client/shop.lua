-- The shop menus a catalog's items open, through native-shop's exports: the menu
-- an item `opens`, which opens once the book has closed, and an item's `customize`
-- menu, which opens over the counter's book. Both need native-shop to run; without
-- it they do nothing

local Util <const> = NativeLib.Util

---@class Shop
local Shop = {}
NativeCatalog.Shop = Shop

--- Gets native-shop's exports.
---@return table exports
local function getShop()
    return exports[Util.SHOP]
end

--- Gets the full key of a menu a catalog item names: a key ("resource:id") as it
--- is, an id as one of the catalog owner's menus.
---@param owner string The catalog's resource.
---@param ref any A menu's key or id.
---@return string? key Nil when ref is no string.
function Shop.GetMenuKey(owner, ref)
    if type(ref) ~= "string" then return nil end
    if ref:find(":", 1, true) then return ref end
    return owner .. ":" .. ref
end

--- Checks whether native-shop runs and has a menu.
---@param key string? The menu's full key.
---@return boolean
function Shop.HasMenu(key)
    if not key or not Util.IsShopRunning() then return false end

    local ok, found = pcall(function()
        return getShop():HasMenu(key)
    end)
    return ok and found == true
end

--- Opens a shop menu for the book.
---@param key string The menu's full key.
---@param options table { context, overBook }: overBook opens it over the open
--- book.
---@param onClose fun(reason: string, held: boolean)? Called once the menu has
--- closed.
---@param onFocus fun(menu: table, focused: table?)? Called for each focus in the
--- menu, with { key, cameraPage, items } and the focused row ({ component,
--- equipped, cameraPage } each).
---@return boolean ok Whether the menu opens.
---@return string? reason Why not.
function Shop.OpenMenu(key, options, onClose, onFocus)
    if not Util.IsShopRunning() then return false, "native-shop is not running" end

    local ok, result = pcall(function()
        return getShop():OpenForCatalog(key, options, onClose, onFocus)
    end)
    if not ok then return false, tostring(result) end
    if type(result) ~= "table" then return false, "no answer" end
    return result.ok == true, result.err
end

--- Closes the open shop menu, as a script close.
function Shop.Close()
    if not Util.IsShopRunning() then return end

    pcall(function()
        getShop():Close()
    end)
end
