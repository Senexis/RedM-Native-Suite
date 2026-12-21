-- Native Bounties API, loaded in any resource with:
--     client_script "@native-bounties/client/api.lua"
-- It defines the global NativeBounties in that resource. The bounty board is
-- three slots on the board's poster props, each with a wanted poster
-- (GetPoster(slot)) and a legendary bounty poster (GetLegendaryPoster(slot)),
-- and the third an advert too (GetAdvert()): handles with a setter for each
-- property the board shows. Show() draws the board on the props, and Open()
-- shows its prompts, each an event that carries the focused slot's handle. When
-- native-bounties restarts, the keys and the board this resource set are sent
-- again

if NativeBounties and NativeBounties.__api then return end

-- The resource we talk to
local CORE <const> = "native-bounties"

-- The events: the browse's, and "start", which this API raises when
-- native-bounties starts again
local EVENTS <const> = {
    focus = true,
    pick = true,
    read = true,
    change = true,
    legendary = true,
    close = true,
    start = true,
}

-- How many slots the board has, and the slot that also takes the advert
local SLOT_COUNT <const> = 3
local ADVERT_SLOT <const> = 3

NativeBounties = { __api = true }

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

        error(("[NativeBounties] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeBounties",
    namespace = NativeBounties,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch, as in
--- `poster:Update({ body = NativeBounties.unset })`. A nil leaves the key as is.
NativeBounties.unset = { __nativeBountiesUnset = true }

-- The keys we set by handle, and whether we show the board
local handleKeys = {}
local showing = false

-- Our event listeners; "start" is raised here, not by native-bounties
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    localEvents = { start = true },
    listening = "phase",
    unknownMessage = "NativeBounties.AddEventHandler needs a known event and a handler function. Not listening.",
    handlerMessage = "NativeBounties.AddEventHandler needs a known event and a handler function. Not listening.",
})

--- Marks a text the game already has, by its text key, for a poster's text or a
--- prompt.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text.
function NativeBounties.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- Posters
-- ===================================================================

--- Sets one key of a handle in native-bounties, and keeps it for a restart.
---@param id string The handle's id.
---@param key string The key.
---@param value any Its new value; nil gives the key back to its default.
---@return boolean ok
local function setKey(id, key, value)
    local details = { { "Handle", id }, { "Key", tostring(key) } }
    if not setIfRunning("SetKey", details, id, key, value) then return false end

    handleKeys[id] = handleKeys[id] or {}
    handleKeys[id][key] = value
    return true
end

--- Gets one key of a handle as it shows, whichever resource set it.
---@param id string The handle's id.
---@param key string The key.
---@return any value
local function getKey(id, key)
    if not isRunning() then return (handleKeys[id] or {})[key] end
    return getCore():GetKey(id, key)
end

local Poster = {}
local PosterMetatable = { __index = createDynamicIndex(Poster) }

--- Sets one key of the poster, or several from a table. Nil restores the key's
--- default, and the last resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the key or value was refused (a warning prints).
function Poster:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey(self.id, key, value)
end

--- Changes several keys of the poster at once. NativeBounties.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when any key or value was refused.
function Poster:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the poster as it shows, whichever resource set it. Same as
--- poster:Get<Key>().
---@param key string The key.
---@return any value
function Poster:Get(key)
    return getKey(self.id, key)
end

-- Every handle, by id: poster1 to poster3, legendary1 to legendary3 and advert.
-- Each has its kind and slot as fields
local handles = {
    advert = setmetatable({
        __nativeBountiesPoster = true,
        id = "advert",
        kind = "advert",
        slot = ADVERT_SLOT,
    }, PosterMetatable),
}
for slot = 1, SLOT_COUNT do
    handles["poster" .. slot] = setmetatable({
        __nativeBountiesPoster = true,
        id = "poster" .. slot,
        kind = "poster",
        slot = slot,
    }, PosterMetatable)
    handles["legendary" .. slot] = setmetatable({
        __nativeBountiesPoster = true,
        id = "legendary" .. slot,
        kind = "legendary",
        slot = slot,
    }, PosterMetatable)
end

--- Gets the wanted poster of one of the board's slots. A slot shows its wanted
--- poster over its legendary poster, so show one at a time.
---@param slot integer 1, 2 or 3, from left to right.
---@return table? poster Nil for another slot.
function NativeBounties.GetPoster(slot)
    return handles["poster" .. tostring(slot)]
end

--- Gets the legendary bounty poster of one of the board's slots.
---@param slot integer 1, 2 or 3.
---@return table? poster Nil for another slot.
function NativeBounties.GetLegendaryPoster(slot)
    return handles["legendary" .. tostring(slot)]
