-- Native Ledger API, loaded in any resource with:
--     client_script "@native-ledger/client/api.lua"
-- It defines the global NativeLedger in that resource. The ledger is the game's
-- camp ledger book, laid on a table and read with the game's camera. It shows two
-- pages at a time; each page (NativeLedger.GetPage(1), (2), ...) holds parts laid
-- over each other, each shown by its own visible key: contributions (a title,
-- carried balance, 12 rows and a total), upgrades (a title, subtitle, sketch, 4
-- upgrades and a restock line of 4 prices) and a top and bottom half (a title,
-- notes, sketch and price each). Every part, row, upgrade and price is a handle
-- with a setter for each property. The player turns pages, points at prices and
-- picks one: each is an event with its handle. native-ledger decides nothing:
-- what the pages say and what a pick does are the resource's own, as
-- example-ledger shows with a camp ledger. When native-ledger restarts,
-- we give it the keys we set again

if NativeLedger and NativeLedger.__api then return end

-- The resource we talk to
local CORE <const> = "native-ledger"

-- How many rows a contributions page has, and how many upgrades and restock
-- prices an upgrades page has
local ROW_COUNT <const> = 12
local UPGRADE_COUNT <const> = 4

-- The events: "start", which this API raises when native-ledger starts again
local EVENTS <const> = { start = true }

NativeLedger = { __api = true }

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

        error(("[NativeLedger] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeLedger",
    namespace = NativeLedger,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch: `row:Update({ price =
--- NativeLedger.unset })`. A nil in a patch leaves the key as it is;
--- handle:Set(key, nil) clears it too.
NativeLedger.unset = { __nativeLedgerUnset = true }

--- How many rows a contributions page has.
NativeLedger.ROW_COUNT = ROW_COUNT

--- How many upgrades, and restock prices, an upgrades page has.
NativeLedger.UPGRADE_COUNT = UPGRADE_COUNT

-- The keys we set, by handle id, and the handles made so far
local handleKeys = {}
local handles = {}

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    unknownMessage = 'The only event is "start". Not listening.',
})

-- ===================================================================
-- Handles
-- ===================================================================

-- The methods every handle has, and those of the parts that hold others
local Handle = {}
local Contributions = setmetatable({}, { __index = Handle })
local Upgrades = setmetatable({}, { __index = Handle })

-- The metatable of each kind of handle
local METATABLES <const> = {
    handle = { __index = createDynamicIndex(Handle) },
    contributions = { __index = createDynamicIndex(Contributions) },
    upgrades = { __index = createDynamicIndex(Upgrades) },
}

--- Gets the handle for an id, making it once.
---@param id string The handle's id.
---@param kind string? "contributions", "upgrades" or nil for a plain handle.
---@return table handle
local function getHandle(id, kind)
    if not handles[id] then
        handles[id] = setmetatable({
            __nativeLedgerHandle = true,
            id = id,
        }, METATABLES[kind or "handle"])
    end

    return handles[id]
end

--- Gets the handle for an id the core sent, as an event carries it.
---@param id string? The handle's id.
---@return table? handle
local function getEventHandle(id)
    if type(id) ~= "string" then return nil end
    return getHandle(id)
end

--- Sets one key of the handle, or several from a table. Same as
--- handle:Set<Key>(value); nil gives the key back to its default, and the last
--- resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the key or value was refused (a warning prints).
function Handle:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end

    local details = { { "Handle", self.id }, { "Key", tostring(key) } }
    if not setIfRunning("SetKey", details, self.id, key, value) then return false end

    handleKeys[self.id] = handleKeys[self.id] or {}
    handleKeys[self.id][key] = value
    return true
end

--- Changes several keys of the handle at once. NativeLedger.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when any key or value was refused.
function Handle:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the handle as it shows, whichever resource set it. Same as
--- handle:Get<Key>().
---@param key string The key.
---@return any value The key's value; nil for a key the handle doesn't have.
function Handle:Get(key)
    if not isRunning() then return (handleKeys[self.id] or {})[key] end
    return getCore():GetKey(self.id, key)
end

--- Gets one of the contributions page's rows.
---@param row integer 1 to 12, from the top.
---@return table? row Nil for another number.
function Contributions:GetRow(row)
    if math.type(row) ~= "integer" or row < 1 or row > ROW_COUNT then return nil end
    return getHandle(("%s.row%d"):format(self.id, row))
end

--- Gets one of the upgrades page's upgrades.
---@param number integer 1 to 4, from the top.
---@return table? upgrade Nil for another number.
function Upgrades:GetUpgrade(number)
    if math.type(number) ~= "integer" or number < 1 or number > UPGRADE_COUNT then return nil end
    return getHandle(("%s.upgrade%d"):format(self.id, number))
