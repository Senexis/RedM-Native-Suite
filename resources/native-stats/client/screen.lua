-- Opening and closing the game's stats app (stats_menu), and answering it while
-- it is open. The app's pages send the shown page and the focused row on the
-- pause menu's event channel: a page that shows is built and its rows written,
-- and a focused row writes its info box. The game can launch the app itself; a
-- watch notices that and takes it over. The pause menu's Player tile shows the
-- same screens and sends the same events, so while it is open (and the app
-- isn't) the pages are filled there too (Config.fillPauseMenu)

local Util <const> = NativeLib.Util
local Databinding <const> = NativeLib.Natives.Databinding
local App <const> = NativeLib.App
local Bind <const> = NativeLib.Bind
local Interrupts <const> = NativeLib.Interrupts
local AppSession <const> = NativeLib.AppSession
local UiEvents <const> = NativeLib.UiEvents
local Watches <const> = NativeLib.Watches
local UiEventTypes <const> = NativeLib.Enums.UiEventTypes
local Pages <const> = NativeStats.Pages
local Render <const> = NativeStats.Render
local Config <const> = NativeStats.Config

---@class Screen
---@field session table? The open app: pages (built, by id), shown (the page that
--- shows), row (the focused row), enabled, refreshedAt.
---@field pause table? The open pause menu, while the app isn't open: pages, shown,
--- row and refreshedAt, as session.
local Screen = {}
NativeStats.Screen = Screen

-- The UI app and the event channel its pages send on
local APP <const> = "stats_menu"
local CHANNEL <const> = "pause_menu"

-- The game's pause menu, whose Player tile shows the same screens
local PAUSE_APP <const> = "pause_menu"

-- The app's entries: each opens one page alone, and backing out of it closes the
-- app
local ENTRIES <const> = {
    general = "stats_general",
    health = "stats_health",
    stamina = "stats_stamina",
    deadeye = "stats_deadeye",
    horse = "stats_horse",
}

-- The page each select event says shows
local SELECTS <const> = {
    [Util.ToUnsigned(`PAUSE_UI_RPG_DETAIL_GENERAL_SELECT_EVENT`)] = "general",
    [Util.ToUnsigned(`PAUSE_UI_RPG_DETAIL_HEALTH_SELECT_EVENT`)] = "health",
    [Util.ToUnsigned(`PAUSE_UI_RPG_DETAIL_STAMINA_SELECT_EVENT`)] = "stamina",
    [Util.ToUnsigned(`PAUSE_UI_RPG_DETAIL_DEADEYE_SELECT_EVENT`)] = "deadeye",
    [Util.ToUnsigned(`PAUSE_UI_RPG_DETAIL_STATS_SELECT_EVENT`)] = "stats",
    [Util.ToUnsigned(`PAUSE_UI_RPG_DETAIL_HORSE_SELECT_EVENT`)] = "horse",
}

-- The hash a row sends when the player moves onto it
local ROW_FOCUS <const> = Util.ToUnsigned(`PAUSE_UI_RPG_DETAIL_ITEM_FOCUS`)

-- The int a row's container holds with its place in the list, from 0
local ROW_INDEX_FIELD <const> = "rpg_pause_item_index"

-- How long an open waits for the pages' texture dictionaries
local DICT_WAIT_MS <const> = 2000

--- Builds every page and the first screen.
---@return table<string, table> pages By id, with index.
local function buildAll()
    local pages = {}
    for _, id in ipairs(Pages.IDS) do
        pages[id] = Pages.Build(id)
    end

    pages.index = Pages.Build("index")
    return pages
end

--- Writes the first screen and the cards from built pages.
---@param pages table<string, table>
local function writeOverview(pages)
    Render.Index(pages.index, not pages.horse.hidden)
    Render.Cards(pages)
end

--- Gets what shows the pages now: the app, or else the pause menu.
---@return table? session
local function getShown()
    return Screen.session or Screen.pause
end

--- Writes the info box for the session's focused row.
local function writeInfo()
    local session = getShown()
    local page = session.pages[session.shown]
    if not page then return end

    Render.Info(page, session.row and page.rows and page.rows[session.row] or nil)
end

--- Builds a page again and writes it with its rows and the focused row's info box.
---@param id string The page.
---@param fresh boolean Whether the page just showed: the first stat row takes the
--- focus.
local function showPage(id, fresh)
    local session = getShown()
    local page = Pages.Build(id)
    session.pages[id] = page
    session.shown = id

    if fresh or not (page.rows and page.rows[session.row or 0]) then
        session.row = Render.GetFirstRow(page)
    end

    Render.Rows(page)
    writeInfo()
    if fresh then
        TriggerEvent(NativeStats.NAME .. ":page", id)
    end
end

--- Answers one of the app's events.
---@param event table As NativeLib.UiEvents reads it.
local function handle(event)
    local session = getShown()
    if event.event == UiEventTypes.ITEM_SELECTED then
        local id = SELECTS[event.hash]
        if id then
            Util.Trace(("The %s page was selected."):format(id))
            showPage(id, true)
        end
    elseif event.event == UiEventTypes.ITEM_FOCUSED and event.hash == ROW_FOCUS then
        local index = Databinding.ReadDataIntFromParent(event.datastore, ROW_INDEX_FIELD)
        Util.Trace(("Row %d was focused on the %s page."):format(index, tostring(session.shown)))
        if not session.shown then return end

        session.row = index + 1
        writeInfo()
    end
end

--- Writes the cards and the shown page again from the game's values and the
--- builders.
function Screen.Refresh()
    local session = getShown()
    if not session then return end

    session.refreshedAt = GetGameTimer()
    session.pages = buildAll()
    Bind.RequestImages(session.pages)
    writeOverview(session.pages)

    if session.shown then
        showPage(session.shown, false)
    end
end

-- Takes over the app when the game launched it itself; defined below
local adopt

--- Writes the pages again when Config.refreshIntervalMs passed since the last
--- refresh.
---@param session table The app's or the pause menu's session.
local function refreshWhenDue(session)
    local interval = Config.refreshIntervalMs or 0
    if interval > 0 and GetGameTimer() - session.refreshedAt >= interval then
        Screen.Refresh()
    end
end

-- The app's session: its UI events, the interrupts and the shown page's refresh,
-- every frame while it is open
local appSession = AppSession.Create({
    name = "stats",
    app = APP,
    channel = CHANNEL,
    onEvent = handle,
    onFrame = function()
        refreshWhenDue(Screen.session)
    end,
    onFinish = function(reason)
        Screen.session = nil
        Render.Reset()
        TriggerEvent(NativeStats.NAME .. ":closed", reason)
    end,
    adopt = function()
        adopt()
    end,
})

--- Begins the session on the app that runs now.
---@param pages table<string, table> The built pages.
---@param enabled table The interrupt checks, from Interrupts.GetEnabled.
---@param page string? The page the app opened on.
local function begin(pages, enabled, page)
    Screen.session = {
        pages = pages,
        shown = nil,
        row = nil,
        enabled = enabled,
        refreshedAt = GetGameTimer(),
    }

    if page then
        showPage(page, false)
    end

    appSession:Begin(enabled)
    TriggerEvent(NativeStats.NAME .. ":opened", page)
end

--- Opens the stats app.
---@param options table? page: "general", "health", "stamina", "deadeye" or "horse"
--- to open that page alone; interrupts: a table of check to true, "open", "close"
--- or false over the resource's interrupts, or false to turn every check off.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "unknownPage",
--- "hidden", "busy" or an interrupt's reason.
function Screen.Open(options)
    options = type(options) == "table" and options or {}
    if Screen.session then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end
    if options.page ~= nil and not ENTRIES[options.page] then return false, "unknownPage" end

    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end

    local pages = buildAll()
    if options.page and pages[options.page].hidden then return false, "hidden" end

    local entry = ENTRIES[options.page]
    if not App.CanLaunch(APP, entry) then return false, "busy" end

    Bind.WaitForDicts(Render.RequestImages(pages), DICT_WAIT_MS)
    if Screen.session then return false, "open" end

    writeOverview(pages)
    if not App.Launch(APP, entry) then return false, "busy" end

    begin(pages, enabled, options.page)
    return true
end

--- Takes over the app when the game launched it itself, or closes it when it can't
--- show.
function adopt()
    local enabled = Interrupts.GetEnabled()
    local refused
    if Interrupts.IsDisabled() then
        refused = "the suite's UIs are off"
    elseif Interrupts.GetReason(PlayerPedId(), enabled) then
        refused = "an interrupt applies"
    end

    if refused then
        appSession:Refuse(refused)
        return
    end

    local pages = buildAll()
    Bind.RequestImages(pages)
    writeOverview(pages)
    begin(pages, enabled, nil)
end

--- Closes the app.
---@param reason string? Why: "script" by default.
function Screen.Close(reason)
    appSession:Close(reason)
end

--- Checks whether the app is open, and which page shows.
---@return boolean open
---@return string? page The page last shown, nil on the first two screens or before
--- any page.
function Screen.IsOpen()
    local session = Screen.session
    if not session then return false end
    return true, session.shown
end

--- Closes the app at once, as when the resource stops, even when this copy of
--- the resource didn't open it.
function Screen.CloseNow()
    appSession:CloseNow()
end

-- ===================================================================
-- The Pause Menu
-- ===================================================================

--- Checks whether the pause menu's screens are to be filled now: it is open, and
--- the app isn't.
---@return boolean
local function isPauseShown()
    return Config.fillPauseMenu == true and not Screen.session and App.IsRunning(PAUSE_APP)
end

--- Runs a frame while the pause menu is open: its events, and the refresh.
local function runPause()
    if not isPauseShown() then
        Screen.pause = nil
        Watches.Start()
        return
    end

    UiEvents.Drain(CHANNEL, handle)
    refreshWhenDue(Screen.pause)
end

local startPause = Util.CreateLoop("stats pause menu", function()
    return Screen.pause ~= nil
end, runPause, 0)

--- Begins filling the pause menu's screens, as it opened.
local function beginPause()
    local pages = buildAll()
    Bind.RequestImages(pages)
    writeOverview(pages)
    Screen.pause = {
        pages = pages,
        shown = nil,
        row = nil,
        refreshedAt = GetGameTimer(),
    }
    Util.Trace("The pause menu opened. Filling its Player screens.")
    startPause()
end

-- While the pause menu is closed, notice it opening
Watches.Add("stats pause menu", function()
    return Screen.pause == nil and Config.fillPauseMenu == true
end, function()
    if isPauseShown() then
        beginPause()
    end
end)

Watches.Start()
