-- Native Hub client API, loaded in any resource with:
--     client_script "@native-hub/client/api.lua"
-- It defines the global NativeHub in that resource. The hub page shows the
-- rewards tile and the first coupons' pictures; the coupons page lists every
-- coupon with its card. The tile and each coupon are handles with a setter for
-- every field the game's UI reads. Holding a coupon's prompt arrives as a "use"
-- event with the coupon, and changes nothing until a handler sets its keys. Call
-- Open from a thread: it waits for the pages' pictures

if NativeHub and NativeHub.__clientApi then return end

-- The resource we talk to
local CORE <const> = "native-hub"

-- The events: the pages', and "start", which this API raises when native-hub
-- starts again
local EVENTS <const> = {
    open = true,
    close = true,
    focus = true,
    use = true,
    start = true,
}

NativeHub = { __clientApi = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: the load guard
        -- reports that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeHub] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeHub",
    namespace = NativeHub,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setKey <const> = helpers.SetThroughCore
local registerWithCore <const> = helpers.Register

-- Our event listeners; "start" is raised here, not by native-hub
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    localEvents = { start = true },
    listening = "name",
    unknownMessage = "The hub has no event by this name. Not listening.",
})

--- The value that clears a key in Update, as in
--- `coupon:Update({ locked = NativeHub.unset })`. A coupon's key is set to
--- false; the tile refuses it.
NativeHub.unset = { __nativeHubUnset = true }

--- Marks a text the game already has, by its text key, for any text of the tile
--- or a coupon.
---@param key string The game's text key.
---@return table text A game text, as NativeLib.Text.GetGameText makes it.
function NativeHub.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- Opening
-- ===================================================================

--- Opens the hub page, or the coupons page.
---@param options table? page ("hub" by default, or "coupons") and interrupts.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "unknownPage",
--- "busy", "stopped" or an interrupt's reason.
function NativeHub.Open(options)
    if not isRunning() then return false, "stopped" end
    return getCore():Open(options)
end

--- Closes the coupons page and the hub.
function NativeHub.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Checks whether a page is open.
---@param page string? "hub" or "coupons"; nil for either.
---@return boolean open
function NativeHub.IsOpen(page)
    return isRunning() and getCore():IsOpen(page) == true
end

--- Turns native-hub's debug printing on or off, as the native_hub_debug convar
--- does.
---@param on boolean True turns it on.
function NativeHub.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- The Rewards Tile
-- ===================================================================

local Tile = {}
local Coupon = {}
local TileMetatable = { __index = createDynamicIndex(Tile) }
local CouponMetatable = { __index = createDynamicIndex(Coupon) }

-- The tile's handle, which never changes
local tileHandle = setmetatable({ __nativeHubTile = true }, TileMetatable)

--- Gets the handle of the hub's rewards tile. It is reset when this resource
--- stops, if it set it last.
---@return table tile
function NativeHub.GetTile()
    return tileHandle
end

--- Sets one key of the tile, or several from a table. Same as
--- tile:Set<Key>(value), such as SetText, SetVip or SetImage.
---@param key string|table The tile key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the key or value was refused.
function Tile:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey("SetTileKey", { { "Tile", key } }, key, value)
end

--- Changes several keys of the tile at once.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
function Tile:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the tile. Same as tile:Get<Key>().
---@param key string The tile key.
---@return any value
function Tile:Get(key)
    if not isRunning() then return nil end
    return getCore():GetTileKey(key)
end

-- ===================================================================
-- Coupons
-- ===================================================================

--- Gets the handle of a coupon.
---@param id integer The coupon's id.
---@return table coupon
local function getCouponHandle(id)
    return setmetatable({ __nativeHubCoupon = true, id = id }, CouponMetatable)
end

--- Adds a coupon, at the end of the list or at a place in it. It goes away when
--- this resource stops.
---@param definition table Any coupon key.
---@param position integer? Its place in the list, from 1.
---@return table? coupon The coupon's handle; nil when the definition was refused.
function NativeHub.AddCoupon(definition, position)
    if not isRunning() then return nil end

    local id, problem = getCore():AddCoupon(definition, position)
    if not id then
        helpers.PrintWarning("A coupon was refused. Ignoring it.", { { "Problem", problem } })
        return nil
    end

    return getCouponHandle(id)
end

--- Gets the handles of every coupon, in the order the pages show them.
---@return table[] coupons
function NativeHub.GetCoupons()
    local coupons = {}
    if not isRunning() then return coupons end

    for _, id in ipairs(getCore():GetCouponIds()) do
        coupons[#coupons + 1] = getCouponHandle(id)
    end

    return coupons
end

--- Removes every coupon this resource added.
---@return integer count How many were removed.
function NativeHub.ClearCoupons()
    if not isRunning() then return 0 end
    return getCore():ClearCoupons()
end

--- Sets one key of the coupon, or several from a table. Same as
--- coupon:Set<Key>(value), such as SetName, SetLocked or SetPrompt.
---@param key string|table The coupon key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when it was refused or the coupon was removed.
function Coupon:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    if value == nil then
        value = false
    end

    return setKey("SetCouponKey", {
        { "Coupon", self.id },
        { "Key", key },
    }, self.id, key, value)
end

--- Changes several keys of the coupon at once.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
function Coupon:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the coupon. Same as coupon:Get<Key>().
---@param key string The coupon key.
---@return any value Nil when the coupon was removed.
function Coupon:Get(key)
    if not isRunning() then return nil end
    return getCore():GetCouponKey(self.id, key)
end

--- Removes the coupon from both pages.
---@return boolean removed False when it was removed already.
function Coupon:Remove()
    return isRunning() and getCore():RemoveCoupon(self.id) == true
end

--- Checks whether the coupon is still on the pages.
---@return boolean exists
function Coupon:Exists()
    return isRunning() and getCore():HasCoupon(self.id) == true
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "open", "close", "focus", "use" or "start" (native-hub
--- restarted: set your tile and coupons again).
---@param name string The event's name.
---@param handler fun(event: table) Gets the event, in a thread of its own.
---@return fun() off Stops listening.
function NativeHub.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

--- Completes an event from native-hub with handles.
---@param event table? The event: page, reason, and coupon as an id.
---@return table completed The event the handler gets.
local function completeEvent(event)
    local completed = {}
    for key, value in pairs(event or {}) do
        completed[key] = value
    end

    if completed.coupon then
        completed.coupon = getCouponHandle(completed.coupon)
    end

    return completed
end

--- Runs what native-hub asks of this resource.
---@param message table { call = "event", name, event }.
local function dispatch(message)
    if message.call ~= "event" then return nil end
    listeners.RunAfter(message.name, completeEvent(message.event))
    return nil
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-hub and tells it which events we listen to, as after it
--- restarted.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, listeners.ResendListening)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE and register() then
        listeners.RunAfter("start", {})
    end
end)

register()
