-- What keeps the wheel closed: the suite's interrupts (NativeLib.Interrupts), as
-- config.lua sets them, plus resources that turned the wheel off.
-- The reason's name is the close event's interrupt

local Interrupts <const> = NativeLib.Interrupts

---@class Checks
---@field turnedOff table<string, boolean> The resources that turned the wheel off.
---@field watch table? The watch on the open wheel, from Interrupts.Watch.
local Checks = {
    turnedOff = {},
    watch = nil,
}
NativeEmotes.Checks = Checks

--- Checks whether a resource turned the wheel off, or any resource turned every
--- suite UI off.
---@return boolean
local function isTurnedOff()
    return next(Checks.turnedOff) ~= nil or Interrupts.IsDisabled()
end

--- Gets the checks that are on for the wheel, from NativeLib.GetInterrupts.
---@return table enabled
function Checks.GetEnabled()
    return Interrupts.GetEnabled()
end

--- Gets why the wheel can't open now.
---@return string? reason "disabled" or an interrupt's name, such as "pause" or
--- "dead"; nil when nothing keeps it closed.
function Checks.GetReason()
    if isTurnedOff() then return "disabled" end
    return Interrupts.GetReason(PlayerPedId(), Checks.GetEnabled())
end

--- Starts watching the wheel that just opened for what closes it.
function Checks.StartWatch()
    Checks.watch = Interrupts.Watch(Checks.GetEnabled())
end

--- Stops watching the wheel.
function Checks.StopWatch()
    Checks.watch = nil
end

--- Gets what closes the open wheel this frame. Call it every frame while the wheel
--- is open.
---@return string? reason "disabled" or an interrupt's name; nil when nothing does.
function Checks.GetInterrupt()
    if isTurnedOff() then return "disabled" end
    if not Checks.watch then return nil end
    return Interrupts.Check(Checks.watch)
end

--- Turns the wheel off for a resource, or on again. The wheel stays off while any
--- resource has it off.
---@param resource string The resource.
---@param on boolean Whether the resource lets the wheel open.
function Checks.SetEnabled(resource, on)
    Checks.turnedOff[resource] = (not on) or nil
end

--- Checks whether no resource has the wheel off.
---@return boolean
function Checks.IsEnabled()
    return next(Checks.turnedOff) == nil
end
