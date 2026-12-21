-- The objectives example: /objectivesdemo shows a plain objective, steps with
-- their own texts, the game's dynamite job with a step back, a timed line, or a
-- line the pause menu's cached objective follows. Only the public API is used:
-- NativeObjectives from @native-objectives/client/api.lua and the library's Text
-- for this resource's own texts

local Text <const> = NativeLib.Text

-- How long each demo step stays before the next
local STEP_MS <const> = 3000

-- How long the timed demo's line shows
local TIMED_MS <const> = 10000

-- The objective on screen, and the play that drives it; a new demo bumps play so
-- an older one stops
local objective = nil
local play = 0

--- Starts a new demo: stops the play before it and hides its objective.
---@return integer mine This demo's play number.
local function startDemo()
    play = play + 1
    if objective then
        objective:Hide()
        objective = nil
    end

    return play
end

--- Waits, then says whether the demo is still the one playing.
---@param mine integer The demo's play number.
---@param durationMs integer How long to wait.
---@return boolean playing
local function waitWhilePlaying(mine, durationMs)
    Wait(durationMs)
    return play == mine and objective ~= nil and objective:IsShown()
end

--- Shows a plain objective line with no steps.
local function showText()
    startDemo()
    objective = NativeObjectives.Show({ text = Text.Translate("text.ride") })
end

--- Shows three steps, each with its own text, moving on every few seconds.
local function playDelivery()
    local mine = startDemo()
    objective = NativeObjectives.Show({
        steps = {
            Text.Translate("delivery.wagon"),
            Text.Translate("delivery.drive"),
            Text.Translate("delivery.unload"),
        },
    })

    while waitWhilePlaying(mine, STEP_MS) do
        if not objective:Next() then
            objective:Hide()
            return
        end
    end
end

--- Shows the game's dynamite job in steps, with one step back to laying the wire
--- when the player walks into the blast radius, its dot flashing as failed.
local function playDynamite()
    local mine = startDemo()
    objective = NativeObjectives.Show({
        steps = {
            Text.Translate("dynamite.plant"),
            Text.Translate("dynamite.lay"),
            Text.Translate("dynamite.setUp"),
            Text.Translate("dynamite.detonate"),
        },
    })

    -- The spool comes first on the wire's step, with a text of its own
    if not waitWhilePlaying(mine, STEP_MS) then return end
    objective:SetText(Text.Translate("dynamite.spool"))
    objective:SetStep(2)

    if not waitWhilePlaying(mine, STEP_MS) then return end
    objective:SetText(nil)

    if not waitWhilePlaying(mine, STEP_MS) then return end
    objective:Next()

    -- Back inside the blast radius: a step back
    if not waitWhilePlaying(mine, STEP_MS) then return end
    objective:Back()

    if not waitWhilePlaying(mine, STEP_MS) then return end
    objective:Next()

    if not waitWhilePlaying(mine, STEP_MS) then return end
    objective:Next()

    if not waitWhilePlaying(mine, STEP_MS) then return end
    objective:Hide()
end

--- Shows a line that shows for a while, then says time ran out.
local function playTimed()
    startDemo()
    objective = NativeObjectives.Show({
        text = Text.Translate("timed.hurry"),
        durationMs = TIMED_MS,
        onExpire = function()
            objective = NativeObjectives.Show({
                text = Text.Translate("timed.late"),
                durationMs = STEP_MS,
            })
        end,
    })
end

--- Shows a line the pause menu's cached objective follows, with pauseMenu = true,
--- then changes its text. Whether the pause menu's Log tab shows the cached text is
--- unverified: open the pause menu while the line shows, and check
--- /native_objectives state for the cached text.
local function playPauseMenu()
    local mine = startDemo()
    objective = NativeObjectives.Show({
        text = Text.Translate("pauseMenu.first"),
        pauseMenu = true,
    })

    -- A new text updates the cached objective with it
    if not waitWhilePlaying(mine, STEP_MS) then return end
    objective:SetText(Text.Translate("pauseMenu.second"))

    -- Turning the key off clears the cached objective, and the line stays
    if not waitWhilePlaying(mine, STEP_MS) then return end
    objective:SetPauseMenu(false)
end

local DEMOS <const> = {
    text = showText,
    delivery = playDelivery,
    dynamite = playDynamite,
    timed = playTimed,
    pausemenu = playPauseMenu,
}

--- Prints the demos.
local function printUsage()
    print("/objectivesdemo text | delivery | dynamite | timed | pausemenu | off")
end

RegisterCommand("objectivesdemo", function(_, arguments)
    local name = arguments[1]
    if name == "off" then
        startDemo()
        return
    end

    local demo = DEMOS[name]
    if not demo then
        printUsage()
        return
    end

    CreateThread(demo)
end, false)
