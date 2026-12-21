-- Prompts with the game's look, and the game's frontend sounds. A prompt is set
-- up in the order the game's shops set theirs up, as the game reads some settings
-- only in that order.
--
-- Prompts.Create makes one game prompt and gives its handle. The constructors
-- (Press, Hold, HoldIndefinitely, PressedTimed, Mash) make a prompt object
-- instead: it keeps its own settings, so it can be made again, reads its
-- completion once per use, calls handlers from one shared loop, and is deleted
-- with the resource. Groups (Group, EntityGroup, Ambient) show a title over
-- prompts and are drawn by the same loop.
--
-- A prompt lives in the game, not in the resource that made it, so every prompt
-- made here is deleted when the resource stops. Each resource loads its own copy
-- of this module, so the registry is per resource

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Natives <const> = NativeLib.Natives.UiPrompt

---@class NativeLibPrompts
---@field RESTART table The ways a completed prompt is used again: "native"
--- restarts its modes in place, "recreate" deletes it and makes it again.
local Prompts = {
    RESTART = {
        RECREATE = "recreate",
        NATIVE = "native",
    },
}
NativeLib.Prompts = Prompts

---@class NativeLibPromptOptions
---@field type integer? The prompt type; 0 by default, the type a shop menu shows.
---@field priority integer? 3 by default.
---@field transportMode integer? 0 (anywhere) by default; 1 is on foot (and in
--- cover) and 2 mounted or in a vehicle (verified), see
--- NativeLib.Natives.UiPrompt.TRANSPORT_MODE.
---@field attributes integer[]? Attributes set before the mode; { 18 } by default.
--- None of them gates a prompt by player state (verified).
---@field lateAttributes integer[]? Attributes set after the prompt is registered.
---@field visible boolean? Whether it shows; true by default. A hidden prompt is
--- also disabled, as the game completes a hidden prompt when it is held (verified).
---@field enabled boolean? Whether it can be used; true by default.
---@field urgent boolean? Whether it pulses.
---@field tag string? The prompt's tag.
---@field allowedAction string|integer? An input let through while it is held.
---@field controls (string|integer)[]? More controls of the same prompt.
---@field group NativeLibPromptGroup|string|integer? The group to join.
---@field tab integer? The group's tab to join; 0 by default.
---@field point table? A world point, { x, y, z } or a vector, with radius.
---@field entity integer? An entity to show the prompt at, with radius.
---@field volume integer? A volume to show the prompt in; a sphere or a box, as
--- CreateVolumeCylinder returns -1 in RedM (observed), which is raised as an error.
---@field radius number? The point's or entity's radius; 1.6 for an entity.

---@class NativeLibPromptState
---@field prompts NativeLibPrompt[] The prompt objects, in creation order.
---@field handles table<integer, boolean> The handles made by Create or Track.
---@field groups table<NativeLibPromptGroup, boolean> The groups not deleted.
---@field restartMode string How a completed prompt is used again.
---@field overShop boolean Whether new prompts show over a shop menu.
local State = {
    prompts = {},
    handles = {},
    groups = {},
    restartMode = Prompts.RESTART.NATIVE,
    overShop = false,
}

-- What a prompt object gets when the options leave a setting out. The type is 0,
-- the one a shop menu draws, and the priority and transport mode are the shops'
local DEFAULT_TYPE <const> = Natives.TYPE.DEFAULT
local DEFAULT_PRIORITY <const> = 3
local DEFAULT_TRANSPORT_MODE <const> = Natives.TRANSPORT_MODE.ANY
local DEFAULT_ATTRIBUTES <const> = { Natives.ATTRIBUTE.DEFAULT }

-- The attributes the game's shops give their extra prompts, so they show over an
-- open shop menu (see Prompts.AllowOverShop)
local OVER_SHOP_ATTRIBUTES <const> = {
    14,
    Natives.ATTRIBUTE.NO_GROUP_CHECK,
    Natives.ATTRIBUTE.DEFAULT,
}

-- The values the shops and the bear trap pass to the mode natives
local DEFAULT_HOLD_TYPE <const> = Natives.HOLD_TYPE.SHORT_TIMED_EVENT
local DEFAULT_HOLD_MS <const> = 570
local DEFAULT_AUTO_FILL_MS <const> = 4000
local DEFAULT_MASHES <const> = 10
local DEFAULT_RESISTANCE <const> = 4.0
local DEFAULT_MANUAL_DECAY <const> = 0.15
local DEFAULT_PRESSED_TIMED_MS <const> = 1000
local DEFAULT_ENTITY_RADIUS <const> = 1.6

-- The values the shops pass to the ambient group native
local AMBIENT_ARGUMENTS <const> = { 1, 1, 0 }

-- ===================================================================
-- Handles
-- ===================================================================

--- Turns a prompt's text into the varstring the game shows.
---@param text any A string, number, game text or translated text.
---@return string varstring
local function toVarString(text)
    return Text.CreateVarString(Text.ToString(text))
end

