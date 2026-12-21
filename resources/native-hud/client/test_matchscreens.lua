-- /test_matchscreens: match screen checks that need the core's insides
--   /test_matchscreens state             prints each match screen's flow
--   /test_matchscreens variant <hash>    uses another transitions flow block
--   /test_matchscreens next <screen>     asks a screen's state machine for "next"
--   /test_matchscreens order             the winner screen, its text on first
--   /test_matchscreens central           the splash over the central block

local Util <const> = NativeLib.Util
local Flow <const> = NativeLib.Flow
local Overlays <const> = NativeHud.Overlays
local State <const> = NativeHud.State

-- The transitions flow block's three variants, as the game's scripts request them
local VARIANTS <const> = { [1781462046] = true, [-434015292] = true, [-242590942] = true }

-- How long the text is on before the winner screen is asked for
local TEXT_LEAD_MS <const> = 500

-- How long the winner screen shows before its text fades
local WINNER_SHOW_MS <const> = 8000

-- How long the text takes to fade before the HUD hides
local FADE_MS <const> = 1000

-- How long the splash shows over the central block
local SPLASH_SHOW_MS <const> = 5000

--- Prints where each match screen's flow is.
local function printState()
    for _, name in ipairs({ "splash", "transition", "lobby", "corona" }) do
        local screen = Overlays.screens[name]
        local machine = screen.machine or screen.handle
        Util.Log("A match screen's flow:", {
            { "Part", name },
            { "Flow block", screen.label },
            { "Requested as", tostring(screen.block) },
            { "Handle", tostring(screen.handle) },
            { "Loaded", tostring(screen.handle ~= nil and Flow.IsLoaded(screen.handle)) },
            { "Entered", tostring(screen.entered) },
            { "Link", tostring(screen.linked) },
            { "Machine", tostring(machine) },
            { "Machine exists", tostring(machine ~= nil and Flow.StateMachineExists(machine)) },
        })
    end
end

--- Shows the winner screen in the free roam events' order: the text turned on
--- before the link is taken, then off after eight seconds.
local function showTextFirst()
    local id = State.Show(NativeHud.NAME, {
        transition = {
            visible = true,
            gamerTag = "Winner",
            teamName = GetPlayerName(PlayerId()),
            info = { "Text first" },
        },
    })
    if not id then return end

    CreateThread(function()
        Wait(TEXT_LEAD_MS)
        State.Update(id, { transition = { screen = "winner" } })
        Wait(WINNER_SHOW_MS)
        State.Update(id, { transition = { visible = false } })
        Wait(FADE_MS)
        State.Hide(id)
    end)
end

--- Shows the splash with the central block's timer for five seconds.
local function showSplashOverCentral()
    local id = State.Show(NativeHud.NAME, {
        layout = "timer",
        timer = { text = "1:00" },
        splash = 3,
    })
    if not id then return end

    CreateThread(function()
        Wait(SPLASH_SHOW_MS)
        State.Hide(id)
    end)
end

RegisterCommand("test_matchscreens", function(_, arguments)
    local action = arguments[1]
    local screen = Overlays.screens[arguments[2] or ""]
    if action == "state" then
        printState()
    elseif action == "order" then
        showTextFirst()
    elseif action == "central" then
        showSplashOverCentral()
    elseif action == "variant" and VARIANTS[tonumber(arguments[2])] then
        -- Takes effect the next time the transition part is set
        Overlays.screens.transition.block = tonumber(arguments[2])
        Overlays.screens.transition.label = "transitions_flow (" .. arguments[2] .. ")"
        Util.Log("The transitions flow block changes the next time a transition shows:", {
            { "Flow block", arguments[2] },
        })
    elseif action == "next" and screen then
        local machine = screen.machine or screen.handle
        Util.Log("Asked for the next link:", {
            { "Taken", tostring(machine ~= nil and Flow.RequestTransition(machine, `next`)) },
        })
    else
        Util.Log("Usage: /test_matchscreens state | order | central | variant <1781462046|-434015292|-242590942> | next <splash|transition|lobby|corona>")
    end
end, false)
