-- Mocks of the game's prompt natives that NativeLib.Prompts calls, on top of the
-- basic prompt mock of natives.lua: a prompt's mode, context, group and tab,
-- the groups drawn this frame, and what a test makes happen to a prompt. A test
-- installs it after the mocks of lib.lua:
--   require("mocks.prompts").Install(Mock)
--
-- Mock.prompts holds each prompt by handle: { control, controls, text, mode
-- ("press", "pressedTimed", "hold", "holdIndefinitely" or "mash"), modeName,
-- modeArguments, type, priority, transportMode, attributes, context, group,
-- tab, enabled, visible, urgent, tag, allowedAction, restarts, deleted }.
-- A test sets the fields completed, failed, running, pressed, progress and
-- mashProgress on a prompt to make the game report them. Mock.promptGroups
-- lists the groups drawn since a test last cleared it, Mock.promptTabs sets the
-- tab the game shows by group id, and Mock.invalidatePrompt(id) makes the game
-- drop a prompt

local Prompts = {}

-- The natives called by hash
local SET_ACTIVE_GROUP <const> = 0xC65A45D4453C2627
local SET_AMBIENT_GROUP <const> = 0x315C81D760609108
local SET_HOLD_AUTO_FILL <const> = 0x3CE932E737C145D6
local SET_HOLD_AUTO_FILL_DECAY <const> = 0xA3F2149AA24F3D8E

-- The mode a prompt's family of reads belongs to, by kind
local FAMILY <const> = {
    press = "press",
    pressedTimed = "timed",
    hold = "hold",
    holdIndefinitely = "hold",
    mash = "mash",
}

