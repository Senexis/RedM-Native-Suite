-- /native_stats: the stats screen's own command, for integrators checking what is
-- shown
--   /native_stats state
--       prints whether the app is open, the page that shows, the builders, the
--       pause menu flags set, the completion page and the benchmark overlay
--   /native_stats page <page>
--       prints a page as the builders leave it

local Util <const> = NativeLib.Util
local Screen <const> = NativeStats.Screen
local Pages <const> = NativeStats.Pages
local Flags <const> = NativeStats.Flags
local Completion <const> = NativeStats.Completion
local Benchmark <const> = NativeStats.Benchmark

--- Prints whether the app is open, how many builders each page has, and the
--- pause menu flags, completion page and benchmark overlay.
local function printState()
    local open, page = Screen.IsOpen()
    local details = {
        { "Open", tostring(open) },
        { "Page", page or "none" },
    }

    local counts = Pages.CountBuilders()
    for _, id in ipairs({ "index", table.unpack(Pages.IDS) }) do
        details[#details + 1] = { "Builders: " .. id, tostring(counts[id] or 0) }
    end

    local flags = {}
    for key, value in pairs(Flags.Get()) do
        flags[#flags + 1] = ("%s=%s"):format(key, tostring(value))
    end

    table.sort(flags)
    details[#details + 1] = { "Pause flags", #flags > 0 and table.concat(flags, ", ") or "none" }
    details[#details + 1] = { "Completion page", tostring(Completion.Get() ~= nil) }
    details[#details + 1] = { "Benchmark", tostring(Benchmark.shown ~= nil) }

    Util.Log("The stats screen:", details)
end

--- Prints a page's rows as the builders leave it.
---@param id string
local function printPage(id)
    if not Pages.IsKnown(id) then
        Util.Log(("There is no page '%s'. Pages: index, %s"):format(tostring(id), table.concat(Pages.IDS, ", ")))
        return
    end

    Util.Log(("The %s page:"):format(id), { json.encode(Pages.Build(id), { indent = true }) })
end

RegisterCommand("native_stats", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    if arguments[1] == "page" then
        printPage(arguments[2])
        return
    end

    Util.Log("Usage: /native_stats state | page <page>")
end, false)
