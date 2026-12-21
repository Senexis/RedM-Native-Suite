-- Native Business API, loaded in any resource with:
--     client_script "@native-business/client/api.lua"
-- It defines the global NativeBusiness in that resource. Definitions are plain
-- tables, copied into the core; the board and menu objects only keep their id

if NativeBusiness and NativeBusiness.__api then return end

-- The core resource we talk to
local CORE <const> = "native-business"

NativeBusiness = { __api = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeBusiness] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeBusiness",
    namespace = NativeBusiness,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex

---@class Board
---@field id integer The board's id in the core.
local Board = {}

---@class TraderMenuHandle
---@field id integer The menu's id in the core.
local Menu = {}

local BoardMetatable <const> = { __index = createDynamicIndex(Board) }
local MenuMetatable <const> = { __index = createDynamicIndex(Menu) }

--- Shows a business's board, replacing the one on screen (this resource's or
--- another's).
---@param definition table business ("trader", "stewPot" or "moonshine") and its
--- keys.
---@return Board? board Nil when the definition isn't a table or names no known
--- business.
function NativeBusiness.Show(definition)
    local id = getCore():Show(definition)
    if not id then return nil end
    return setmetatable({ id = id }, BoardMetatable)
end

--- Hides the board this resource showed. Another resource's board stays.
---@return boolean hidden False when this resource has no board on screen.
function NativeBusiness.Hide()
    return getCore():Hide(nil)
end

--- Checks whether any board is on screen.
---@return boolean shown
function NativeBusiness.IsShown()
    return getCore():IsShown(nil)
end

--- Lists the moonshine flavor names, in a fixed order.
---@return string[] flavors The flavor names, for the flavor key.
function NativeBusiness.GetFlavors()
    return getCore():GetFlavors()
end

--- Merges keys into the board: keys left out stay, a bar merges its own keys, and
--- false sets a key back to its default.
---@param parts table Any of the board's business's keys.
---@return boolean ok False when this board was hidden or replaced.
function Board:Update(parts)
    return getCore():Update(self.id, parts)
end

--- Sets one key, or several with a table. Same as board:Set<Key>(value) and
--- board:Update(table).
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value; false sets it back to its default.
---@return boolean ok False when this board was hidden or replaced.
function Board:Set(key, value)
    if type(key) == "table" then return self:Update(key) end
    return self:Update({ [key] = value })
end

--- Gets a copy of one key as the board has it. Same as board:Get<Key>().
---@param key string The key, or "business".
---@return any value Nil for a key at its default, or a board off screen.
function Board:Get(key)
    return getCore():Get(self.id, key)
end

--- Merges keys into one bar.
---@param name string The bar's name, such as "goods" or "mash".
---@param bar table|false Its keys, or false to set it back to empty.
---@return boolean ok False when this board was hidden or replaced.
function Board:SetBar(name, bar)
    return self:Update({ [name] = bar })
end

--- Hides the board.
---@return boolean ok False when it was already hidden or replaced.
function Board:Hide()
    return getCore():Hide(self.id)
end

--- Checks whether this board is the one on screen.
---@return boolean shown
function Board:IsShown()
    return getCore():IsShown(self.id)
end

--- Opens the trader's menu, the game's butcher table side menu. Fails with
--- "busy" while any trader menu, or the game's own, is open.
---@param definition table The menu's parts, such as materials and delivery.
---@param options table? interrupts (a table of checks, or false for none) and
--- the callbacks onAction, onFocus, onDistance and onClose.
---@return TraderMenuHandle? menu Nil when it doesn't open.
---@return string? reason Why it didn't open: "busy", "disabled", "bad menu",
--- "error", "stopped" or an interrupt's name such as "mounted".
function NativeBusiness.OpenTrader(definition, options)
    if not isRunning() then return nil, "stopped" end

    options = type(options) == "table" and options or {}
    local callbacks = {}
    for _, name in ipairs({ "onAction", "onFocus", "onDistance", "onClose" }) do
        if type(options[name]) == "function" then
            callbacks[name] = options[name]
        end
    end

    local result = getCore():OpenTrader(definition, { interrupts = options.interrupts }, callbacks)
    if type(result) ~= "table" then return nil, "error" end
    if not result.ok then return nil, result.err end

    return setmetatable({ id = result.id }, MenuMetatable), nil
end

--- Closes the trader menu this resource opened. Another resource's menu stays.
---@return boolean closing False when this resource has no menu open.
function NativeBusiness.CloseTrader()
    if not isRunning() then return false end
    return getCore():CloseTrader(nil) == true
end

--- Checks whether a trader menu is open, whichever resource opened it.
---@return boolean open
function NativeBusiness.IsTraderOpen()
    if not isRunning() then return false end
    return getCore():IsTraderOpen(nil) == true
end

--- Merges keys into the menu: a part merges its own keys, and false sets a key back
--- to its default.
---@param parts table Any of the menu's keys.
---@return boolean ok False when this menu closed.
function Menu:Update(parts)
    return getCore():UpdateTrader(self.id, parts)
end

--- Sets one key, or several with a table. Same as menu:Set<Key>(value) and
--- menu:Update(table).
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value; false sets it back to its default.
---@return boolean ok False when this menu closed.
function Menu:Set(key, value)
    if type(key) == "table" then return self:Update(key) end
    return self:Update({ [key] = value })
end

--- Gets a copy of one key as the menu has it. Same as menu:Get<Key>().
---@param key string The key.
---@return any value Nil for a key left at its default, or a menu that closed.
function Menu:Get(key)
    return getCore():GetTrader(self.id, key)
end

--- Closes the menu, with its close animation.
---@return boolean closing False when it already closed.
function Menu:Close()
    return getCore():CloseTrader(self.id)
end

--- Checks whether this menu is still open.
---@return boolean open
function Menu:IsOpen()
    return getCore():IsTraderOpen(self.id)
end

--- Gets the row the player is on: "materials", "production" or "goods".
---@return string? row Nil once the menu closed.
function Menu:GetFocus()
    return getCore():GetTraderFocus(self.id)
end
