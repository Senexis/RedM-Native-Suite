-- The one objective on screen: who showed it, its text, its steps and its
-- duration. Definitions from consumers are checked here; render.lua writes them
-- to the game

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Config <const> = NativeObjectives.Config
local Render <const> = NativeObjectives.Render

---@class State
---@field current table? The objective on screen: { id, owner, text, texts, count,
--- step, durationMs, sound, fastFade, pauseMenu, postedAt }.
---@field serial integer The last objective id handed out.
local State = {
    current = nil,
    serial = 0,
}
NativeObjectives.State = State

-- The keys a definition takes
local DEFINITION_KEYS <const> = {
    text = true,
    steps = true,
    step = true,
    durationMs = true,
    sound = true,
    fastFade = true,
    pauseMenu = true,
}

-- The keys that change only how the line posts, and their defaults
local POST_KEYS <const> = { sound = true, fastFade = false }

--- Gets a clock in milliseconds for an objective's duration.
---@return integer ms
local function getNow()
    return GetGameTimer()
end

--- Checks a text value, warning in debug mode about anything that isn't one.
---@param owner string The objective's owner.
---@param value any The value.
---@param what string What the value is, for the warning.
---@return any? text The text, or nil.
local function checkText(owner, value, what)
    if value == nil or Text.IsText(value) then return value end

    Util.DebugWarn(owner, "An objective's text isn't a string, a number or a text value, so it is left empty:", { { "Key", what }, { "Type", type(value) } })
    return nil
end

--- Reads a definition's steps: a count, or a list with one text per step.
---@param owner string The objective's owner.
---@param steps any The steps key.
---@return integer count
---@return table? texts Each step's text, when the steps are a list.
local function readSteps(owner, steps)
    if steps == nil or steps == false then return 0, nil end

    local count, texts
    if type(steps) == "table" then
        texts = {}
        for index, text in ipairs(steps) do
            texts[index] = checkText(owner, text, "steps[" .. index .. "]")
        end

        count = #steps
    elseif math.type(steps) == "integer" then
        count = steps
    else
        Util.DebugWarn(owner, "An objective's steps are neither a count nor a list of texts, so it shows no steps:", { { "Type", type(steps) } })
        return 0, nil
    end

    if count > Config.maxSteps then
        Util.DebugWarn(owner, "An objective has more steps than the line shows, so only the first ones show:", { { "Steps", count }, { "Most", Config.maxSteps } })
        count = Config.maxSteps
    end

    return math.max(count, 0), texts
end

--- Keeps a step inside the objective's steps.
---@param objective table The objective.
---@param step any The step, from 1.
---@return integer step
local function clampStep(objective, step)
    if math.type(step) ~= "integer" then return 1 end
    return Util.Clamp(step, 1, math.max(objective.count, 1))
end

--- Gets the text an objective shows: its own text, else its current step's.
---@param objective table The objective.
---@return any? text
local function getText(objective)
    if objective.text ~= nil then return objective.text end
    return objective.texts and objective.texts[objective.step] or nil
end

--- Posts the objective's text when it differs from the text on screen, or when
--- forced.
---@param objective table The objective.
---@param force boolean? Whether to post it even when it is the same.
local function postText(objective, force)
    local text = getText(objective)
    local shown = Util.GetValueKey(text)
    if not force and shown == objective.shownKey then return end

    objective.shownKey = shown
    objective.postedAt = getNow()
    if text == nil then
        Render.ClearText()
        return
    end

    Render.PostText(text, objective.durationMs, objective.sound, objective.fastFade, objective.pauseMenu)
end

--- Gets the objective on screen when its id matches.
---@param id integer The objective's id.
---@return table? objective
function State.Get(id)
    local objective = State.current
    if objective and objective.id == id then return objective end
    return nil
end

--- Warns about the keys of a definition an objective doesn't take.
---@param owner string The resource showing it.
---@param definition table The definition.
local function warnUnknownKeys(owner, definition)
    for key in pairs(definition) do
        if not DEFINITION_KEYS[key] then
            Util.DebugWarn(owner, "An objective has a key it doesn't take, so the key does nothing:", { { "Key", tostring(key) } }, "key:" .. tostring(key))
        end
    end
end

