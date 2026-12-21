-- The scheduler: frames of 16 ms that resume each thread whose wait is over,
-- and what the threads use

local Scheduler = {}

--- Installs the scheduler into the mock.
---@param Mock table The mock, from require("mocks").
---@param context table The state the mock's parts share.
function Scheduler.Install(Mock, context)
    --- Advances one frame of 16 ms: runs the frame start work (such as a pending app
    --- launch), then resumes every thread whose wait is over. A thread created during
    --- the tick first runs on the next one.
    function Mock.tick()
        Mock.frame = Mock.frame + 1
        Mock.time = Mock.time + 16
        for _, start in ipairs(context.frameStart) do
            start()
        end

        local scheduled = context.threads
        context.threads = {}
        local keep = {}
        for _, thread in ipairs(scheduled) do
            if thread.wake <= Mock.time and coroutine.status(thread.routine) ~= "dead" then
                local previousResource = context.resource
                local previousInvoker = context.invoker
                context.resource = thread.resource
                context.invoker = nil
                local usage = Mock.usage and Mock.usage[thread.resource or "?"]
                local kilobytesBefore = 0
                local secondsBefore = 0
                if usage then
                    kilobytesBefore = collectgarbage("count")
                    secondsBefore = os.clock()
                end

                local ok, waitTime = coroutine.resume(thread.routine)
                if usage then
                    usage.resumes = usage.resumes + 1
                    usage.bytes = usage.bytes + (collectgarbage("count") - kilobytesBefore) * 1024
                    usage.seconds = usage.seconds + os.clock() - secondsBefore
                end

                context.resource = previousResource
                context.invoker = previousInvoker

                if not ok then
                    Mock.errors = Mock.errors or {}
                    table.insert(Mock.errors, debug.traceback(thread.routine, tostring(waitTime)))
                    io.write("THREAD ERROR (", tostring(thread.resource), "): ", debug.traceback(thread.routine, tostring(waitTime)), "\n")
                elseif coroutine.status(thread.routine) ~= "dead" then
                    thread.wake = Mock.time + (waitTime or 0)
                    keep[#keep + 1] = thread
                end
            elseif coroutine.status(thread.routine) ~= "dead" then
                keep[#keep + 1] = thread
            end
        end

        for _, thread in ipairs(context.threads) do
            keep[#keep + 1] = thread
        end

        context.threads = keep
        for _, finish in ipairs(context.frameEnd) do
            finish()
        end
    end

    --- Measures what each resource's threads use from now on: resumes, allocated
    --- bytes (with the garbage collector stopped) and CPU time. Mock.stopUsage
    --- returns the totals.
    ---@param names string[] The resources to measure.
    function Mock.startUsage(names)
        collectgarbage("collect")
        collectgarbage("stop")
        Mock.usage = {}
        for _, name in ipairs(names) do
            Mock.usage[name] = { resumes = 0, bytes = 0, seconds = 0 }
        end
    end

    --- Stops measuring and starts the garbage collector again.
    ---@return table<string, table> usage { resumes, bytes, seconds } by resource.
    function Mock.stopUsage()
        local usage = Mock.usage
        Mock.usage = nil
        collectgarbage("restart")
        return usage
    end

    --- Runs count ticks.
    ---@param count integer? 1 when nil.
    function Mock.ticks(count)
        for _ = 1, count or 1 do
            Mock.tick()
        end
    end
end

return Scheduler
