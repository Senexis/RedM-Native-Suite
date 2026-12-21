-- /native_hud: the HUD's own command, for integrators checking what is on screen
--   /native_hud state   prints the HUD's owner, layout, flow, parts and match
--                       screens, and the score stack's owner and rows
--   /native_hud bait    prints the bait counter's keys and who showed it

local Util <const> = NativeLib.Util
local State <const> = NativeHud.State
local Screen <const> = NativeHud.Screen
local HudEntries <const> = NativeHud.HudEntries
local Overlays <const> = NativeHud.Overlays
local Bait <const> = NativeHud.Bait

--- Lists the match screens whose flow is on screen as it should be.
---@return string names
local function getShownScreens()
    local names = {}
    for _, name in ipairs({ "splash", "transition", "lobby", "corona" }) do
        if Overlays.IsShown(name) then
            names[#names + 1] = name
        end
    end

    return #names > 0 and table.concat(names, ", ") or "none"
end

--- Prints the score stack's owner and its rows' kinds, top to bottom.
local function printStack()
    local stack = NativeHud.Stack.current
    if not stack then
        Util.Log("No score stack is shown.")
        return
    end

    local kinds = {}
    for _, row in ipairs(stack.rows) do
        kinds[#kinds + 1] = row.values.kind or "texts"
    end

    Util.Log("The score stack on screen:", {
        { "Owner", stack.owner },
        { "Visible", tostring(stack.visible) },
        { "Rows", #kinds > 0 and table.concat(kinds, ", ") or "none" },
    })
end

--- Prints what the HUD shows and where its flow is.
local function printState()
    printStack()

    local hud = State.current
    if not hud then
        Util.Log("No HUD is shown:", { { "Flow entered", tostring(Screen.entered ~= nil) } })
        return
    end

    local parts = {}
    for part, value in pairs(hud.parts) do
        if type(value) ~= "table" or next(value) then
            parts[#parts + 1] = part
        end
    end

    table.sort(parts)
    local timer = hud.parts.timer
    Util.Log("The HUD on screen:", {
        { "Owner", hud.owner },
        { "HUD", hud.id },
        {
            "Layout",
            hud.entry and (HudEntries:GetLayout(hud.entry) .. " (" .. HudEntries:GetName(hud.entry) .. ")") or "none",
        },
        { "Flow entered", tostring(Screen.entered ~= nil) },
        { "On screen", tostring(Screen.IsShown()) },
        { "Parts", #parts > 0 and table.concat(parts, ", ") or "none" },
        { "Match screens", getShownScreens() },
        {
            "Timer",
            timer and (timer.mode .. (timer.pausedMs and ", paused" or "") .. (timer.ended and ", ended" or "")) or "none",
        },
    })
end

--- Prints the bait counter's keys, who set them and who showed it.
local function printBait()
    local details = {
        { "Shown by", Bait.shownBy or "nobody" },
    }
    for _, key in ipairs({ "visible", "name", "count", "icon" }) do
        local label = key:sub(1, 1):upper() .. key:sub(2)
        local value = Bait.Get(key)
        if type(value) == "table" then
            value = value.gameText or "a text"
        end

        details[#details + 1] = {
            label,
            ("%s (%s)"):format(tostring(value), Bait.keys:GetOwner(key) or "default"),
        }
    end

    Util.Log("The bait counter:", details)
end

RegisterCommand("native_hud", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    if arguments[1] == "bait" then
        printBait()
        return
    end

    Util.Log("Usage: /native_hud state | bait")
end, false)
