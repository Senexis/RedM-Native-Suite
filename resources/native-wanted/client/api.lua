-- Native Wanted API, loaded in any resource with:
--     client_script "@native-wanted/client/api.lua"
-- It defines the global NativeWanted in that resource. The wanted display is
-- five handles with a setter for each property the game's HUD shows: three law
-- messages at the top right (NativeWanted.GetMessage(1) to (3)), which take the
-- same spot, the bounty hunter warning at the bottom center
-- (NativeWanted.GetWarning()) and the bounty line under the cash
-- (NativeWanted.GetBounty()). When native-wanted restarts, we give it the keys
-- we set again

if NativeWanted and NativeWanted.__api then return end

-- The resource we talk to
local CORE <const> = "native-wanted"

-- The events: "start", which this API raises when native-wanted starts again
local EVENTS <const> = { start = true }

NativeWanted = { __api = true }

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

        error(("[NativeWanted] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeWanted",
    namespace = NativeWanted,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch, as in
--- `message:Update({ line2 = NativeWanted.unset })`. A nil leaves the key as is.
NativeWanted.unset = { __nativeWantedUnset = true }

-- The keys we set, by handle
local handleKeys = { message1 = {}, message2 = {}, message3 = {}, warning = {}, bounty = {} }

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    unknownMessage = 'The only event is "start". Not listening.',
})

--- Sets one key of a handle in native-wanted, and keeps it for a restart.
---@param id string The handle's id: "message1" to "message3", "warning" or
--- "bounty".
---@param key string The key.
---@param value any Its new value; nil gives the key back to its default.
---@return boolean ok
local function setKey(id, key, value)
    local details = { { "Handle", id }, { "Key", tostring(key) } }
    if not setIfRunning("SetKey", details, id, key, value) then return false end

    handleKeys[id][key] = value
    return true
end

--- Gets one key of a handle as it shows, whichever resource set it.
---@param id string The handle's id.
---@param key string The key.
---@return any value
local function getKey(id, key)
    if not isRunning() then return handleKeys[id][key] end
    return getCore():GetKey(id, key)
end

-- ===================================================================
-- Messages
-- ===================================================================

local Message = {}
local messageHandles = {}
for index = 1, 3 do
    messageHandles[index] = setmetatable({
        __nativeWantedMessage = true,
        id = "message" .. index,
    }, {
        __index = createDynamicIndex(Message),
    })
end

--- Sets one key of the message, or several from a table. Nil restores the key's
--- default, and the last resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Message:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey(self.id, key, value)
end

--- Changes several keys of the message at once. NativeWanted.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Message:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the message as it shows, whichever resource set it. Same as
--- message:Get<Key>().
---@param key string The key.
---@return any value
function Message:Get(key)
    return getKey(self.id, key)
end

--- Flashes the message's background once, white for half a second with the game's
--- Wanted_Spotted sound.
---@return boolean flashed False when native-wanted doesn't run.
function Message:Flash()
    if not isRunning() then return false end
    return getCore():Flash(self.id) == true
end

--- Gets one of the three law messages' handles. They take the same spot, so the
--- one that shows slides out as the next slides in.
---@param index integer 1, 2 or 3.
---@return table? message Nil for another index.
function NativeWanted.GetMessage(index)
    return messageHandles[index]
end

-- ===================================================================
-- The Bounty Hunter Warning
-- ===================================================================

local Warning = {}
local warningHandle = setmetatable({
    __nativeWantedWarning = true,
    id = "warning",
}, {
    __index = createDynamicIndex(Warning),
})

--- Sets one key of the bounty hunter warning, or several from a table. The
--- warning keeps the texts it first shows in a game session.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Warning:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey(self.id, key, value)
end

--- Changes several keys of the warning at once. NativeWanted.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Warning:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the warning as it shows, whichever resource set it. Same as
--- warning:Get<Key>().
---@param key string The key.
---@return any value
function Warning:Get(key)
    return getKey(self.id, key)
end

--- Gets the bounty hunter warning's handle.
---@return table warning
function NativeWanted.GetWarning()
    return warningHandle
end

-- ===================================================================
-- The Bounty Line
-- ===================================================================

local Bounty = {}
local bountyHandle = setmetatable({
    __nativeWantedBounty = true,
    id = "bounty",
}, {
    __index = createDynamicIndex(Bounty),
})

--- Sets one key of the bounty line, or several from a table. Nil restores the
--- key's default, and the last resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Bounty:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey(self.id, key, value)
end

--- Changes several keys of the bounty line at once. NativeWanted.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Bounty:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the bounty line as it shows, whichever resource set it. Same as
--- bounty:Get<Key>().
---@param key string The key.
---@return any value
function Bounty:Get(key)
    return getKey(self.id, key)
end

--- Gets the handle of the bounty line: red text on black ink under the cash at the
--- top right.
---@return table bounty
function NativeWanted.GetBounty()
    return bountyHandle
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "start" (native-wanted started again; this API gives it
--- the keys we set again first).
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativeWanted.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-wanted and gives it the keys we set. A core that already
--- has this resource registered keeps what it has.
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