--- Takes the objective on screen away, telling the resources listening when
--- another resource replaces it.
---@param owner string The resource showing the new objective.
local function replaceCurrent(owner)
    local previous = State.current
    if not previous then return end

    State.current = nil
    Render.ClearCachedText()
    if previous.owner ~= owner then
        TriggerEvent(NativeObjectives.NAME .. ":replaced", previous.owner, owner)
    end
end

--- Reads how long an objective shows for.
---@param owner string The resource showing it.
---@param durationMs any The definition's duration.
---@return number? durationMs Nil to show until hidden.
local function readDuration(owner, durationMs)
    if durationMs == nil then return nil end

    if type(durationMs) ~= "number" or durationMs <= 0 then
        Util.DebugWarn(owner, "An objective's durationMs isn't a number above 0, so it shows until hidden:", { { "Value", tostring(durationMs) } })
        return nil
    end

    return durationMs
end

--- Shows an objective, replacing the one on screen.
---@param owner string The resource showing it.
---@param definition table text, steps, step, durationMs.
---@return integer id
function State.Show(owner, definition)
    warnUnknownKeys(owner, definition)
    replaceCurrent(owner)

    local count, texts = readSteps(owner, definition.steps)
    local durationMs = readDuration(owner, definition.durationMs)

    State.serial = State.serial + 1
    local objective = {
        id = State.serial,
        owner = owner,
        text = checkText(owner, definition.text, "text"),
        texts = texts,
        count = count,
        step = 1,
        durationMs = durationMs and math.floor(durationMs) or nil,
        pauseMenu = definition.pauseMenu == true,
    }

    for key, default in pairs(POST_KEYS) do
        objective[key] = default
        if definition[key] ~= nil then
            objective[key] = definition[key] == true
        end
    end

    objective.step = clampStep(objective, definition.step or 1)
    if objective.text == nil and not (texts and texts[objective.step] ~= nil) then
        Util.DebugWarn(owner, "An objective has no text, so its line and steps don't show until it gets one.", nil)
    end

    State.current = objective
    Render.WriteSteps(count)
    Render.WriteStep(objective.step, false)
    postText(objective, true)
    State.Watch()

    TriggerEvent(NativeObjectives.NAME .. ":shown", owner, objective.id)
    return objective.id
end

--- Changes the objective's own text. Nil goes back to the steps' texts.
---@param id integer The objective's id.
---@param text any The text.
---@return boolean ok
function State.SetText(id, text)
    local objective = State.Get(id)
    if not objective then return false end

    objective.text = checkText(objective.owner, text, "text")
    postText(objective)
    State.Watch()
    return true
end

--- Moves the objective to a step. Going back flashes the step as failed, as the
--- game's missions show a step to do again, unless failed says otherwise.
---@param id integer The objective's id.
---@param step integer The step, from 1.
---@param failed boolean? Whether the step flashes as failed; when nil, whether it
--- is a step back.
---@return boolean ok False when the objective has no such step.
function State.SetStep(id, step, failed)
    local objective = State.Get(id)
    if not objective then return false end

    if math.type(step) ~= "integer" or step < 1 or step > objective.count then
        Util.DebugWarn(objective.owner, "An objective has no such step, so it stays where it is:", { { "Step", tostring(step) }, { "Steps", objective.count } })
        return false
    end

    if failed == nil then
        failed = step < objective.step
    end

    objective.step = step
    Render.WriteStep(step, failed == true)
    if objective.text == nil then
        postText(objective)
    end

    State.Watch()
    return true
end

--- Replaces the objective's steps.
---@param id integer The objective's id.
---@param steps any A count, a list of texts, or false for none.
---@param step integer? The current step, from 1.
---@return boolean ok
function State.SetSteps(id, steps, step)
    local objective = State.Get(id)
    if not objective then return false end

    objective.count, objective.texts = readSteps(objective.owner, steps)
    objective.step = clampStep(objective, step or 1)
    Render.WriteSteps(objective.count)
    Render.WriteStep(objective.step, false)
    postText(objective)
    State.Watch()
    return true
end

--- Changes how long the objective's line shows and posts it again.
---@param id integer The objective's id.
---@param durationMs any Ms above 0, or nil or false to show it until hidden.
---@return boolean ok False for a value that isn't a number above 0.
function State.SetDuration(id, durationMs)
    local objective = State.Get(id)
    if not objective then return false end

    if durationMs == false then
        durationMs = nil
    end

    if durationMs ~= nil and (type(durationMs) ~= "number" or durationMs <= 0) then
        Util.DebugWarn(objective.owner, "An objective's durationMs isn't a number above 0, so it stays as it was:", { { "Value", tostring(durationMs) } })
        return false
    end

    objective.durationMs = durationMs and math.floor(durationMs) or nil
    postText(objective)
    State.Watch()
    return true
