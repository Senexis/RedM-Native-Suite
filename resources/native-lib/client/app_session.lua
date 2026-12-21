-- An app session: the time one of a resource's UI apps is open, from the launch
-- (or the game's own launch, taken over) until it closes. One loop runs every
-- frame while it is open: it drains the app's UI events, closes the app when
-- something asked to close it, notices when the player closed it, and closes it on
-- the suite's interrupts and when a resource turns the suite's UIs off. An app
-- the game launches itself (from the pause menu or a toast) can be taken over:
-- while no session is open, a watch notices it running and calls adopt. The game
-- holds an app closed under the pause menu and runs it again once the menu
-- closes, so a watch closes it again then. Another app taking the screen stops
-- the open app without closing it: the session stays open while the app is still
-- active, and drives it again when the game runs it

local Util <const> = NativeLib.Util
local App <const> = NativeLib.App
local UiEvents <const> = NativeLib.UiEvents
local Interrupts <const> = NativeLib.Interrupts
local Watches <const> = NativeLib.Watches

-- How long a closed app may still run before the session closes it again
local CLOSE_RETRY_MS <const> = 1000

-- How long after the pause menu closes the game may take to run a closed app again
local RELAUNCH_WAIT_MS <const> = 2000

-- How long an app that another app took over is followed after the session closed
-- it, waiting for the game to run it again
local TAKEOVER_WAIT_MS <const> = 600000

---@class NativeLibAppSession
local AppSession = {}
NativeLib.AppSession = AppSession

---@class NativeLibAppSessionInstance
---@field definition table What AppSession.Create was given.
---@field open boolean Whether the session is open.
---@field closeReason string? Why it closes, once something asked it to.
---@field closing boolean Whether the app still runs after the session closed it,
--- which takes a few frames.
---@field watch table? The interrupts watched while it is open, from
--- Interrupts.Watch.
---@field beganAt integer? When the session began, so an app that runs a few
--- frames after its launch isn't taken as closed.
---@field seenRunning boolean Whether the app was seen running since the session
--- began.
---@field refused boolean? Whether the app it closes was one the game launched and
--- the resource refused.
---@field closedAt integer? When the session last closed the app, until it stops.
---@field pausedAt integer? When the pause menu last showed while a closed app was
--- followed.
---@field takenOver boolean? Whether the open app stopped under another app that
--- took the screen while it stays active, so the session waits for it.
---@field takenOverAt integer? When a close was asked while another app had the
--- screen, until the app runs again or TAKEOVER_WAIT_MS passed.
local Session = {}
Session.__index = Session

--- Checks whether the pause menu shows.
---@return boolean shown
local function isPauseMenuShown()
    return type(IsPauseMenuActive) == "function" and Util.IsTrue(IsPauseMenuActive())
end

--- Ends the session after the app closed.
---@param session NativeLibAppSessionInstance
---@param reason string Why it closed.
local function finish(session, reason)
    if not session.open then return end

    session.open = false
    session.closeReason = nil
    session.closing = true
    session.watch = nil

    local interrupt = session.interrupt
    session.interrupt = nil
    local onFinish = session.definition.onFinish
    if onFinish then
        onFinish(reason, interrupt)
    end

    Watches.Start()
end

--- Ends the session of an app that stopped on its own: the player closed it, the
--- game did, or the pause menu took the screen. The app is followed afterwards
--- when the game may run it again.
---@param session NativeLibAppSessionInstance
local function finishStopped(session)
    local definition = session.definition

    -- The pause menu stops the app and runs it again once it closes, so
    -- an app that stopped under it is followed as one the session closed
    if isPauseMenuShown() then
        session.closedAt = GetGameTimer()
    elseif session.watch and not Interrupts.IsDisabled() then
        -- The game closes some apps itself on what also interrupts them, as the
        -- satchel in deep water: pass that on so the player is told why
        session.watch.checkedAt = nil
        session.interrupt = Interrupts.Check(session.watch)
    end

    finish(session, definition.backReason or "back")
end

--- Closes the app a session was asked to close, then ends the session.
---@param session NativeLibAppSessionInstance
---@param reason string Why it closes.
local function closeAsked(session, reason)
    local definition = session.definition
    if App.IsRunning(definition.app) then
        if definition.onClosing then
            definition.onClosing(reason)
        end

        App.Close(definition.app)
        session.closedAt = GetGameTimer()
    elseif session.takenOver then
        -- The game runs the app again once the app over it closes: follow it
        session.takenOverAt = GetGameTimer()
        session.closedAt = session.takenOverAt
    end

    finish(session, reason)
end

--- Closes the session when the suite's UIs are off or an interrupt it watches
--- happened.
---@param session NativeLibAppSessionInstance
local function checkInterrupts(session)
    if Interrupts.IsDisabled() then
        session:Close("disabled")
        return
    end

    local interrupt = Interrupts.Check(session.watch)
    if interrupt then
        session.interrupt = interrupt
        session:Close("interrupt")
    end
end

--- Follows whether the open app still runs, ending the session when it stopped
--- and isn't active under another app.
---@param session NativeLibAppSessionInstance
---@return boolean running Whether the app runs, so the frame goes on.
local function followRunning(session)
    local definition = session.definition
    if App.IsRunning(definition.app) then
        session.seenRunning = true
        session.takenOver = nil
        return true
    end

    -- An app stops running while another app or the pause menu takes the screen but
    -- stays active, and the game runs it again once that one closes. A real close
    -- stops it being active on the same frame. The interrupts still apply
    if session.seenRunning and App.IsActive(definition.app) then
        session.takenOver = true
        checkInterrupts(session)
        return false
    end

    -- A launched app can take a few frames to run
    if not session.seenRunning and GetGameTimer() - session.beganAt < NativeLib.GetLaunchWaitMs() then
        return false
    end

    finishStopped(session)
    return false
end

--- Runs every frame while the session is open.
---@param session NativeLibAppSessionInstance
local function tick(session)
    -- Drain the app's events. Events of an app that stopped without the session
    -- closing it, such as one closed from outside, are dropped rather than acted on
    local definition = session.definition
    local running = App.IsRunning(definition.app)
    if definition.channel and definition.onEvent then
        if running or not session.seenRunning then
            UiEvents.Drain(definition.channel, definition.onEvent)
        else
            UiEvents.Clear(definition.channel)
        end
    end

    -- Close the app when something asked to, else follow whether it still runs
    if not session.open then return end
    if session.closeReason then
        closeAsked(session, session.closeReason)
        return
    end

    local driven = followRunning(session)
    if not session.open then return end

    -- The resource's world-side work (cameras, timers) runs while the app is held
    -- under another app too; only its UI work waits for the app to run
    if definition.onWorldFrame then
        local reason = definition.onWorldFrame(not driven)
        if not session.open then return end
        if reason then
            session:Close(reason)
            return
        end
    end

    if not driven then return end

    -- Let the resource close it, then check the interrupts
    if definition.onFrame then
        local reason = definition.onFrame()
        if not session.open then return end
        if reason then
            session:Close(reason)
            return
        end
    end

    checkInterrupts(session)
end

--- Follows an app the session closed until it stops, closing it again when it
--- still runs a while after the pause menu is gone.
---@param session NativeLibAppSessionInstance
local function followClosing(session)
    local definition = session.definition
    local app = definition.app
    local paused = isPauseMenuShown()

    -- No session reads a closed app's events, so none may wait for the next one
    if definition.channel then
        UiEvents.Clear(definition.channel)
    end

    if not App.IsRunning(app) then
        -- A refused app that stopped is done with: the next time it runs, such as
        -- from the pause menu again, adopt checks it again
        if not session.refused then
            if paused then
                session.pausedAt = GetGameTimer()
                return
            end

            -- The game runs the app again a few frames after the pause menu closes
            if session.pausedAt and GetGameTimer() - session.pausedAt < RELAUNCH_WAIT_MS then
                return
            end

            -- An app another one took over runs again once that one closes
            if session.takenOverAt and GetGameTimer() - session.takenOverAt < TAKEOVER_WAIT_MS then
                return
            end
        end

        session.closing = false
        session.refused = false
        session.closedAt = nil
        session.pausedAt = nil
        session.takenOverAt = nil
        return
    end

    -- The app runs again, so the takeover is over: close it once and stop waiting
    session.takenOverAt = nil

    if paused then
        session.pausedAt = GetGameTimer()
    end

    -- An app the player closed and opened again is theirs, not one to close again
    if paused or not session.closedAt or GetGameTimer() - session.closedAt < CLOSE_RETRY_MS then
        return
    end

    Util.Trace("A closed UI app runs again. Closing it again.", { { "App", app } })
    App.Close(app, true)
    session.closedAt = GetGameTimer()
end

--- Watches an adoptable app while no session is open: passes its UI events to
--- onIdleEvent, follows it while it closes and adopts it when it runs.
---@param session NativeLibAppSessionInstance
local function watchIdle(session)
    local definition = session.definition
    Watches.Add(definition.name, function()
        return not session.open
    end, function()
        if definition.channel and definition.onIdleEvent then
            UiEvents.Drain(definition.channel, function(event)
                Util.Trace("A UI app sent an event while it isn't open:", {
                    { "App", definition.app },
                    { "Event", Util.ToHex(event.event) },
                    { "Hash", Util.ToHex(event.hash) },
                })
                definition.onIdleEvent(event)
            end)
        end

        if session.closing then
            followClosing(session)
        elseif App.IsRunning(definition.app) then
            definition.adopt()
        end
    end)
end

--- Creates an app session. A resource makes one for each of its apps on load.
---@param definition table name, app, channel, onEvent, onFrame, onWorldFrame,
--- onClosing, onFinish, backReason, adopt, onIdleEvent (see guide).
---@return NativeLibAppSessionInstance session
function AppSession.Create(definition)
    -- Listen on the app's channel, then make the session and its frame loop
    if definition.channel then
        App.AddChannel(definition.app, definition.channel)
    end

    local session = setmetatable({
        definition = definition,
        open = false,
        closeReason = nil,
        closing = false,
        watch = nil,
        beganAt = nil,
        seenRunning = false,
    }, Session)

    session.startLoop = Util.CreateLoop(definition.name, function()
        return session.open
    end, function()
        tick(session)
    end, 0)

    -- Watch the app while the session is closed: an adoptable app always, any
    -- other while it still closes
    if definition.adopt then
        watchIdle(session)
    else
        Watches.Add(definition.name, function()
            return session.closing and not session.open
        end, function()
            followClosing(session)
        end)
    end

    Watches.Start()

    return session
end

--- Begins the session on the app that runs now, watching the interrupts that are
--- on.
---@param enabled table The interrupt checks, from Interrupts.GetEnabled.
function Session:Begin(enabled)
    self.open = true
    self.closeReason = nil
    self.closing = false
    self.refused = false
    self.watch = Interrupts.Watch(enabled)
    self.beganAt = GetGameTimer()
    self.seenRunning = false
    self.closedAt = nil
    self.pausedAt = nil
    self.takenOver = nil
    self.takenOverAt = nil
    self.startLoop()
end

--- Asks the open session to close, on its next frame. The first reason given stays.
---@param reason string? Why: "script" by default.
---@return boolean asked False when it isn't open.
function Session:Close(reason)
    if not self.open then return false end

    self.closeReason = self.closeReason or reason or "script"
    return true
end

--- Closes the app at once, as when the resource stops and no frame follows. The app
--- closes even when this session didn't open it, such as one left running by a copy
--- of the resource that stopped.
---@param reason string? Why: "stopped" by default.
function Session:CloseNow(reason)
    if App.IsRunning(self.definition.app) then
        App.Close(self.definition.app, true)
        self.closing = true
        self.closedAt = GetGameTimer()
    end

    finish(self, reason or "stopped")
end

--- Closes an app the game launched that the resource won't take over, with a debug
--- warning.
---@param why string Why it closes, for the warning.
function Session:Refuse(why)
    Util.DebugWarn(NativeLib.RESOURCE, "The game launched a UI app, which closes:", {
        { "App", self.definition.app },
        { "Reason", why },
    })
    App.Close(self.definition.app, true)
    self.closing = true
    self.refused = true
    self.closedAt = GetGameTimer()
end

--- Checks whether the session is open.
---@return boolean
function Session:IsOpen()
    return self.open
end

--- Checks whether the session still follows an app it closed, which the pause menu
--- may run again.
---@return boolean
function Session:IsClosing()
    return self.closing == true
end

--- Gets why the open session closes, once something asked it to.
---@return string? reason
function Session:GetCloseReason()
    return self.closeReason
end
