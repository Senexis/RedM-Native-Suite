-- The three flow blocks on screen: the table HUD (minigames_preloader_flow), the
-- rules menu (minigames_menu_flow) and the fillet prop screen
-- (fivefingerfillet_rt_flow). Each is a holder that one worker thread moves
-- toward what should show, so calls never wait: it requests the flow block, enters
-- it at the game's entry point and creates the state machine, as the game's
-- scripts do, and to hide it destroys the state machine and releases the block

local Util <const> = NativeLib.Util
local Flow <const> = NativeLib.Flow
local Screens <const> = NativeLib.Screens
local Config <const> = NativeMinigames.Config

-- The error the worker prints when a flow fails
local FLOW_FAILED <const> = "A minigame flow failed:"

---@class ScreenHolder
---@field label string The flow's name in warnings.
---@field block integer|string The flow block's name or hash.
---@field wanted table? What should show: { entry, machine }, or nil for nothing.
---@field shown table? What shows: { entry, machine }, or nil for nothing.
---@field handle integer? The flow block's handle while it is requested.
---@field machine boolean Whether we created the state machine.
---@field busy boolean Whether the worker thread runs.

---@class Screen
---@field hud ScreenHolder The table HUD.
---@field menu ScreenHolder The rules menu.
---@field fillet ScreenHolder The fillet prop screen.
---@field context boolean Whether we turned the HUD context on.
local Screen = {
    context = false,
    hud = {
        label = "minigames/minigames_preloader_flow",
        block = "minigames/minigames_preloader_flow",
        machine = false,
        busy = false,
    },
    menu = {
        label = "minigames/minigames_menu_flow",
        block = "minigames/minigames_menu_flow",
        machine = false,
        busy = false,
    },
    fillet = {
        label = "minigames/fivefingerfillet_rt_flow",
        block = "minigames/fivefingerfillet_rt_flow",
        machine = false,
        busy = false,
    },
}
NativeMinigames.Screen = Screen

-- The state machine we create on the rules menu. No game script opens the menu,
-- so this id is ours
local MENU_MACHINE <const> = `native_minigames_menu`

-- The rules menu's page, for every game. Only the poker entry point shows the
-- menu's header, sub header, footer, picture and description; the dominoes and
-- fillet entry points show nothing in the side menu
local MENU_ENTRY <const> = "menu_poker"

-- The fillet prop screen's state machine, as the game's fillet script creates
-- it, and its entry point, the flow block's default. The flow draws onto the
-- p_fivefingerfillet_rt model itself, so no render target is set up
local FILLET_MACHINE <const> = -1151031648
local FILLET_ENTRY <const> = 0

--- Takes a holder's flow off the screen: destroys its state machine and releases
--- its flow block, as the game's scripts do when a table game ends.
---@param holder ScreenHolder
local function hide(holder)
    if holder.machine and holder.shown and Flow.StateMachineExists(holder.shown.machine) then
        Flow.DestroyStateMachine(holder.shown.machine)
    end

    holder.machine = false
    holder.shown = nil
    if holder.handle then
        Flow.ReleaseBlock(holder.handle)
        holder.handle = nil
    end
end

--- Puts a holder's flow on screen: requests the flow block, waits for it, enters
--- it and creates the state machine.
---@param holder ScreenHolder
---@param wanted table { entry, machine }.
---@return boolean ok
local function show(holder, wanted)
    if not holder.handle then
        holder.handle = Flow.Request(holder.block)
    end

    if not Util.WaitFor(function()
        return Flow.IsLoaded(holder.handle)
    end, Config.flowTimeoutMs) then
        Util.Warn("The game didn't load a minigame flow block in time. Not showing it.", {
            { "Flow block", holder.label },
            { "Waited", Config.flowTimeoutMs .. " ms" },
        })
        return false
    end

    local entered, created = Flow.Enter(holder.handle, wanted.entry, wanted.machine)
    if not entered then
        Util.Warn("The game refused a minigame flow block's entry point. Not showing it.", {
            { "Flow block", holder.label },
            { "Entry point", tostring(wanted.entry) },
        })
        return false
    end

    holder.machine = created or Flow.StateMachineExists(wanted.machine)
    holder.shown = wanted
    return true
end

--- Moves a holder toward what should show until it is there.
---@param holder ScreenHolder
local function work(holder)
    while holder.shown ~= holder.wanted do
        local wanted = holder.wanted
        if holder.shown or holder.handle then
            hide(holder)
        end

        -- An entry the game won't show is given up on until another one is asked for
        if wanted and not show(holder, wanted) and holder.wanted == wanted then
            holder.wanted = nil
            hide(holder)
        end
    end
end

--- Gets the detail lines of a failed worker.
---@param holder ScreenHolder
---@param reason any What the worker failed with.
---@return table details
local function describeFailure(holder, reason)
    return { { "Flow block", holder.label }, tostring(reason) }
end

--- Shows the table HUD at an entry point.
---@param entry string The entry point, such as "card_set_1".
---@param machine integer The state machine the game's script creates for it.
function Screen.ShowHud(entry, machine)
    Screens.SetHudContext(Screen, Config.hudContext, true)
    Screen.hud.wanted = { entry = entry, machine = machine }
    Screens.StartWork(Screen.hud, work, FLOW_FAILED, describeFailure)
end

--- Shows the rules menu.
function Screen.ShowMenu()
    Screen.menu.wanted = { entry = MENU_ENTRY, machine = MENU_MACHINE }
    Screens.StartWork(Screen.menu, work, FLOW_FAILED, describeFailure)
end

--- Hides the rules menu.
function Screen.HideMenu()
    Screen.menu.wanted = nil
    Screens.StartWork(Screen.menu, work, FLOW_FAILED, describeFailure)
end

--- Hides the rules menu and the table HUD at once, without waiting for a worker.
function Screen.HideAll()
    Screens.SetHudContext(Screen, Config.hudContext, false)
    for _, holder in ipairs({ Screen.menu, Screen.hud }) do
        holder.wanted = nil
        if not holder.busy then
            hide(holder)
        end
    end
end

--- Shows the fillet prop screen.
function Screen.ShowFillet()
    Screen.fillet.wanted = { entry = FILLET_ENTRY, machine = FILLET_MACHINE }
    Screens.StartWork(Screen.fillet, work, FLOW_FAILED, describeFailure)
end

--- Hides the fillet prop screen at once, without waiting for a worker.
function Screen.HideFillet()
    Screen.fillet.wanted = nil
    if not Screen.fillet.busy then
        hide(Screen.fillet)
    end
end
