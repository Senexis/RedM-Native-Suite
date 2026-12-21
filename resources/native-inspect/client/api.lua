-- Native Inspect API, loaded in any resource with:
--     client_script "@native-inspect/client/api.lua"
-- It defines the global NativeInspect in that resource. The weapon inspect card
-- is one handle (NativeInspect.GetCard()) with a setter for each property the
-- game's card shows: the weapon's name, five stat bars, the condition bar and a
-- tip line. native-inspect reads no weapon itself. When native-inspect
-- restarts, we give it the keys we set again, and show the card again when we
-- showed it

if NativeInspect and NativeInspect.__api then return end

-- The resource we talk to
local CORE <const> = "native-inspect"

-- The events: "start", which this API raises when native-inspect starts again
local EVENTS <const> = { start = true }

NativeInspect = { __api = true }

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

        error(("[NativeInspect] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeInspect",
    namespace = NativeInspect,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- Clears a key when it is the value in a patch, as in
--- `card:Update({ tip = NativeInspect.unset })`. A nil leaves the key as it is.
NativeInspect.unset = { __nativeInspectUnset = true }

-- The keys we set, and whether we showed the card
local cardKeys = {}
local shown = false

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    unknownMessage = 'The only event is "start". Not listening.',
})

-- ===================================================================
-- The Card
-- ===================================================================

local Card = {}
local cardHandle = setmetatable({ __nativeInspectCard = true }, {
    __index = createDynamicIndex(Card),
})

--- Sets one key of the card, or several from a table. Bars take 0 to 100; nil
--- restores the key's default, and the last resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
--- `card:Set<Key>(value)` sets one key too, such as `card:SetDamage(60)`.
---@param value any Its new value.
---@return boolean ok False when a key or value was refused; a warning names it.
function Card:Set(key, value)
    if type(key) == "table" then return self:Update(key) end

    local details = { { "Key", tostring(key) } }
    if not setIfRunning("SetKey", details, key, value) then return false end

    cardKeys[key] = value
    return true
end

--- Changes several keys of the card at once. NativeInspect.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
function Card:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the card as it shows, whichever resource set it. Same as
--- `card:Get<Key>()`, such as `card:GetDamage()`.
---@param key string The key.
---@return any value The key's value, or its default when no resource set it.
function Card:Get(key)
    if not isRunning() then return cardKeys[key] end
    return getCore():GetKey(key)
end

--- Shows the card. It comes up once the game loaded its flow block, and stays
--- until `card:Hide()` or until this resource stops.
---@return boolean asked False when native-inspect doesn't run; the card then
--- shows when native-inspect starts.
function Card:Show()
    shown = true
    if not isRunning() then return false end
    return getCore():Show() == true
end

--- Hides the card.
---@return boolean asked False when native-inspect doesn't run.
function Card:Hide()
    shown = false
    if not isRunning() then return false end
    return getCore():Hide() == true
end

--- Checks whether the card is on screen, or on its way there, whichever resource
--- showed it.
---@return boolean shown False when native-inspect doesn't run.
function Card:IsShown()
    if not isRunning() then return false end
    return getCore():IsShown() == true
end

--- Gets the weapon inspect card's handle.
---@return table card The card's one handle.
function NativeInspect.GetCard()
    return cardHandle
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: `"start"` (native-inspect started again, after this API
--- gave it the keys we set again). Any other name warns and is not listened to.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativeInspect.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-inspect and gives it the keys we set, and the card when
--- we showed it. A core that already has this resource registered keeps its own.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(nil, function()
        for key, value in pairs(cardKeys) do
            getCore():SetKey(key, value)
        end

        if shown then
            getCore():Show()
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    listeners.RunAfter("start", {}, false, "A start handler")
end)

register()