end

--- Gets one of the restock line's prices.
---@param number integer 1 to 4, from the left.
---@return table? restock Nil for another number.
function Upgrades:GetRestock(number)
    if math.type(number) ~= "integer" or number < 1 or number > UPGRADE_COUNT then return nil end
    return getHandle(("%s.restock%d"):format(self.id, number))
end

-- ===================================================================
-- The Book & its Pages
-- ===================================================================

local Page = {}
local PageMetatable <const> = { __index = Page }
local pages = {}

--- Gets the page's contributions part: a title, the balance carried over, 12 rows
--- and a total.
---@return table contributions The part's handle.
function Page:GetContributions()
    return getHandle(("page%d.contributions"):format(self.number), "contributions")
end

--- Gets the page's upgrades part: a title, subtitle, sketch, 4 upgrades and a
--- restock line.
---@return table upgrades The part's handle.
function Page:GetUpgrades()
    return getHandle(("page%d.upgrades"):format(self.number), "upgrades")
end

--- Gets one of the page's halves: a title, notes, a sketch and a price.
---@param half string "top" or "bottom".
---@return table? half Nil for another half.
function Page:GetHalf(half)
    if half ~= "top" and half ~= "bottom" then return nil end
    return getHandle(("page%d.%s"):format(self.number, half))
end

--- Gets the book's own handle: pages (how many it has), campMoney and campLevel.
---@return table book The book's handle.
function NativeLedger.GetBook()
    return getHandle("book")
end

--- Gets a page of the book. Odd pages lie on the left, even pages on the right.
---@param number integer 1 or more.
---@return table? page Nil for another number.
function NativeLedger.GetPage(number)
    if math.type(number) ~= "integer" or number < 1 then return nil end

    pages[number] = pages[number] or setmetatable({ number = number }, PageMetatable)
    return pages[number]
end

-- ===================================================================
-- Opening & Closing
-- ===================================================================

--- Wraps one of the owner's callbacks, so its event carries handles.
---@param callback any The owner's function, or nil.
---@return function? wrapped
local function wrap(callback)
    if type(callback) ~= "function" then return nil end

    return function(event)
        event.handle = getEventHandle(event.id)
        event.id = nil
        callback(event)
    end
end

--- Opens the ledger: lays the book at a place for the player to walk up to and
--- read. One book shows at a time, so this fails with "busy" while one is open.
---@param options table coords (a vector3, where the book lies), heading (in
--- degrees; 0 by default), page (the page to open at; 1 by default),
--- interrupts (a table of checks, or false for none) and the callbacks onSelect,
--- onFocus, onTurn and onClose.
---@return boolean ok Whether the ledger opens.
---@return string? reason Why it didn't open: "busy", "disabled", "bad place",
--- "stopped", "error" or an interrupt's name such as "dead".
function NativeLedger.Open(options)
    if not isRunning() then return false, "stopped" end

    options = type(options) == "table" and options or {}
    local settings = {
        coords = options.coords,
        heading = options.heading,
        page = options.page,
        interrupts = options.interrupts,
    }
    local onClose = type(options.onClose) == "function" and options.onClose or nil
    local result = getCore():Open(settings, onClose, wrap(options.onSelect), wrap(options.onFocus), options.onTurn)
    if type(result) ~= "table" then return false, "error" end

    if result.ok ~= true then return false, result.err end
    return true, nil
end

--- Closes the ledger this resource opened, with its close anim. Another
--- resource's ledger stays.
---@return boolean closing False when this resource has no ledger open.
function NativeLedger.Close()
    if not isRunning() then return false end
    return getCore():Close() == true
end

--- Checks whether the ledger is open, whichever resource opened it.
---@return boolean open
function NativeLedger.IsOpen()
    if not isRunning() then return false end
    return getCore():IsOpen() == true
end

--- Gets the price the player points at on the open ledger.
---@return table? handle The upgrade, restock price or half; nil for none.
function NativeLedger.GetFocus()
    if not isRunning() then return nil end
    return getEventHandle(getCore():GetFocus())
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "start" (native-ledger started again; this API gives it
--- the keys we set again first).
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativeLedger.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-ledger and gives it the keys we set. A late start event
--- (as when the player joins) finds us registered and changes nothing.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(nil, function()
        for id, keys in pairs(handleKeys) do
            for key, value in pairs(keys) do
                getCore():SetKey(id, key, value)
            end
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    listeners.RunAfter("start", {}, false, "A start handler")
end)

register()
