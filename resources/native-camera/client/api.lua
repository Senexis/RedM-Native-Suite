-- Native Camera API, loaded in any resource with:
--     client_script "@native-camera/client/api.lua"
-- It defines the global NativeCamera in that resource. The camera display is one
-- handle (NativeCamera.GetDisplay()) with a setter for each line the game's HUD
-- shows while the player holds a camera: the camera roll line and four photo
-- mode lines. When native-camera restarts, the keys this resource set are sent
-- again

if NativeCamera and NativeCamera.__api then return end

-- The resource we talk to
local CORE <const> = "native-camera"

-- The events: "start", which this API raises when native-camera starts again
local EVENTS <const> = { start = true }

NativeCamera = { __api = true }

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

        error(("[NativeCamera] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeCamera",
    namespace = NativeCamera,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- Clears a key when it is the value in a patch, as in
--- `display:Update({ label2 = NativeCamera.unset })`. A nil leaves the key as is.
NativeCamera.unset = { __nativeCameraUnset = true }

-- The keys we set
local displayKeys = {}

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    unknownMessage = 'The only event is "start". Not listening.',
})

-- ===================================================================
-- The Display
-- ===================================================================

local Display = {}
local displayHandle = setmetatable({ __nativeCameraDisplay = true }, {
    __index = createDynamicIndex(Display),
})

--- Sets one key of the display, or several from a table. Nil restores the key's
--- default, and the last resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
--- `display:Set<Key>(value)` sets one key too, such as `display:SetRoll("3 / 30")`.
---@param value any Its new value.
---@return boolean ok False when a key or value was refused; a warning names it.
function Display:Set(key, value)
    if type(key) == "table" then return self:Update(key) end

    local details = { { "Key", tostring(key) } }
    if not setIfRunning("SetKey", details, key, value) then return false end

    displayKeys[key] = value
    return true
end

--- Changes several keys of the display at once. NativeCamera.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
function Display:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the display as it shows, whichever resource set it. Same as
--- `display:Get<Key>()`, such as `display:GetRoll()`.
---@param key string The key.
---@return any value The key's value, or its default when no resource set it.
function Display:Get(key)
    if not isRunning() then return displayKeys[key] end
    return getCore():GetKey(key)
end

--- Gets the camera display's handle.
---@return table display The display's one handle.
function NativeCamera.GetDisplay()
    return displayHandle
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: `"start"` (native-camera started again, after this API
--- gave it its keys again). Any other name warns and is not listened to.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativeCamera.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-camera and gives it the keys we set. A core that already
--- has this resource registered keeps what it has.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(nil, function()
        for key, value in pairs(displayKeys) do
            getCore():SetKey(key, value)
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    listeners.RunAfter("start", {}, false, "A start handler")
end)

register()
