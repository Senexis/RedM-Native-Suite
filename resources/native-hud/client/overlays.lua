-- The match screens around the HUD, each a flow block of its own: the countdown
-- splash, the transition screens (intros, outro, winner, MVP, loading card and
-- match completion), the lobby's transition screens (game mode card, ready card,
-- countdown and match completion) and the corona's title card. Each one is
-- entered while its part is set and left when it clears, by a worker thread per
-- screen, so calls never wait. render.lua writes their fields; this file only
-- moves their flows

local Util <const> = NativeLib.Util
local Flow <const> = NativeLib.Flow
local Screens <const> = NativeLib.Screens
local Config <const> = NativeHud.Config

-- The error the worker prints when a screen's flow fails
local FLOW_FAILED <const> = "A match screen's flow failed:"

---@class Overlays
---@field screens table<string, table> Each match screen's flow, by part name: {
--- label, block (the request hash), machine (its hash, or nil for the flow block's
--- handle), wanted ({ entry, link } or nil), entered, linked, handle, created,
--- busy }.
local Overlays = {
    screens = {},
}
NativeHud.Overlays = Overlays

-- The transition screens' links from the flow's transition state, by the
-- transition part's screen name. Match completion enters the flow's legacy part
-- and takes `next` from there to its card
local TRANSITION_LINKS <const> = {
    playerIntro = `to_player_intro`,
    teamIntro = `to_team_intro`,
    playerOutro = `to_player_outro`,
    winner = `to_winner_screen`,
    mvp = `to_mvp_screen`,
    loading = `to_code_to_script_loading_screen`,
    matchCompletion = `next`,
}
Overlays.TRANSITION_LINKS = TRANSITION_LINKS

-- The lobby transitions flow's links from its host scene, by the transition
-- part's screen name. Each of its screens links to the other three by the same
-- names
local LOBBY_LINKS <const> = {
    gameMode = `to_game_mode_transition`,
    ready = `to_mp_lobby_ready`,
    countdown = `to_countdown`,
    lobbyCompletion = `to_match_completion`,
}
Overlays.LOBBY_LINKS = LOBBY_LINKS

-- Each match screen's flow block and state machine, as the game's scripts load
-- them. The transitions block has three variants and its name is unknown; this
-- one links every transition straight to a screen. The free roam events' variant
-- (-434015292) leaves the loading card's link outside the block, so its outro
-- waits for `next`
Overlays.screens.splash = {
    label = "countdown_splash_flow",
    block = `COUNTDOWN_SPLASH_FLOW`,
    machine = 190275865,
}
Overlays.screens.transition = {
    label = "transitions_flow (1781462046)",
    block = 1781462046,
    machine = nil,
}

-- The lobby transitions flow has no entry points: it is entered at 0, as the
-- ledger's flow is, and its root's `next` reaches the host scene as the
-- splash's does
Overlays.screens.lobby = {
    label = "lobby/transitions/lobby_transitions_flow",
    block = `LOBBY/TRANSITIONS/LOBBY_TRANSITIONS_FLOW`,
    machine = nil,
}
Overlays.screens.corona = {
    label = "corona/corona_title_flow",
    block = `CORONA/CORONA_TITLE_FLOW`,
    machine = -470163491,
}

--- Gets the state machine a screen runs, by hash.
---@param screen table The screen's flow.
---@return integer? machine Nil while its flow block isn't requested.
local function getMachine(screen)
    return screen.machine or screen.handle
end

--- Exits a screen's state machine, waiting for it to finish, and destroys it.
---@param screen table The screen's flow.
local function exitMachine(screen)
    local machine = getMachine(screen)
    if screen.created and machine then
        -- Let a screen still on its way in arrive first: a machine destroyed between
        -- two states can leave that screen's scene behind, cut off from its fields
        Util.WaitFor(function()
            return not Flow.StateMachineExists(machine) or Flow.CanRequestTransition(machine)
        end, Config.exitTimeoutMs)

        if Flow.StateMachineExists(machine) and Flow.RequestExit(machine) then
            Flow.WaitForExit(machine, Config.exitTimeoutMs)
        end

        if Flow.StateMachineExists(machine) then
            Flow.DestroyStateMachine(machine)
        end

        -- A machine of the same name made before this one is gone would be taken for it
        Util.WaitFor(function()
            return not Flow.StateMachineExists(machine)
        end, Config.exitTimeoutMs)
    end

    screen.created = false
    screen.entered = nil
    screen.linked = nil
end

