-- Native Stats API, loaded in any resource with:
--     client_script "@native-stats/client/api.lua"
-- It defines the global NativeStats in that resource. A builder's function stays
-- here: the core keeps the builder by id and calls our dispatcher with a copy of
-- the page whenever it builds it. Open waits for the game to launch the stats
-- app, so call it from a thread

if NativeStats and NativeStats.__api then return end

-- This resource, and the core resource we talk to
local RESOURCE <const> = GetCurrentResourceName()
local CORE <const> = "native-stats"

NativeStats = { __api = true }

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

        error(("[NativeStats] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeStats",
    namespace = NativeStats,
})
local getCore <const> = helpers.GetCore
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local registerWithCore <const> = helpers.Register

-- This resource's builders by our own id: { page, build, coreId }. Our ids stay
-- the same when native-stats restarts and gives the builders new ones of its own
local builders = {}
local nextBuilder = 0

-- Our builder ids by the core's
local byCoreId = {}

-- The keys set through page handles, by page, and the builder that lays them over
-- each page
local pageKeys = {}
local keyBuilders = {}

-- The value that clears a key set through a page handle, so the game's or the
-- builders' value shows again
NativeStats.unset = { __nativeStatsUnset = true }

---@class StatsPage
---@field page string The page's name.
local Page = {}

--- Marks a text the game already has, by its text key, for any text of a page.
---@param key string The game's text key.
---@return table text A game text.
function NativeStats.GetGameText(key)
    return { __nativeGameText = key }
end

--- Opens the stats app: the first screen with the player's and the horse's tiles,
--- or one page alone. Call it from a thread.
---@param options table? page ("general", "health", "stamina", "deadeye" or
--- "horse", to open one page alone) and interrupts (a table of checks, or false
--- for none).
---@return boolean ok Whether the app opened.
---@return string? reason Why it didn't open: "open", "disabled", "unknownPage",
--- "hidden", "busy" or an interrupt's name such as "dead".
function NativeStats.Open(options)
    return getCore():Open(options)
end

--- Closes the stats app.
function NativeStats.Close()
    getCore():Close()
end

--- Checks whether the stats app is open, and which page it shows.
---@return boolean open
---@return string? page The page last shown, nil before any page showed.
function NativeStats.IsOpen()
    return getCore():IsOpen()
end

--- Builds the cards and the page that shows again, as after a value of a builder
--- changed. Does nothing while the app is closed.
function NativeStats.Refresh()
    getCore():Refresh()
end

--- Adds a builder for a page. build gets a copy of the page on every build, after
--- the game's values and the builders added before it.
---@param page string A page id, such as "general", or "index".
---@param build fun(page: table, context: table): table? Changes the page it
--- gets; a table it returns replaces the page. The context has page, ped, horse
--- and player.
---@return integer? builder Nil when build isn't a function or the page is
--- unknown.
function NativeStats.AddBuilder(page, build)
    if type(build) ~= "function" then return nil end

    local coreId = getCore():AddBuilder(page)
    if not coreId then return nil end

    nextBuilder = nextBuilder + 1
    builders[nextBuilder] = { page = page, build = build, coreId = coreId }
    byCoreId[coreId] = nextBuilder
    getCore():Refresh()
    return nextBuilder
end

--- Removes one of this resource's builders.
---@param builder integer The builder, as AddBuilder gave it.
---@return boolean removed False for a builder this resource doesn't have.
function NativeStats.RemoveBuilder(builder)
    local entry = builders[builder]
    if not entry then return false end

    builders[builder] = nil
    byCoreId[entry.coreId] = nil
    return getCore():RemoveBuilder(entry.coreId) == true
end

--- Gets a page as it shows now: the game's values with every builder applied.
---@param page string A page, or "index".
---@return table? page Nil when the page is unknown.
function NativeStats.GetPage(page)
    return getCore():GetPage(page)
end

-- ===================================================================
-- Pause Menu Flags, Completion Page and Benchmark Overlay
-- ===================================================================

--- Sets pause menu flags: photoMode, photoModeVisible, save, replay, abandon,
--- storyReplay, checklist, checklistToggle, hubStar, progressStar.
--- NativeStats.unset gives one back to the game.
---@param flags table Flag -> true, false or NativeStats.unset.
---@return boolean ok False when a flag or value was skipped.
function NativeStats.SetPauseFlags(flags)
    if type(flags) ~= "table" then return false end

    local patch = {}
    for key, value in pairs(flags) do
        patch[key] = value == NativeStats.unset and "unset" or value
    end

    return getCore():SetPauseFlags(patch) == true
