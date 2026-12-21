-- /test_objectives <case>: shows one objective case (colors, wrapping, step
-- dots, failed flashes, timers, sounds); with no case, lists them

local objective = nil

--- Shows an objective for a case, replacing the one before.
---@param definition table
local function show(definition)
    if objective then
        objective:Hide()
    end

    objective = NativeObjectives.Show(definition)
end

-- How long each step of a case shows
local STEP_MS <const> = 2500

local CASES <const> = {
    -- A plain line with colors
    text = function()
        show({ text = "Ride to ~o~Valentine~s~ and talk to the ~COLOR_BLUE~Sheriff~s~" })
    end,

    -- A line that wraps
    long = function()
        show({
            text = "Follow the trail along the river past the old mill, then cross the bridge and wait for the ~o~Contact~s~ at the edge of town",
        })
    end,

    -- Three dots on the first step
    steps = function()
        show({ text = "Step test", steps = 3 })
    end,

    -- Six dots, the most the game's missions show
    six = function()
        show({ text = "Six steps", steps = 6, step = 4 })
    end,

    -- Ten dots: only as many as Config.maxSteps show
    many = function()
        show({ text = "Ten steps", steps = 10, step = 8 })
    end,

    -- Dots with no text
    notext = function()
        show({ steps = 3 })
    end,

    -- Moves along, then back (the failed flash), then back again
    back = function()
        show({ steps = { "Step one", "Step two", "Step three", "Step four" } })
        CreateThread(function()
            for _, step in ipairs({ 2, 3, 4, 3, 2, 3 }) do
                Wait(STEP_MS)
                if not objective or not objective:IsShown() then return end
                print(("[test_objectives] Step %d"):format(step))
                objective:SetStep(step)
            end
        end)
    end,

    -- A step forward that flashes as failed anyway
    forcefail = function()
        show({ text = "Forced failed flash", steps = 3 })
        CreateThread(function()
            Wait(STEP_MS)
            if objective and objective:IsShown() then
                objective:SetStep(2, true)
            end
        end)
    end,

    -- The same text again posts nothing; a new one posts again
    repost = function()
        show({ text = "Same text", steps = 2 })
        CreateThread(function()
            Wait(STEP_MS)
            if not objective or not objective:IsShown() then return end
            print("[test_objectives] Same text again")
            objective:SetText("Same text")

            Wait(STEP_MS)
            if not objective or not objective:IsShown() then return end
            print("[test_objectives] A new text")
            objective:SetText("A new text")
        end)
    end,

    -- A five-second line, and what ends it
    timed = function()
        show({
            text = "Five seconds",
            steps = 2,
            durationMs = 5000,
            onExpire = function()
                print("[test_objectives] onExpire ran")
            end,
        })
    end,

    -- A line without the objective sound
    quiet = function()
        show({ text = "No sound", sound = false })
    end,

    -- A line that fades in faster
    fast = function()
        show({ text = "Fast fade", fastFade = true })
    end,

    -- The sound turned off on a shown objective: its next text has none
    mute = function()
        show({ text = "With sound" })
        CreateThread(function()
            Wait(STEP_MS * 3)
            if not objective or not objective:IsShown() then return end
            objective:SetSound(false)
            objective:SetText("Without sound")
        end)
    end,

    -- The pause menu's cached objective follows the line (unverified): open the
    -- pause menu and run /native_objectives state while each text shows
    pausemenu = function()
        show({ text = "Cached text one", pauseMenu = true })
        CreateThread(function()
            Wait(STEP_MS * 2)
            if not objective or not objective:IsShown() then return end
            print("[test_objectives] A new text")
            objective:SetText("Cached text two")

            Wait(STEP_MS * 2)
            if not objective or not objective:IsShown() then return end
            print("[test_objectives] pauseMenu off")
            objective:SetPauseMenu(false)
        end)
    end,

    -- Hides the objective
    off = function()
        if objective then
            objective:Hide()
            objective = nil
        end
    end,
}

RegisterCommand("test_objectives", function(_, arguments)
    local name = arguments[1]
    local case = CASES[name]
    if not case then
        local names = {}
        for caseName in pairs(CASES) do
            names[#names + 1] = caseName
        end

        table.sort(names)
        print("/test_objectives " .. table.concat(names, " | "))
        return
    end

    case()
end, false)
