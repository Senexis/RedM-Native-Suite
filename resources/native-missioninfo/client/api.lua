-- Native Mission Info API, loaded in any resource with:
--     client_script "@native-missioninfo/client/api.lua"
-- It defines the global NativeMissionInfo in that resource. The mission info
-- screen is one handle (NativeMissionInfo.GetScreen()) with a setter for each
-- property the game's screen shows: the menu at the left and the lobby panel at
-- the right. When native-missioninfo restarts, we give it the keys we set again

if NativeMissionInfo and NativeMissionInfo.__api then return end

-- The resource we talk to
local CORE <const> = "native-missioninfo"

-- The events: the screen's, and "start", which this API raises when
-- native-missioninfo starts again
local EVENTS <const> = {
    opened = true,
    closed = true,
    readyUp = true,
    profile = true,
    start = true,
}

NativeMissionInfo = { __api = true }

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

        error(("[NativeMissionInfo] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeMissionInfo",
    namespace = NativeMissionInfo,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch, as in
--- `screen:Update({ footer = NativeMissionInfo.unset })`. A nil in a patch leaves
--- the key as it is.
NativeMissionInfo.unset = { __nativeMissionInfoUnset = true }

-- The keys we set
local screenKeys = {}

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    unknownMessage = 'The events are "opened", "closed", "readyUp", "profile" and "start". Not listening.',
})

-- ===================================================================
-- The Screen
-- ===================================================================

local Screen = {}
local screenHandle = setmetatable({ __nativeMissionInfoScreen = true }, {
    __index = createDynamicIndex(Screen),
})

--- Sets one key of the screen, or several from a table. The last resource to set
--- a key wins, and the keys stay while the screen is closed.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value; nil gives the key back to its default.
---@return boolean ok False when a key or value was refused.
function Screen:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end

    local details = { { "Key", tostring(key) } }
    if not setIfRunning("SetKey", details, key, value) then return false end

    screenKeys[key] = value
    return true
end

--- Changes several keys of the screen at once. NativeMissionInfo.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Screen:Update(patch)
    return self:Set(type(patch) == "table" and patch or {})
end

--- Gets one key of the screen as it shows, whichever resource set it. Same as
--- screen:Get<Key>().
---@param key string The key.
---@return any value
function Screen:Get(key)
    if not isRunning() then return screenKeys[key] end
    return getCore():GetKey(key)
end

--- Opens the screen, as it is set. Call it from a thread: it waits for the
--- picture and for the game to launch the screen.
---@param options table? { interrupts = ... }: checks over the resource's
--- interrupts for this open; interrupts = false turns every check off.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "busy",
--- "stopped" or an interrupt's reason.
function Screen:Open(options)
    if not isRunning() then return false, "stopped" end
    return getCore():Open(options)
end

--- Closes the screen this resource opened, with its close animation.
---@return boolean closing False when this resource has no screen open.
function Screen:Close()
    if not isRunning() then return false end
    return getCore():Close() == true
end

--- Checks whether the screen is open, whichever resource opened it.
---@return boolean open
function Screen:IsOpen()
    if not isRunning() then return false end
    return getCore():IsOpen() == true
end

--- Gets the mission info screen's handle.
---@return table screen
function NativeMissionInfo.GetScreen()
    return screenHandle
end

--- Opens the screen, as screen:Open does. Call it from a thread.
---@param options table? { interrupts = ... }, as screen:Open takes it.
---@return boolean ok
---@return string? reason Why it didn't open, as screen:Open gives it.
function NativeMissionInfo.Open(options)
    return screenHandle:Open(options)
end

--- Closes the screen this resource opened, as screen:Close does.
---@return boolean closing
function NativeMissionInfo.Close()
    return screenHandle:Close()
end

--- Checks whether the screen is open, as screen:IsOpen does.
---@return boolean open
function NativeMissionInfo.IsOpen()
    return screenHandle:IsOpen()
end

-- ===================================================================
-- Events
-- ===================================================================

--- Calls every handler of an event, each in its own thread.
---@param name string The event's name.
---@param event table The event.
local function raise(name, event)
    listeners.RunAfter(name, event, false, ("A %s handler"):format(name))
end

--- Listens to an event of the screen this resource opened: "opened", "closed",
--- "readyUp" or "profile", or "start" when native-missioninfo started again.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativeMissionInfo.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

--- Answers what native-missioninfo sends this resource: the screen's events.
---@param message table { call = "event", name, event }.
local function dispatch(message)
    if message.call ~= "event" or not EVENTS[message.name] then return end

    local event = type(message.event) == "table" and message.event or {}
    event.screen = screenHandle
    raise(message.name, event)
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-missioninfo and gives it the keys we set. A core that
--- already has this resource registered keeps what it has.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, function()
        for key, value in pairs(screenKeys) do
            getCore():SetKey(key, value)
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    raise("start", { screen = screenHandle })
end)

register()