end

--- Gets the advert of the board's third slot. The game's files have no drawing
--- for it, so it shows a blank sheet.
---@return table advert
function NativeBounties.GetAdvert()
    return handles.advert
end

-- ===================================================================
-- The Board
-- ===================================================================

--- Draws the board on the bounty poster props near the player: it loads the
--- game's flow block for it. The board shows while any resource shows it.
function NativeBounties.Show()
    showing = true
    if isRunning() then
        getCore():Show()
    end
end

--- Stops drawing the board for this resource; it goes off the props once no
--- resource shows it.
function NativeBounties.Hide()
    showing = false
    if isRunning() then
        getCore():Hide()
    end
end

--- Checks whether the board draws on the props now, whichever resource showed it.
---@return boolean
function NativeBounties.IsShown()
    return isRunning() and getCore():IsShown() == true
end

-- ===================================================================
-- Browsing
-- ===================================================================

--- Shows the board's prompts: Next and
--- Previous move the focus, and the others are events. One resource browses at
--- a time.
---@param options table? focus (the slot to start on), entities (the poster
--- props by slot), prompts (by name: a text, true or false) and camera (false
--- for none, or the prop the view frames from).
---@return boolean ok Whether the prompts opened.
---@return string? reason "busy", "bad options" or "notRunning".
function NativeBounties.Open(options)
    if not isRunning() then return false, "notRunning" end
    return getCore():Open(options)
end

--- Closes the browse this resource opened, cutting back to the gameplay camera.
--- options.keepCamera leaves the board's camera where it is until the next Open.
---@param reason string? The close event's reason; "script" by default.
---@param options table? keepCamera (boolean).
function NativeBounties.Close(reason, options)
    if isRunning() then
        getCore():Close(reason, options)
    end
end

--- Checks whether anybody browses the board.
---@return boolean
function NativeBounties.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Changes one prompt of the browse this resource opened.
---@param name string exit, pick, read, next, previous, up, down or legendary.
---@param value any A text, true for the game's own, or false to hide it.
---@return boolean ok False when this resource doesn't browse, or for a bad name
--- or value.
function NativeBounties.SetPrompt(name, value)
    if not isRunning() then return false end
    return getCore():SetPrompt(name, value) == true
end

--- Moves the focus of the browse this resource opened to a slot that shows
--- something.
---@param slot integer 1 to 3.
---@return boolean ok False when this resource doesn't browse, or the slot shows
--- nothing.
function NativeBounties.SetFocus(slot)
    if not isRunning() then return false end
    return getCore():SetFocus(slot) == true
end

--- Gets the focused slot of the browse, and the poster it shows.
---@return integer? slot Nil when nobody browses or no slot shows anything.
---@return table? poster The handle the slot shows.
function NativeBounties.GetFocus()
    if not isRunning() then return nil end

    local slot, id = getCore():GetFocus()
    return slot, handles[id]
end

--- Turns native-bounties' debug mode on or off, as its convar does.
---@param on boolean Whether debug mode is on.
function NativeBounties.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to one of the board's events: focus, pick, read, change, legendary,
--- close or start. A browse event's table has slot and poster (the focused
--- slot's handle), plus direction for change and reason for close.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@param options table? allResources: hear every resource's browses.
---@return fun() off Stops listening.
function NativeBounties.AddEventHandler(name, handler, options)
    options = type(options) == "table" and options or {}
    local off = listeners.Add(name, handler, "after", options.allResources == true)
    return off
end

--- Gets an event for handlers: the poster's id becomes its handle.
---@param event table? The event.
---@return table event
local function completeEvent(event)
    local complete = {}
    for key, value in pairs(event or {}) do
        complete[key] = value
    end

    complete.poster = handles[complete.poster]
    return complete
end

--- Runs what native-bounties asks of this resource.
---@param message table { call = "event", name, event, all }.
local function dispatch(message)
    if message.call ~= "event" then return nil end

    listeners.RunAfter(message.name, function()
        return completeEvent(message.event)
    end, message.all)

    return nil
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-bounties and gives it what we listen to, the keys we set
--- and the board we showed. A core that already has this resource registered
--- keeps what it has.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, function()
        local core = getCore()
        listeners.ResendListening()

        for id, keys in pairs(handleKeys) do
            for key, value in pairs(keys) do
                core:SetKey(id, key, value)
            end
        end

        if showing then
            core:Show()
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    listeners.RunAfter("start", {})
end)

register()
