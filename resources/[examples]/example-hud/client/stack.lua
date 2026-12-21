-- The score stack part of the HUD example: /huddemo stack shows one row of each
-- kind with every key set, and /huddemo standings plays a short race in the stack
-- alone: four riders whose places change, a lap time that counts up and a stamina
-- meter that drains and fills. The stack shows apart from the HUD, so these demos
-- keep their own handle. demos.lua runs them from /huddemo

local Text <const> = NativeLib.Text

---@class ExampleHudStack
---@field stack table? The score stack on screen.
---@field play integer Bumped by every stack demo, so an older one stops.
local Stack = {
    stack = nil,
    play = 0,
}
ExampleHud.Stack = Stack

-- The riders in the standings demo, by their text key
local RIDERS <const> = { "you", "rival1", "rival2", "rival3" }

-- How often the standings demo moves on
local STEP_MS <const> = 500

-- How long the standings demo plays
local STANDINGS_MS <const> = 30 * 1000

--- Starts a new stack demo: stops the one before it and hides its stack.
---@return integer mine This demo's play number.
local function startDemo()
    Stack.play = Stack.play + 1
    if Stack.stack then
        Stack.stack:Hide()
        Stack.stack = nil
    end

    return Stack.play
end

--- Waits, then says whether the demo is still the one playing.
---@param mine integer The demo's play number.
---@param durationMs integer How long to wait.
---@return boolean playing
local function waitWhilePlaying(mine, durationMs)
    Wait(durationMs)
    return Stack.play == mine and Stack.stack ~= nil and Stack.stack:IsShown()
end

--- Gets a place's text, such as "1st".
---@param place integer
---@return string text
local function getPlace(place)
    return Text.Translate("stack.place" .. place)
end

--- Shows one row of each kind, with every key the kind reads set.
function Stack.ShowKinds()
    startDemo()
    Stack.stack = NativeHud.ShowStack({
        rows = {
            {
                kind = "texts",
                text = Text.Translate("stack.posse"),
                rightText = 1250,
                backgroundColor = "COLOR_BLUE",
            },
            {
                kind = "time",
                text = Text.Translate("stack.lap"),
                time = 65300,
                backgroundColor = "COLOR_BLACK",
            },
            {
                kind = "meter",
                text = Text.Translate("stack.stamina"),
                value = 0.6,
                fillColor = "COLOR_YELLOW",
                trackColor = "COLOR_GREY",
                backgroundColor = "COLOR_RED",
            },
        },
    })
end

--- Plays a race in the stack: places that change, a lap time and a stamina meter.
function Stack.PlayStandings()
    local mine = startDemo()

    -- One row per rider in their starting order, then the lap time and the meter
    local rows = {}
    for place, rider in ipairs(RIDERS) do
        rows[place] = {
            id = rider,
            kind = "texts",
            text = getPlace(place),
            rightText = Text.Translate("stack.rider." .. rider),
            backgroundColor = rider == "you" and "COLOR_GOLD" or nil,
        }
    end

    rows[#rows + 1] = {
        id = "lap",
        kind = "time",
        text = Text.Translate("stack.lap"),
        time = 0,
    }
    rows[#rows + 1] = {
        id = "stamina",
        kind = "meter",
        text = Text.Translate("stack.stamina"),
        value = 1,
    }

    Stack.stack = NativeHud.ShowStack({ rows = rows })
    if not Stack.stack then return end

    local lap = Stack.stack:GetRow("lap")
    local stamina = Stack.stack:GetRow("stamina")
    local startedAt = GetSystemTime()
    local energy = 1.0
    while waitWhilePlaying(mine, STEP_MS) do
        local elapsedMs = GetSystemTime() - startedAt
        if elapsedMs >= STANDINGS_MS then
            break
        end

        lap:SetTime(elapsedMs)

        -- Drain the meter while riding hard, refill it when it empties, and color it
        -- red when it runs low
        energy = energy - 0.05
        if energy < 0 then
            energy = 1.0
        end

        stamina:SetValue(energy)
        if energy < 0.3 then
            stamina:SetFillColor("COLOR_RED")
        else
            stamina:SetFillColor("COLOR_GREEN")
        end

        -- Now and then a rider overtakes the one ahead, so both rows swap places
        if math.random() < 0.25 then
            local place = math.random(2, #RIDERS)
            local rider = Stack.stack:GetRows()[place]
            rider:MoveTo(place - 1)

            for index, row in ipairs(Stack.stack:GetRows()) do
                if index <= #RIDERS then
                    row:SetText(getPlace(index))
                end
            end
        end
    end
end

--- Hides the stack a demo showed.
function Stack.Hide()
    startDemo()
end
