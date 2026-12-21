-- Small helpers every resource of the suite shares: hashes, natives, logging,
-- debug mode, threads and values. Logs print the loading resource's name
-- ([NativeEmotes]), and debug and trace follow its own convars
-- (native_emotes_debug, native_emotes_trace)

---@class NativeLibUtil
local Util = {}
NativeLib.Util = Util

--- Converts a hash to unsigned 32-bit. Nil reads as 0.
---@param hash integer? The hash, signed or unsigned.
---@return integer hash The unsigned hash.
local function toUnsigned(hash)
    return (hash or 0) & 0xFFFFFFFF
end

Util.ToUnsigned = toUnsigned

-- The unsigned hash of each string hashed so far
local hashes = {}

--- Gets the unsigned 32-bit hash of a string, cached. Hashes compare unsigned,
--- since natives and the UI event buffer hand them back signed.
---@param text string The string to hash.
---@return integer hash The unsigned hash.
function Util.GetHash(text)
    local hash = hashes[text]
    if not hash then
        hash = toUnsigned(joaat(text))
        hashes[text] = hash
    end

    return hash
end

--- Converts a hash to a signed 32-bit integer, as joaat() and `name` give it.
---@param hash integer The hash, signed or unsigned.
---@return integer hash The signed hash.
function Util.ToSigned(hash)
    hash = hash & 0xFFFFFFFF
    if hash >= 0x80000000 then
        hash = hash - 0x100000000
    end

    return hash
end

--- Turns a name into its signed hash, as joaat() gives it; a number stays as it
--- is. Nil, false and "" read as 0, the hash natives take for none.
---@param value string|integer|false|nil The name or hash.
---@return integer hash
function Util.ToHash(value)
    if value == nil or value == false or value == "" then return 0 end
    if type(value) == "string" then return joaat(value) end
    return value
end

--- Formats a hash as eight hex digits, unsigned.
---@param hash integer? The hash. Nil reads as 0.
---@return string text The eight hex digits.
function Util.ToHex(hash)
    return ("%08X"):format(toUnsigned(hash))
end

-- ===================================================================
-- Natives
-- ===================================================================

--- Checks whether a native's result is true. Natives return true or 1.
---@param result any The native's result.
---@return boolean
function Util.IsTrue(result)
    return result == true or result == 1
end

-- The screen's render id, asked once (see Util.GetScreenRenderId)
local screenRenderId = nil

--- Gets the screen's render id from the game, asked once, else 0 (its RDR3
--- value). Client only.
---@return integer renderId The screen's render id.
function Util.GetScreenRenderId()
    if screenRenderId then return screenRenderId end

    local ok, renderId = pcall(Citizen.InvokeNative, 0x52F0982D7FD156B6, Citizen.ResultAsInteger()) -- GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID
    if not ok or math.type(renderId) ~= "integer" or renderId < 0 then
        renderId = 0
    end

    screenRenderId = renderId
    return renderId
end

--- Points script draws at the screen; call it each frame right before drawing.
--- Client only; the game resets the render id every frame and drops 2D draws
--- made without it.
function Util.SetScreenRenderTarget()
    SetTextRenderId(Util.GetScreenRenderId())
end

-- ===================================================================
-- Logging
-- ===================================================================

-- The warnings already printed, by text or once key
local seen = {}

