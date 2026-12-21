-- /native_business: the resource's own command, for integrators checking what is
-- on screen
--   /native_business state
--       prints the board's owner, business, HUD context and parts, and the trader
--       menu's owner, focused row and delivery distance

local Util <const> = NativeLib.Util
local TraderMenu <const> = NativeBusiness.TraderMenu
local State <const> = NativeBusiness.State
local Render <const> = NativeBusiness.Render

--- Describes a part's value for the console: a bar as its keys, anything else as it
--- is.
---@param value any
---@return string text
local function describe(value)
    if type(value) ~= "table" then return tostring(value) end

    local keys = {}
    for key, item in pairs(value) do
        keys[#keys + 1] = key .. " = " .. tostring(item)
    end

    table.sort(keys)
    return "{ " .. table.concat(keys, ", ") .. " }"
end

--- Prints the trader menu that is open, if any.
local function printMenu()
    local menu = TraderMenu.current
    if not menu then
        Util.Log("No trader menu is open.")
        return
    end

    Util.Log("The trader menu:", {
        { "Owner", menu.owner },
        { "Menu", menu.id },
        { "Shown", tostring(menu.shown == true) },
        { "Focus", menu.focus },
        { "Distance", menu.distance },
        { "Closing", menu.closeReason or "no" },
    })
end

--- Prints what the board on screen shows.
local function printState()
    local board = State.current
    if not board then
        Util.Log("No board is shown.")
        return
    end

    local names = {}
    for key in pairs(board.parts) do
        names[#names + 1] = key
    end

    table.sort(names)
    local details = {
        { "Owner", board.owner },
        { "Board", board.id },
        { "Business", board.business },
        { "HUD context", tostring(Render.context) },
    }

    for _, key in ipairs(names) do
        details[#details + 1] = { key, describe(board.parts[key]) }
    end

    Util.Log("The board on screen:", details)
end

RegisterCommand("native_business", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        printMenu()
        return
    end

    Util.Log("Usage: /native_business state")
end, false)
