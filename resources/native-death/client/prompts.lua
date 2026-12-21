-- The death screen's prompts: Respawn, Toggle Respawn, Parley, Press Charges and
-- Feud, at the bottom right on the controls Red Dead Online's net_main_offline
-- gives them. The death screen's file has no prompts of its own: the game's
-- script adds them. A completed press or hold is an event named after the
-- prompt, and changes nothing by itself. A prompt that turns visible while the
-- screen hides waits for the screen to show (screenWaitMs)

local Util <const> = NativeLib.Util
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local LibPrompts <const> = NativeLib.Prompts
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys
local Consumers <const> = NativeLib.Consumers
local Handles <const> = NativeDeath.Handles

-- The prompt group the game's death prompts join. It shows a title under the
-- prompts. The prompts only join it while promptTitle has text: with an empty
-- title the group leaves a divider with nothing under it
local GROUP <const> = 2072763408

-- The control context of the dead player's controls. The game sets it every
-- frame while the player is dead; without it the prompts on those controls
-- neither show nor respond
local CONTROL_CONTEXT_SLOT <const> = 4
local CONTROL_CONTEXT <const> = `OnlineDeathCamera`

-- The text blocks the prompts' default texts are in: PLYST (Respawn, Toggle
-- Respawn), which net_main_offline loads, and GFMP (Feud, the parley hint), which
-- net_gangfeud_manager loads. Without them a prompt's text reads empty
local TEXT_BLOCKS <const> = { "PLYST", "GFMP" }
local TEXT_BLOCK_WAIT_MS <const> = 5000

-- How each prompt registers, as the game's scripts register theirs: priority,
-- transport mode, and the attributes they set
local PRIORITY <const> = 1
local TRANSPORT_MODE <const> = 0
local ATTRIBUTES <const> = { 18, 10 }

-- The Respawn prompt's hold time, and the time it fills by itself. Held for
-- HOLD_MS, or filled after AUTO_FILL_MS, counted from when the prompt shows
local HOLD_MS <const> = 570
local AUTO_FILL_MS <const> = 15000

-- How long a prompt that turns visible while the screen hides waits for it. The
-- game hides the death prompts while the death screen is on its way, so a prompt
-- shown then waits until the screen shows or gives up after this long
local SCREEN_WAIT_MS <const> = 20000

