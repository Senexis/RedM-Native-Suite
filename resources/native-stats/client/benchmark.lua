-- The game's benchmark overlay (screen benchmark, flow block benchmark_flow): a
-- frame rate counter in a corner, and an end screen whose minimum, maximum and
-- average the engine fills. The game's benchmark script enters the flow block and
-- writes the frame rate every frame; here a resource shows it with the live frame
-- rate, averaged over ten frames as the game does, or with its own text

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Bind <const> = NativeLib.Bind
local Flow <const> = NativeLib.Flow

---@class Benchmark
---@field shown table? The overlay while shown: options, resource, block,
--- machine, frames.
local Benchmark = {}
NativeStats.Benchmark = Benchmark

local ROOT <const> = "BenchmarkDataStore"
local FLOW <const> = "benchmark_flow"
local MACHINE <const> = "native_stats_benchmark"

-- How long a show waits for the flow block to load
local LOAD_TIMEOUT_MS <const> = 2000

-- How many frames the live frame rate averages
local FRAMES <const> = 10

--- Writes the frame rate and the end screen's visibility.
---@param shown table
local function write(shown)
    local value = shown.options.value
    if value == nil then
        local frames = shown.frames
        frames[#frames + 1] = 1 / math.max(GetFrameTime(), 0.0001)
        if #frames > FRAMES then
            table.remove(frames, 1)
        end

        local sum = 0
        for _, rate in ipairs(frames) do
            sum = sum + rate
        end

        value = ("%.1f"):format(sum / #frames)
    else
        value = Text.ToString(value)
    end

    Bind.Set(ROOT .. ".rawCurrentFps", "raw", value)
    Bind.Set(ROOT .. ".showEndscreen", "bool", shown.options.endScreen == true)
end

local startLoop = Util.CreateLoop("stats benchmark", function()
    return Benchmark.shown ~= nil
end, function()
    write(Benchmark.shown)
end, 0)

--- Shows the overlay, or changes what it shows. The flow block loads in a thread
--- of its own.
---@param resource string The resource that shows it.
---@param options table? value (a text over the live frame rate), endScreen.
---@return boolean ok False when options isn't a table or nil.
function Benchmark.Show(resource, options)
    if options ~= nil and type(options) ~= "table" then return false end

    options = options or {}
    local shown = Benchmark.shown
    if shown then
        shown.options = options
        shown.resource = resource
        write(shown)
        return true
    end

    shown = { options = options, resource = resource, frames = {}, machine = false }
    Benchmark.shown = shown
    write(shown)
    CreateThread(function()
        shown.block = Flow.Request(FLOW)
        if not Util.WaitFor(function()
            return Benchmark.shown ~= shown or Flow.IsLoaded(shown.block)
        end, LOAD_TIMEOUT_MS) then
            Util.Warn("The benchmark overlay's flow block didn't load, so it isn't shown.", {
                { "Flow", FLOW },
            })
            Benchmark.Hide()
            return
        end

        if Benchmark.shown ~= shown then
            Flow.Release(shown, MACHINE)
            return
        end

        local entered, created = Flow.Enter(shown.block, 0, MACHINE)
        shown.machine = created
        if not entered then
            Benchmark.Hide()
            return
        end

        startLoop()
    end)

    return true
end

--- Hides the overlay.
function Benchmark.Hide()
    local shown = Benchmark.shown
    if not shown then return end

    Benchmark.shown = nil
    Flow.Release(shown, MACHINE)
    Bind.Set(ROOT .. ".showEndscreen", "bool", false)
end

--- Hides the overlay when a stopped resource showed it.
---@param resource string
function Benchmark.RemoveOf(resource)
    if Benchmark.shown and Benchmark.shown.resource == resource then
        Benchmark.Hide()
    end
end