--- Formats a message and its detail lines as one block, after the prefix and the
--- level.
---@param level string? "Warning", "Error", "Debug" or "Trace"; nil for a plain
--- message.
---@param message string A sentence, ending with a colon when details follow.
---@param details table? Detail lines: { label, value } pairs, or strings printed
--- as they are.
---@return string text
local function formatLines(level, message, details)
    local prefix = ("[%s]"):format(NativeLib.names.logName)
    local lines = {
        level and ("%s %s: %s"):format(prefix, level, message) or ("%s %s"):format(prefix, message),
    }
    for _, detail in ipairs(type(details) == "table" and details or {}) do
        if type(detail) == "table" then
            lines[#lines + 1] = ("  %s: %s"):format(detail[1], tostring(detail[2]))
        else
            lines[#lines + 1] = "  " .. tostring(detail)
        end
    end

    return table.concat(lines, "\n")
end

Util.FormatLines = formatLines

--- Prints a message.
---@param message string A sentence, ending with a colon when details follow.
---@param details table? Detail lines: { label, value } pairs, or strings printed
--- as they are.
function Util.Log(message, details)
    print(formatLines(nil, message, details))
end

--- Prints a warning. Identical warnings print once, since most would otherwise
--- repeat each time the same thing is built.
---@param message string A sentence saying what is wrong and what happens instead.
---@param details table? Detail lines: { label, value } pairs, or strings printed
--- as they are.
function Util.Warn(message, details)
    local text = formatLines("Warning", message, details)
    if seen[text] then return end

    seen[text] = true
    print(text)
end

--- Prints an error.
---@param message string A sentence, ending with a colon when details follow.
---@param details table? Detail lines: { label, value } pairs, or strings printed
--- as they are.
function Util.Error(message, details)
    print(formatLines("Error", message, details))
end

--- Calls a function and prints its error instead of raising it, so one failing
--- handler doesn't stop what runs after it. The error's lines are the detail, when
--- one is given, then the reason.
---@param message string The error's sentence, ending with a colon.
---@param label string? The detail line's label, such as "Loop"; no detail line
--- when nil.
---@param value any The detail line's value.
---@param handler function The function to call.
---@param ... any What the handler gets.
---@return boolean ok False when the handler failed.
function Util.CallSafely(message, label, value, handler, ...)
    local ok, reason = pcall(handler, ...)
    if ok then return true end

    if label then
        Util.Error(message, { { label, value }, tostring(reason) })
    else
        Util.Error(message, { tostring(reason) })
    end

    return false
end

--- Calls one of another resource's callbacks and warns, rather than raises, when it
--- fails. The warning reads "<what>'s <name> failed:" and names the resource.
---@param owner string? The resource that gave the callback.
---@param what string What the callback belongs to, such as "A ledger".
---@param name string The callback's name, such as "onClose".
---@param callback function The callback.
---@param ... any What the callback gets.
function Util.CallOwned(owner, what, name, callback, ...)
    local ok, failure = pcall(callback, ...)
    if ok then return end

    Util.Warn(("%s's %s failed:"):format(what, name), {
        { "Resource", owner },
        { "Error", tostring(failure) },
    })
end

-- ===================================================================
-- Debug Mode
-- ===================================================================

-- The on/off convars' values while a loop keeps them, by name; nil while none does
local keptConvars = nil

--- Checks whether an on/off convar is 1. While Util.KeepConvars keeps them, values
--- are read once and kept, so a busy frame doesn't read them over and over.
---@param name string The convar's full name.
---@return boolean
function Util.IsConvarOn(name)
    if not keptConvars then return GetConvarInt(name, 0) == 1 end

    local on = keptConvars[name]
    if on == nil then
        on = GetConvarInt(name, 0) == 1
        keptConvars[name] = on
    end

    return on
end

--- Starts keeping the on/off convars' values afresh, or stops keeping them.
---@param keep boolean
function Util.KeepConvars(keep)
    keptConvars = keep and {} or nil
end

--- Checks whether trace lines print (the resource's _trace convar), so a caller can
--- skip building the details of one.
---@return boolean
function Util.IsTracing()
    return Util.IsConvarOn(NativeLib.GetConvarName("trace"))
end

-- Each owner's own debug setting, when it has set one
local debugOwners = {}

--- Turns debug mode on or off for one owner, over the resource's _debug convar.
---@param owner string The owner, usually a resource name.
---@param enabled boolean Whether debug mode is on.
function Util.SetDebug(owner, enabled)
    debugOwners[owner] = enabled == true
end

--- Checks whether debug mode is on for an owner: its own setting, else the
--- resource's _debug convar.
---@param owner string? The owner; this resource when left out.
---@return boolean
function Util.IsDebug(owner)
    owner = owner or NativeLib.RESOURCE
    if debugOwners[owner] ~= nil then return debugOwners[owner] end
    return Util.IsConvarOn(NativeLib.GetConvarName("debug"))
end

--- Prints a warning only when debug mode is on. Identical ones print once, or ones
--- with the same once key when one is given.
---@param owner string? The owner; this resource when left out.
---@param message string A sentence saying what probably is not what was meant.
---@param details table? Detail lines: { label, value } pairs, or strings printed
--- as they are.
---@param onceKey string? Prints the warning once per key instead of once per text.
function Util.DebugWarn(owner, message, details, onceKey)
    if not Util.IsDebug(owner) then return end

    local text = formatLines("Debug", message, details)
    local seenKey = onceKey and ("once:" .. onceKey) or text
    if seen[seenKey] then return end

    seen[seenKey] = true
    print(text)
end

--- Prints a step of the resource's own work when its _trace convar is 1, to follow
--- in the F8 console what happened and in which order.
---@param message string A sentence.
---@param details table? Detail lines: { label, value } pairs, or strings printed
--- as they are.
function Util.Trace(message, details)
    if not Util.IsTracing() then return end

    print(formatLines("Trace", message, details))
end

--- Gets a clock in milliseconds for timing code; on a client the accurate network
--- time, as the game timer stands still within a frame. Only differences count.
---@return integer milliseconds
function Util.GetClockMs()
    if NativeLib.IS_SERVER then return GetGameTimer() end
    if type(GetNetworkTimeAccurate) == "function" then return GetNetworkTimeAccurate() end
    return Citizen.InvokeNative(0x89023FBBF9200E9F, Citizen.ResultAsInteger()) -- GET_NETWORK_TIME_ACCURATE
end

--- Warns in debug mode when code held up the game longer than
--- NativeLib.GetSlowWarningMs(), once for each piece of code.
---@param owner string The owner of the code.
---@param what string What ran, such as "An items builder".
---@param elapsedMs number How long it ran.
---@param details table? Detail lines that say where it is.
function Util.WarnIfSlow(owner, what, elapsedMs, details)
    local limitMs = NativeLib.GetSlowWarningMs and NativeLib.GetSlowWarningMs()
    if not limitMs or elapsedMs <= limitMs or not Util.IsDebug(owner) then return end

    local lines = {}
    for _, detail in ipairs(details or {}) do
        lines[#lines + 1] = detail
    end

    lines[#lines + 1] = { "Time", ("%.1f ms"):format(elapsedMs) }
    local message = ("%s held up the game for more than %d ms. Every frame waits for it, so move slow work out of it or spread it over frames."):format(what, limitMs)
    Util.DebugWarn(owner, message, lines, ("slow:%s:%s:%s"):format(owner, what, formatLines(nil, "", details)))
end

-- ===================================================================
-- Threads
-- ===================================================================

--- Creates a loop that runs body every frame (or every intervalMs) while active()
--- holds, then stops. The returned start function runs it again.
---@param name string The loop's name, shown in errors raised by body.
---@param active fun(): boolean Checks whether the loop should keep running.
---@param body fun() The work to do each time.
---@param intervalMs (integer|fun(): integer)? The time between runs, or a function
--- that gets it; 0 (every frame) by default.
---@return fun() start Starts the loop unless it is already running.
---@return fun(): boolean isRunning Checks whether the loop is running.
function Util.CreateLoop(name, active, body, intervalMs)
    local running = false

    --- Starts the loop unless it is already running.
    local function start()
        if running then return end

        running = true
        CreateThread(function()
            repeat
                Util.CallSafely("A loop failed:", "Loop", name, body)

                local waitMs = intervalMs
                if type(waitMs) == "function" then
                    waitMs = waitMs()
                end

                Wait(waitMs or 0)
            until not active()

            running = false
        end)
    end

    return start, function()
        return running
    end
end

--- Waits, one frame at a time, until condition() returns true or timeoutMs pass.
--- Only a thread can wait.
---@param condition fun(): boolean Checks whether the wait is over.
---@param timeoutMs integer How long to wait at most.
---@return boolean met Whether condition() returned true in time.
function Util.WaitFor(condition, timeoutMs)
    local startedAt = GetGameTimer()
    while not condition() do
        if GetGameTimer() - startedAt >= timeoutMs then return false end

        Wait(0)
    end

    return true
end

-- ===================================================================
-- Values
-- ===================================================================

--- Copies a value deeply.
---@generic T
---@param value T The value to copy.
---@return T copy
function Util.Copy(value)
    if type(value) ~= "table" then return value end

    local copied = {}
    for key, field in pairs(value) do
        copied[key] = Util.Copy(field)
    end

    return copied
end

--- Copies every field of source into target, shallow, and returns target.
---@param target table The table to copy into.
---@param source table The table to copy from.
---@return table target
function Util.Assign(target, source)
    for key, value in pairs(source) do
        target[key] = value
    end

    return target
end

--- Checks whether two values are deeply equal.
---@param left any The first value.
---@param right any The second value.
---@return boolean
function Util.IsEqual(left, right)
    if left == right then return true end
    if type(left) ~= "table" or type(right) ~= "table" then return false end

    for key, value in pairs(left) do
        if not Util.IsEqual(value, right[key]) then return false end
    end

    for key in pairs(right) do
        if left[key] == nil then return false end
    end

    return true
end

--- Gets a string that is the same for deeply equal values, to use a value as a
--- table key. Equal integers and floats give the same string.
---@param value any The value.
---@return string key
function Util.GetValueKey(value)
    local valueType = type(value)
    if valueType == "number" then
        if value == math.floor(value) and math.abs(value) < 2 ^ 53 then
            return ("n%d"):format(value)
        end
        return ("n%.17g"):format(value)
    end

    if valueType ~= "table" then return valueType:sub(1, 1) .. tostring(value) end

    -- Sorted, since pairs() order differs between equal tables
    local fields = {}
    for key, field in pairs(value) do
        fields[#fields + 1] = Util.GetValueKey(key) .. "=" .. Util.GetValueKey(field)
    end

    table.sort(fields)
    return "{" .. table.concat(fields, ",") .. "}"
end

--- Limits a number to low..high.
---@param value number The number to limit.
---@param low number The lowest value it may have.
---@param high number The highest value it may have.
---@return number value
function Util.Clamp(value, low, high)
    if value < low then return low end
    if value > high then return high end
    return value
end

--- Eases a value towards a target by a factor, squared, as the game's cameras ease.
---@param from number The current value.
---@param to number The target value.
---@param factor number How far to move, from 0 to 1, before it is squared.
---@return number value
function Util.Ease(from, to, factor)
    factor = factor * factor
    return (1.0 - factor) * from + factor * to
end

--- Wraps a number into 1..count.
---@param value integer The number to wrap.
---@param count integer The highest value.
---@return integer value
function Util.Wrap(value, count)
    return ((value - 1) % count) + 1
end

--- Checks whether a list holds a value. Anything that is not a table holds nothing.
---@param list any[]? The list to look through.
---@param value any The value to look for.
---@return boolean
function Util.Contains(list, value)
    if type(list) ~= "table" then return false end

    for _, entry in ipairs(list) do
        if entry == value then return true end
    end

    return false
end

--- Finds the place of the first entry of a list whose key holds a value, such as
--- the tab with an id.
---@param list table[] The list of tables to look through.
---@param key string The key each entry is read by, such as "id".
---@param value any The value to look for.
---@return integer? index Nil when no entry has it.
function Util.FindIndex(list, key, value)
    for index, entry in ipairs(list) do
        if entry[key] == value then return index end
    end

    return nil
end

--- Gets a progress bar's value and size: what an entry has made past its minimum,
--- and the distance from its minimum to its maximum.
---@param entry table The entry: progress, progressMin and progressMax.
---@return integer value
---@return integer max
function Util.GetProgress(entry)
    local max = math.max(0, entry.progressMax - entry.progressMin)
    local value = math.max(0, math.min(entry.progress - entry.progressMin, max))
    return math.floor(value), math.floor(max)
end

--- Capitalizes the first letter, as in "rightText" to "RightText" for setter names
--- in messages.
---@param text string The text.
---@return string text
function Util.Capitalize(text)
    return text:sub(1, 1):upper() .. text:sub(2)
end
