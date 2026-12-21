-- Calls to named server callbacks, the client side of NativeLib.Server: a request
-- goes to the resource that registered the callback
-- (NativeLib.Server.RegisterCallback in its server script), and the answer comes
-- back on this resource's own event, so resources never see each other's calls. A
-- call the server refuses or doesn't answer returns false and a text in the
-- player's language

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text

---@class NativeLibServer
local Server = NativeLib.Server or {}
NativeLib.Server = Server

local RESOURCE <const> = NativeLib.RESOURCE

-- The longest a request waits for the server's answer
local REQUEST_TIMEOUT_MS <const> = 10000

-- The number of the last request, its id
local requestCount = 0

-- The requests that wait for an answer, by id: false until the answer arrives
local pendingRequests = {}

-- How many waits for the player hold the timeouts (Server.PauseTimeouts)
local pauses = 0

RegisterNetEvent(RESOURCE .. ":lib:answer", function(id, status, results, waitMs)
    if pendingRequests[id] ~= false then return end

    pendingRequests[id] = {
        status = status,
        results = type(results) == "table" and results or nil,
        waitMs = waitMs,
    }
end)

--- Gets what the player is told for a refused or failed call, as a text value. A
--- text marked retry says calling again may work.
---@param status string "denied", "limited", "missing", "error" or "timeout".
---@param waitMs integer? How long until the next call is allowed, for "limited".
---@return table text
function Server.GetStatusText(status, waitMs)
    if status == "denied" then return Text.GetGameText("MPC_ACTION_NOT_AVAILABLE") end
    if status == "timeout" then
        local text = Text.GetText("requests.noAnswer", nil, "native-lib")
        text.retry = true
        return text
    end

    if status == "limited" then
        local seconds = math.max(math.ceil((tonumber(waitMs) or 1000) / 1000), 1)
        return Text.GetText("requests.tooSoon", {
            time = NativeLib.Format.Create("duration", seconds),
        }, "native-lib")
    end

    -- A callback that is missing stays missing, but one that failed may work next time
    local text = Text.GetText("requests.failed", nil, "native-lib")
    text.retry = status ~= "missing" or nil
    return text
end

--- Gets the text a refused call reads as: one of this resource's reasons (its
--- "reasons.<key>" text), a call status's text, or the text a server hook gave.
---@param reason any The reason key, a status, or a text.
---@param values table? The reason's values.
---@return string text
function Server.GetRefusalText(reason, values)
    if type(reason) == "string" and reason:match("^[%a]+$") then
        local text = Text.Translate("reasons." .. reason, values)
        if text ~= "reasons." .. reason then return text end
        return Text.ToString(Server.GetStatusText(reason))
    end

    return Text.ToString(reason)
end

--- Holds the timeouts of every waiting call while the server's handler waits on
--- the player, such as a menu it opened. Each hold needs its own release.
---@param on boolean True to hold, false to release one hold.
function Server.PauseTimeouts(on)
    pauses = math.max(pauses + (on and 1 or -1), 0)
end

--- Calls a server callback as Server.Request does, also giving the rate limit's
--- wait. Only a thread can wait.
---@param name string The callback's name; "resource:name" calls another
--- resource's.
---@param ... any The arguments, which the callback gets after the player.
---@return integer? waitMs How long until the server allows the next call; nil
--- unless refused for that.
---@return boolean ok Whether the callback answered true.
---@return any ... A reason when ok is false; otherwise the callback's values.
function Server.RequestWithWait(name, ...)
    if type(name) ~= "string" or name == "" then
        Util.Warn("NativeLib.Server.Request needs a callback name.", {
            { "Callback", tostring(name) },
        })
        return nil, false, Server.GetStatusText("missing")
    end

    local target, callback = name:match("^(.-):(.*)$")
    if not target then
        target = RESOURCE
        callback = name
    end

    requestCount = requestCount + 1
    local id = requestCount
    pendingRequests[id] = false
    TriggerServerEvent(target .. ":lib:request", id, callback, table.pack(...), RESOURCE)
    local waitedMs = 0
    local lastMs = GetGameTimer()
    while pendingRequests[id] == false and waitedMs < REQUEST_TIMEOUT_MS do
        Wait(0)
        local nowMs = GetGameTimer()
        if pauses == 0 then
            waitedMs = waitedMs + nowMs - lastMs
        end

        lastMs = nowMs
    end

    local answer = pendingRequests[id]
    pendingRequests[id] = nil
    if not answer then
        Util.Warn("A server callback did not answer in time.", {
            { "Callback", name },
            { "Waited", REQUEST_TIMEOUT_MS .. " ms" },
        })
        return nil, false, Server.GetStatusText("timeout")
    end

    local results = answer.results
    if answer.status == "ok" and results then
        return nil, table.unpack(results, 1, results.n or #results)
    end

    if answer.status == "denied" then
        return nil, false, results and results[2] or Server.GetStatusText("denied")
    end

    if answer.status == "limited" then
        local waitMs = math.max(math.floor(tonumber(answer.waitMs) or 1000), 1)
        return waitMs, false, Server.GetStatusText("limited", waitMs)
    end

    return nil, false, Server.GetStatusText(answer.status)
end

--- Calls a server callback from a thread and waits for its answer. A refused,
--- failed or unanswered call returns false and a reason in the player's language.
---@param name string The callback's name; "resource:name" calls another
--- resource's.
---@param ... any The arguments, which the callback gets after the player.
---@return boolean ok Whether the callback answered true.
---@return any ... A reason when ok is false; otherwise the callback's values.
function Server.Request(name, ...)
    return select(2, Server.RequestWithWait(name, ...))
end
