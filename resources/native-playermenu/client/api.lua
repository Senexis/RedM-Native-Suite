-- Native Player Menu API, loaded in any resource with:
--     client_script "@native-playermenu/client/api.lua"
-- It defines the global NativePlayerMenu in that resource. Each page of the
-- player menu is one handle (NativePlayerMenu.GetPage(id)) with a setter for each
-- property the page's screen shows. When native-playermenu restarts, we give it
-- the keys we set again

if NativePlayerMenu and NativePlayerMenu.__api then return end

-- The resource we talk to
local CORE <const> = "native-playermenu"

-- The pages
local PAGES <const> = {
    main = true,
    camp = true,
    campSize = true,
    campLocation = true,
    stables = true,
    options = true,
    jobs = true,
    matchmaking = true,
    emotes = true,
    walkStyles = true,
    gunSpinning = true,
    players = true,
    playerOptions = true,
    posses = true,
    posse = true,
    posseSettings = true,
    posseCreate = true,
    moonshine = true,
    telegrams = true,
    cloudDrop = true,
    animalSightings = true,
    bountyReplay = true,
    horses = true,
    vehicles = true,
    gfhMissions = true,
    minigame = true,
    postOffice = true,
    invites = true,
    log = true,
}

-- The events: the menu's, and "start", which this API raises when
-- native-playermenu starts again
local EVENTS <const> = {
    opened = true,
    closed = true,
    focus = true,
    select = true,
    change = true,
    start = true,
}

NativePlayerMenu = { __api = true }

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

        error(("[NativePlayerMenu] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativePlayerMenu",
    namespace = NativePlayerMenu,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local printWarning <const> = helpers.PrintWarning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch, as in
--- `page:Update({ footer = NativePlayerMenu.unset })`. A nil in a patch leaves the
--- key as it is.
NativePlayerMenu.unset = { __nativePlayerMenuUnset = true }

-- The keys we set, by page, and the page handles
local pageKeys = {}
local handles = {}

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    unknownMessage = 'The events are "opened", "closed", "focus", "select", "change" and "start". Not listening.',
})

-- ===================================================================
-- Pages
-- ===================================================================

local Page = {}

--- Sets one key of the page, or several from a table. The last resource to set a
--- key wins, and the keys stay while the menu is closed.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value; nil gives the key back to its default.
---@return boolean ok False when the core refused the key or value (the F8
--- console says why).
function Page:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end

    local details = { { "Page", self.id }, { "Key", tostring(key) } }
    if not setIfRunning("SetKey", details, self.id, key, value) then return false end

    pageKeys[self.id][key] = value
    return true
end

--- Changes several keys of the page at once. NativePlayerMenu.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Page:Update(patch)
    return self:Set(type(patch) == "table" and patch or {})
end

--- Gets one key of the page as it shows, whichever resource set it. Same as
--- page:Get<Key>().
---@param key string The key.
---@return any value
function Page:Get(key)
    if not isRunning() then return pageKeys[self.id][key] end
    return getCore():GetKey(self.id, key)
end

--- Gets a page's handle: "main", "camp", "campSize", "campLocation", "stables",
--- "horses", "vehicles", "options", "jobs", "matchmaking", "emotes", "walkStyles",
--- "gunSpinning", "players", "playerOptions", "posses", "posse", "posseSettings",
--- "posseCreate", "moonshine", "telegrams", "cloudDrop", "animalSightings",
--- "bountyReplay", "gfhMissions", "minigame", "postOffice", "invites" or "log".
---@param id string The page.
---@return table? page Nil for a page the menu doesn't have.
function NativePlayerMenu.GetPage(id)
    if not PAGES[id] then
        printWarning('The pages are "main", "camp", "campSize", "campLocation", "stables", "horses", "vehicles", "options", "jobs", "matchmaking", "emotes", "walkStyles", "gunSpinning", "players", "playerOptions", "posses", "posse", "posseSettings", "posseCreate", "moonshine", "telegrams", "cloudDrop", "animalSightings", "bountyReplay", "gfhMissions", "minigame", "postOffice", "invites" and "log".', {
            { "Page", tostring(id) },
        })
        return nil
    end

    if not handles[id] then
        pageKeys[id] = {}
        handles[id] = setmetatable({ id = id, __nativePlayerMenuPage = true }, {
            __index = createDynamicIndex(Page),
        })
    end

    return handles[id]
end

--- Opens the menu, as its pages are set. Call it from a thread: it waits for the
--- pictures and for the game to launch the menu.
---@param options table? page, the page it opens on ("main" by default,
--- "campSize", "matchmaking", "emotes", "moonshine", "telegrams", "cloudDrop",
--- "animalSightings", "bountyReplay", "gfhMissions", "minigame",
--- "minigameLanding", "minigameJoin", "postOffice", "invites" or "log"), and
--- interrupts, changing the core's for this open (or false for none).
---@return boolean ok
---@return string? reason Why it didn't open: "stopped" (native-playermenu isn't
--- started), "page", "open", "disabled", "busy", or the name of an interrupt that
--- stops the player opening a menu now.
function NativePlayerMenu.Open(options)
    if not isRunning() then return false, "stopped" end
    return getCore():Open(options)
end

--- Closes the menu this resource opened, with its close animation.
---@return boolean closing False when this resource has no menu open.
function NativePlayerMenu.Close()
    if not isRunning() then return false end
    return getCore():Close() == true
end

--- Moves the menu this resource opened to a screen no row links: "positions"
--- (Member Positions, from the posse settings) or "vehicleSpecialty" (from the
--- vehicle stables).
---@param name string The screen.
---@return boolean ok
---@return string? reason Why it didn't move, such as "from" (the menu isn't on
--- the screen that links it), "screen", "owner" or "closed".
function NativePlayerMenu.Show(name)
    if not isRunning() then return false, "stopped" end
    return getCore():Show(name)
end

--- Checks whether the menu is open, whichever resource opened it.
---@return boolean
function NativePlayerMenu.IsOpen()
    if not isRunning() then return false end
    return getCore():IsOpen() == true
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

--- Listens to an event of the menu this resource opened: "opened", "closed",
--- "focus", "select" or "change", or "start" when native-playermenu started again.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativePlayerMenu.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

--- Answers what native-playermenu sends this resource: the menu's events.
---@param message table { call = "event", name, event }.
local function dispatch(message)
    if message.call ~= "event" or not EVENTS[message.name] then return end

    local event = type(message.event) == "table" and message.event or {}
    raise(message.name, event)
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-playermenu and gives it the keys we set. A core that
--- already has this resource registered keeps what it has.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, function()
        for page, keys in pairs(pageKeys) do
            for key, value in pairs(keys) do
                getCore():SetKey(page, key, value)
            end
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    raise("start", {})
end)

register()