--- Creates and registers a prompt on one control, applying the settings in the
--- order the game's shops do.
---@param control integer|string The control's hash or name, such as
--- "INPUT_FRONTEND_ACCEPT".
---@param text any The prompt's text: a string, number, game text or translated
--- text.
---@param options table? type, priority, transportMode, holdMode, standardizedHold,
--- press, attributes, group, groupPage, enabled, visible (see guide).
---@return integer prompt The prompt's handle.
function Prompts.Create(control, text, options)
    options = options or {}

    local prompt = Natives.RegisterBegin()
    Natives.SetControlAction(prompt, control)
    Natives.SetText(prompt, toVarString(text))

    -- Type, priority, transport mode, mode, attributes, group, enabled: the game
    -- reads some settings only in this order
    if options.type then
        Natives.SetType(prompt, options.type)
    end

    if options.priority then
        Natives.SetPriority(prompt, options.priority)
    end

    if options.transportMode then
        Natives.SetTransportMode(prompt, options.transportMode)
    end

    if options.holdMode then
        Natives.SetHoldMode(prompt, options.holdMode)
    elseif options.standardizedHold then
        Natives.SetStandardizedHoldMode(prompt, options.standardizedHold)
    elseif options.press then
        Natives.SetStandardMode(prompt, false)
    end

    for _, attribute in ipairs(options.attributes or {}) do
        Natives.SetAttribute(prompt, attribute, true)
    end

    if options.group then
        Natives.SetGroup(prompt, options.group, options.groupPage or 0)
    end

    if options.enabled ~= nil then
        Natives.SetEnabled(prompt, options.enabled)
    end

    if options.visible ~= nil then
        Natives.SetVisible(prompt, options.visible)
    end

    Natives.RegisterEnd(prompt)
    State.handles[prompt] = true
    return prompt
end

--- Makes the library delete a prompt's handle when the resource stops, for a
--- prompt registered with the natives directly. Prompts.Delete lets go of it.
---@param prompt integer The prompt's handle.
---@return integer prompt The same handle.
function Prompts.Track(prompt)
    State.handles[prompt] = true
    return prompt
end

--- Changes a prompt's text.
---@param prompt integer The prompt's handle.
---@param text any The text: a string, number, game text or translated text.
function Prompts.SetText(prompt, text)
    Natives.SetText(prompt, toVarString(text))
end

--- Removes a prompt.
---@param prompt integer|NativeLibPrompt? The prompt's handle or object; nil does
--- nothing.
function Prompts.Delete(prompt)
    if not prompt then return end

    if type(prompt) == "table" then
        prompt:Delete()
        return
    end

    State.handles[prompt] = nil
    Natives.Delete(prompt)
end

--- Checks whether a hold prompt's hold has completed.
---@param prompt integer The prompt's handle.
---@return boolean
function Prompts.HasHoldCompleted(prompt)
    return Natives.HasHoldModeCompleted(prompt)
end

-- The sound id of the last sound Prompts.PlaySound played
local soundId = nil

--- Plays one of the game's frontend sounds, such as "NAV_ERROR" in
--- HUD_SHOP_SOUNDSET, stopping the last one so quick presses each sound.
---@param name string The sound's name.
---@param soundSet string? Its soundset; HUD_SHOP_SOUNDSET by default.
function Prompts.PlaySound(name, soundSet)
    if soundId then
        StopSoundWithId(soundId)
        ReleaseSoundId(soundId)
        soundId = nil
    end

    local id = GetSoundId()
    if id == -1 then return end

    PlaySoundFrontendWithSoundId(id, name, soundSet or "HUD_SHOP_SOUNDSET", true)
    soundId = id
end

-- ===================================================================
-- Settings
-- ===================================================================

--- Chooses how a completed mash or timed prompt is used again: restarted in place
--- ("native", the default; verified in game: same handle, no flicker) or deleted
--- and made again ("recreate"). An auto fill hold is always made again, as the
--- game's restart does not reset it.
---@param mode string "native" or "recreate".
function Prompts.SetRestartMode(mode)
    if mode ~= Prompts.RESTART.RECREATE and mode ~= Prompts.RESTART.NATIVE then
        Util.DebugWarn(nil, "Prompts.SetRestartMode got an unknown mode, so it is ignored.", {
            { "Mode", tostring(mode) },
        })
        return
    end

    State.restartMode = mode
end

--- Gets how a completed prompt is used again.
---@return string mode "native" or "recreate".
function Prompts.GetRestartMode()
    return State.restartMode
end

--- Makes the prompts made from now on carry the attributes the game's extra shop
--- prompts have. Over a shop menu only type 0 prompts on a frontend or menu
--- control draw, whatever the attributes, so this does not make a world control
--- show over a shop (verified).
---@param enabled boolean
function Prompts.AllowOverShop(enabled)
    State.overShop = enabled == true
end

-- ===================================================================
-- Prompt objects
-- ===================================================================

