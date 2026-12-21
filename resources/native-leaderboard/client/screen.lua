-- The board's screens: the game's leaderboards app at its standings or results
-- entry, the hold key that shows the standings, and the mini leaderboard's HUD
-- context. While a screen is open, one loop drains the results' events, notices
-- when the app closed, follows the hold key, moves a board's cursor and closes the
-- screen on the suite's interrupts

local Util <const> = NativeLib.Util
local App <const> = NativeLib.App
local Interrupts <const> = NativeLib.Interrupts
local Consumers <const> = NativeLib.Consumers
local Prompts <const> = NativeLib.Prompts
local Watches <const> = NativeLib.Watches
local AppSession <const> = NativeLib.AppSession
local Config <const> = NativeLeaderboard.Config
local State <const> = NativeLeaderboard.State
local Render <const> = NativeLeaderboard.Render

---@class Screen
---@field open string? The screen open now: "standings" or "results".
---@field board table? The board whose screen is open.
---@field held boolean Whether the hold key opened the screen.
---@field heldSince integer? When the hold key opened the screen.
---@field heldLastAt integer? When the hold key last read pressed.
---@field mini boolean Whether the mini leaderboard's HUD context is on.
local Screen = {
    open = nil,
    board = nil,
    held = false,
    mini = false,
}
NativeLeaderboard.Screen = Screen

-- The UI app, its entry points, and the channel the results send their prompts on
local APP <const> = "leaderboards"
local ENTRIES <const> = {
    standings = "leaderboard",
    results = "post_match",
}
local CHANNEL <const> = "generic_postmatch_ui_events"

-- The transition the game's scripts request once the standings launched
local TO_LEADERBOARD <const> = "to_leaderboard"

-- The sound sets the screens' sounds are in, prepared before the first one plays
local SOUND_SETS <const> = { "MP_Leaderboard_Sounds", "RDRO_Winners_Screen_Sounds" }

-- The pause menu's app, closed at once over a screen a script opened
local PAUSE_MENU <const> = "pause_menu"

-- The mini leaderboard's HUD context
local MINI_CONTEXT <const> = "HUD_CTX_MP_LEADERBOARD_MINI"

-- The input context the game sets every frame its standings show while the key is
-- held, which keeps the key readable while the app runs
local HOLD_CONTEXT_SLOT <const> = 5
local HOLD_CONTEXT <const> = "ONLINELEADERBOARDOVERRIDE"

-- The results' prompts, by the hash their ITEM_SELECTED event carries
local ITEM_SELECTED <const> = Util.ToUnsigned(`ITEM_SELECTED`)
local ACTIONS <const> = {
    [Util.ToUnsigned(`GENERIC_POSTMATCH_UI_ACCEPT`)] = "accept",
    [Util.ToUnsigned(`GENERIC_POSTMATCH_UI_BACK`)] = "back",
    [Util.ToUnsigned(`GENERIC_POSTMATCH_UI_MENU_OPTION`)] = "option",
    [Util.ToUnsigned(`GENERIC_POSTMATCH_UI_TOGGLE`)] = "toggle",
    [Util.ToUnsigned(`GENERIC_POSTMATCH_UI_REVEAL_SCOREBOARD`)] = "reveal",
    [Util.ToUnsigned(`GENERIC_POSTMATCH_UI_LIKE`)] = "like",
    [Util.ToUnsigned(`GENERIC_POSTMATCH_UI_DISLIKE`)] = "dislike",
}

-- How long opening waits for a screen that is closing
local CLOSE_WAIT_MS <const> = 1000

-- A held key reads pressed only now and then on a keyboard (at the press, again
-- after about half a second, then every ~150 ms), so the hold key counts as let
-- go only once it hasn't read pressed for FIRST_GAP_MS early in the hold, then
-- for GAP_MS
local FIRST_GAP_MS <const> = 700
local GAP_MS <const> = 200

-- The open screen's app session, made below
local appSession