end

--- Gets the pause menu flags resources set.
---@return table<string, boolean> flags
function NativeStats.GetPauseFlags()
    return getCore():GetPauseFlags()
end

--- Sets the story Total Completion page, or clears it with nil.
---@param page table? percent, title, description, image, tooltip, checklist, rows.
---@return boolean ok False when page isn't a table or nil.
function NativeStats.SetCompletion(page)
    return getCore():SetCompletion(page) == true
end

--- Gets the Total Completion page set.
---@return table? page
function NativeStats.GetCompletion()
    return getCore():GetCompletion()
end

--- Opens the story progress pages, whose Total Completion tile shows the page set.
--- Call it from a thread.
---@return boolean ok
---@return string? reason Why it didn't open: "noPage", "disabled", "busy" or an
--- interrupt's name such as "dead".
function NativeStats.OpenCompletion()
    return getCore():OpenCompletion()
end

--- Closes the story progress pages.
function NativeStats.CloseCompletion()
    getCore():CloseCompletion()
end

--- Shows the benchmark overlay with the live frame rate, or replaces what it
--- shows.
---@param options table? value (a text over the frame rate) and endScreen
--- (whether the end screen shows).
---@return boolean ok False when options isn't a table or nil.
function NativeStats.ShowBenchmark(options)
    return getCore():ShowBenchmark(options) == true
end

--- Hides the benchmark overlay.
function NativeStats.HideBenchmark()
    getCore():HideBenchmark()
end

--- Checks whether the benchmark overlay shows.
---@return boolean shown
function NativeStats.IsBenchmarkShown()
    return getCore():IsBenchmarkShown() == true
end

-- ===================================================================
-- Page Handles
-- ===================================================================

local PageMetatable <const> = { __index = createDynamicIndex(Page) }

--- Gets a handle that sets a page's keys one by one, as a builder of this resource
--- added the first time a key is set (after the builders added before it).
---@param page string A page id, such as "general", or "index".
---@return StatsPage page
function NativeStats.GetPageHandle(page)
    return setmetatable({ page = page }, PageMetatable)
end

--- Sets one key of the page, or several with a table. Nil or NativeStats.unset
--- gives the key back to the game and the builders.
---@param key string|table The page key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the page is unknown or the core isn't running.
function Page:Set(key, value)
    local patch = type(key) == "table" and key or {
        [key] = value == nil and NativeStats.unset or value,
    }
    local keys = pageKeys[self.page] or {}
    for name, entry in pairs(patch) do
        if entry == NativeStats.unset then
            keys[name] = nil
        else
            keys[name] = entry
        end
    end

    pageKeys[self.page] = keys
    if not keyBuilders[self.page] then
        local page = self.page
        keyBuilders[page] = NativeStats.AddBuilder(page, function(built)
            for name, entry in pairs(pageKeys[page] or {}) do
                built[name] = entry
            end
        end)

        return keyBuilders[page] ~= nil
    end

    NativeStats.Refresh()
    return true
end

--- Sets several keys at once, as page:Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok
function Page:Update(patch)
    return self:Set(type(patch) == "table" and patch or {})
end

--- Gets one key of the page as it shows now. Same as page:Get<Key>().
---@param key string? The page key; nil gives the whole page.
---@return any value
function Page:Get(key)
    local page = NativeStats.GetPage(self.page)
    if not page or key == nil then return page end
    return page[key]
end

--- Runs what native-stats asks of this resource: one of our builders.
---@param message table { call = "build", builder, page, context }.
---@return table? page The page to show; nil keeps the page as it was.
local function dispatch(message)
    if message.call ~= "build" then return nil end

    local builder = builders[byCoreId[message.builder] or 0]
    if not builder then return nil end

    local ok, result = pcall(builder.build, message.page, message.context)
    if not ok then
        print(("[NativeStats] Error: A page's builder failed:\n  Resource: %s\n  Page: %s\n  %s"):format(RESOURCE, tostring(message.context and message.context.page), tostring(result)))
        return nil
    end

    if type(result) == "table" then return result end
    return message.page
end

--- Registers our dispatcher with native-stats, and adds our builders again after
--- it restarted. A core that already has this resource registered adds nothing.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, function()
        byCoreId = {}
        for id, builder in pairs(builders) do
            local coreId = getCore():AddBuilder(builder.page)
            if coreId then
                builder.coreId = coreId
                byCoreId[coreId] = id
            else
                builders[id] = nil
            end
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE then return end

    register()
end)

register()
