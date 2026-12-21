-- The central info flow block on screen: entered at the HUD's layout, exited
-- when it hides. One worker thread moves the flow toward the wanted layout, so
-- calls never wait; a layout change exits the state machine and enters the new
-- entry point, as the game's scripts do. The HUD context stays on while any HUD
-- shows, with or without a layout, since the top right corner's lines need it

local Util <const> = NativeLib.Util
local Flow <const> = NativeLib.Flow
local Screens <const> = NativeLib.Screens
local Config <const> = NativeHud.Config
local HudEntries <const> = NativeHud.HudEntries

-- The error the worker prints when the HUD's flow fails
local FLOW_FAILED <const> = "The HUD's flow failed:"

---@class Screen
---@field shown boolean Whether a HUD should be on screen.
---@field context boolean Whether this resource turned the HUD context on.
---@field wanted integer? The entry point that should be on screen.
---@field entered integer? The entry point on screen, or nil for none.
---@field block integer? The flow block's handle while it is requested.
---@field machine boolean Whether the state machine exists.
---@field busy boolean Whether the worker thread runs.
local Screen = {
    shown = false,
    context = false,
    wanted = nil,
    entered = nil,
    block = nil,
    machine = false,
    busy = false,
}
NativeHud.Screen = Screen

-- The central info flow block (scoretimer_preloader_flow), by the hash the game's
-- scripts request. Its name doesn't hash to this, so a request by name never loads
local FLOW_BLOCK <const> = -119209833
local STATE_MACHINE <const> = 1546991729

--- Asks the state machine to exit and waits for it to finish.
local function waitForExit()
    if not Flow.StateMachineExists(STATE_MACHINE) or not Flow.RequestExit(STATE_MACHINE) then
        return
    end

    local startedAt = GetGameTimer()
    local exited = Flow.WaitForExit(STATE_MACHINE, Config.exitTimeoutMs)
    Util.Trace("The HUD's state machine exited:", {
        { "In time", tostring(exited) },
        { "Took", (GetGameTimer() - startedAt) .. " ms" },
    })
end

--- Exits the state machine, waiting for it to finish, and destroys it.
local function exitMachine()
    if Screen.machine then
        waitForExit()

        if Flow.StateMachineExists(STATE_MACHINE) then
            Flow.DestroyStateMachine(STATE_MACHINE)
        end

        Screen.machine = false
    end

    Screen.entered = nil
end

--- Enters the flow block at an entry point, requesting it first when needed.
---@param entry integer The entry point's hash.
---@return boolean ok
local function enter(entry)
    if not Screen.block then
        Screen.block = Flow.Request(FLOW_BLOCK)
    end

    if not Util.WaitFor(function()
        return Flow.IsLoaded(Screen.block)
    end, Config.flowTimeoutMs) then
        Util.Warn("The HUD's flow block didn't load in time, so the HUD doesn't show:", {
            { "Flow block", "scoretimer_preloader_flow (" .. FLOW_BLOCK .. ")" },
            { "Waited", Config.flowTimeoutMs .. " ms" },
        })
        return false
    end

    local entered, created = Flow.Enter(Screen.block, entry, STATE_MACHINE)
    if not entered then
        Util.Warn("The game refused to enter the HUD's layout:", {
            { "Entry point", HudEntries:ToString(entry) },
        })
        return false
    end

    Screen.machine = created or Flow.StateMachineExists(STATE_MACHINE)
    Screen.entered = entry
    return true
end

--- Moves the flow toward the wanted entry point until it is there.
local function work()
    while Screen.entered ~= Screen.wanted do
        local wanted = Screen.wanted
        if Screen.entered then
            exitMachine()
        end

        -- A layout the game won't enter is given up on until another one is asked for
        if wanted and not enter(wanted) and Screen.wanted == wanted then
            Screen.wanted = nil
        end
    end

    Screens.SetHudContext(Screen, Config.hudContext, Screen.shown)
    if not Screen.wanted then
        if Screen.block then
            Flow.ReleaseBlock(Screen.block)
            Screen.block = nil
        end
    end
end

--- Puts a HUD on screen.
---@param entry integer? The layout's entry point, or nil for a HUD without one.
function Screen.Show(entry)
    Screen.shown = true
    Screen.wanted = entry
    Screens.StartWork(Screen, work, FLOW_FAILED)
end

--- Takes the HUD off screen and lets the flow block go.
function Screen.Hide()
    Screen.shown = false
    Screen.wanted = nil
    Screens.StartWork(Screen, work, FLOW_FAILED)
end

--- Checks whether the HUD is on screen with its wanted layout entered.
---@return boolean
function Screen.IsShown()
    return Screen.shown and Screen.entered == Screen.wanted
end

--- Takes the HUD off screen at once, without waiting for the state machine to
--- exit, for when this resource stops.
function Screen.Release()
    Screen.shown = false
    Screen.wanted = nil
    if Screen.machine and Flow.StateMachineExists(STATE_MACHINE) then
        Flow.DestroyStateMachine(STATE_MACHINE)
    end

    Screen.machine = false
    Screen.entered = nil
    Screens.SetHudContext(Screen, Config.hudContext, false)
    if Screen.block then
        Flow.ReleaseBlock(Screen.block)
        Screen.block = nil
    end
end
