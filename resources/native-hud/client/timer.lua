-- Counting timers: the HUD's timer counts down or up here, so a consumer never
-- calls in for it. A loop runs only while the HUD's timer counts, and wakes
-- only when the shown text changes

local Util <const> = NativeLib.Util
local Format <const> = NativeLib.Format
local State <const> = NativeHud.State
local Render <const> = NativeHud.Render

---@class Timer
local Timer = {}
NativeHud.Timer = Timer

--- Reads a timer's clock.
---@param clock string? "game" (GetGameTimer) or "network" (GetNetworkTime).
---@return integer ms
local function now(clock)
    if clock == "network" then return GetNetworkTime() end
    return GetGameTimer()
end

--- Sets a timer up as fixed text, counting down (countdownMs or endsAt) or
--- counting up (countUp, from startsAt or now).
---@param timer table The timer's keys, checked.
---@return table timer The timer, with its mode ("text", "down" or "up").
function Timer.Start(timer)
    local current = now(timer.clock)
    timer.decimals = Util.Clamp(math.floor(timer.decimals or 0), 0, 3)

    if timer.countdownMs then
        timer.mode = "down"
        timer.endsAt = current + timer.countdownMs
    elseif timer.endsAt then
        timer.mode = "down"
    elseif timer.countUp then
        timer.mode = "up"
        timer.startsAt = timer.startsAt or current
    else
        timer.mode = "text"
    end

    if timer.paused and timer.mode ~= "text" then
        timer.pausedMs = Timer.GetMs(timer, current)
    end

    timer.ended = false
    return timer
end

--- Gets the time a counting timer shows: ms left counting down, ms gone counting
--- up.
---@param timer table The timer.
---@param current integer? Its clock now; read when nil.
---@return integer? ms Nil for fixed text.
function Timer.GetMs(timer, current)
    if timer.mode == "text" then return nil end
    if timer.pausedMs then return timer.pausedMs end

    current = current or now(timer.clock)
    if timer.mode == "down" then return math.max(0, timer.endsAt - current) end
    return math.max(0, current - timer.startsAt)
end

--- Pauses a counting timer at the time it shows.
---@param timer table The timer.
function Timer.Pause(timer)
    if timer.mode == "text" or timer.pausedMs then return end
    timer.pausedMs = Timer.GetMs(timer)
end

--- Carries a paused timer on from the time it shows.
---@param timer table The timer.
function Timer.Resume(timer)
    if not timer.pausedMs then return end

    local current = now(timer.clock)
    if timer.mode == "down" then
        timer.endsAt = current + timer.pausedMs
    else
        timer.startsAt = current - timer.pausedMs
    end

    timer.pausedMs = nil
end

--- Gets the text a timer shows, and whether it shows red.
---@param timer table The timer.
---@return any text A string, or the timer's fixed text value.
---@return boolean low
function Timer.GetText(timer)
    if timer.mode == "text" then return timer.text or "", timer.low == true end

    local timeMs = Timer.GetMs(timer)
    local low = timer.low == true or (timer.mode == "down" and timer.lowBelowMs ~= nil and timeMs <= timer.lowBelowMs)

    -- Counting down, whole seconds round up, so a 5 minute timer starts at 5:00 and
    -- shows 0:00 only at the end
    local step = 10 ^ (3 - timer.decimals)
    local shown = timer.mode == "down" and math.ceil(timeMs / step) or math.floor(timeMs / step)
    return Format.Timer(shown * step / 1000, timer.decimals), low
end

--- Gets how long until a counting timer's text changes.
---@param timer table The timer.
---@return integer delayMs 0 to check again next frame.
local function getNextChangeMs(timer)
    if timer.mode == "text" or timer.pausedMs or timer.ended then return 1000 end

    local timeMs = Timer.GetMs(timer)
    local step = math.floor(10 ^ (3 - timer.decimals))
    if step < 100 then return 0 end

    if timer.mode == "down" then
        if timeMs <= 0 then return 0 end
        return (timeMs - 1) % step + 1
    end

    return step - timeMs % step
end

--- Checks whether the HUD on screen has a timer that counts.
---@return boolean
local function isCounting()
    local hud = State.current
    local timer = hud and hud.parts.timer
    return timer ~= nil and timer.mode ~= "text" and not timer.pausedMs and not timer.ended
end

--- Writes the timer's text and ends a countdown that reached zero.
local function tick()
    local hud = State.current
    local timer = hud and hud.parts.timer
    if not timer then return end

    Render.WriteTimer(hud)

    if timer.mode == "down" and not timer.ended and not timer.pausedMs and Timer.GetMs(timer) <= 0 then
        timer.ended = true
        TriggerEvent(NativeHud.NAME .. ":timerEnded", hud.owner, hud.id)
    end
end

-- Bumped whenever the HUD's timer may have changed, so an older loop stops at its
-- next wake
local generation = 0

--- Restarts the timer loop when the HUD on screen has a timer that counts. Call
--- it after any change to the HUD's timer, so the loop never sleeps past one.
function Timer.Refresh()
    generation = generation + 1
    if not isCounting() then return end

    local mine = generation
    CreateThread(function()
        while generation == mine and isCounting() do
            local ok, reason = pcall(tick)
            if not ok then
                Util.Error("The HUD's timer failed:", { tostring(reason) })
                return
            end

            local hud = State.current
            Wait(hud and hud.parts.timer and getNextChangeMs(hud.parts.timer) or 0)
        end
    end)
end