-- Whether the sound sets were prepared
local prepared = false

--- Plays one of the sounds Config.sounds names.
---@param name string The sound's key.
local function playSound(name)
    local sound = Config.sounds and Config.sounds[name]
    if not sound then return end

    if not prepared then
        prepared = true
        for _, soundSet in ipairs(SOUND_SETS) do
            PrepareSoundset(soundSet, true)
        end
    end

    Prompts.PlaySound(sound[1], sound[2])
end

--- Tells the board's owner about an action, and gets whether the core does what it
--- does by default.
---@param board table
---@param action string
---@param row any The id of the row the action is about, as for focus.
---@return boolean default False when the owner's onAction returned false.
function Screen.Tell(board, action, row)
    TriggerEvent(NativeLeaderboard.NAME .. ":action", action, board.owner, row)
    local result = Consumers.Call(board.owner, {
        call = "action",
        id = board.id,
        action = action,
        row = row,
    })
    return result ~= false
end

-- How far the scroll axis goes before it counts as a press
local AXIS_PRESS <const> = 0.5

-- Each axis's last direction by name: -1, 0 or 1. A press moves once, when the
-- axis first goes past AXIS_PRESS
local axisSteps = {}

-- The input probe's convar (native_leaderboard_input_probe = 1): each frame a
-- screen shows, one line with every PROBE_CONTROLS reading that isn't zero, on
-- the PROBE_PADS, read before the screen turns any control off
local PROBE_CONVAR <const> = "input_probe"
local PROBE_PADS <const> = { 0, 2 }
local PROBE_CONTROLS <const> = {
    "INPUT_FRONTEND_UP",
    "INPUT_FRONTEND_DOWN",
    "INPUT_FRONTEND_AXIS_Y",
    "INPUT_FRONTEND_SCROLL_AXIS_Y",
    "INPUT_FRONTEND_RIGHT_AXIS_Y",
    "INPUT_GAME_MENU_SCROLL_FORWARD",
    "INPUT_GAME_MENU_SCROLL_BACKWARD",
    "INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD",
    "INPUT_DOCUMENT_SCROLL",
    "INPUT_DOCUMENT_SCROLL_UP_ONLY",
    "INPUT_DOCUMENT_SCROLL_DOWN_ONLY",
    "INPUT_CURSOR_SCROLL_UP",
    "INPUT_CURSOR_SCROLL_DOWN",
    "INPUT_NEXT_WEAPON",
    "INPUT_PREV_WEAPON",
    "INPUT_SELECT_NEXT_WEAPON",
    "INPUT_SELECT_PREV_WEAPON",
    "INPUT_SNIPER_ZOOM",
    "INPUT_SNIPER_ZOOM_IN_ONLY",
    "INPUT_SNIPER_ZOOM_OUT_ONLY",
    "INPUT_RADIAL_MENU_SLOT_NAV_NEXT_ALTERNATE",
    "INPUT_RADIAL_MENU_SLOT_NAV_PREV_ALTERNATE",
}

-- The frames the probe ran, numbering its lines
local probeFrame = 0

