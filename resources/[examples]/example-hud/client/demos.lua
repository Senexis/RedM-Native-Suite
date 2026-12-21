-- The HUD example: /huddemo shows each layout with sample parts, or plays a short
-- race, match, tug of war or a duel scored only in the top right corner, the
-- countdown circle, the capitale counter, and the match screens: the countdown
-- splash, every transition screen and the corona's title card on a corona prop
-- it places. Only the public API is used: NativeHud from
-- @native-hud/client/api.lua and the library's Text for this resource's own
-- texts. The score stack's demos are in stack.lua, and /huddemo bait runs the
-- bait counter in bait.lua

local Text <const> = NativeLib.Text

-- Icons the meters and avatars cycle through, all in the game's own dictionaries
local ICONS <const> = {
    { "blips_mp", "BLIP_MP_BASE" },
    { "blips_mp", "BLIP_MP_PLAYLIST_RACES" },
    { "blips_mp", "BLIP_AMBIENT_VIP" },
    { "blips_mp", "BLIP_MP_PREDATOR_HUNT_MASK" },
}

local AVATAR <const> = { "generic_textures", "TEMP_PEDSHOT" }

-- The layouts whose timer shows fractions of a second
local FRACTION_LAYOUTS <const> = {
    fractionTimer = true,
    fractionTimerScoresMeter = true,
}

-- The HUD on screen, and the play that drives it; a new demo bumps play so an
-- older one stops
local hud = nil
local play = 0

--- Starts a new demo: stops the play before it and hides its HUD.
---@return integer mine This demo's play number.
local function startDemo()
    play = play + 1
    if hud then
        hud:Hide()
        hud = nil
    end

    return play
end

--- Waits, then says whether the demo is still the one playing.
---@param mine integer The demo's play number.
---@param durationMs integer How long to wait.
---@return boolean playing
local function waitWhilePlaying(mine, durationMs)
    Wait(durationMs)
    return play == mine and hud ~= nil and hud:IsShown()
end

