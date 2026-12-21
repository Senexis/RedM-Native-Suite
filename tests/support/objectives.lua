-- Fakes the objective channel of the game's feed and reads the objective line's
-- breadcrumbs, for the tests of native-objectives and example-objectives

local Objectives = {}

-- The feed channel objective lines post on
local OBJECTIVE_CHANNEL <const> = 3

--- Installs a fake objective channel into the mock's globals. The feed it
--- returns keeps each post, the line on screen and each line's message state.
---@param Mock table The mock.
---@return table feed { posts, line, dataBytes, states, cache } with posts { id,
--- text, durationMs, flags, immediate }, states by post id (0, showing, when nil)
--- and the pause menu's cached objective { text, displayed, sets, clears }.
function Objectives.InstallFeed(Mock)
    local globals = Mock.globals
    local feed = {
        posts = {},
        states = {},
        cache = { text = nil, displayed = false, sets = 0, clears = 0 },
    }
    local cache = feed.cache

    -- The pause menu's cached objective (UILOG)
    globals.UilogSetCachedObjective = function(text)
        cache.rawText = text
        cache.text = type(text) == "string" and text or tostring(text)
        cache.displayed = false
        cache.sets = cache.sets + 1
    end

    globals.UilogSetHasDisplayedCachedObjective = function()
        cache.displayed = true
    end

    globals.UilogClearCachedObjective = function()
        cache.text = nil
        cache.displayed = false
        cache.clears = cache.clears + 1
    end

    globals.UilogGetCachedObjective = function()
        return cache.text or ""
    end

    globals.UiFeedClearChannel = function(channel)
        if channel == OBJECTIVE_CHANNEL then
            feed.line = nil
        end
    end

    globals.UiFeedGetMessageState = function(id)
        return feed.states[id] or 0
    end

    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash ~= 0xCEDBF17EFCC0E4A4 then -- _UI_FEED_POST_OBJECTIVE
            return invoke(nativeHash, ...)
        end

        local data, display, immediate = ...
        local view = Mock.DataView.Wrap(data)
        feed.dataBytes = data:len()
        local post = {
            id = #feed.posts + 1,
            durationMs = view:GetInt32(0),
            flags = view:GetInt32(24),
            text = Mock.varText[Mock.DataView.Wrap(display):GetInt64(8)],
            immediate = immediate,
        }

        feed.posts[post.id] = post
        feed.line = post
        return post.id
    end

    return feed
end

--- Gets the breadcrumbs in the objective line's list, in order.
---@param Mock table The mock.
---@return table[] items { template, entry }
function Objectives.GetItems(Mock)
    local list = Mock.get("ObjectiveSequence.Objectives")
    return list and list.items or {}
end

--- Marks each breadcrumb: "c" current, "f" current and failed, "!" failed
--- only and "." neither.
---@param Mock table The mock.
---@return string marks
function Objectives.GetMarks(Mock)
    local marks = {}
    for index = 1, #Objectives.GetItems(Mock) do
        local path = "ObjectiveSequence.Objective" .. (index - 1)
        local current = Mock.get(path .. ".IsCurrent")
        local flashing = Mock.get(path .. ".Failed")
        marks[index] = current and (flashing and "f" or "c") or (flashing and "!" or ".")
    end

    return table.concat(marks)
end

--- Runs frames for a number of milliseconds, at 16 ms a frame.
---@param Mock table The mock.
---@param durationMs number The time.
---@param extra integer? More frames after it; 0 when nil.
function Objectives.RunFor(Mock, durationMs, extra)
    Mock.ticks(math.ceil(durationMs / 16) + (extra or 0))
end

return Objectives