end

--- Sets whether the objective's line plays the sound or fades in faster. It
--- applies from the line's next text on.
---@param id integer The objective's id.
---@param key string sound or fastFade.
---@param value any A boolean.
---@return boolean ok False for another key or a value that isn't a boolean.
function State.SetPostKey(id, key, value)
    local objective = State.Get(id)
    if not objective then return false end

    if POST_KEYS[key] == nil or type(value) ~= "boolean" then
        Util.DebugWarn(objective.owner, "An objective's sound and fastFade take true or false, so it stays as it was:", { { "Key", tostring(key) }, { "Value", tostring(value) } })
        return false
    end

    objective[key] = value
    return true
end

--- Sets whether the pause menu's cached objective follows the line. It applies at
--- once: true stores the text on screen, false clears what we stored (unverified).
---@param id integer The objective's id.
---@param value any A boolean.
---@return boolean ok False for a value that isn't a boolean.
function State.SetPauseMenu(id, value)
    local objective = State.Get(id)
    if not objective then return false end

    if type(value) ~= "boolean" then
        Util.DebugWarn(objective.owner, "An objective's pauseMenu takes true or false, so it stays as it was:", { { "Value", tostring(value) } })
        return false
    end

    objective.pauseMenu = value

    -- Follow the line from now on, or let go of the cached text
    local text = getText(objective)
    if value and text ~= nil then
        Render.SetCachedText(text)
    elseif not value then
        Render.ClearCachedText()
    end

    return true
end

--- Gets one key of an objective as it was set, for objective:Get.
---@param objective table The objective.
---@param key string text, steps, step, durationMs, sound, fastFade or pauseMenu.
---@return any value Steps are the list of texts, or the count.
function State.GetKey(objective, key)
    if key == "steps" then
        if objective.texts then return Util.Copy(objective.texts) end
        return objective.count
    end

    if key == "text" or key == "step" or key == "durationMs" or key == "pauseMenu" or POST_KEYS[key] ~= nil then
        return objective[key]
    end
    return nil
end

--- Takes the objective off the screen.
---@param id integer The objective's id.
---@param reason string? Why: "hidden" or "expired".
---@return boolean ok
function State.Hide(id, reason)
    local objective = State.Get(id)
    if not objective then return false end

    State.current = nil
    Render.Clear()
    if reason == "expired" then
        TriggerEvent(NativeObjectives.NAME .. ":expired", objective.owner, objective.id)
    end

    TriggerEvent(NativeObjectives.NAME .. ":hidden", objective.owner, objective.id)
    return true
end

--- Hides the objective when a resource owns it.
---@param owner string The resource.
---@return boolean hidden
function State.HideOwnedBy(owner)
    local objective = State.current
    if not objective or objective.owner ~= owner then return false end
    return State.Hide(objective.id, "hidden")
end

-- Whether the watch loop runs
local watching = false

--- Checks whether a timed objective's line is gone: the feed is done with it, or
--- its time and the grace after it have passed.
---@param objective table The objective.
---@return boolean ended
local function hasEnded(objective)
    if not objective.durationMs or not objective.postedAt then return false end
    if Render.IsTextDone() then
        Util.Trace("A timed objective ended: the feed is done with its line.", nil)
        return true
    end

    if getNow() - objective.postedAt < objective.durationMs + Config.expireGraceMs then
        return false
    end

    Util.Trace("A timed objective ended: its time and the grace after it passed.", nil)
    return true
end

--- Starts the loop that ends a timed objective once its line is gone. It runs only
--- while a timed objective shows.
function State.Watch()
    local objective = State.current
    if watching or not objective or not objective.durationMs then return end

    watching = true
    CreateThread(function()
        while true do
            Wait(Config.checkIntervalMs)

            local current = State.current
            if not current or not current.durationMs then
                break
            end
            if hasEnded(current) then
                State.Hide(current.id, "expired")
                break
            end
        end

        watching = false
        State.Watch()
    end)
end