-- The modes a prompt takes: a press, a standardized hold, or a hold that also
-- fills by itself over time (the game's respawn countdown)
local MODES <const> = { press = true, hold = true, autoFill = true }

--- Checks a prompt's mode.
---@param value any
---@return boolean ok
---@return string want
local function checkMode(value)
    return MODES[value] == true, '"press", "hold" or "autoFill"'
end

--- Checks a control or hold type: a name or a hash.
---@param value any
---@return boolean ok
---@return string want
local function checkHash(value)
    if type(value) == "string" then return value ~= "", "a name or a hash" end
    return math.type(value) == "integer", "a name or a hash"
end

--- Checks a time in milliseconds.
---@param value any
---@return boolean ok
---@return string want
local function checkTime(value)
    return math.type(value) == "integer" and value > 0, "a whole number of milliseconds above 0"
end

--- Checks a wait in milliseconds, which may be 0.
---@param value any
---@return boolean ok
---@return string want
local function checkWait(value)
    return math.type(value) == "integer" and value >= 0, "a whole number of milliseconds, 0 or more"
end

-- The prompts, in the order the game registers them, which is the order they
-- show in: each one's control, text, mode and hold type, as the game's scripts
-- give them. The game shows Feud as Posse Feud outside a posse feud
local PROMPTS <const> = {
    {
        name = "respawn",
        control = "INPUT_MULTIPLAYER_DEAD_RESPAWN",
        text = "SPEC_CAM_SPWN_CLOSE",
        mode = "autoFill",
        holdType = "SHORT_TIMED_EVENT",
    },
    {
        name = "switchRespawn",
        control = "INPUT_MULTIPLAYER_DEAD_SWITCH_RESPAWN",
        text = "SPEC_CAM_TOGGLE",
        mode = "press",
        holdType = "SHORT_TIMED_EVENT",
    },
    {
        name = "parley",
        control = "INPUT_MULTIPLAYER_DEAD_PARLEY",
        text = "PARLEY_PROMPT",
        mode = "hold",
        holdType = "LONG_TIMED_EVENT",
    },
    {
        name = "pressCharges",
        control = "INPUT_MULTIPLAYER_DEAD_PRESS_CHARGES",
        text = "PRESS_CHARGES_PROMPT",
        mode = "hold",
        holdType = "LONG_TIMED_EVENT",
    },
    {
        name = "feud",
        control = "INPUT_MULTIPLAYER_DEAD_FEUD",
        text = "GF_FEUD_FEUD",
        mode = "hold",
        holdType = "LONG_TIMED_EVENT",
    },
}

-- The keys that make the game's prompt again when they change, since the game
-- reads them only when a prompt registers
local REBUILD_KEYS <const> = {
    control = true,
    mode = true,
    holdType = true,
    holdMs = true,
    autoFillMs = true,
}

-- The key names, for the problem texts
local KEY_NAMES <const> = "visible, enabled, text, control, mode, holdType, holdMs, autoFillMs and screenWaitMs"

---@class Prompts
---@field shown table<string, table> The game's prompt of each prompt that shows,
--- by name: prompt (its handle) and done (whether it was completed last frame).
---@field waiting table<string, integer> The game timer by which each visible
--- prompt that waits for the screen shows at the latest, by name.
---@field busy boolean Whether the frame thread runs.
---@field grouped boolean Whether the prompts register in the group: whether
--- promptTitle had a text on the last frame.
local Prompts = {
    shown = {},
    waiting = {},
    busy = false,
    grouped = false,
}
NativeDeath.Prompts = Prompts

--- Turns a name into its hash; a hash stays as it is.
---@param value string|integer
---@return integer hash
local function toHash(value)
    if type(value) == "string" then return joaat(value) end
    return value
end

--- Gets the prompts' title: promptTitle as a string.
---@return string title
local function getTitle()
    return Text.ToString(Handles.Get("screen", "promptTitle"))
end

--- Registers the game's prompt for one of the prompts, as the game's scripts
--- register theirs. Without a promptTitle the prompt takes no group, so no empty
--- title shows under it.
---@param name string The prompt's name.
---@return integer prompt The game's prompt.
local function register(name)
    local prompt = UiPrompt.RegisterBegin()
    UiPrompt.SetControlAction(prompt, toHash(Handles.Get(name, "control")))
    UiPrompt.SetText(prompt, Text.CreateVarString(Text.ToString(Handles.Get(name, "text"))))
    UiPrompt.SetPriority(prompt, PRIORITY)
    UiPrompt.SetTransportMode(prompt, TRANSPORT_MODE)
    UiPrompt.SetAttribute(prompt, ATTRIBUTES[1], true)

    -- Set the mode: a press, a standardized hold, or a hold that fills by itself
    local mode = Handles.Get(name, "mode")
    if mode == "press" then
        UiPrompt.SetStandardMode(prompt, false)
    elseif mode == "hold" then
        UiPrompt.SetStandardizedHoldMode(prompt, toHash(Handles.Get(name, "holdType")))
    else
        UiPrompt.SetHoldAutoFillMode(prompt, Handles.Get(name, "autoFillMs"), Handles.Get(name, "holdMs"))
    end

    UiPrompt.RegisterEnd(prompt)
    UiPrompt.SetAttribute(prompt, ATTRIBUTES[2], true)
    if Prompts.grouped then
        UiPrompt.SetGroup(prompt, GROUP, 0)
    end

    UiPrompt.SetEnabled(prompt, Handles.Get(name, "enabled"))
    UiPrompt.SetVisible(prompt, true)
    return LibPrompts.Track(prompt)
end

--- Removes the game's prompt of one of the prompts, when it shows.
---@param name string The prompt's name.
local function remove(name)
    local shown = Prompts.shown[name]
    if not shown then return end

    LibPrompts.Delete(shown.prompt)
    Prompts.shown[name] = nil
end

--- Shows the prompts that wait for the screen once it shows or their wait is
--- over, in the order they show in, as the game makes its prompts the frame its
--- screen shows.
local function showWaiting()
    if not next(Prompts.waiting) then return end

    local screenShows = Handles.Get("screen", "visible") == true
    local now = GetGameTimer()
    for _, definition in ipairs(PROMPTS) do
        local name = definition.name
        local deadline = Prompts.waiting[name]
        if deadline and (screenShows or now >= deadline) then
            Prompts.waiting[name] = nil
            Prompts.shown[name] = { prompt = register(name), done = false }
        end
    end
end

--- Checks whether the game's prompt was completed: pressed, or held until it
--- filled.
---@param name string The prompt's name.
---@param prompt integer The game's prompt.
---@return boolean
local function isCompleted(name, prompt)
    if Handles.Get(name, "mode") == "press" then
        return UiPrompt.HasStandardModeCompleted(prompt)
    end

    return UiPrompt.HasHoldModeCompleted(prompt)
end

--- Makes the prompts again when promptTitle came or went, since a prompt is made
--- in or out of the group.
---@param title string The prompt group's title; "" for none.
local function syncGroup(title)
    if (title ~= "") == Prompts.grouped then return end

    Prompts.grouped = title ~= ""
    for _, shown in pairs(Prompts.shown) do
        LibPrompts.Delete(shown.prompt)
    end

    -- Make them again in the order they show in
    for _, definition in ipairs(PROMPTS) do
        local shown = Prompts.shown[definition.name]
        if shown then
            shown.prompt = register(definition.name)
            shown.done = false
        end
    end
end

--- Sends the event of a prompt completed this frame, and makes a completed hold
--- again.
---@param name string The prompt's name.
---@param shown table The shown prompt: { prompt, done }.
---@return boolean done Whether the prompt still reads as completed.
local function sendCompleted(name, shown)
    local done = true
    if Handles.Get(name, "mode") ~= "press" then
        LibPrompts.Delete(shown.prompt)
        shown.prompt = register(name)
        done = false
    end

    Util.Trace("A death screen prompt was used:", { { "Prompt", name } })
    Consumers.Emit(nil, name, { prompt = name })
    return done
end

--- Runs one frame: makes the prompt group active while promptTitle has a text,
--- and sends the event of each prompt completed this frame. A completed hold, or
--- a promptTitle that comes or goes, makes the prompts again.
local function runFrame()
    SetControlContext(CONTROL_CONTEXT_SLOT, CONTROL_CONTEXT)
    showWaiting()

    local title = getTitle()
    syncGroup(title)

    if Prompts.grouped then
        UiPrompt.SetActiveGroupThisFrame(GROUP, Text.CreateVarString(title))
    end

    for _, definition in ipairs(PROMPTS) do
        local name = definition.name
        local shown = Prompts.shown[name]
        if shown then
            local done = isCompleted(name, shown.prompt)
            if done and not shown.done then
                done = sendCompleted(name, shown)
            end

            shown.done = done
        end
    end
end

--- Starts the frame thread unless it runs; it stops once no prompt shows or
--- waits to.
local function startFrames()
    if Prompts.busy then return end

    Prompts.busy = true
    CreateThread(function()
        while next(Prompts.shown) or next(Prompts.waiting) do
            local ok, reason = pcall(runFrame)
            if not ok then
                Util.Error("The death screen's prompts failed:", { tostring(reason) })
            end

            Wait(0)
        end

        Prompts.busy = false
    end)
end

--- Writes one key of a prompt to the game's prompt.
---@param name string The prompt's name.
---@param key string The key.
local function write(name, key)
    local shown = Prompts.shown[name]
    if key == "visible" then
        if Handles.Get(name, "visible") and not shown and not Prompts.waiting[name] then
            -- Wait for the screen while it hides, as the game's prompts do
            local waitMs = Handles.Get(name, "screenWaitMs")
            if waitMs > 0 and Handles.Get("screen", "visible") ~= true then
                Prompts.waiting[name] = GetGameTimer() + waitMs
            else
                Prompts.shown[name] = { prompt = register(name), done = false }
            end

            startFrames()
        elseif not Handles.Get(name, "visible") then
            Prompts.waiting[name] = nil
            remove(name)
        end

        return
    end

    if not shown then return end

    if key == "text" then
        UiPrompt.SetText(shown.prompt, Text.CreateVarString(Text.ToString(Handles.Get(name, "text"))))
    elseif key == "enabled" then
        UiPrompt.SetEnabled(shown.prompt, Handles.Get(name, "enabled"))
    elseif REBUILD_KEYS[key] then
        LibPrompts.Delete(shown.prompt)
        shown.prompt = register(name)
        shown.done = false
    end
end

-- Add each prompt's handle, with the game's control, text and mode by default
for _, definition in ipairs(PROMPTS) do
    local name = definition.name
    Handles.Add(
        name,
        {
            visible = { check = OwnedKeys.CheckBoolean, default = false },
            enabled = { check = OwnedKeys.CheckBoolean, default = true },
            text = { check = OwnedKeys.CheckText, default = Text.GetGameText(definition.text) },
            control = { check = checkHash, default = definition.control },
            mode = { check = checkMode, default = definition.mode },
            holdType = { check = checkHash, default = definition.holdType },
            holdMs = { check = checkTime, default = HOLD_MS },
            autoFillMs = { check = checkTime, default = AUTO_FILL_MS },
            screenWaitMs = { check = checkWait, default = SCREEN_WAIT_MS },
        },
        KEY_NAMES,
        function(key)
            write(name, key)
        end
    )
end

--- Checks whether a name is one of the prompts.
---@param name any
---@return boolean
function Prompts.IsPrompt(name)
    for _, definition in ipairs(PROMPTS) do
        if definition.name == name then return true end
    end

    return false
end

--- Gets the prompts' names, in the order they show.
---@return string[] names
function Prompts.GetNames()
    local names = {}
    for _, definition in ipairs(PROMPTS) do
        names[#names + 1] = definition.name
    end

    return names
end

--- Loads the text blocks the prompts' texts are in, and gives the prompts that
--- already show their texts again once they have loaded. Runs in its own thread.
function Prompts.LoadTexts()
    CreateThread(function()
        if not Text.LoadBlocks(TEXT_BLOCKS, TEXT_BLOCK_WAIT_MS) then
            Util.Warn("The death prompts' text blocks didn't load, so their game texts may read empty:", {
                { "Blocks", table.concat(TEXT_BLOCKS, ", ") },
            })
            return
        end

        for name in pairs(Prompts.shown) do
            write(name, "text")
        end
    end)
end

--- Removes every prompt's game prompt, when this resource stops.
function Prompts.Release()
    Prompts.waiting = {}
    for name in pairs(Prompts.shown) do
        remove(name)
    end
end
