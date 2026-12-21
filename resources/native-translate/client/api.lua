-- Native Translate API, loaded in any resource with:
--     client_script "@native-translate/client/api.lua"
-- It defines the global NativeTranslate in that resource. Every call goes to the
-- native-translate resource, which keeps the one overlay on screen

if NativeTranslate and NativeTranslate.__api then return end

-- The core resource we talk to
local CORE <const> = "native-translate"

NativeTranslate = { __api = true }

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

        error(("[NativeTranslate] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeTranslate",
    namespace = NativeTranslate,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex

---@class TranslatePage
---@field id integer The page's id in the core.
local Page = {}

local PageMetatable <const> = { __index = createDynamicIndex(Page) }

--- Marks a text the game already has, by its text key or hash, for a row's text. It
--- shows in the game's language.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text.
function NativeTranslate.GetGameText(key)
    return { __nativeGameText = key }
end

--- Opens the translation overlay on a page of text, over the game. One page
--- shows at a time, whichever resource opened it.
---@param page table `layout` ("generic" by default) and that layout's keys:
--- `rows`, or `heading`, `subheadings` and `body` (or `articles` and `article`)
--- for a newspaper, or `deck` for a minigame page.
---@param options table? `interrupts` (a table over the resource's interrupts,
--- or false for none) and `onClose` (gets { reason, shown }).
---@return TranslatePage|false page The page's handle, or false.
---@return string? reason Why it didn't open: "busy", "disabled", "bad page",
--- "error", "stopped" or an interrupt's name.
function NativeTranslate.Open(page, options)
    if not isRunning() then return false, "stopped" end

    options = type(options) == "table" and options or {}
    local onClose = type(options.onClose) == "function" and options.onClose or nil
    local result = getCore():Open(page, { interrupts = options.interrupts }, onClose)
    if type(result) ~= "table" then return false, "error" end

    if result.ok ~= true then return false, result.err end
    return setmetatable({ id = result.id }, PageMetatable), nil
end

--- Sets one key of the open page, or several with a table, and writes it again.
--- Same as `page:Set<Key>(value)` and `page:Update(table)`.
---@param key string|table A key the page's layout takes, or a table of them.
---@param value any Its new value; each replaces the page's.
---@return boolean ok False when the page closed.
function Page:Set(key, value)
    if not isRunning() then return false end
    local patch = type(key) == "table" and key or { [key] = value == nil and false or value }
    return getCore():Update(self.id, patch) == true
end

--- Sets several keys at once, as page:Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok False when the page closed.
function Page:Update(patch)
    return self:Set(type(patch) == "table" and patch or {})
end

--- Gets one key of the page as it was set. Same as `page:Get<Key>()`.
---@param key string `layout`, `rows`, `heading`, `subheadings`, `body`,
--- `articles`, `article` (the newspaper article on show) or `deck`.
---@return any value Nil once the page closed.
function Page:Get(key)
    if not isRunning() then return nil end
    return getCore():Get(self.id, key)
end

--- Closes the page, with the overlay's close animation.
---@return boolean closing False when it already closed.
function Page:Close()
    if not isRunning() then return false end
    return getCore():Close(self.id) == true
end

--- Checks whether this page is still open.
---@return boolean open
function Page:IsOpen()
    if not isRunning() then return false end
    return getCore():IsOpen(self.id) == true
end

--- Closes the page this resource opened, with the overlay's close animation.
--- Another resource's page stays.
---@return boolean closing False when this resource has no page open.
function NativeTranslate.Close()
    if not isRunning() then return false end
    return getCore():Close(nil) == true
end

--- Checks whether a translation overlay page is open, whichever resource opened it.
---@return boolean open
function NativeTranslate.IsOpen()
    if not isRunning() then return false end
    return getCore():IsOpen(nil) == true
end
