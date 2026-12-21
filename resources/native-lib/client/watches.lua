-- Watches: the checks a resource makes while none of its UIs is open, such as for
-- a key bound to open one. They share one loop that runs every
-- NativeLib.GetWatchIntervalMs() while any of them is active; Watches.Start
-- restarts it

local Util <const> = NativeLib.Util

---@class NativeLibWatches
---@field list table[] Each watch: name, active and body.
local Watches = {
    list = {},
}
NativeLib.Watches = Watches

--- Checks whether any watch is active.
---@return boolean
local function isAnyActive()
    for _, watch in ipairs(Watches.list) do
        if watch.active() then return true end
    end

    return false
end

--- Runs every active watch once.
local function runWatches()
    for _, watch in ipairs(Watches.list) do
        if watch.active() then
            Util.CallSafely("A watch failed:", "Watch", watch.name, watch.body)
        end
    end
end

local startLoop = Util.CreateLoop("watches", isAnyActive, runWatches, function()
    return NativeLib.GetWatchIntervalMs()
end)

--- Adds a watch. Call Watches.Start whenever it may have turned active.
---@param name string The watch's name, shown in errors raised by body.
---@param active fun(): boolean Checks whether the watch runs; keep it cheap, with
--- no natives.
---@param body fun() The check to make every
--- NativeLib.GetWatchIntervalMs() while it is active.
function Watches.Add(name, active, body)
    Watches.list[#Watches.list + 1] = { name = name, active = active, body = body }
end

--- Starts the loop when a watch is active and it is not running yet.
function Watches.Start()
    if isAnyActive() then
        startLoop()
    end
end