---@class NativeLibPrompt
---@field kind string The kind of mode, such as press or mash.
---@field controls integer[] The control hashes.
---@field text any The text.
---@field options table The options the prompt was made with.
---@field handle integer? The game's handle; nil once deleted.
---@field visible boolean Whether it shows.
---@field enabled boolean Whether it can be used.
---@field urgent boolean Whether it pulses.
---@field tag string? The tag.
---@field group NativeLibPromptGroup? The group it is in.
---@field groupId integer? The group it is in, when given by id.
---@field tab integer The tab of the group.
---@field joined boolean Whether the game's prompt is in its group.
---@field gone boolean Whether the game dropped it or its entity went.
---@field wasDone boolean Whether the last poll saw it completed.
---@field wasFailed boolean Whether the last poll saw it failed.
---@field lastProgress number? The progress the last poll reported to handlers.
---@field handlers table<string, function[]> The handlers by event.
local Prompt = {}
Prompt.__index = Prompt

-- The reads of each family of modes: what completes, fails and fills the prompt
local READS <const> = {
    press = {
        done = Natives.HasStandardModeCompleted,
        progress = function()
            return 0.0
        end,
    },
    timed = {
        done = Natives.HasPressedTimedModeCompleted,
        failed = Natives.HasPressedTimedModeFailed,
        progress = Natives.GetProgress,
    },
    hold = {
        done = Natives.HasHoldModeCompleted,
        progress = Natives.GetProgress,
    },
    mash = {
        done = Natives.HasMashModeCompleted,
        failed = Natives.HasMashModeFailed,
        progress = Natives.GetMashModeProgress,
    },
}

-- The family of reads of each kind
local FAMILY <const> = {
    press = "press",
    pressedTimed = "timed",
    hold = "hold",
    holdIndefinitely = "hold",
    mash = "mash",
}

--- Applies the mash mode the options choose.
---@param handle integer The prompt's handle.
---@param options table The prompt's options.
local function applyMash(handle, options)
    local mode = options.mode or "plain"
    local mashes = options.mashes or DEFAULT_MASHES
    local decreaseSpeed = options.decreaseSpeed
    local startProgress = options.startProgress or 0.0

    if mode == "plain" then
        Natives.SetMashMode(handle, mashes)
    elseif mode == "indefinite" then
        Natives.SetMashIndefinitelyMode(handle)
    elseif mode == "autoFill" then
        Natives.SetMashAutoFillMode(handle, options.autoFillMs or DEFAULT_AUTO_FILL_MS, mashes)
    elseif mode == "resistance" and options.canFail then
        Natives.SetMashWithResistanceCanFailMode(handle, mashes, decreaseSpeed or DEFAULT_RESISTANCE, startProgress)
    elseif mode == "resistance" then
        Natives.SetMashWithResistanceMode(handle, mashes, decreaseSpeed or DEFAULT_RESISTANCE, startProgress)
    elseif mode == "manual" and options.canFail then
        Natives.SetMashManualCanFailMode(handle, 1.0 / mashes, decreaseSpeed or DEFAULT_MANUAL_DECAY, 0.0, 0)
    else
        Natives.SetMashManualMode(handle, 1.0 / mashes, decreaseSpeed or DEFAULT_MANUAL_DECAY, 0.0, 0)
    end
end

-- Sets the mode of each kind, before the prompt is registered
local APPLY_MODE <const> = {
    press = function(handle, options)
        Natives.SetStandardMode(handle, options.release == true)
    end,
    pressedTimed = function(handle, options)
        Natives.SetPressedTimedMode(handle, options.timeMs or DEFAULT_PRESSED_TIMED_MS)
    end,
    hold = function(handle, options)
        if options.autoFillMs then
            local holdMs = options.holdMs or DEFAULT_HOLD_MS
            if options.decay then
                Natives.SetHoldAutoFillWithDecayMode(handle, options.autoFillMs, holdMs)
            else
                Natives.SetHoldAutoFillMode(handle, options.autoFillMs, holdMs)
            end
        elseif options.holdMs then
            Natives.SetHoldMode(handle, options.holdMs)
        else
            Natives.SetStandardizedHoldMode(handle, options.holdType or DEFAULT_HOLD_TYPE)
        end
    end,
    holdIndefinitely = function(handle)
        Natives.SetHoldIndefinitelyMode(handle)
    end,
    mash = applyMash,
}

--- Sets the context that shows a prompt: a point, an entity or a volume.
---@param handle integer The prompt's handle.
---@param options table The prompt's options.
local function applyContext(handle, options)
    if options.point then
        local point = options.point
        Natives.ContextSetPoint(handle, point.x or point[1], point.y or point[2], point.z or point[3])
        Natives.ContextSetRadius(handle, options.radius or DEFAULT_ENTITY_RADIUS)
    elseif options.entity then
        -- The game takes an entity in the volume call, with a zero point
        Natives.ContextSetVolume(handle, options.entity)
        Natives.ContextSetPoint(handle, 0.0, 0.0, 0.0)
        Natives.ContextSetRadius(handle, options.radius or DEFAULT_ENTITY_RADIUS)
    elseif options.volume then
        Natives.ContextSetVolume(handle, options.volume)
    end
end

--- Tunes a manual mash prompt, which the game does after registering it.
---@param handle integer The prompt's handle.
---@param options table The prompt's options.
local function tuneManualMash(handle, options)
    if not Natives.HasManualMashMode(handle) then return end

    if options.increasePerPress then
        Natives.SetMashManualModeIncreasePerPress(handle, options.increasePerPress)
    end

    if options.decaySpeed then
        Natives.SetMashManualModeDecaySpeed(handle, options.decaySpeed)
    end

    if options.growthSpeed then
        Natives.SetMashManualModePressedGrowthSpeed(handle, options.growthSpeed)
    end
