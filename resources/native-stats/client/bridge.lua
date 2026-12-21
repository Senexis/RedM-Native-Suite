-- The core's side of the API, with one export for each call api.lua makes, and the
-- server's open and close requests. A builder, a pause menu flag, the completion
-- page and the benchmark overlay belong to the resource that set them and go when
-- that resource stops

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Screen <const> = NativeStats.Screen
local Pages <const> = NativeStats.Pages
local Flags <const> = NativeStats.Flags
local Completion <const> = NativeStats.Completion
local Benchmark <const> = NativeStats.Benchmark

Consumers.AddExports()

exports("Open", function(options)
    return Screen.Open(options)
end)

exports("Close", function()
    Screen.Close("script")
end)

exports("IsOpen", function()
    return Screen.IsOpen()
end)

exports("Refresh", function()
    Screen.Refresh()
end)

exports("AddBuilder", function(page)
    if not Pages.IsKnown(page) then
        Util.Warn("A stats builder names a page there isn't, so it isn't added:", {
            { "Resource", Consumers.GetCaller() },
            { "Page", tostring(page) },
        })
        return nil
    end

    return Pages.AddBuilder(Consumers.GetCaller(), page)
end)

exports("RemoveBuilder", function(builder)
    local removed = Pages.RemoveBuilder(Consumers.GetCaller(), builder)
    if removed then
        Screen.Refresh()
    end

    return removed
end)

exports("GetPage", function(page)
    if not Pages.IsKnown(page) then return nil end
    return (Pages.Build(page))
end)

exports("SetPauseFlags", function(patch)
    return Flags.Set(Consumers.GetCaller(), patch)
end)

exports("GetPauseFlags", function()
    return Flags.Get()
end)

exports("SetCompletion", function(page)
    return Completion.Set(Consumers.GetCaller(), page)
end)

exports("GetCompletion", function()
    return Completion.Get()
end)

exports("OpenCompletion", function()
    return Completion.Open()
end)

exports("CloseCompletion", function()
    Completion.Close()
end)

exports("ShowBenchmark", function(options)
    return Benchmark.Show(Consumers.GetCaller(), options)
end)

exports("HideBenchmark", function()
    Benchmark.Hide()
end)

exports("IsBenchmarkShown", function()
    return Benchmark.shown ~= nil
end)

RegisterNetEvent(NativeStats.NAME .. ":open", function(options)
    CreateThread(function()
        local ok, reason = Screen.Open(options)
        if not ok then
            Util.DebugWarn("stats", "The server's OpenFor didn't open the stats app:", {
                { "Reason", tostring(reason) },
            })
        end
    end)
end)

RegisterNetEvent(NativeStats.NAME .. ":close", function()
    Screen.Close("script")
end)

-- A resource's builders go when the resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Screen.CloseNow()
        Benchmark.Hide()
        return
    end

    Consumers.Forget(resource)
    Flags.RemoveOf(resource)
    Completion.RemoveOf(resource)
    Benchmark.RemoveOf(resource)
    if Pages.RemoveBuildersOf(resource) > 0 then
        Screen.Refresh()
    end
end)

-- Close a stats app a stopped copy of the resource left open, as nothing would
-- answer it
Screen.CloseNow()