--- Reads what a control does on a pad this frame: JP / DJP just pressed, DJR
--- disabled just released, N / DN normals.
---@param pad integer
---@param control integer The control's hash.
---@return string[] found Empty when the control rests.
local function probeControl(pad, control)
    local found = {}
    if Util.IsTrue(IsControlJustPressed(pad, control)) then
        found[#found + 1] = "JP"
    end

    if Util.IsTrue(IsDisabledControlJustPressed(pad, control)) then
        found[#found + 1] = "DJP"
    end

    if Util.IsTrue(IsDisabledControlJustReleased(pad, control)) then
        found[#found + 1] = "DJR"
    end

    local normal = GetControlNormal(pad, control) or 0.0
    if normal ~= 0.0 then
        found[#found + 1] = ("N=%.3f"):format(normal)
    end

    local disabledNormal = GetDisabledControlNormal(pad, control) or 0.0
    if disabledNormal ~= 0.0 then
        found[#found + 1] = ("DN=%.3f"):format(disabledNormal)
    end

    return found
end

--- Prints the probe's line for this frame when its convar is on and a control
--- reads: JP / DJP just pressed, DJR disabled just released, N / DN normals.
local function probeInputs()
    if not Util.IsConvarOn(NativeLib.GetConvarName(PROBE_CONVAR)) then return end

    probeFrame = probeFrame + 1
    local parts = {}
    for _, name in ipairs(PROBE_CONTROLS) do
        local control = Util.GetHash(name)
        for _, pad in ipairs(PROBE_PADS) do
            local found = probeControl(pad, control)
            if #found > 0 then
                parts[#parts + 1] = ("%s pad%d %s"):format(name, pad, table.concat(found, " "))
            end
        end
    end

    if #parts > 0 then
        print(("[NativeLeaderboard] Probe frame %d: %s"):format(probeFrame, table.concat(parts, "; ")))
    end
end

--- Turns the controls named off this frame and checks whether one was pressed.
---@param names string[]?
---@return boolean pressed
local function readPresses(names)
    local pressed = false
    for _, name in ipairs(names or {}) do
        local control = Util.GetHash(name)
        DisableControlAction(0, control, true)
        pressed = pressed or Util.IsTrue(IsDisabledControlJustPressed(0, control))
    end

    return pressed
end

--- Turns the axes off this frame and gets the step the first one that moved just
--- made: -1 up, 1 down, 0 while they rest or stay pressed.
---@param names string[]?
---@return integer step
local function readAxes(names)
    local step = 0
    for _, name in ipairs(names or {}) do
        local control = Util.GetHash(name)
        DisableControlAction(0, control, true)
        local value = GetDisabledControlNormal(0, control) or 0.0
        local direction = value >= AXIS_PRESS and 1 or (value <= -AXIS_PRESS and -1 or 0)
        if step == 0 and direction ~= (axisSteps[name] or 0) then
            step = direction
        end
        axisSteps[name] = direction
    end

    return step
end

--- Moves the board's cursor with the up and down controls while its list shows:
--- the highlight goes to the next player row and the owner hears focus with its
--- id.
---@param board table
local function moveCursor(board)
    if not board.cursor or (Screen.open == "results" and not board.revealed) then return end

    for _, name in ipairs(Config.cursorBlocks or {}) do
        DisableControlAction(0, Util.GetHash(name), true)
    end

    local controls = Config.cursorControls or {}
    local up = readPresses(controls.up)
    local down = readPresses(controls.down)
    local step = readAxes(controls.axes)
    if step == 0 then
        step = up and -1 or (down and 1 or 0)
    end

    local row = step ~= 0 and State.MoveFocus(board, step) or nil
    if not row then return end

    Render.Rows(board)
    playSound("move")
    Screen.Tell(board, "focus", row.id)
end

--- Turns the mini leaderboard's HUD context on or off as the board asks: on while
--- the board has mini and the results aren't open.
function Screen.UpdateMini()
    local board = State.current
    local wanted = board ~= nil and board.mini ~= nil and board.mini ~= false and Screen.open ~= "results"
    if wanted == Screen.mini then return end

    Screen.mini = wanted
    if wanted then
        EnableHudContext(Util.GetHash(MINI_CONTEXT))
    else
        DisableHudContext(Util.GetHash(MINI_CONTEXT))
    end
end

--- Keeps the game's own use of the hold key from acting this frame, since the key
--- also switches the radar's display. Sets the input context the game sets while
--- its standings show, so the key still reads held.
local function blockGameHold()
    SetControlContext(HOLD_CONTEXT_SLOT, Util.GetHash(HOLD_CONTEXT))
    for _, control in ipairs(Config.holdBlocks or {}) do
        DisableControlAction(0, Util.GetHash(control), true)
    end
end

--- Turns the standings' close keys off this frame, and gets whether one was
--- pressed.
---@return boolean pressed
local function readCloseKeys()
    local pressed = false
    for _, name in ipairs(Config.closeControls or {}) do
        local control = Util.GetHash(name)
        DisableControlAction(0, control, true)
        pressed = pressed or Util.IsTrue(IsDisabledControlJustPressed(0, control))
    end

    return pressed
end

--- Keeps the pause menu and the map from opening over a screen a script opened:
--- turns their keys off and closes the pause menu at once, as the game's
--- end-of-match flow does while it shows the leaderboard.
local function blockPauseMenu()
    for _, name in ipairs(Config.blockedControls or {}) do
        DisableControlAction(0, Util.GetHash(name), true)
    end

    if App.IsRunning(PAUSE_MENU) or App.IsActive(PAUSE_MENU) then
        App.Close(PAUSE_MENU, true)
    end
end

--- Checks whether the hold key is held. The standings' input context may turn the
--- key off, so a turned-off key that is held counts too.
---@return boolean
local function isHoldHeld()
    local control = Util.GetHash(Config.holdControl)
    return IsControlPressed(0, control) or IsDisabledControlPressed(0, control)
end

--- Checks whether the hold key that opened the screen was let go, across the
--- frames a held key doesn't read pressed.
---@return boolean released
local function isHoldReleased()
    local now = GetGameTimer()
    if isHoldHeld() then
        Screen.heldLastAt = now
        return false
    end

    local last = Screen.heldLastAt or now
    local gap = GAP_MS
    if last - (Screen.heldSince or last) < FIRST_GAP_MS then
        gap = FIRST_GAP_MS
    end

    return now - last > gap
end

--- Ends the screen after the app closed, and tells everyone.
---@param reason string Why it closed.
local function finish(reason)
    local board = Screen.board
    local screen = Screen.open
    if not screen then return end

    Screen.open = nil
    Screen.board = nil
    Screen.held = false
    if screen == "standings" then
        playSound("hide")
    end

    Util.Trace("The leaderboard closed:", { { "Screen", screen }, { "Reason", reason } })
    Screen.UpdateMini()
    TriggerEvent(NativeLeaderboard.NAME .. ":closed", screen, reason, board and board.owner)
    if board and State.current == board then
        Screen.Tell(board, "closed")
    end
end

--- Does what an action does by default.
---@param board table
---@param action string
local function doDefault(board, action)
    if action == "accept" then
        playSound("accept")
        appSession:Close("accept")
    elseif action == "back" then
        appSession:Close("back")
    elseif action == "toggle" or action == "reveal" then
        board.revealed = not board.revealed
        Render.Results(board)
    elseif action == "like" or action == "dislike" then
        if board.vote then return end

        board.vote = action
        playSound(action)
        Render.Results(board)
    end
end

--- Handles one UI event from the results' channel.
---@param event table event, hash, as NativeLib.UiEvents gives it.
local function handleEvent(event)
    local board = Screen.board
    if not board then return end

    if event.event ~= ITEM_SELECTED then
        Util.Trace("The leaderboard sent an event it doesn't handle:", {
            { "Event", Util.ToHex(event.event) },
            { "Hash", Util.ToHex(event.hash) },
        })
        return
    end

    local action = ACTIONS[event.hash]
    if not action then
        Util.Trace("The leaderboard sent an event it has no action for:", {
            { "Hash", Util.ToHex(event.hash) },
        })
        return
    end

    if (action == "like" or action == "dislike") and board.vote then return end
    if Screen.Tell(board, action) and State.current == board then
        doDefault(board, action)
    end
end

-- The results' events, the hold key and the interrupts, every frame while a screen
-- is open
appSession = AppSession.Create({
    name = "leaderboard",
    app = APP,
    channel = CHANNEL,
    onEvent = handleEvent,
    onFrame = function()
        if Screen.board ~= State.current then return "replaced" end
        probeInputs()
        if Screen.open == "standings" and readCloseKeys() then return "back" end
        moveCursor(Screen.board)
        if Screen.held then
            blockGameHold()
            if isHoldReleased() then return "released" end
        else
            blockPauseMenu()
        end
    end,
    onWorldFrame = function()
        if Screen.open == "results" then
            Render.Timer(Screen.board)
        end
    end,
    onFinish = finish,
    backReason = "game",
})

--- Waits for a screen that is closing, as when a board was just removed or
--- replaced, to close first.
local function waitForClose()
    if not Screen.open or not appSession:GetCloseReason() then return end

    Util.WaitFor(function()
        return Screen.open == nil
    end, CLOSE_WAIT_MS)
end

--- Gets the interrupts a screen opens with: the open's override of the board's own.
---@param board table
---@param options table
---@return table enabled
local function getEnabledInterrupts(board, options)
    local override = options.interrupts
    if override == nil and board.interrupts == false then
        override = false
    end

    return Interrupts.GetEnabled(override, type(board.interrupts) == "table" and board.interrupts or nil)
end

--- Opens one of a board's screens.
---@param board table
---@param screen string? "standings" (by default) or "results".
---@param options table? interrupts: over the board's; held: opened by the hold
--- key.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "unknownScreen", "disabled",
--- "busy" or an interrupt's reason.
function Screen.Open(board, screen, options)
    screen = screen or "standings"
    options = type(options) == "table" and options or {}
    if not ENTRIES[screen] then return false, "unknownScreen" end

    waitForClose()
    if Screen.open then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local enabled = getEnabledInterrupts(board, options)
    local reason = Interrupts.GetReason(PlayerPedId(), enabled)
    if reason then return false, reason end

    local entry = ENTRIES[screen]
    if not App.CanLaunch(APP, entry) then return false, "busy" end

    Render.All(board)
    if not App.Launch(APP, entry) then return false, "busy" end
    if State.current ~= board then
        App.Close(APP)
        return false, "replaced"
    end

    Screen.open = screen
    Screen.board = board
    Screen.held = options.held == true
    Screen.heldSince = GetGameTimer()
    Screen.heldLastAt = Screen.heldSince

    -- The game's own labels can be read now that the app loaded its text block
    Render.All(board)
    if screen == "standings" then
        App.RequestTransition(APP, TO_LEADERBOARD)
        playSound("show")
    end

    Screen.UpdateMini()
    appSession:Begin(enabled)
    TriggerEvent(NativeLeaderboard.NAME .. ":opened", screen, board.owner)
    return true
end

--- Closes the open screen.
---@param reason string? Why: "script" by default.
function Screen.Close(reason)
    appSession:Close(reason)
end

--- Closes the app at once, as when the resource stops, even when this copy of
--- the resource didn't open it.
function Screen.CloseNow()
    appSession:CloseNow()
end

--- Turns the mini leaderboard's HUD context off at once, as when the resource
--- stops.
function Screen.ReleaseMini()
    if Screen.mini then
        Screen.mini = false
        DisableHudContext(Util.GetHash(MINI_CONTEXT))
    end
end

-- Opening the standings while the player holds the key, for a board with hold
local opening = false
Watches.Add("leaderboard hold", function()
    local board = State.current
    return board ~= nil and board.hold == true and Screen.open == nil and not opening
end, function()
    if not isHoldHeld() then return end

    opening = true
    CreateThread(function()
        local board = State.current
        local ok = false
        local reason = nil
        if board then
            ok, reason = Screen.Open(board, "standings", { held = true })
        end

        if not ok then
            Util.Trace("Holding the leaderboard key didn't open the standings:", {
                { "Reason", tostring(reason) },
            })

            -- Wait for the key to go up, so a refused open isn't tried again every check
            Util.WaitFor(function()
                return not isHoldHeld()
            end, 10000)
        end

        opening = false
        Watches.Start()
    end)
end)
