-- Native Death API, loaded in any resource with:
--     client_script "@native-death/client/api.lua"
-- It defines the global NativeDeath in that resource. The death screen is one
-- handle (NativeDeath.GetScreen()), and each of its five prompts another
-- (NativeDeath.GetPrompt("respawn"), "switchRespawn", "parley", "pressCharges"
-- and "feud"). native-death doesn't notice deaths or respawn anyone: a completed
-- prompt is an event, and the resource that listens does what it says. When
-- native-death restarts, we give it the keys we set again

if NativeDeath and NativeDeath.__api then return end

-- The resource we talk to
local CORE <const> = "native-death"

-- The prompts, in the order they show, which are also their events' names
local PROMPTS <const> = { "respawn", "switchRespawn", "parley", "pressCharges", "feud" }

NativeDeath = { __api = true }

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

        error(("[NativeDeath] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeDeath",
    namespace = NativeDeath,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- Clears a key when it is a patch's value, as in
--- `screen:Update({ posse = NativeDeath.unset })`. A key left out of the patch
--- stays as it is.
NativeDeath.unset = { __nativeDeathUnset = true }

-- The keys we set, by handle
local handleKeys = { screen = {} }
for _, name in ipairs(PROMPTS) do
    handleKeys[name] = {}
end

--- Marks a text the game already has, by its text key, for any text key of the
--- screen or a prompt.
---@param key string The game's text key.
---@return table text A game text.
function NativeDeath.GetGameText(key)
    return { __nativeGameText = key }
end

--- Sets one key of a handle in native-death, and keeps it for a restart.
---@param id string The handle's id: "screen" or a prompt's name.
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
-- The Screen
-- ===================================================================

local Screen = {}
local screenHandle = setmetatable({
    __nativeDeathScreen = true,
    id = "screen",
}, {
    __index = createDynamicIndex(Screen),
})

--- Sets one key of the screen, or several from a table. Nil restores the key's
--- default, and the last resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Screen:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey(self.id, key, value)
end

--- Changes several keys of the screen at once. NativeDeath.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Screen:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the screen as it shows, whichever resource set it. Same as
--- screen:Get<Key>().
---@param key string The key.
---@return any value
function Screen:Get(key)
    return getKey(self.id, key)
end

--- Gets the death screen's handle.
---@return table screen The screen's handle.
function NativeDeath.GetScreen()
    return screenHandle
end

--- Checks whether the death screen can show: "ready" once its flow block loaded,
--- "loading" before, "failed" when the game wouldn't load it, or "stopped" when
--- native-death doesn't run.
---@return string state The state, as above.
function NativeDeath.GetState()
    if not isRunning() then return "stopped" end
    return getCore():GetState()
end

-- ===================================================================
-- The Prompts
-- ===================================================================

local Prompt = {}
local promptHandles = {}
for _, name in ipairs(PROMPTS) do
    promptHandles[name] = setmetatable({
        __nativeDeathPrompt = true,
        id = name,
    }, {
        __index = createDynamicIndex(Prompt),
    })
end

--- Sets one key of the prompt, or several from a table. Changing the control,
--- mode, hold or fill time makes the prompt again; nil restores the default.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Prompt:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey(self.id, key, value)
end

--- Changes several keys of the prompt at once. NativeDeath.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Prompt:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the prompt as it shows, whichever resource set it. Same as
--- prompt:Get<Key>().
---@param key string The key.
---@return any value
function Prompt:Get(key)
    return getKey(self.id, key)
end

--- Gets the name of the prompt, which is also its event's name.
---@return string name The prompt's name.
function Prompt:GetName()
    return self.id
end

--- Gets one of the death screen's prompts.
---@param name string The prompt's name, such as "respawn".
---@return table? prompt Nil for another name.
function NativeDeath.GetPrompt(name)
    return promptHandles[name]
end

-- ===================================================================
-- Events
-- ===================================================================

--- Checks whether a name is an event: a prompt's name or "start".
---@param name any The name.
---@return boolean
local function isEvent(name)
    return name == "start" or promptHandles[name] ~= nil
end

-- Our event listeners; "start" is raised here, not by native-death
local listeners <const> = helpers.CreateListeners({
    events = isEvent,
    localEvents = { start = true },
    listening = "name",
    unknownMessage = "There is no such event. Not listening.",
})

--- Listens to an event: a prompt's name (pressed, held until it filled, or
--- filled by itself) or "start" (native-death started again). A prompt's event
--- carries the screen, the prompt and its name.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativeDeath.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

--- Runs what native-death asks of this resource: a prompt's event.
---@param message table { call = "event", name, event }.
local function dispatch(message)
    if message.call ~= "event" or not promptHandles[message.name] then return nil end

    listeners.RunAfter(message.name, function()
        return {
            name = message.name,
            screen = screenHandle,
            prompt = promptHandles[message.name],
        }
    end)

    return nil
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-death and gives it the keys we set and the events we
--- listen to. A core that already has this resource registered keeps what it has.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, function()
        for id, keys in pairs(handleKeys) do
            for key, value in pairs(keys) do
                getCore():SetKey(id, key, value)
            end
        end

        listeners.ResendListening()
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    listeners.RunAfter("start", {}, false, "A start handler")
end)

register()
