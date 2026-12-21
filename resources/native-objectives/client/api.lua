-- Native Objectives API, loaded in any resource with:
--     client_script "@native-objectives/client/api.lua"
-- It defines the global NativeObjectives in that resource. Definitions are copied
-- into the core, but functions stay here: onExpire is kept by objective id and run
-- when the core says the line ran out

if NativeObjectives and NativeObjectives.__api then return end

-- This resource, and the core resource we talk to
local RESOURCE <const> = GetCurrentResourceName()
local CORE <const> = "native-objectives"

NativeObjectives = { __api = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeObjectives] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeObjectives",
    namespace = NativeObjectives,
})
local getCore <const> = helpers.GetCore
local printWarning <const> = helpers.PrintWarning
local runInThread <const> = helpers.RunInThread
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex

---@class Objective
---@field id integer The objective's id in the core.
local Objective = {}

-- The onExpire handler of this resource's objective on screen, by objective id
local expireHandlers = {}

local ObjectiveMetatable <const> = { __index = createDynamicIndex(Objective) }

--- Marks a text the game already has, by its text key, for any text in an
--- objective.
---@param key string The game's text key.
---@return table text A game text.
function NativeObjectives.GetGameText(key)
    return { __nativeGameText = key }
end

--- Shows an objective: its text on the objective line at the bottom of the screen,
--- and a dot for each step above it. It replaces the objective on screen, this
--- resource's or another's.
---@param definition table The line's keys: text, steps, step, durationMs,
--- onExpire, sound, fastFade and pauseMenu (true: the pause menu's cached
--- objective follows the line (unverified)).
---@return Objective? objective Nil when it can't show.
function NativeObjectives.Show(definition)
    local copy = {}
    for key, value in pairs(definition) do
        if key ~= "onExpire" then
            copy[key] = value
        end
    end

    local id = getCore():Show(copy)
    if not id then return nil end

    expireHandlers = { [id] = definition.onExpire }
    return setmetatable({ id = id }, ObjectiveMetatable)
end

--- Hides the objective this resource showed. Another resource's objective stays.
---@return boolean hidden False when this resource has no objective on screen.
function NativeObjectives.Hide()
    return getCore():Hide(nil)
end

--- Checks whether any objective is on screen.
---@return boolean shown
function NativeObjectives.IsShown()
    return getCore():IsShown(nil)
end

--- Sets one key, or several with a table. Steps go before step, so
--- { steps = 3, step = 2 } lands on step 2.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when a key is unknown or refused.
function Objective:Set(key, value)
    if type(key) == "table" then
        local ok = true
        if key.steps ~= nil then
            ok = self:SetSteps(key.steps, key.step)
        elseif key.step ~= nil then
            ok = self:SetStep(key.step)
        end

        for name, entry in pairs(key) do
            if name ~= "steps" and name ~= "step" and not self:Set(name, entry) then
                ok = false
            end
        end

        return ok
    end

    if key == "text" then return self:SetText(value) end
    if key == "step" then return self:SetStep(value) end
    if key == "steps" then return self:SetSteps(value) end
    if key == "durationMs" then return getCore():SetDuration(self.id, value) end
    if key == "sound" or key == "fastFade" then return getCore():SetPostKey(self.id, key, value) end
    if key == "pauseMenu" then return getCore():SetPauseMenu(self.id, value) end
    if key == "onExpire" then
        expireHandlers[self.id] = type(value) == "function" and value or nil
        return true
    end

    printWarning("An objective has no such key, so Set does nothing:", { { "Key", tostring(key) } })
    return false
end

--- Sets several keys at once, as objective:Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok False when a key is unknown or refused.
function Objective:Update(patch)
    return self:Set(type(patch) == "table" and patch or {})
end

--- Gets one key as it was set. Same as objective:Get<Key>().
---@param key string The key, such as text or step.
---@return any value Nil when this objective is no longer on screen.
function Objective:Get(key)
    if key == "onExpire" then return expireHandlers[self.id] end
    return getCore():Get(self.id, key)
end

--- Changes the objective's text and posts the line again. Nil goes back to the
--- current step's text, when the steps have texts.
---@param text any A string, a number or a text value.
---@return boolean ok False when this objective was hidden or replaced.
function Objective:SetText(text)
    return getCore():SetText(self.id, text)
end

--- Moves to a step. A step back flashes its dot as failed; a step with its own text
--- posts that text.
---@param step integer The step, from 1.
---@param failed boolean? Whether the dot flashes as failed.
---@return boolean ok False when there is no such step, or the line is gone.
function Objective:SetStep(step, failed)
    return getCore():SetStep(self.id, step, failed)
end

--- Moves to the next step.
---@return boolean ok False on the last step.
function Objective:Next()
    local step = self:GetStep()
    if not step then return false end
    return self:SetStep(step + 1)
end

--- Moves back a step, flashing its dot as failed.
---@return boolean ok False on the first step.
function Objective:Back()
    local step = self:GetStep()
    if not step then return false end
    return self:SetStep(step - 1)
end

--- Replaces the steps.
---@param steps integer|table|false A count, a list of step texts, or false.
---@param step integer? The current step, from 1. The first by default.
---@return boolean ok False when this objective was hidden or replaced.
function Objective:SetSteps(steps, step)
    return getCore():SetSteps(self.id, steps, step)
end

--- Gets the current step and the number of steps.
---@return integer? step Nil when this objective is no longer on screen.
---@return integer? count
function Objective:GetStep()
    local result = getCore():GetStep(self.id)
    if not result then return nil end
    return result.step, result.count
end

--- Hides the objective.
---@return boolean ok False when it was already hidden or replaced.
function Objective:Hide()
    expireHandlers[self.id] = nil
    return getCore():Hide(self.id)
end

--- Checks whether this objective is the one on screen.
---@return boolean shown
function Objective:IsShown()
    return getCore():IsShown(self.id)
end

-- Run this resource's onExpire when its objective's line runs out
AddEventHandler("native-objectives:expired", function(owner, id)
    if owner ~= RESOURCE then return end

    local handler = expireHandlers[id]
    expireHandlers[id] = nil
    if not handler then return end

    runInThread(handler, nil, "An objective's onExpire")
end)