--- Enters a screen's flow block at an entry point, requesting it first when
--- needed.
---@param screen table The screen's flow.
---@param entry integer The entry point's hash.
---@return boolean ok
local function enter(screen, entry)
    if not screen.handle then
        screen.handle = Flow.Request(screen.block)
    end

    if not Util.WaitFor(function()
        return Flow.IsLoaded(screen.handle)
    end, Config.flowTimeoutMs) then
        Util.Warn("A match screen's flow block didn't load in time, so it doesn't show:", {
            { "Flow block", screen.label },
            { "Waited", Config.flowTimeoutMs .. " ms" },
        })
        return false
    end

    local machine = getMachine(screen)
    local entered, created = Flow.Enter(screen.handle, entry, machine)
    if not entered then
        Util.Warn("The game refused to enter a match screen's flow block:", {
            { "Flow block", screen.label },
            { "Entry point", entry },
        })
        return false
    end

    screen.created = created or Flow.StateMachineExists(machine)
    screen.entered = entry
    return true
end

--- Takes a link from the state the flow is in, waiting until the state machine
--- can take one. The game's scripts enter the flow block again while it can't.
---@param screen table The screen's flow.
---@param link integer The link's hash.
---@return boolean ok
local function follow(screen, link)
    local machine = getMachine(screen)
    local ready = Util.WaitFor(function()
        if Flow.CanRequestTransition(machine) then return true end

        Flow.Enter(screen.handle, screen.entered, machine)
        return false
    end, Config.flowTimeoutMs)
    if not ready or not Flow.RequestTransition(machine, link) then
        Util.Warn("A match screen's state machine took no link, so its screen doesn't change:", {
            { "Flow block", screen.label },
            { "Link", link },
        })
        return false
    end

    return true
end

--- Checks whether a screen's flow is where it should be.
---@param screen table The screen's flow.
---@return boolean
local function isSettled(screen)
    local wanted = screen.wanted
    if not wanted then return screen.entered == nil end
    return screen.entered == wanted.entry and screen.linked == wanted.link
end

--- Moves a screen's flow toward what is wanted until it is there.
---@param screen table The screen's flow.
local function work(screen)
    while not isSettled(screen) do
        local wanted = screen.wanted

        if screen.entered and (not wanted or wanted.entry ~= screen.entered) then
            exitMachine(screen)
        end

        -- An entry the game won't take is given up on until another is set
        if wanted and not screen.entered and not enter(screen, wanted.entry) and screen.wanted == wanted then
            screen.wanted = nil
        end

        -- Take the link to the wanted screen; one the flow won't take is given up on
        if wanted and screen.wanted == wanted and screen.entered == wanted.entry and screen.linked ~= wanted.link then
            if wanted.link then
                follow(screen, wanted.link)
            end

            screen.linked = wanted.link
        end
    end

    if not screen.wanted and screen.handle then
        Flow.ReleaseBlock(screen.handle)
        screen.handle = nil
    end
end

--- Gets the detail lines of a failed worker.
---@param screen table The screen's flow.
---@param reason any What the worker failed with.
---@return table details
local function describeFailure(screen, reason)
    return { { "Flow block", screen.label }, { "Reason", tostring(reason) } }
end

--- Shows a match screen at an entry point and link, or takes it off.
---@param name string The screen: "splash", "transition", "lobby" or "corona".
---@param entry integer? The entry point's hash, or nil to take it off.
---@param link integer? The link to take once entered.
function Overlays.Set(name, entry, link)
    local screen = Overlays.screens[name]
    local wanted = screen.wanted
    if entry == nil then
        if wanted == nil then return end

        screen.wanted = nil
    elseif wanted and wanted.entry == entry and wanted.link == link then
        return
    else
        screen.wanted = { entry = entry, link = link }
    end

    Screens.StartWork(screen, work, FLOW_FAILED, describeFailure)
end

--- Checks whether a match screen is on screen as it should be.
---@param name string The screen: "splash", "transition", "lobby" or "corona".
---@return boolean
function Overlays.IsShown(name)
    local screen = Overlays.screens[name]
    return screen.wanted ~= nil and isSettled(screen)
end

--- Takes every match screen off at once, without waiting for the state machines
--- to exit, for when this resource stops.
function Overlays.Release()
    for _, screen in pairs(Overlays.screens) do
        local machine = getMachine(screen)
        screen.wanted = nil
        if screen.created and machine and Flow.StateMachineExists(machine) then
            Flow.DestroyStateMachine(machine)
        end

        screen.created = false
        screen.entered = nil
        screen.linked = nil
        if screen.handle then
            Flow.ReleaseBlock(screen.handle)
            screen.handle = nil
        end
    end
end
