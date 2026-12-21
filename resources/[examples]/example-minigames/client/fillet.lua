-- Five finger fillet, shown in the example: the knife game's HUD for you and an
-- opponent, as the game's fillet script shows it. Each seat has five lives, the
-- game's hand pictures over its background: a life is lit while it's left, and
-- struck with a cross once it's lost. The score timer at the top counts each
-- round down and shows both scores, yours in the friendly color on the left. The
-- knife play itself is the game's; here each round only decides at random who
-- slipped, so the HUD can be seen. native-minigames only shows what we set

local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format

-- How long the steps of a round show
local ROUND_SECONDS <const> = 10
local SECOND_MS <const> = 1000
local RESULT_MS <const> = 2000
local GAME_END_MS <const> = 5000

-- The chance that a seat slips in a round
local SLIP_CHANCE <const> = 0.35

-- The time left under which the timer turns red
local LOW_SECONDS <const> = 3

---@class Fillet
---@field run integer The current game's number: a new one stops the one before.
local Fillet = {
    run = 0,
}
ExampleMinigames.Fillet = Fillet

--- Gets one of the example's texts, read when it shows so it follows the language.
---@param key string The text's key in locales/en.lua.
---@param values table? The values for its placeholders.
---@return table text
local function getText(key, values)
    return Text.GetText(key, values)
end

--- Waits for a step's time, and checks whether the game still runs.
---@param run integer The game's number.
---@param durationMs integer How long the step shows.
---@return boolean running False once the game stopped.
local function hold(run, durationMs)
    Wait(durationMs)
    return Fillet.run == run
end

--- Shows a seat's lives: lit while left, struck once lost.
---@param seat table
---@param tokens integer How many lives a seat has.
local function showLives(seat, tokens)
    for index = 1, tokens do
        local state = "lit"
        if index > seat.lives then
            state = "struck"
        end

        seat.handle:GetToken(index):SetState(state)
    end
end

--- Shows both scores on the timer.
---@param timer table The timer's handle.
---@param seats table[]
local function showScores(timer, seats)
    timer:Update({ leftScore = tostring(seats[1].score), rightScore = tostring(seats[2].score) })
end

--- Plays rounds until a seat has lost every life.
---@param run integer The game's number.
---@param tableHandle table
---@param seats table[]
---@param tokens integer How many lives a seat has.
---@return boolean running False once the game stopped.
local function playGame(run, tableHandle, seats, tokens)
    local timer = tableHandle:GetTimer()
    local round = 0
    while seats[1].lives > 0 and seats[2].lives > 0 do
        round = round + 1
        for _, seat in ipairs(seats) do
            seat.handle:SetState(getText("fillet.round", { round = round }))
        end

        -- Count the round down on the timer
        for left = ROUND_SECONDS, 1, -1 do
            timer:Update({ text = Format.Timer(left), low = left <= LOW_SECONDS })
            if not hold(run, SECOND_MS) then return false end
        end

        -- Strike a life of each seat that slipped; the others score
        for _, seat in ipairs(seats) do
            if math.random() < SLIP_CHANCE then
                seat.lives = seat.lives - 1
                seat.handle:SetState(getText("fillet.slipped"))
            else
                seat.score = seat.score + 1
                seat.handle:SetState(getText("fillet.clean"))
            end

            showLives(seat, tokens)
        end

        showScores(timer, seats)
        if not hold(run, RESULT_MS) then return false end
    end

    -- Name the winner
    local winner = seats[1]
    if seats[1].lives == 0 then
        winner = seats[2]
    end

    winner.handle:SetState(getText("fillet.won"))
    timer:Update({ text = "", message = getText("fillet.over"), messageLow = false })
    return hold(run, GAME_END_MS)
end

--- Sits you and an opponent down and plays games until you stop.
function Fillet.Play()
    Fillet.run = Fillet.run + 1
    local run = Fillet.run
    local tableHandle = NativeMinigames.Open("fillet")
    if not tableHandle then return end

    local tokens = tableHandle:GetLimits().tokens
    local seats = {}
    for index = 1, 2 do
        seats[index] = { handle = tableHandle:GetPlayer(index) }
        seats[index].handle:Update({ visible = true, background = true })
    end

    tableHandle:GetTimer():Update({
        visible = true,
        leftScoreVisible = true,
        rightScoreVisible = true,
        leftScoreColor = "COLOR_MP_OBJECTIVE_FRIENDLY",
        rightScoreColor = "COLOR_MP_OBJECTIVE_ENEMY",
    })
    tableHandle:Update({ totalsVisible = false })
    tableHandle:GetMenu():Update({
        header = getText("fillet.menuHeader"),
        description = getText("fillet.menuDescription"),
        footer = getText("fillet.menuFooter", { lives = tokens }),
        textureDictionary = "minigames_hud",
        texture = "five_finger_classic",
    })

    while Fillet.run == run do
        for _, seat in ipairs(seats) do
            seat.lives = tokens
            seat.score = 0
            showLives(seat, tokens)
        end

        tableHandle:GetTimer():Update({ message = "" })
        showScores(tableHandle:GetTimer(), seats)
        if not playGame(run, tableHandle, seats, tokens) then return end
    end
end

--- Stops the game and closes the table.
function Fillet.Stop()
    Fillet.run = Fillet.run + 1
    NativeMinigames.Close()
end
