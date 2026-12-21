-- /native_emotes: the resource's own command, for checking the wheel in game
--   /native_emotes
--       prints whether the wheel loaded and is open
--   /native_emotes open [seconds]
--       opens the wheel as the game's prompt does, after a wait when given: time
--       to close the console and hold the lock-on control, so letting go of it
--       closes the wheel. Opened without it held, the cancel control closes it
--   /native_emotes close
--       closes it

local Util <const> = NativeLib.Util
local Wheel <const> = NativeEmotes.Wheel

-- The longest wait the open command takes, in seconds
local MAX_WAIT_S <const> = 10

--- Opens the wheel after a wait and prints the result.
---@param seconds number How long to wait first.
local function openAfter(seconds)
    CreateThread(function()
        if seconds > 0 then
            Wait(math.floor(seconds * 1000))
        end

        local ok, reason = Wheel.Open()
        if ok then
            Util.Log("The emote wheel opens.")
        else
            Util.Log("The emote wheel doesn't open:", { { "Reason", reason } })
        end
    end)
end

RegisterCommand("native_emotes", function(_, arguments)
    local action = arguments[1]
    if action == "open" then
        local seconds = math.min(math.max(tonumber(arguments[2]) or 0, 0), MAX_WAIT_S)
        openAfter(seconds)
        return
    end

    if action == "close" then
        Wheel.Close("closed")
        return
    end

    Util.Log("The emote wheel:", {
        { "Ready", tostring(Wheel.isReady) },
        { "Open", tostring(Wheel.isOpen) },
        { "Held", tostring(Wheel.isHeld) },
        { "Use", "/native_emotes open [seconds], /native_emotes close" },
    })
end, false)