end

--- Sets the group of a prompt's game prompt: joined while its group has a title,
--- left otherwise, as a group with no title draws an empty divider.
---@param prompt NativeLibPrompt
local function applyGroup(prompt)
    local handle = prompt.handle
    local id = prompt.groupId
    if prompt.group then
        id = prompt.group:HasTitle() and prompt.group:GetId() or nil
    end

    if id then
        Natives.SetGroup(handle, id, prompt.tab)
        prompt.joined = true
    elseif prompt.joined then
        Natives.RemoveGroup(handle)
        prompt.joined = false
    end
end

--- Sets what changes while a prompt exists: its group, state, pulse, tag and the
--- input it lets through.
---@param prompt NativeLibPrompt
local function applyState(prompt)
    local handle = prompt.handle
    local options = prompt.options

    applyGroup(prompt)
    Natives.SetEnabled(handle, prompt.enabled and prompt.visible)
    Natives.SetVisible(handle, prompt.visible)
    if prompt.urgent then
        Natives.SetUrgentPulsingEnabled(handle, true)
    end

    if prompt.tag then
        Natives.SetTag(handle, prompt.tag)
    end

    if options.allowedAction then
        Natives.SetAllowedAction(handle, options.allowedAction)
    end
end

--- Registers the game's prompt for a prompt object, in the game's order.
---@param prompt NativeLibPrompt
local function register(prompt)
    local options = prompt.options
    local handle = Natives.RegisterBegin()

    for _, control in ipairs(prompt.controls) do
        Natives.SetControlAction(handle, control)
    end

    Natives.SetText(handle, toVarString(prompt.text))
    applyContext(handle, options)
    Natives.SetPriority(handle, options.priority or DEFAULT_PRIORITY)
    Natives.SetTransportMode(handle, options.transportMode or DEFAULT_TRANSPORT_MODE)
    Natives.SetType(handle, options.type or DEFAULT_TYPE)

    local defaults = State.overShop and OVER_SHOP_ATTRIBUTES or DEFAULT_ATTRIBUTES
    for _, attribute in ipairs(options.attributes or defaults) do
        Natives.SetAttribute(handle, attribute, true)
    end

    APPLY_MODE[prompt.kind](handle, options)
    Natives.RegisterEnd(handle)

    prompt.handle = handle
    prompt.joined = false
    prompt.wasDone = false
    prompt.wasFailed = false
    for _, attribute in ipairs(options.lateAttributes or {}) do
        Natives.SetAttribute(handle, attribute, true)
    end

    if prompt.kind == "mash" then
        tuneManualMash(handle, options)
    end

    applyState(prompt)
end

--- Removes a prompt from the registry.
---@param prompt NativeLibPrompt
local function unregister(prompt)
    for index, other in ipairs(State.prompts) do
        if other == prompt then
            table.remove(State.prompts, index)
            break
        end
    end

    if prompt.group then
        prompt.group.members[prompt] = nil
    end
end

--- Deletes a prompt's game prompt when it still exists.
---@param prompt NativeLibPrompt
local function releaseHandle(prompt)
    if prompt.handle and Natives.IsValid(prompt.handle) then
        Natives.Delete(prompt.handle)
    end

    prompt.handle = nil
end

--- Calls a prompt's handlers of one event, each protected from the others.
---@param prompt NativeLibPrompt
---@param event string "done", "fail", "progress" or "gone".
---@param ... any What the handlers get.
local function fire(prompt, event, ...)
    for _, handler in ipairs(prompt.handlers[event] or {}) do
        Util.CallSafely("A prompt's handler failed:", "Event", event, handler, prompt, ...)
    end
end

-- The loop that draws groups and polls prompts with handlers, started when one
-- is needed (see ensureLoop)
local ensureLoop

--- Drops a prompt the game deleted or whose entity is gone, once.
---@param prompt NativeLibPrompt
local function markGone(prompt)
    if prompt.gone then return end

    prompt.gone = true
    releaseHandle(prompt)
    unregister(prompt)
    fire(prompt, "gone")
end

--- Checks that a prompt still exists, dropping it when it does not.
---@param prompt NativeLibPrompt
---@return boolean alive
local function isAlive(prompt)
    if prompt.gone or not prompt.handle then return false end

    local entity = prompt.options.entity
    if (entity and not DoesEntityExist(entity)) or not Natives.IsValid(prompt.handle) then
        markGone(prompt)
        return false
    end

    return true
end

--- Checks whether a completed prompt stays completed until it is restarted: a
--- mash, an auto fill hold and a timed press do (verified in game for the first
--- two), a plain hold clears when released and restarting it while the key is
--- down makes it fire again about every second.
---@param prompt NativeLibPrompt
---@return boolean latches
local function latches(prompt)
    if prompt.kind == "mash" or prompt.kind == "pressedTimed" then return true end

    return prompt.kind == "hold" and prompt.options.autoFillMs ~= nil
end