--- Shows a layout with every part it has filled in.
---@param layout table The layout, as NativeHud.GetLayouts lists it.
local function showLayout(layout)
    startDemo()

    local definition = {
        layout = layout.name,
        meters = {},
        avatars = {},
        corner = {
            { label = Text.Translate("corner.you"), value = 3 },
            { label = Text.Translate("corner.rival"), value = 1 },
        },
    }
    -- The fraction layouts draw the same timer; the game's scripts write its time
    -- with fractions of a second
    if FRACTION_LAYOUTS[layout.name] then
        definition.timer = { countdownMs = 90 * 1000, lowBelowMs = 10 * 1000, decimals = 2 }
    elseif layout.timer then
        definition.timer = { countdownMs = 5 * 60 * 1000, lowBelowMs = 60 * 1000 }
    end

    if layout.scores then
        definition.scores = { left = { value = 3 }, right = { value = 1 } }
    end

    if layout.tug then
        definition.tug = { left = { value = 60 }, right = { value = 40 } }
    end

    if layout.wrongWay then
        definition.wrongWay = true
    end

    -- Odd meters show an icon and even ones a number, since a meter never shows both
    for index = 1, layout.meters do
        definition.meters[index] = {
            value = index / layout.meters,
            color = "COLOR_NET_PLAYER" .. index,
            icon = index % 2 == 1 and ICONS[(index - 1) % #ICONS + 1] or nil,
            thirds = index % 3 == 0,
            text = index % 2 == 0 and tostring(index) or nil,
        }
    end

    for index = 1, layout.avatars do
        definition.avatars[index] = {
            icon = AVATAR,
            iconBackground = true,
            overlay = index > 4,
        }
    end

    hud = NativeHud.Show(definition)
end

--- Plays a race: the 3-2-1 countdown, a stopwatch, a lap meter that fills and the
--- wrong-way warning.
local function playRace()
    local mine = startDemo()
    hud = NativeHud.Show({
        layout = "raceTimer",
        timer = { text = "0:00.00" },
        message = Text.Translate("message.getReady"),
        scores = { left = { value = 1 }, right = { value = 3 } },
        meters = { [1] = { value = 0, color = "COLOR_YELLOW", icon = ICONS[2], thirds = true } },
    })
    if not hud then return end

    hud:PlayCountdown()
    if not waitWhilePlaying(mine, 3500) then return end

    hud:Update({ timer = { countUp = true, decimals = 2 }, message = false })
    for lap = 1, 3 do
        for step = 1, 10 do
            if not waitWhilePlaying(mine, 500) then return end

            hud:SetMeter(1, { value = ((lap - 1) * 10 + step) / 30 })

            -- The message shows where the timer does, so it clears after a moment
            if lap == 3 and step == 4 then
                hud:SetMessage(nil)
            end
        end

        hud:Pulse(1)
        if lap == 2 then
            hud:SetMessage(Text.Translate("message.finalLap"))
            hud:SetWrongWay(true)
        else
            hud:SetWrongWay(false)
        end
    end

    hud:PauseTimer()
end

--- Plays a team match: a countdown that turns red, scores that go up and "Overtime"
--- at the end.
local function playMatch()
    local mine = startDemo()
    local scores = { left = 0, right = 0 }
    hud = NativeHud.Show({
        layout = "timerScores",
        timer = { countdownMs = 2 * 60 * 1000, lowBelowMs = 30 * 1000 },
        scores = { left = { value = 0 }, right = { value = 0 } },
        onTimerEnd = function()
            if hud and play == mine then
                hud:SetMessage(Text.Translate("message.overtime"), true)
            end
        end,
    })
    if not hud then return end

    while waitWhilePlaying(mine, 5000) and (hud:GetTimeMs() or 0) > 0 do
        local side = math.random() < 0.5 and "left" or "right"
        scores[side] = scores[side] + 1
        hud:SetScore(side, scores[side])
    end
end

--- Plays a tug of war: the bar swings between the two sides.
local function playTug()
    local mine = startDemo()
    hud = NativeHud.Show({
        layout = "timerTug",
        timer = { countdownMs = 60 * 1000 },
        message = Text.Translate("message.pull"),
        tug = { left = { value = 50 }, right = { value = 50 } },
    })
    if not hud then return end

    local left = 50
    local ticks = 0
    while waitWhilePlaying(mine, 250) and (hud:GetTimeMs() or 0) > 0 do
        -- The message shows where the timer does, so it clears after two seconds
        ticks = ticks + 1
        if ticks == 8 then
            hud:SetMessage(nil)
        end

        left = math.max(0, math.min(100, left + math.random(-8, 8)))
        hud:SetTug(left, 100 - left)
    end
end

--- Plays a duel with no central block: the two scores count up in the top right
--- corner, as the game's shooting contests keep score.
local function playDuel()
    local mine = startDemo()
    local scores = { 0, 0 }
    hud = NativeHud.Show({
        corner = {
            { label = Text.Translate("corner.you"), value = 0 },
            { label = Text.Translate("corner.rival"), value = 0 },
        },
    })
    if not hud then return end

    while waitWhilePlaying(mine, 1000) and scores[1] < 10 and scores[2] < 10 do
        local line = math.random(1, 2)
        scores[line] = scores[line] + 1
        hud:SetCorner(line, { value = scores[line] })
    end
end

--- Plays the countdown splash: 3, 2, 1 and Go in the upper middle, a second
--- each, as Red Dead Online counts down before a race starts.
local function playSplash()
    local mine = startDemo()
    hud = NativeHud.Show({ splash = 3 })
    if not hud then return end

    for count = 2, 0, -1 do
        if not waitWhilePlaying(mine, 1000) then return end

        hud:SetSplash(count > 0 and count or Text.Translate("splash.go"))
    end

    if not waitWhilePlaying(mine, 1000) then return end
    hud:SetSplash(nil)
end

--- Plays the HUD's countdown circle: 5 down to 1 and "GO", a second each. The
--- game's "GO" labels load only during their missions, so "GO" is our own text.
local function playCircle()
    local mine = startDemo()
    hud = NativeHud.Show({ circle = 5 })
    if not hud then return end

    for count = 4, 0, -1 do
        if not waitWhilePlaying(mine, 1000) then return end

        hud:SetCircle(count > 0 and count or Text.Translate("circle.go"))
    end

    if not waitWhilePlaying(mine, 1000) then return end
    hud:SetCircle(nil)
end

--- Plays the capitale counter: the capitale icon with a count that goes up by
--- one a second until the posse holds 10 of 10.
local function playCapitale()
    local mine = startDemo()
    local maximum = 10
    hud = NativeHud.Show({
        capitale = Text.Translate("capitale.count", { count = 0, maximum = maximum }),
    })
    if not hud then return end

    for count = 1, maximum do
        if not waitWhilePlaying(mine, 1000) then return end

        hud:SetCapitale(Text.Translate("capitale.count", { count = count, maximum = maximum }))
    end

    if not waitWhilePlaying(mine, 3000) then return end
    hud:SetCapitale(nil)
end

-- The game mode card's icon, a texture of mp_lobby_textures, which the lobby
-- transitions flow loads. The card's background is the pause menu's dark paper: it
-- draws over the texts, so the demo puts it on once they have been read
local MODE_ICON <const> = "LEADERBOARD_GOLD"
local MODE_BACKGROUND <const> = { "pm_background", "PAUSE_BACKGROUND" }

-- The lobby countdown screen counts down from this, a second a step
local COUNTDOWN_FROM <const> = 4

--- Builds the fields of each transition screen, filled as Red Dead Online fills
--- them.
---@return table<string, table> transitions The transition part, by screen.
local function buildTransitions()
    local name = GetPlayerName(PlayerId())
    return {
        playerIntro = {
            gamerTag = name,
            teamName = Text.Translate("transition.posse"),
            teamNameColor = "COLOR_NET_PLAYER1",
        },
        teamIntro = {
            gamerTag = Text.Translate("transition.team"),
            teamName = Text.Translate("transition.posse"),
            teamNameColor = "COLOR_NET_PLAYER1",
        },
        playerOutro = {
            gamerTag = name,
            info = {
                Text.Translate("transition.place"),
                Text.Translate("transition.kills"),
                Text.Translate("transition.headshots"),
                Text.Translate("transition.xp"),
            },
        },
        winner = {
            gamerTag = Text.Translate("transition.winner"),
            teamName = name,
            teamNameColor = "COLOR_NET_PLAYER1",
            info = { Text.Translate("transition.winnerResult") },
            keyPlayers = {
                {
                    name = name,
                    color = "COLOR_NET_PLAYER1",
                    style = Text.Translate("transition.sharpshooter"),
                },
                {
                    name = Text.Translate("transition.rival"),
                    color = "COLOR_NET_PLAYER2",
                    style = Text.Translate("transition.survivor"),
                },
            },
        },
        mvp = {
            mvpTitle = Text.Translate("transition.mvp"),
            gamerTag = name,
            gamerTagColor = "COLOR_NET_PLAYER1",
        },
        loading = {
            largeHeader = Text.Translate("transition.mission"),
            subHeader = Text.Translate("transition.mode"),
            body = Text.Translate("transition.description"),
        },
        matchCompletion = {
            completionTitle = Text.Translate("transition.mode"),
            completionSubtitle = Text.Translate("transition.map"),
        },
        gameMode = {
            completionTitle = Text.Translate("transition.shootout"),
            completionSubtitle = Text.Translate("transition.map"),
            modeDescription = Text.Translate("transition.shootoutDescription"),
            modeIcon = MODE_ICON,
        },
        ready = {
            completionTitle = Text.Translate("transition.shootout"),
        },
        countdown = {
            countdown = COUNTDOWN_FROM,
        },
        lobbyCompletion = {
            completionTitle = Text.Translate("transition.shootout"),
            completionSubtitle = Text.Translate("transition.map"),
        },
    }
end

-- The order /huddemo transitions shows the screens in
local TRANSITION_ORDER <const> = {
    "loading",
    "playerIntro",
    "teamIntro",
    "playerOutro",
    "winner",
    "mvp",
    "matchCompletion",
    "gameMode",
    "ready",
    "countdown",
    "lobbyCompletion",
}

--- Shows one transition screen as the game does: it enters with its text hidden,
--- fades the text in, holds it, then fades it out.
---@param mine integer The demo's play number.
---@param screen string The screen.
---@param fields table Its fields.
---@return boolean playing
local function showTransition(mine, screen, fields)
    fields.screen = screen
    fields.visible = false
    if hud then
        hud:SetTransition(false)
        hud:SetTransition(fields)
    else
        hud = NativeHud.Show({ transition = fields })
        if not hud then return false end
    end

    if not waitWhilePlaying(mine, 1000) then return false end

    hud:SetTransition({ visible = true })
    if screen == "countdown" then
        for count = COUNTDOWN_FROM - 1, 0, -1 do
            if not waitWhilePlaying(mine, 1000) then return false end

            hud:SetTransition({ countdown = count > 0 and count or Text.Translate("circle.go") })
        end
    elseif screen == "gameMode" then
        if not waitWhilePlaying(mine, 2500) then return false end

        hud:SetTransition({ modeBackground = MODE_BACKGROUND })
        if not waitWhilePlaying(mine, 1500) then return false end
    elseif not waitWhilePlaying(mine, 4000) then
        return false
    end

    hud:SetTransition({ visible = false })
    local waited = waitWhilePlaying(mine, 1000)
    if screen == "gameMode" then
        hud:SetTransition({ modeBackground = false })
    end

    return waited
end

--- Plays one transition screen, or every one in turn.
---@param screen string? The screen, or nil for all of them.
local function playTransitions(screen)
    local mine = startDemo()
    local transitions = buildTransitions()
    if screen and not transitions[screen] then
        print("/huddemo transition <" .. table.concat(TRANSITION_ORDER, " | ") .. ">")
        return
    end

    for _, name in ipairs(TRANSITION_ORDER) do
        if (screen == nil or screen == name) and not showTransition(mine, name, transitions[name]) then
            return
        end
    end

    if hud and play == mine then
        hud:Hide()
        hud = nil
    end
end

-- The game's corona prop, which shows the corona title card, and the one we placed
local CORONA_MODEL <const> = `mp001_s_mpcorona01x`
local corona = nil

--- Removes the corona prop we placed.
local function removeCorona()
    if corona and DoesEntityExist(corona) then
        DeleteEntity(corona)
    end

    corona = nil
end

--- Places the game's corona prop in front of the player and shows a title on it, as
--- Red Dead Online names the series of the nearest corona.
local function playCorona()
    local mine = startDemo()
    removeCorona()
    if not IsModelValid(CORONA_MODEL) then
        print("[ExampleHud] Warning: The corona prop doesn't exist in this game build, so no title card shows.")
        return
    end

    -- Load the prop, then place it six meters ahead of the player
    RequestModel(CORONA_MODEL, false)
    local startedAt = GetGameTimer()
    while not HasModelLoaded(CORONA_MODEL) and GetGameTimer() - startedAt < 5000 do
        Wait(0)
    end

    local position = GetOffsetFromEntityInWorldCoords(PlayerPedId(), 0.0, 6.0, 0.0)
    corona = CreateObject(CORONA_MODEL, position.x, position.y, position.z, false, false, false, false, false)
    PlaceObjectOnGroundProperly(corona, false)
    SetModelAsNoLongerNeeded(CORONA_MODEL)

    -- Show the title, then count the players waiting on the line under it
    hud = NativeHud.Show({
        corona = {
            gameMode = Text.Translate("corona.series"),
            playerCount = Text.Translate("corona.waiting", { players = 1 }),
        },
    })
    if not hud then return end

    for players = 2, 4 do
        if not waitWhilePlaying(mine, 3000) then return end

        hud:SetCorona({ playerCount = Text.Translate("corona.waiting", { players = players }) })
    end
end

local PLAYS <const> = {
    race = playRace,
    match = playMatch,
    tug = playTug,
    duel = playDuel,
    circle = playCircle,
    splash = playSplash,
    capitale = playCapitale,
    corona = playCorona,
    transitions = playTransitions,
}

--- Prints what /huddemo takes.
---@param layouts table[] The layouts.
local function printUsage(layouts)
    local names = {}
    for _, layout in ipairs(layouts) do
        names[#names + 1] = layout.name
    end

    print("/huddemo <layout>: " .. table.concat(names, ", "))
    print("/huddemo race | match | tug | duel | circle | splash | capitale | corona | stack | standings | off")
    print("/huddemo transitions | transition <" .. table.concat(TRANSITION_ORDER, " | ") .. ">")
    print("/huddemo bait [next | cast | refill | rod | hide]")
end

RegisterCommand("huddemo", function(_, arguments)
    local name = arguments[1]
    if name == "off" then
        startDemo()
        removeCorona()
        ExampleHud.Stack.Hide()
        ExampleHud.Bait.Stop()
        return
    end

    if name == "bait" then
        ExampleHud.Bait.Run(arguments[2])
        return
    end

    if name == "stack" then
        ExampleHud.Stack.ShowKinds()
        return
    end

    if name == "standings" then
        CreateThread(ExampleHud.Stack.PlayStandings)
        return
    end

    if name == "transition" then
        CreateThread(function()
            playTransitions(arguments[2] or "winner")
        end)
        return
    end

    local playDemo = PLAYS[name]
    if playDemo then
        -- Called with no argument: the thread hands its function a value of its own,
        -- which playTransitions would take for a screen's name
        CreateThread(function()
            playDemo()
        end)
        return
    end

    local layouts = NativeHud.GetLayouts()
    for _, layout in ipairs(layouts) do
        if layout.name == name then
            showLayout(layout)
            return
        end
    end

    printUsage(layouts)
end, false)
