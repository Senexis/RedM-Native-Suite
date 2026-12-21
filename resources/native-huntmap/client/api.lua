-- Native Hunt Map API, loaded in any resource with:
--     client_script "@native-huntmap/client/api.lua"
-- It defines the global NativeHuntMap in that resource. The map is the game's
-- hand-drawn legendary animal map, held in the player's hands, with 28 areas at
-- fixed spots: each is a zone handle (NativeHuntMap.GetZone(1) to (28)) with a
-- setter for whether it is marked and the drawing it shows. When
-- native-huntmap restarts, we give it the keys we set again

if NativeHuntMap and NativeHuntMap.__api then return end

-- The resource we talk to
local CORE <const> = "native-huntmap"

-- How many zones the map has
local ZONE_COUNT <const> = 28

-- The events: "start", which this API raises when native-huntmap starts again
local EVENTS <const> = { start = true }

NativeHuntMap = { __api = true }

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

        error(("[NativeHuntMap] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeHuntMap",
    namespace = NativeHuntMap,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch, as in
--- `zone:Update({ animal = NativeHuntMap.unset })`. A nil leaves the key as is.
NativeHuntMap.unset = { __nativeHuntMapUnset = true }

--- How many zones the map has.
NativeHuntMap.ZONE_COUNT = ZONE_COUNT

-- The keys we set, by zone
local zoneKeys = {}
for index = 1, ZONE_COUNT do
    zoneKeys[index] = {}
end

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    unknownMessage = 'The only event is "start". Not listening.',
})

-- ===================================================================
-- Zones
-- ===================================================================

local Zone = {}
local zoneHandles = {}
for index = 1, ZONE_COUNT do
    zoneHandles[index] = setmetatable({
        __nativeHuntMapZone = true,
        index = index,
    }, {
        __index = createDynamicIndex(Zone),
    })
end

--- Sets one key of the zone (visible, animal), or several from a table. Nil
--- restores the key's default, and the last resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the key or value was refused.
function Zone:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end

    local details = { { "Zone", self.index }, { "Key", tostring(key) } }
    if not setIfRunning("SetKey", details, self.index, key, value) then return false end

    zoneKeys[self.index][key] = value
    return true
end

--- Changes several keys of the zone at once. NativeHuntMap.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
function Zone:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the zone as it shows, whichever resource set it. Same as
--- zone:Get<Key>().
---@param key string The key.
---@return any value The key's value, or its default.
function Zone:Get(key)
    if not isRunning() then return zoneKeys[self.index][key] end
    return getCore():GetKey(self.index, key)
end

--- Gets one of the map's zone handles. Each area sits at a fixed spot of the map.
---@param index integer 1 to 28.
---@return table? zone Nil for another index.
function NativeHuntMap.GetZone(index)
    return zoneHandles[index]
end

-- ===================================================================
-- Opening & Closing
-- ===================================================================

--- Opens the map in the player's hands, showing the zones as they are set. One
--- map shows at a time, whichever resource opened it.
---@param options table? interrupts (checks over the config, or false for none)
--- and onClose (called with { reason, shown }).
---@return boolean ok Whether the map opens.
---@return string? reason "busy", "disabled", "stopped" or an interrupt's reason.
function NativeHuntMap.Open(options)
    if not isRunning() then return false, "stopped" end

    options = type(options) == "table" and options or {}
    local onClose = type(options.onClose) == "function" and options.onClose or nil
    local result = getCore():Open({ interrupts = options.interrupts }, onClose)
    if type(result) ~= "table" then return false, "error" end

    if result.ok ~= true then return false, result.err end
    return true, nil
end

--- Puts away the map this resource opened. Another resource's map stays.
---@return boolean closing False when this resource has no map open.
function NativeHuntMap.Close()
    if not isRunning() then return false end
    return getCore():Close() == true
end

--- Checks whether the map is open, whichever resource opened it.
---@return boolean open True while a map is open.
function NativeHuntMap.IsOpen()
    if not isRunning() then return false end
    return getCore():IsOpen() == true
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "start" (native-huntmap started again; this API gives it
--- the keys we set again first).
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativeHuntMap.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-huntmap and gives it the keys we set. A core that
--- already has this resource registered keeps what it has.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(nil, function()
        for index, keys in pairs(zoneKeys) do
            for key, value in pairs(keys) do
                getCore():SetKey(index, key, value)
            end
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    listeners.RunAfter("start", {}, false, "A start handler")
end)

register()
