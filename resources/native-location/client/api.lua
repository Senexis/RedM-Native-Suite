-- Native Location API, loaded in any resource with:
--     client_script "@native-location/client/api.lua"
-- It defines the global NativeLocation in that resource. The location bar is a
-- handle with a setter for each property the game's HUD shows: location (the
-- place name's picture), text (the line under it) and durationMs; bar:Show()
-- slides it in. When native-location restarts, the keys this resource set are
-- sent again

if NativeLocation and NativeLocation.__api then return end

-- The resource we talk to
local CORE <const> = "native-location"

-- The events: "start", which this API raises when native-location starts again
local EVENTS <const> = { start = true }

NativeLocation = { __api = true }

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

        error(("[NativeLocation] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeLocation",
    namespace = NativeLocation,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch, as in
--- `bar:Update({ text = NativeLocation.unset })`. A nil leaves the key as it is.
NativeLocation.unset = { __nativeLocationUnset = true }

-- The bar's keys we set
local barKeys = {}

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    unknownMessage = 'The only event is "start". Not listening.',
})

-- ===================================================================
-- The Location Bar
-- ===================================================================

local Bar = {}
local barHandle = setmetatable({
    __nativeLocationBar = true,
}, {
    __index = createDynamicIndex(Bar),
})

--- Sets one key of the bar (location, text, durationMs), or several from a table.
--- Nil restores the default; a key set while the bar shows applies next time.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the key or value was refused.
function Bar:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end

    local details = { { "Key", tostring(key) } }
    if not setIfRunning("SetBarKey", details, key, value) then return false end

    barKeys[key] = value
    return true
end

--- Changes several keys of the bar at once. NativeLocation.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
function Bar:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the bar as it shows, whichever resource set it. Same as
--- bar:Get<Key>().
---@param key string The key.
---@return any value The key's value, or its default.
function Bar:Get(key)
    if not isRunning() then return barKeys[key] end
    return getCore():GetBarKey(key)
end

--- Shows the bar with its keys: it slides in, stays for durationMs and slides out,
--- unless the HUD hides it. One that already shows slides out first.
---@return boolean shown False when native-location doesn't run.
function Bar:Show()
    if not isRunning() then return false end

    getCore():ShowBar()
    return true
end

--- Takes the bar off the screen when it shows.
function Bar:Hide()
    if not isRunning() then return end
    getCore():HideBar()
end

--- Checks whether the bar shows, or still slides out.
---@return boolean showing True until the bar has slid out.
function Bar:IsShowing()
    if not isRunning() then return false end
    return getCore():IsBarShowing()
end

--- Gets the location bar's handle.
---@return table bar The bar's one handle.
function NativeLocation.GetBar()
    return barHandle
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "start" (native-location started again, after this API
--- gave it the bar's keys again).
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativeLocation.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-location and gives it the bar's keys we set. A core
--- that already has this resource registered keeps what it has.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(nil, function()
        for key, value in pairs(barKeys) do
            getCore():SetBarKey(key, value)
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    listeners.RunAfter("start", {}, false, "A start handler")
end)

register()
