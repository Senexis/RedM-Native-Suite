-- Native Playstyle API, loaded in any resource with:
--     client_script "@native-playstyle/client/api.lua"
-- It defines the global NativePlaystyle in that resource. The passive icon is a
-- handle with a setter for each binding the game's HUD reads: visible and state.
-- The playstyle itself (its delays, the passive flag) is the resource's own.
-- When native-playstyle restarts, the keys this resource set are sent again

if NativePlaystyle and NativePlaystyle.__api then return end

-- The resource we talk to
local CORE <const> = "native-playstyle"

-- The events: "start", which this API raises when native-playstyle starts again
local EVENTS <const> = { start = true }

NativePlaystyle = { __api = true }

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

        error(("[NativePlaystyle] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativePlaystyle",
    namespace = NativePlaystyle,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local printWarning <const> = helpers.PrintWarning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- Clears a key when it is the value in a patch, as in
--- `icon:Update({ state = NativePlaystyle.unset })`. A nil leaves the key as it is.
NativePlaystyle.unset = { __nativePlaystyleUnset = true }

-- The icon's keys we set
local iconKeys = {}

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    unknownMessage = 'The only event is "start". Not listening.',
})

-- ===================================================================
-- The Passive Icon
-- ===================================================================

local Icon = {}
local iconHandle = setmetatable({
    __nativePlaystyleIcon = true,
}, {
    __index = createDynamicIndex(Icon),
})

--- Sets one key of the icon (`visible`, `state`), or several from a table. Nil
--- restores the default, and the last resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
--- `icon:Set<Key>(value)` sets one key too, such as `icon:SetState("pending")`.
---@param value any Its new value: a boolean for `visible`, `"pending"`,
--- `"defensive"` or `"revoked"` for `state`.
---@return boolean ok False when a key or value was refused; a warning names it.
function Icon:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end

    local details = { { "Key", tostring(key) } }
    if not setIfRunning("SetIconKey", details, key, value) then return false end

    iconKeys[key] = value
    return true
end

--- Changes several keys of the icon at once. NativePlaystyle.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
function Icon:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the icon as it shows, whichever resource set it. Same as
--- `icon:Get<Key>()`, such as `icon:GetState()`.
---@param key string The key.
---@return any value The key's value, or its default when no resource set it.
function Icon:Get(key)
    if not isRunning() then return iconKeys[key] end
    return getCore():GetIconKey(key)
end

--- Gets the passive icon's handle.
---@return table icon The icon's one handle.
function NativePlaystyle.GetIcon()
    return iconHandle
end

-- ===================================================================
-- Helpers
-- ===================================================================

--- Posts the feed ticker for a playstyle step, in the game's text for it when
--- RedM has it. With a delay other than 30 seconds, our own text says it.
---@param step string "enabling", "defensive", "disabling", "offensive", "revoked".
---@param seconds integer? The delay, for enabling and disabling; 30 by default.
---@return boolean posted False for an unknown step, or when native-playstyle
--- doesn't run.
function NativePlaystyle.PostTicker(step, seconds)
    if not isRunning() then return false end
    if getCore():PostTicker(step, seconds) then return true end

    printWarning('There is no such step: "enabling", "defensive", "disabling", "offensive" or "revoked". Ignoring it.', {
        { "Step", tostring(step) },
    })
    return false
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: `"start"` (native-playstyle started again, after this API
--- gave it the icon's keys again). Any other name warns and is not listened to.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativePlaystyle.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-playstyle and gives it the icon's keys we set. A core
--- that already has this resource registered keeps what it has.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(nil, function()
        for key, value in pairs(iconKeys) do
            getCore():SetIconKey(key, value)
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    listeners.RunAfter("start", {}, false, "A start handler")
end)

register()