--- Checks whether the game's restart does not reset a prompt's completion: an
--- auto fill hold reads completed again from the next frame (verified in game),
--- so it is made again whatever the restart mode is.
---@param prompt NativeLibPrompt
---@return boolean
local function needsRecreate(prompt)
    return prompt.kind == "hold" and prompt.options.autoFillMs ~= nil
end

--- Makes a prompt usable again after it completed or failed.
---@param prompt NativeLibPrompt
local function restart(prompt)
    if State.restartMode == Prompts.RESTART.NATIVE and not needsRecreate(prompt) then
        Natives.RestartModes(prompt.handle)
        prompt.wasDone = false
        prompt.wasFailed = false
        return
    end

    releaseHandle(prompt)
    register(prompt)
end

--- Creates a prompt object.
---@param kind string The kind of mode.
---@param control string|integer|(string|integer)[] The control, or controls.
---@param text any The text.
---@param options NativeLibPromptOptions? The options.
---@return NativeLibPrompt prompt
local function newPrompt(kind, control, text, options)
    options = options or {}

    local controls = {}
    for _, name in ipairs(type(control) == "table" and control or { control }) do
        controls[#controls + 1] = Util.ToHash(name)
    end

    for _, name in ipairs(options.controls or {}) do
        controls[#controls + 1] = Util.ToHash(name)
    end

    if options.volume == -1 then
        error("A prompt got the volume -1, which the game returns when it cannot make one" .. " (CreateVolumeCylinder always does in RedM, observed); use a sphere or a box.", 3)
    end

    if options.point and options.entity then
        Util.DebugWarn(nil, "A prompt has both a point and an entity as its context; the point wins.")
    end

    local prompt = setmetatable({
        kind = kind,
        controls = controls,
        text = text,
        options = options,
        visible = options.visible ~= false,
        enabled = options.enabled ~= false,
        urgent = options.urgent == true,
        tag = options.tag,
        tab = options.tab or 0,
        joined = false,
        gone = false,
        wasDone = false,
        wasFailed = false,
        handlers = {},
    }, Prompt)

    if type(options.group) == "table" then
        prompt.group = options.group
        options.group.members[prompt] = true
    else
        prompt.groupId = options.group and Util.ToHash(options.group) or nil
    end

    State.prompts[#State.prompts + 1] = prompt
    register(prompt)

    if options.entity then
        ensureLoop()
    end

    return prompt
end

--- Makes a prompt that completes on a press, or on the release. One completion
--- per press, however long it is held, and the key's own action does not run
--- (verified).
---@param control string|integer|(string|integer)[] The control, or two controls
--- of one prompt.
---@param text any The text: a string, number, game text or translated text.
---@param options NativeLibPromptOptions|table? The shared options, and release
--- (boolean): complete on the release.
---@return NativeLibPrompt prompt
function Prompts.Press(control, text, options)
    return newPrompt("press", control, text, options)
end

--- Makes a hold prompt: held for a game's standard time (holdType, a name of
--- NativeLib.Natives.UiPrompt.HOLD_TYPE, SHORT_TIMED_EVENT by default), for
--- holdMs, or filled by itself after a hold (autoFillMs, with decay to drain it).
---
--- Verified: the standard types fill in 260 to 5002 ms (SHORT_TIMED_EVENT_MP 260,
--- SHORT_TIMED_EVENT 300, MEDIUM 597, LONG 1498, PLAYER_FOCUS 2008,
--- PLAYER_REACTION 3010, RUSTLING_CALM 5002) and holdMs 1003 for 1000, with one
--- completion per hold. An auto fill hold is made again after each completion.
---@param control string|integer|(string|integer)[] The control, or controls.
---@param text any The text.
---@param options NativeLibPromptOptions|table? The shared options and holdType,
--- holdMs, autoFillMs and decay. With autoFillMs, holdMs is 570 by default.
---@return NativeLibPrompt prompt
function Prompts.Hold(control, text, options)
    return newPrompt("hold", control, text, options)
end

--- Makes a hold prompt that never completes; read it with IsHeld (verified: held
--- reads true only while the key is down, and the progress stays 0).
---@param control string|integer|(string|integer)[] The control, or controls.
---@param text any The text.
---@param options NativeLibPromptOptions? The shared options.
---@return NativeLibPrompt prompt
function Prompts.HoldIndefinitely(control, text, options)
    return newPrompt("holdIndefinitely", control, text, options)
end

--- Makes a press prompt whose ring drains over timeMs and can fail.
---@param control string|integer|(string|integer)[] The control, or controls.
---@param text any The text.
---@param options NativeLibPromptOptions|table? The shared options and timeMs
--- (1000 by default).
---@return NativeLibPrompt prompt
function Prompts.PressedTimed(control, text, options)
    return newPrompt("pressedTimed", control, text, options)
end

--- Makes a mash prompt. mode is "plain" (the default), "autoFill", "resistance",
--- "manual" or "indefinite"; canFail makes resistance and manual fail at zero.
---
--- Every mode is verified; a failed mash restarts, so a fast resistance mash that
--- can fail fails again about every 0.7 s until it is deleted.
---@param control string|integer|(string|integer)[] The control, or controls.
---@param text any The text.
---@param options NativeLibPromptOptions|table? The shared options and mode,
--- mashes, autoFillMs, canFail, decreaseSpeed, startProgress, increasePerPress,
--- decaySpeed and growthSpeed. mashes is 10 and autoFillMs 4000 by default;
--- decreaseSpeed is 4.0 for resistance and 0.15 for manual.
---@return NativeLibPrompt prompt
function Prompts.Mash(control, text, options)
    return newPrompt("mash", control, text, options)
end

--- Gets the game's handle, for the natives of NativeLib.Natives.UiPrompt this
--- module has no method for.
---@return integer? handle Nil once the prompt is deleted or gone.
function Prompt:GetHandle()
    return self.handle
end

--- Checks whether the game's prompt still exists. A prompt the game deleted, or
--- whose entity is gone, is dropped, and its OnGone handlers run once (verified;
--- the game itself keeps an entity's prompt after the entity is deleted).
---@return boolean
function Prompt:IsValid()
    return isAlive(self)
end

--- Changes the prompt's text; a live prompt shows it at once (verified).
---@param text any The text: a string, number, game text or translated text.
function Prompt:SetText(text)
    self.text = text
    if isAlive(self) then
        Natives.SetText(self.handle, toVarString(text))
    end
end

--- Shows or hides the prompt. The game still completes a hidden prompt when its
--- control is held (verified), so a hidden prompt is also disabled here, and is
--- enabled again when shown unless SetEnabled(false) was called.
---@param visible boolean
function Prompt:SetVisible(visible)
    self.visible = visible == true
    if isAlive(self) then
        Natives.SetVisible(self.handle, self.visible)
        Natives.SetEnabled(self.handle, self.enabled and self.visible)
    end
end

--- Enables the prompt, or greys it out. A hidden prompt stays disabled.
---@param enabled boolean
function Prompt:SetEnabled(enabled)
    self.enabled = enabled == true
    if isAlive(self) then
        Natives.SetEnabled(self.handle, self.enabled and self.visible)
    end
end

--- Makes the prompt pulse, or stops it (verified as set; no pulse shows on
--- keyboard and mouse).
---@param urgent boolean
function Prompt:SetUrgent(urgent)
    self.urgent = urgent == true
    if isAlive(self) then
        Natives.SetUrgentPulsingEnabled(self.handle, self.urgent)
    end
end

--- Sets the prompt's tag.
---@param tag string
function Prompt:SetTag(tag)
    self.tag = tag
    if isAlive(self) then
        Natives.SetTag(self.handle, tag)
    end
end

--- Puts the prompt in a group, on a tab.
---@param group NativeLibPromptGroup|string|integer A group object, or a group's
--- name, hash or id.
---@param tab integer? The tab, 0 by default.
function Prompt:SetGroup(group, tab)
    if self.group then
        self.group.members[self] = nil
    end

    self.group = nil
    self.groupId = nil
    if type(group) == "table" then
        self.group = group
        group.members[self] = true
    else
        self.groupId = Util.ToHash(group)
    end

    self.tab = tab or 0
    if isAlive(self) then
        applyGroup(self)
    end
end

--- Takes the prompt out of its group.
function Prompt:RemoveGroup()
    if self.group then
        self.group.members[self] = nil
    end

    self.group = nil
    self.groupId = nil
    if isAlive(self) then
        applyGroup(self)
    end
end

--- Reads the prompt once: "done" when it completed since the last read, "failed"
--- when a timed press or a mash failed, else nil. A done or failed prompt is made
--- usable again, and the handlers read it the same way, so use one or the other.
---@return string? result "done", "failed" or nil.
function Prompt:Poll()
    if not isAlive(self) then return nil end

    local reads = READS[FAMILY[self.kind]]
    local handle = self.handle
    local done = reads.done(handle)
    local failed = reads.failed ~= nil and reads.failed(handle) or false

    local result = nil
    if done and not self.wasDone then
        result = "done"
    elseif failed and not self.wasFailed then
        result = "failed"
    end

    self.wasDone = done
    self.wasFailed = failed

    -- A press and a plain hold complete again on their own; the others stay completed
    if result and latches(self) then
        restart(self)
    end

    return result
end

--- Checks whether the prompt completed since the last read; see Poll.
---@return boolean
function Prompt:IsDone()
    return self:Poll() == "done"
end

--- Gets how far the prompt has filled, 0.0 to 1.0.
---@return number progress 0 for a press.
function Prompt:GetProgress()
    if not isAlive(self) then return 0.0 end

    return READS[FAMILY[self.kind]].progress(self.handle)
end

--- Checks whether the prompt's control is down.
---@return boolean
function Prompt:IsPressed()
    return isAlive(self) and Natives.IsPressed(self.handle)
end

--- Checks whether a hold is being held now. Other prompts read as pressed.
---@return boolean
function Prompt:IsHeld()
    if not isAlive(self) then return false end

    if FAMILY[self.kind] == "hold" then
        return Natives.HasHoldMode(self.handle) and Natives.IsHoldModeRunning(self.handle)
    end

    return Natives.IsPressed(self.handle)
end

--- Restarts the prompt's modes: progress and completion reset. A hold that is still
--- held fires again about every second.
function Prompt:Restart()
    if isAlive(self) then
        restart(self)
    end
end

--- Deletes the prompt; its handlers get no OnGone.
function Prompt:Delete()
    if self.deleted then return end

    self.deleted = true
    releaseHandle(self)
    unregister(self)
end

--- Adds a handler of an event.
---@param self NativeLibPrompt
---@param event string The event.
---@param handler function Gets the prompt, then the event's values.
---@return NativeLibPrompt prompt The same prompt.
local function addHandler(self, event, handler)
    local list = self.handlers[event] or {}
    self.handlers[event] = list
    list[#list + 1] = handler
    ensureLoop()
    return self
end

--- Calls handler(prompt) once each time the prompt completes.
---@param handler fun(prompt: NativeLibPrompt)
---@return NativeLibPrompt prompt The same prompt.
function Prompt:OnDone(handler)
    return addHandler(self, "done", handler)
end

--- Calls handler(prompt) once each time a timed press or a mash fails.
---@param handler fun(prompt: NativeLibPrompt)
---@return NativeLibPrompt prompt The same prompt.
function Prompt:OnFail(handler)
    return addHandler(self, "fail", handler)
end

--- Calls handler(prompt, progress) each frame the progress changes.
---@param handler fun(prompt: NativeLibPrompt, progress: number)
---@return NativeLibPrompt prompt The same prompt.
function Prompt:OnProgress(handler)
    return addHandler(self, "progress", handler)
end

--- Calls handler(prompt) once when the game deletes the prompt or its entity
--- goes away (verified).
---@param handler fun(prompt: NativeLibPrompt)
---@return NativeLibPrompt prompt The same prompt.
function Prompt:OnGone(handler)
    return addHandler(self, "gone", handler)
end

-- ===================================================================
-- Groups
-- ===================================================================

---@class NativeLibPromptGroup
---@field kind string "fixed", "entity" or "ambient".
---@field id integer? The group's hash, for a fixed or an ambient group.
---@field entity integer? The entity of an entity or an ambient group.
---@field title any The title; nothing is drawn while it is empty.
---@field tabs integer The number of tabs.
---@field defaultTab integer The tab shown first.
---@field lockTabs integer The native's unknown argument; above 3 stops Q.
---@field radius number? The radius of an ambient group.
---@field arguments integer[] The unknown arguments of an ambient group.
---@field shown boolean Whether the loop draws it.
---@field members table<NativeLibPrompt, boolean> The prompts in it.
local Group = {}
Group.__index = Group

--- Creates a group object.
---@param fields table The group's kind and settings.
---@return NativeLibPromptGroup group
local function newGroup(fields)
    fields.shown = false
    fields.members = {}
    local group = setmetatable(fields, Group)
    State.groups[group] = true
    return group
end

--- Makes a group of prompts with a title, shown over them. It is drawn every
--- frame after Show(true), and only while its title is not empty (verified); the
--- default tab applies when the group first shows, and a group of the same name
--- shown straight after keeps the old page.
---@param name string|integer The group's name or hash.
---@param options table? title, tabs (1 by default), defaultTab (0) and lockTabs.
---@return NativeLibPromptGroup group
function Prompts.Group(name, options)
    options = options or {}
    return newGroup({
        kind = "fixed",
        id = Util.ToHash(name),
        title = options.title or "",
        tabs = options.tabs or 1,
        defaultTab = options.defaultTab or 0,
        lockTabs = options.lockTabs or 0,
    })
end

--- Makes the group of an entity's prompts, shown like a fixed group (verified on a
--- prop). Inside the game's lock-on menu of a ped, such as "Stranger", the prompts
--- join that menu under the game's title, and a frozen ped is never targeted.
---@param entity integer The entity.
---@param title any The title.
---@param options table? tabs, defaultTab and lockTabs, as for Group.
---@return NativeLibPromptGroup group
function Prompts.EntityGroup(entity, title, options)
    options = options or {}
    return newGroup({
        kind = "entity",
        entity = entity,
        title = title or "",
        tabs = options.tabs or 1,
        defaultTab = options.defaultTab or 0,
        lockTabs = options.lockTabs or 0,
    })
end

--- Makes a group around an entity, drawn while the player is within radius
--- (verified).
---@param entity integer The entity, such as the player's ped.
---@param radius number The distance in meters.
---@param name string|integer The group's name or hash.
---@param title any The title.
---@param options table? arguments: the native's three unknown arguments, { 1, 1,
--- 0 } by default, as the shops pass them.
---@return NativeLibPromptGroup group
function Prompts.Ambient(entity, radius, name, title, options)
    options = options or {}
    return newGroup({
        kind = "ambient",
        id = Util.ToHash(name),
        entity = entity,
        radius = radius,
        title = title or "",
        tabs = 1,
        defaultTab = 0,
        lockTabs = 0,
        arguments = options.arguments or AMBIENT_ARGUMENTS,
    })
end

--- Gets the group's id: its hash, or the game's id of an entity's group.
---@return integer id
function Group:GetId()
    if self.kind == "entity" then return Natives.GetGroupIdForTargetEntity(self.entity) end

    return self.id
end

--- Checks whether the group has a title to draw.
---@return boolean
function Group:HasTitle()
    return Text.ToString(self.title) ~= ""
end

--- Puts a prompt in the group, on a tab.
---@param prompt NativeLibPrompt
---@param tab integer? The tab, 0 by default.
function Group:Add(prompt, tab)
    prompt:SetGroup(self, tab)
end

--- Takes a prompt out of the group.
---@param prompt NativeLibPrompt
function Group:Remove(prompt)
    if self.members[prompt] then
        prompt:RemoveGroup()
    end
end

--- Sets the title. The prompts join the group while it has one, so a prompt in a
--- group with no title shows alone (verified).
---@param title any
function Group:SetTitle(title)
    self.title = title or ""
    for prompt in pairs(self.members) do
        if isAlive(prompt) then
            applyGroup(prompt)
        end
    end
end

--- Starts or stops drawing the group each frame.
---@param shown boolean
function Group:Show(shown)
    self.shown = shown ~= false
    if self.shown then
        ensureLoop()
    end
end

--- Gets the tab the game shows, cycled with Q (verified). 0 for a group the game
--- does not draw, and -1 on the first frame it is drawn.
---@return integer tab
function Group:GetTab()
    return Natives.GetGroupActivePage(self:GetId())
end

--- Deletes the group; its prompts stay, out of any group.
function Group:Delete()
    if not State.groups[self] then return end

    State.groups[self] = nil
    self.shown = false
    for prompt in pairs(self.members) do
        prompt:RemoveGroup()
    end
end

--- Draws a group for this frame.
---@param group NativeLibPromptGroup
local function drawGroup(group)
    if group.entity and not DoesEntityExist(group.entity) then
        group:Delete()
        return
    end

    if not group:HasTitle() then return end

    local title = toVarString(group.title)
    if group.kind == "ambient" then
        local arguments = group.arguments
        Natives.SetAmbientGroupThisFrame(group.entity, group.radius, arguments[1], arguments[2], group.id, title, arguments[3])
        return
    end

    Natives.SetActiveGroupThisFrame(group:GetId(), title, group.tabs, group.defaultTab, group.lockTabs, 0)
end

-- ===================================================================
-- Loop
-- ===================================================================

--- Checks whether a prompt needs the loop: it has handlers, or an entity that
--- can go away.
---@param prompt NativeLibPrompt
---@return boolean
local function isWatched(prompt)
    return next(prompt.handlers) ~= nil or prompt.options.entity ~= nil
end

--- Checks whether anything needs the loop.
---@return boolean
local function hasWork()
    for group in pairs(State.groups) do
        if group.shown then return true end
    end

    for _, prompt in ipairs(State.prompts) do
        if isWatched(prompt) then return true end
    end

    return false
end

--- Reports one frame of a prompt to its handlers.
---@param prompt NativeLibPrompt
local function report(prompt)
    local result = prompt:Poll()
    if result == "done" then
        fire(prompt, "done")
    elseif result == "failed" then
        fire(prompt, "fail")
    end

    if next(prompt.handlers.progress or {}) == nil or not prompt.handle then return end

    local progress = prompt:GetProgress()
    if progress ~= prompt.lastProgress then
        prompt.lastProgress = progress
        fire(prompt, "progress", progress)
    end
end

--- Draws the groups and reads the watched prompts once.
local function runFrame()
    for group in pairs(State.groups) do
        if group.shown then
            drawGroup(group)
        end
    end

    local watched = {}
    for _, prompt in ipairs(State.prompts) do
        if isWatched(prompt) then
            watched[#watched + 1] = prompt
        end
    end

    for _, prompt in ipairs(watched) do
        report(prompt)
    end
end

ensureLoop = Util.CreateLoop("prompts", hasWork, runFrame)

-- ===================================================================
-- Lists and cleanup
-- ===================================================================

--- Lists the prompts made here that still exist, for debugging.
---@return table[] rows Each: handle, kind, control, visible, enabled, group.
function Prompts.List()
    local rows = {}
    for _, prompt in ipairs(State.prompts) do
        rows[#rows + 1] = {
            handle = prompt.handle,
            kind = prompt.kind,
            control = prompt.controls[1],
            visible = prompt.visible,
            enabled = prompt.enabled,
            group = prompt.group and prompt.group:GetId() or prompt.groupId,
        }
    end

    return rows
end

--- Deletes every prompt and group this resource made; it runs when the resource
--- stops, as the game keeps them otherwise (verified).
function Prompts.DeleteAll()
    for _, prompt in ipairs({ table.unpack(State.prompts) }) do
        prompt:Delete()
    end

    for group in pairs(State.groups) do
        State.groups[group] = nil
        group.shown = false
    end

    for handle in pairs(State.handles) do
        State.handles[handle] = nil
        if Natives.IsValid(handle) then
            Natives.Delete(handle)
        end
    end
end

-- The game's prompts outlive the resource that made them
AddEventHandler("onResourceStop", function(name)
    if name == NativeLib.RESOURCE then
        Prompts.DeleteAll()
    end
end)
