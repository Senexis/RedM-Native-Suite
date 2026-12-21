-- Native Fishing API, loaded in any resource with:
--     client_script "@native-fishing/client/api.lua"
-- It defines the global NativeFishing in that resource. The fish info card is
-- one handle (NativeFishing.GetCard()) with a setter for each property the
-- game's card shows: the title and the text under it. card:Show() puts it on
-- screen and card:Hide() takes it off. When native-fishing restarts, we give it
-- the keys we set again, and show the card again when we showed it

if NativeFishing and NativeFishing.__api then return end

-- The resource we talk to
local CORE <const> = "native-fishing"

-- The events: "start", which this API raises when native-fishing starts again
local EVENTS <const> = { start = true }

NativeFishing = { __api = true }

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

        error(("[NativeFishing] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeFishing",
    namespace = NativeFishing,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch, as in
--- `card:Update({ text = NativeFishing.unset })`. A nil leaves the key as it is.
NativeFishing.unset = { __nativeFishingUnset = true }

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
local cardHandle = setmetatable({ __nativeFishingCard = true }, {
    __index = createDynamicIndex(Card),
})

--- Sets one key of the card (visible, title, text), or several from a table.
--- Nil restores the key's default, and the last resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the key or value was refused.
function Card:Set(key, value)
    if type(key) == "table" then return self:Update(key) end

    local details = { { "Key", tostring(key) } }
    if not setIfRunning("SetKey", details, key, value) then return false end

    cardKeys[key] = value
    return true
end

--- Changes several keys of the card at once. NativeFishing.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
function Card:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the card as it shows, whichever resource set it. Same as
--- card:Get<Key>().
---@param key string The key.
---@return any value The key's value, or its default.
function Card:Get(key)
    if not isRunning() then return cardKeys[key] end
    return getCore():GetKey(key)
end

--- Shows the card. It comes up once the game loaded its flow block, and stays
--- until card:Hide() or until this resource stops.
---@return boolean asked False when native-fishing doesn't run.
function Card:Show()
    shown = true
    if not isRunning() then return false end
    return getCore():Show() == true
end

--- Hides the card.
---@return boolean asked False when native-fishing doesn't run.
function Card:Hide()
    shown = false
    if not isRunning() then return false end
    return getCore():Hide() == true
end

--- Checks whether the card is on screen, or on its way there, whichever resource
--- showed it. It isn't while another UI holds the game's one info card.
---@return boolean shown True while the card is up or coming up.
function Card:IsShown()
    if not isRunning() then return false end
    return getCore():IsShown() == true
end

--- Gets what holds the card while it was shown but another UI has the game's one
--- info card. The card comes back by itself once that is done.
---@return string? holder Nil while nothing holds it, or the card isn't shown.
function Card:GetHolder()
    if not isRunning() then return nil end

    local ok, holder = pcall(function()
        return getCore():GetHolder()
    end)
    if not ok or type(holder) ~= "string" then return nil end
    return holder
end

--- Gets the fish info card's handle.
---@return table card The card's one handle.
function NativeFishing.GetCard()
    return cardHandle
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "start" (native-fishing started again; this API gives it
--- the keys we set again first).
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativeFishing.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-fishing and gives it the keys we set, and the card when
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
