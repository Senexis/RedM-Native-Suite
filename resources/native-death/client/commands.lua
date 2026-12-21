-- /native_death: the resource's own command, for integrators checking the screen
--   /native_death
--       prints whether the flow block loaded, and every key of the screen and
--       its prompts with who set it

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Handles <const> = NativeDeath.Handles
local Screen <const> = NativeDeath.Screen

-- The keys each handle prints, in order
local SCREEN_KEYS <const> = {
    "visible",
    "action",
    "opponent",
    "posse",
    "cause",
    "kills",
    "deaths",
    "ratioVisible",
    "helpText",
    "helpTextVisible",
    "causeLines",
    "posseLines",
    "opponentLines",
    "variation",
    "promptTitle",
}
local PROMPT_KEYS <const> = {
    "visible",
    "enabled",
    "text",
    "control",
    "mode",
    "holdType",
    "holdMs",
    "autoFillMs",
    "screenWaitMs",
}

--- Gets a key's line: its value and who set it.
---@param handle string
---@param key string
---@return string line
local function describe(handle, key)
    local owner = Handles.keys[handle]:GetOwner(key) or "default"
    return ("%s (%s)"):format(Text.ToString(Handles.Get(handle, key)), owner)
end

RegisterCommand("native_death", function()
    Util.Log("The death screen's flow block:", {
        { "State", Screen.state },
        { "Flow block", Screen.flow or "none" },
    })

    for _, handle in ipairs(Handles.order) do
        local details = {}
        for _, key in ipairs(handle == "screen" and SCREEN_KEYS or PROMPT_KEYS) do
            details[#details + 1] = { key, describe(handle, key) }
        end

        Util.Log(("The death screen's %s:"):format(handle), details)
    end
end, false)