--- Installs the mocks into the mock's globals.
---@param Mock table The mock, with the mocks of lib.lua installed.
function Prompts.Install(Mock)
    local globals = Mock.globals
    Mock.promptGroups = {}
    Mock.promptTabs = {}
    Mock.entitiesGone = Mock.entitiesGone or {}

    --- Gets a prompt's record.
    ---@param id integer The prompt's handle.
    ---@return table prompt
    local function get(id)
        return Mock.prompts[id]
    end

    --- Makes the game drop a prompt, as a restart of the game's own does.
    ---@param id integer The prompt's handle.
    function Mock.invalidatePrompt(id)
        Mock.prompts[id].invalid = true
    end

    --- Sets a mode on a prompt.
    ---@param id integer The prompt's handle.
    ---@param kind string The kind of mode.
    ---@param name string The native's name.
    ---@param ... any The native's arguments after the handle.
    local function setMode(id, kind, name, ...)
        local prompt = get(id)
        prompt.mode = kind
        prompt.modeName = name
        prompt.modeArguments = { ... }
    end

    globals.UiPromptSetStandardMode = function(id, release)
        setMode(id, "press", "SetStandardMode", release)
    end
    globals.UiPromptSetPressedTimedMode = function(id, timeMs)
        setMode(id, "pressedTimed", "SetPressedTimedMode", timeMs)
    end
    globals.UiPromptSetHoldMode = function(id, holdMs)
        get(id).hold = holdMs
        setMode(id, "hold", "SetHoldMode", holdMs)
    end
    globals.UiPromptSetStandardizedHoldMode = function(id, holdType)
        setMode(id, "hold", "SetStandardizedHoldMode", holdType)
    end
    globals.UiPromptSetHoldIndefinitelyMode = function(id)
        setMode(id, "holdIndefinitely", "SetHoldIndefinitelyMode")
    end
    for name, native in pairs({
        SetMashMode = "UiPromptSetMashMode",
        SetMashIndefinitelyMode = "UiPromptSetMashIndefinitelyMode",
        SetMashAutoFillMode = "UiPromptSetMashAutoFillMode",
        SetMashWithResistanceMode = "UiPromptSetMashWithResistanceMode",
        SetMashWithResistanceCanFailMode = "UiPromptSetMashWithResistanceCanFailMode",
        SetMashManualMode = "UiPromptSetMashManualMode",
        SetMashManualCanFailMode = "UiPromptSetMashManualCanFailMode",
    }) do
        globals[native] = function(id, ...)
            setMode(id, "mash", name, ...)
        end
    end

    globals.UiPromptSetMashManualModeIncreasePerPress = function(id, value)
        get(id).increasePerPress = value
    end
    globals.UiPromptSetMashManualModeDecaySpeed = function(id, value)
        get(id).decaySpeed = value
    end
    globals.UiPromptSetMashManualModePressedGrowthSpeed = function(id, value)
        get(id).growthSpeed = value
    end
    globals.UiPromptHasManualMashMode = function(id)
        local name = get(id).modeName
        return name == "SetMashManualMode" or name == "SetMashManualCanFailMode"
    end

    globals.UiPromptSetType = function(id, value)
        get(id).type = value
    end

    globals.UiPromptSetUrgentPulsingEnabled = function(id, value)
        get(id).urgent = value
    end
    globals.UiPromptGetUrgentPulsingEnabled = function(id)
        return get(id).urgent == true
    end
    globals.UiPromptSetTag = function(id, tag)
        get(id).tag = tag
    end
    globals.UiPromptSetAllowedAction = function(id, action)
        get(id).allowedAction = action
    end

    globals.UiPromptContextSetPoint = function(id, x, y, z)
        local prompt = get(id)
        prompt.context = prompt.context or {}
        prompt.context.point = { x = x, y = y, z = z }
    end
    globals.UiPromptContextSetRadius = function(id, radius)
        local prompt = get(id)
        prompt.context = prompt.context or {}
        prompt.context.radius = radius
    end
    globals.UiPromptContextSetVolume = function(id, volume)
        local prompt = get(id)
        prompt.context = prompt.context or {}
        prompt.context.volume = volume
    end

    -- A prompt's group, unsigned, and its tab
    local u32 = function(value)
        return value & 0xFFFFFFFF
    end
    globals.UiPromptSetGroup = function(id, group, tab)
        local prompt = get(id)
        prompt.group = u32(group)
        prompt.tab = tab
    end
    globals.UiPromptRemoveGroup = function(id)
        local prompt = get(id)
        prompt.group = nil
        prompt.tab = nil
    end
    globals.UiPromptGetGroupIdForTargetEntity = function(entity)
        return 5000 + entity
    end
    globals.UiPromptGetGroupActivePage = function(group)
        return Mock.promptTabs[u32(group)] or 0
    end

    globals.UiPromptIsValid = function(id)
        local prompt = Mock.prompts[id]
        return prompt ~= nil and not prompt.deleted and not prompt.invalid
    end
    globals.UiPromptIsEnabled = function(id)
        return get(id).enabled
    end

    -- A prompt reads as completed while the test sets completed, until the prompt
    -- is restarted or made again
    --- Checks a read of a family of modes.
    ---@param id integer The prompt's handle.
    ---@param family string The family of reads.
    ---@param field string The field a test sets.
    ---@return boolean
    local function read(id, family, field)
        local prompt = get(id)
        return FAMILY[prompt.mode] == family and prompt[field] == true
    end

    globals.UiPromptHasStandardModeCompleted = function(id)
        return read(id, "press", "completed")
    end
    globals.UiPromptHasPressedTimedModeCompleted = function(id)
        return read(id, "timed", "completed")
    end
    globals.UiPromptHasPressedTimedModeFailed = function(id)
        return read(id, "timed", "failed")
    end
    globals.UiPromptHasHoldModeCompleted = function(id)
        return read(id, "hold", "completed")
    end
    globals.UiPromptHasHoldMode = function(id)
        return FAMILY[get(id).mode] == "hold"
    end
    globals.UiPromptIsHoldModeRunning = function(id)
        return read(id, "hold", "running")
    end
    globals.UiPromptHasMashModeCompleted = function(id)
        return read(id, "mash", "completed")
    end
    globals.UiPromptHasMashModeFailed = function(id)
        return read(id, "mash", "failed")
    end
    globals.UiPromptGetMashModeProgress = function(id)
        return get(id).mashProgress or 0.0
    end
    globals.UiPromptIsPressed = function(id)
        return get(id).pressed == true
    end

    globals.UiPromptRestartModes = function(id)
        local prompt = get(id)
        prompt.restarts = (prompt.restarts or 0) + 1
        prompt.failed = false

        -- The game's restart does not reset an auto fill hold: it reads completed
        -- again from the next frame
        local autoFill = prompt.modeName == "SetHoldAutoFillMode" or prompt.modeName == "SetHoldAutoFillWithDecayMode"
        if not autoFill then
            prompt.completed = false
        end
    end

    local doesExist = globals.DoesEntityExist
    globals.DoesEntityExist = function(entity)
        if Mock.entitiesGone[entity] then return false end
        if doesExist then return doesExist(entity) end
        return true
    end

    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local arguments = table.pack(...)
        if nativeHash == SET_HOLD_AUTO_FILL then
            setMode(arguments[1], "hold", "SetHoldAutoFillMode", arguments[2], arguments[3])
            return nil
        elseif nativeHash == SET_HOLD_AUTO_FILL_DECAY then
            setMode(arguments[1], "hold", "SetHoldAutoFillWithDecayMode", arguments[2], arguments[3])
            return nil
        elseif nativeHash == SET_ACTIVE_GROUP then
            Mock.promptGroups[#Mock.promptGroups + 1] = {
                ambient = false,
                group = u32(arguments[1]),
                title = arguments[2],
                tabs = arguments[3],
                defaultTab = arguments[4],
                lockTabs = arguments[5],
                prompt = arguments[6],
            }
            return nil
        elseif nativeHash == SET_AMBIENT_GROUP then
            Mock.promptGroups[#Mock.promptGroups + 1] = {
                ambient = true,
                entity = arguments[1],
                radius = arguments[2],
                arguments = { arguments[3], arguments[4], arguments[7] },
                group = u32(arguments[5]),
                title = arguments[6],
            }
            return nil
        end

        return invoke(nativeHash, ...)
    end
end

return Prompts
