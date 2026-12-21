-- /native_objectives: the resource's own command, for integrators checking what is
-- on screen
--   /native_objectives state
--       prints the objective's owner, text, steps, duration and the pause
--       menu's cached objective

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local State <const> = NativeObjectives.State
local Render <const> = NativeObjectives.Render
local UiLog <const> = NativeLib.Natives.UiLog

--- Gets the pause menu's cached objective, as the game has it now.
---@return string text "none" when nothing is cached.
local function getCachedText()
    local text = UiLog.GetCachedObjective()
    if text == nil or text == "" then return "none" end
    return tostring(text)
end

--- Prints the objective on screen.
local function printState()
    local objective = State.current
    if not objective then
        Util.Log("No objective is shown:", { { "Cached objective", getCachedText() } })
        return
    end

    local text = objective.text
    if text == nil and objective.texts then
        text = objective.texts[objective.step]
    end

    Util.Log("The objective on screen:", {
        { "Owner", objective.owner },
        { "Objective", objective.id },
        { "Text", text ~= nil and Text.ToString(text) or "none" },
        {
            "Step",
            objective.count > 0 and (objective.step .. " of " .. objective.count) or "no steps",
        },
        { "Duration", objective.durationMs and (objective.durationMs .. " ms") or "until hidden" },
        { "Feed message", tostring(Render.messageId) },
        { "Feed done with it", tostring(Render.IsTextDone()) },
        { "Pause menu", tostring(objective.pauseMenu) },
        { "Cached objective", getCachedText() },
    })
end

RegisterCommand("native_objectives", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_objectives state")
end, false)
