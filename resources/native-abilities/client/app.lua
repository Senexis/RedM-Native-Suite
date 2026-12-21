-- Opening and closing the game's abilities app. The pages are filled from the
-- cards and slots before the app launches, so the app's load event can proceed at
-- once. The game can launch the app itself too (from its wheel or pause menu):
-- while the app isn't open, a watch listens for its load event and fills the pages
-- before it proceeds. While it is open, one loop drains its UI events, writes the
-- pages again after a card or slot changed, notices when the player closed it, and
-- closes it on the suite's interrupts

local Util <const> = NativeLib.Util
local App <const> = NativeLib.App
local Flow <const> = NativeLib.Flow
local UiEvents <const> = NativeLib.UiEvents
local Interrupts <const> = NativeLib.Interrupts
local Consumers <const> = NativeLib.Consumers
local Text <const> = NativeLib.Text
local Watches <const> = NativeLib.Watches
local AppSession <const> = NativeLib.AppSession
local Events <const> = NativeAbilities.Events
local State <const> = NativeAbilities.State
local Render <const> = NativeAbilities.Render

---@class AbilitiesApp
local AbilitiesApp = {}
NativeAbilities.AbilitiesApp = AbilitiesApp

-- The UI app, its event channel and its state machine, which share one name
local APP <const> = "abilities"

-- The launcher entries the game's own wheel and player menu use: each loads the
-- page title's template (pause/title), which the empty entry doesn't.
-- FromPlayerMenu sends the load event for another player's loadout
local ENTRY <const> = "FromWheel"
local REMOTE_ENTRY <const> = "FromPlayerMenu"

-- The load events the launcher sends, and the transitions that answer them
local NEW_PAGE <const> = Util.ToUnsigned(`NEW_PAGE`)
local LOAD_EVENTS <const> = {
    [Util.ToUnsigned(`ABILITY_CARD_UI_EVENT_MENU_LOAD_LOCAL_PLAYER_EVENT`)] = true,
    [Util.ToUnsigned(`ABILITY_CARD_UI_EVENT_MENU_LOAD_EVENT`)] = true,
}
local PROCEED <const> = `proceed`
local EXIT <const> = `exit`

--- Handles one UI event: the launcher's load event here, everything else in
--- Events.
---@param event table The event, as NativeLib.UiEvents gives it.
local function handleEvent(event)
    if event.event == NEW_PAGE and LOAD_EVENTS[event.hash] then
        if not Flow.RequestTransition(APP, PROCEED) then
            Flow.RequestTransition(APP, EXIT)
        end

        return
    end

    Events.Handle(event)
end

-- The app's session: its UI events and the interrupts, every frame while it is
-- open
local appSession = AppSession.Create({
    name = "abilities",
    app = APP,
    channel = APP,
    onEvent = handleEvent,
    onFrame = function()
        if State.dirty then
            State.dirty = false
            Events.Refresh()
        end
    end,
    onFinish = function(reason)
        State.Stop()
        -- The HUD's loadout is written again as the player's own once closed
        State.dirty = true
        Consumers.Emit(nil, "close", { reason = reason })
    end,
})

--- Starts the session and fills the pages, before the app shows them.
---@param remote string? The name to show when the loadout is another player's,
--- only looked at.
local function start(remote)
    State.Start(remote)
    State.SetCategoryForSlot(1)
    State.dirty = false
    Render.All()
end

--- Begins watching the open app: its interrupts and its UI events, every frame.
---@param enabled table The interrupt checks, from Interrupts.GetEnabled.
local function begin(enabled)
    appSession:Begin(enabled)
    Consumers.Emit(nil, "open", { remote = State.session.remote })
end

--- Opens the abilities app.
---@param options table? remote: a name, to show the cards as another player's
--- loadout that can only be looked at; interrupts: a table of check to true,
--- "open", "close" or false over the resource's interrupts, or false to turn every
--- check off.
---@return boolean ok
---@return string? reason Why it didn't open.
function AbilitiesApp.Open(options)
    options = type(options) == "table" and options or {}
    if State.session then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end
    local remote = options.remote ~= nil and Text.ToString(options.remote) or nil
    local entry = ENTRY
    if remote then
        entry = REMOTE_ENTRY
    end

    if not App.CanLaunch(APP, entry) then return false, "busy" end

    start(remote)
    local launched = App.Launch(APP, entry)
    if not launched then
        State.Stop()
        return false, "busy"
    end

    begin(enabled)
    return true
end

--- Answers the game's own launch of the app (from its wheel or pause menu), which
--- waits on the load event: fills the pages and proceeds, or exits when an
--- interrupt applies.
local function adopt()
    local enabled = Interrupts.GetEnabled()
    if Interrupts.IsDisabled() or Interrupts.GetReason(PlayerPedId(), enabled) ~= nil or State.session or not App.IsRunning(APP) then
        Util.DebugWarn("abilities", "The game launched the abilities app, which exits:", {
            { "Reason", "an interrupt applies, or it is already open or closed" },
        })
        Flow.RequestTransition(APP, EXIT)
        Watches.Start()
        return
    end

    start(nil)
    if not Flow.RequestTransition(APP, PROCEED) then
        State.Stop()
        Flow.RequestTransition(APP, EXIT)
        Watches.Start()
        return
    end

    begin(enabled)
end

-- While the app isn't open, listen on its channel for the load event the game
-- sends when it launches the app itself; other events there are read and dropped,
-- as nothing shows. A card or slot that changed meanwhile is written for the HUD
-- and the weapon wheel
Watches.Add("abilities", function()
    return State.session == nil
end, function()
    if State.dirty then
        State.dirty = false
        Render.Hud()
    end

    UiEvents.Drain(APP, function(event)
        Util.Trace("The abilities app sent an event while it isn't open:", {
            { "Event", Util.ToHex(event.event) },
            { "Hash", Util.ToHex(event.hash) },
        })

        if event.event == NEW_PAGE and LOAD_EVENTS[event.hash] then
            adopt()
        end
    end)
end)

-- The HUD and the weapon wheel show the loadout from the start, as the game
-- writes it when it loads
State.dirty = false
Render.Hud()
Watches.Start()

--- Closes the app.
---@param reason string? Why: "script" by default.
function AbilitiesApp.Close(reason)
    appSession:Close(reason)
end

--- Checks whether the app is open.
---@return boolean
function AbilitiesApp.IsOpen()
    return appSession:IsOpen()
end

--- Closes the app at once, as when the resource stops. The app closes even when
--- this copy of the resource didn't open it, such as one left running by a copy
--- that stopped.
function AbilitiesApp.CloseNow()
    appSession:CloseNow()
end
