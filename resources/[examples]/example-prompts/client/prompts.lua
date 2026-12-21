-- The prompts example: one command per step of the in-game test plan for
-- NativeLib.Prompts, /prompt1 to /prompt20. Each command shows the prompts of its
-- step, says in the F8 console what to look for, and prints what the prompts
-- report (completions, fill times, progress, the handle after a restart, gone
-- prompts). A command starts from nothing: it removes what the last one made.
-- /prompts lists the steps, clears everything or prints the prompts

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Prompts <const> = NativeLib.Prompts
local UiPrompt <const> = NativeLib.Natives.UiPrompt

-- The controls the prompts use: A for most, then two more for steps that need
-- several prompts at once
local KEY <const> = "INPUT_CONTEXT_A"
local KEY_2 <const> = "INPUT_CONTEXT_B"
local KEY_3 <const> = "INPUT_CONTEXT_X"

-- A frontend control, the kind that draws over a shop menu, for step 14
local FRONTEND_KEY <const> = "INPUT_FRONTEND_RS"

-- The control native-shop's footer uses for its select, for step 18
local SHOP_KEY <const> = "INPUT_FRONTEND_ACCEPT"

-- The prop steps 9 and 10 put in front of the player, and how far in front
local PROP_MODEL <const> = "p_chair02x"
local PROP_DISTANCE_M <const> = 2.0

-- The groups the steps show, by name; any name makes a group
local GROUP <const> = "EXAMPLE_PROMPTS_GROUP"
local AMBIENT_GROUP <const> = "EXAMPLE_PROMPTS_AMBIENT"

-- Where step 17 keeps its handles, to check them after a restart
local HANDLES_KVP <const> = "example-prompts:handles"

-- The standardized hold types step 2 cycles through, by the short name its
-- argument takes
local HOLD_TYPES <const> = {
    { "short", "SHORT_TIMED_EVENT" },
    { "medium", "MEDIUM_TIMED_EVENT" },
    { "long", "LONG_TIMED_EVENT" },
    { "focus", "PLAYER_FOCUS_TIMING" },
    { "mp", "SHORT_TIMED_EVENT_MP" },
    { "calm", "RUSTLING_CALM_TIMING" },
    { "reaction", "PLAYER_REACTION_TIMING" },
}

-- The mash prompts of step 5, by the name its argument takes: the options of
-- Prompts.Mash. The manual ones use the bear trap's values
local MASH_VARIANTS <const> = {
    plain = { mashes = 10 },
    autofill = { mode = "autoFill", autoFillMs = 4000, mashes = 10 },
    resistance = { mode = "resistance", mashes = 10 },
    fail = { mode = "resistance", canFail = true, startProgress = 0.5, decreaseSpeed = 0.2 },
    fast = { mode = "resistance", canFail = true, startProgress = 0.5, decreaseSpeed = 7.0 },
    manual = {
        mode = "manual",
        mashes = 10,
        decreaseSpeed = 0.15,
        increasePerPress = 0.08,
        decaySpeed = 0.15,
        growthSpeed = 1.0,
    },
    manualfail = {
        mode = "manual",
        canFail = true,
        mashes = 10,
        decreaseSpeed = 0.15,
        increasePerPress = 0.08,
        decaySpeed = 0.15,
        growthSpeed = 1.0,
    },
    indefinite = { mode = "indefinite" },
}

-- The progress step a mash prints at, so a run does not print every frame
local PROGRESS_STEP <const> = 0.1

-- The texts of step 6 cycle through
local TEXTS <const> = { "First text", "Second text", "A third, longer text" }

-- A text long enough to wrap or clip, for step 19
local LONG_TEXT <const> = "A very long prompt text that goes on and on to see where the game clips it"

-- How many prompts step 20 makes, and how many frames it samples
local PERFORMANCE_COUNT <const> = 20
local SAMPLE_FRAMES <const> = 300

-- How long step 19 waits for a requested text block to load
local BLOCK_LOAD_WAIT_MS <const> = 1000

---@class ExamplePromptsState
---@field generation integer Counts the resets, so a watching thread stops.
---@field current NativeLibPrompt? The hold prompt steps 6 and 7 change.
---@field group NativeLibPromptGroup? The group steps 11 and 12 show.
---@field entities integer[] The props the steps made.
---@field volumes integer[] The volumes the steps made.
---@field lockon integer? The entity that has a lockon prompt.
---@field holdIndex integer The hold type step 2 showed last.
---@field textIndex integer The text step 6 showed last.
---@field disabled boolean Whether step 15 turns the control off.
---@field prop integer? The prop step 9 made.
local State = {
    generation = 0,
    entities = {},
    volumes = {},
    holdIndex = 0,
    textIndex = 0,
    disabled = false,
}

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExamplePrompts] " .. text)
end

--- Gets the next value of a list after the current index.
---@param list any[] The values.
---@param index integer The current index, 0 before the first.
---@return integer next The next index.
local function nextIndex(list, index)
    return index % #list + 1
end

-- ===================================================================
-- Reset
-- ===================================================================

--- Removes everything the last step made: the prompts and groups, the props,
--- volumes and lockon prompt, and the threads that watch them.
local function reset()
    State.generation = State.generation + 1
    Prompts.DeleteAll()
    Prompts.AllowOverShop(false)
    Prompts.SetRestartMode(Prompts.RESTART.NATIVE)

    for _, entity in ipairs(State.entities) do
        if DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
    end

    for _, volume in ipairs(State.volumes) do
        DeleteVolume(volume)
    end

    if State.lockon then
        UiPrompt.UnregisterInteractionLockonPrompt(State.lockon)
    end

    State.entities = {}
    State.volumes = {}
    State.current = nil
    State.group = nil
    State.lockon = nil
    State.prop = nil
    State.disabled = false
end

--- Runs a function every frame until the next reset.
---@param body fun() What to do each frame.
local function watch(body)
    local generation = State.generation
    CreateThread(function()
        while State.generation == generation do
            body()
            Wait(0)
        end
    end)
end

-- ===================================================================
-- Reports
-- ===================================================================

--- Reports a hold's progress: when the ring starts and after how many frames at
--- zero, how long a fill took and a release before the end.
---@param prompt NativeLibPrompt The hold prompt.
---@param label string What the lines call it.
local function trackHold(prompt, label)
    local startedAt = nil
    local zeroFrames = 0

    watch(function()
        if prompt:IsHeld() and prompt:GetProgress() == 0 then
            zeroFrames = zeroFrames + 1
        end
    end)

    prompt:OnProgress(function(_, progress)
        if progress > 0 and startedAt == nil then
            startedAt = Util.GetClockMs()
            say(("%s: the ring started after %d frames at zero progress"):format(label, zeroFrames))
        elseif progress == 0 and startedAt ~= nil then
            say(label .. ": let go early, the ring reset")
            startedAt = nil
            zeroFrames = 0
        end
    end)

    prompt:OnDone(function()
        say(("%s: done after %d ms"):format(label, startedAt and Util.GetClockMs() - startedAt or 0))
        startedAt = nil
        zeroFrames = 0
    end)
end

--- Reports a mash's progress in steps, its completion and its failure.
---@param prompt NativeLibPrompt The mash prompt.
---@param label string What the lines call it.
local function trackMash(prompt, label)
    local printed = 0.0
    prompt:OnProgress(function(_, progress)
        if math.abs(progress - printed) >= PROGRESS_STEP or progress == 0 then
            printed = progress
            say(("%s: progress %.2f"):format(label, progress))
        end
    end)

    prompt:OnDone(function()
        say(label .. ": completed")
    end)

    prompt:OnFail(function()
        say(label .. ": failed")
    end)
end

--- Reports when a prompt is gone.
---@param prompt NativeLibPrompt
---@param label string What the line calls it.
local function trackGone(prompt, label)
    prompt:OnGone(function()
        say(label .. ": the prompt is gone (OnGone, once)")
    end)
end

-- ===================================================================
-- World
-- ===================================================================

--- Puts the prop in front of the player.
---@return integer? prop The prop, nil when its model did not load.
local function spawnProp()
    local model = joaat(PROP_MODEL)
    RequestModel(model, false)

    local deadline = GetGameTimer() + 3000
    while not HasModelLoaded(model) and GetGameTimer() < deadline do
        Wait(0)
    end

    if not HasModelLoaded(model) then
        say("the model " .. PROP_MODEL .. " did not load")
        return nil
    end

    local position = GetOffsetFromEntityInWorldCoords(PlayerPedId(), 0.0, PROP_DISTANCE_M, 0.0)
    local prop = CreateObject(model, position.x, position.y, position.z, false, false, false, false, false)
    PlaceObjectOnGroundProperly(prop)
    SetModelAsNoLongerNeeded(model)
    State.entities[#State.entities + 1] = prop
    return prop
end

--- Gets the player's position.
---@return table position
local function playerPosition()
    return GetEntityCoords(PlayerPedId())
end

-- ===================================================================
-- Steps
-- ===================================================================

-- The steps, by number; each gets the command's arguments
local STEPS <const> = {}

-- 1: a press prompt
STEPS[1] = function(arguments)
    reset()

    local release = arguments[1] == "release"
    local count = 0
    local prompt = Prompts.Press(KEY, release and "Press (release)" or "Press", {
        release = release,
    })
    prompt:OnDone(function()
        count = count + 1
        say(("press done, %d so far"):format(count))
    end)

    say(("1: a press prompt on %s. One done for each press, none while held; with 'release' it completes on the release. Check for double fires and for the key's own action."):format(KEY))
end

-- 2: a hold of each standardized type
STEPS[2] = function(arguments)
    reset()

    local index = State.holdIndex
    for position, entry in ipairs(HOLD_TYPES) do
        if entry[1] == arguments[1] or entry[2] == arguments[1] then
            index = position
        end
    end

    if index == State.holdIndex then
        index = nextIndex(HOLD_TYPES, index)
    end

    State.holdIndex = index
    local holdType = HOLD_TYPES[index][2]
    trackHold(Prompts.Hold(KEY, holdType, { holdType = holdType }), holdType)
    say(("2: hold %s on %s. Record the fill time; progress reads 0 for the first frames; letting go early resets. Run again for the next type, or give short, medium, long, focus, mp, calm or reaction."):format(holdType, KEY))
end

-- 3: a hold that fills by itself
STEPS[3] = function(arguments)
    reset()

    local decay = arguments[1] == "decay"
    local label = decay and "auto fill with decay" or "auto fill"
    trackHold(Prompts.Hold(KEY, label, { autoFillMs = 4000, holdMs = 570, decay = decay }), label)
    say("3: a hold with autoFillMs 4000 and holdMs 570. Hold briefly: it finishes without input; with 'decay' the ring drains when left alone.")
end

-- 4: a hold that never completes
STEPS[4] = function()
    reset()

    local prompt = Prompts.HoldIndefinitely(KEY, "Hold indefinitely")
    local held = false
    watch(function()
        local isHeld = prompt:IsHeld()
        if isHeld ~= held then
            held = isHeld
            say(("held %s (IsHoldModeRunning %s)"):format(tostring(isHeld), tostring(UiPrompt.IsHoldModeRunning(prompt:GetHandle()))))
        end

        if prompt:IsDone() then
            say("4: it completed, which it should not")
        end
    end)

    say("4: a hold that never completes. The ring never fills; held is true while the key is down.")
end

-- 5: mash prompts
STEPS[5] = function(arguments)
    reset()

    local name = arguments[1] or "plain"
    local options = MASH_VARIANTS[name]
    if not options then
        say("5: plain, autofill, resistance, fail, fast (decrease 7.0), manual, manualfail or indefinite")
        return
    end

    local prompt = Prompts.Mash(KEY, "Mash " .. name, options)
    trackMash(prompt, name)
    say(("5: mash '%s' on %s. Look for the bar, the failure at zero for the fail ones, and the progress lines."):format(name, KEY))
end

--- Makes the hold prompt steps 6 and 7 change, when it is not there yet.
---@return NativeLibPrompt prompt
local function ensureCurrent()
    if State.current and State.current:IsValid() then return State.current end

    reset()
    State.current = Prompts.Hold(KEY, TEXTS[1])
    State.textIndex = 1
    trackHold(State.current, "toggle prompt")
    return State.current
end

-- 6: visible, enabled and text, live
STEPS[6] = function(arguments)
    local prompt = ensureCurrent()
    local handle = prompt:GetHandle()
    local what = arguments[1]

    if what == "visible" then
        prompt:SetVisible(not prompt.visible)
    elseif what == "enabled" then
        prompt:SetEnabled(not prompt.enabled)
    elseif what == "text" then
        State.textIndex = nextIndex(TEXTS, State.textIndex)
        prompt:SetText(TEXTS[State.textIndex])
    end

    say(("6: visible %s, enabled %s, text '%s' (IsActive %s, IsEnabled %s). A greyed prompt never completes; does a hidden one keep its progress? Run with visible, enabled or text."):format(tostring(prompt.visible), tostring(prompt.enabled), TEXTS[State.textIndex], tostring(UiPrompt.IsActive(handle)), tostring(UiPrompt.IsEnabled(handle))))
end

-- 7: urgent pulsing
STEPS[7] = function()
    local prompt = ensureCurrent()
    prompt:SetUrgent(not prompt.urgent)

    say(("7: urgent %s, GetUrgentPulsingEnabled %s. The ring pulses while urgent."):format(tostring(prompt.urgent), tostring(UiPrompt.GetUrgentPulsingEnabled(prompt:GetHandle()))))
end

-- 8: restart in place or make it again
STEPS[8] = function(arguments)
    reset()

    local mode = arguments[1] == "recreate" and Prompts.RESTART.RECREATE or Prompts.RESTART.NATIVE
    Prompts.SetRestartMode(mode)

    local prompts = {
        hold = Prompts.Hold(KEY, "Auto fill (restart)", { autoFillMs = 4000, holdMs = 570 }),
        mash = Prompts.Mash(KEY_2, "Mash (restart)", { mashes = 5 }),
    }

    for name, prompt in pairs(prompts) do
        local handle = prompt:GetHandle()
        local count = 0
        prompt:OnDone(function(done)
            count = count + 1
            say(("%s done %d: handle %s -> %s (the same handle means it restarted in place), frame %.1f ms"):format(name, count, tostring(handle), tostring(done:GetHandle()), GetFrameTime() * 1000.0))
            handle = done:GetHandle()
        end)
    end

    say(("8: restart mode '%s'. Complete the hold (%s) and the mash (%s) more than once: does each fire again, without flicker? Run with native or recreate to compare."):format(mode, KEY, KEY_2))
end

--- Makes the prop and the press prompt on it step 9 uses.
local function makeEntityPrompt()
    local prop = spawnProp()
    if not prop then return end

    State.prop = prop
    local prompt = Prompts.Press(KEY, "Entity prompt", { entity = prop })
    trackGone(prompt, "entity prompt")
    prompt:OnDone(function()
        say("entity prompt used")
    end)

    State.current = prompt
    say("9: a prop with a prompt on it, radius 1.6. It shows within reach of the prop and hides about two metres away. 'resize' makes it 3, 'delete' deletes the prop: the prompt goes and OnGone fires once.")
end

-- 9: point, entity and volume contexts
STEPS[9] = function(arguments)
    local what = arguments[1] or "point"

    if what == "resize" and State.current and State.current:IsValid() then
        UiPrompt.ContextSetRadius(State.current:GetHandle(), 3.0)
        say("9: radius 3 now")
        return
    end

    if what == "delete" and State.prop then
        DeleteEntity(State.prop)
        say("9: the prop is deleted; the prompt should go within a frame")
        return
    end

    reset()
    if what == "point" then
        local position = playerPosition()
        Prompts.Press(KEY, "Point prompt", { point = position, radius = 2.0 })
        say("9: a prompt at this spot with radius 2. It shows inside and hides two metres away.")
    elseif what == "entity" then
        CreateThread(makeEntityPrompt)
    elseif what == "volume" then
        local position = playerPosition()
        local volume = CreateVolumeSphere(position.x, position.y, position.z, 0.0, 0.0, 0.0, 3.0, 3.0, 3.0)
        State.volumes[#State.volumes + 1] = volume
        Prompts.Press(KEY, "Volume prompt", { volume = volume })
        say("9: a prompt in a sphere volume 3 m wide around you. It shows inside and hides outside.")
    else
        say("9: point, entity, volume, resize or delete")
    end
end

-- 10: the interaction lockon prompt with an entity group
STEPS[10] = function(arguments)
    if arguments[1] == "off" and State.lockon then
        UiPrompt.UnregisterInteractionLockonPrompt(State.lockon)
        State.lockon = nil
        say("10: the lockon prompt is unregistered; its text goes, the group stays")
        return
    end

    reset()
    CreateThread(function()
        local prop = spawnProp()
        if not prop then return end

        local group = Prompts.EntityGroup(prop, "Prop group")
        Prompts.Press(KEY, "In the prop's group", { group = group })
        group:Show(true)
        State.group = group
        State.lockon = prop

        local registered = UiPrompt.RegisterInteractionLockonPrompt(prop, "INTERACT_LOCKON", 3.0)
        say(("10: a prop with an entity group and a lockon prompt (registered %s). Look at the prop: the lockon text and the group title show together. '/prompt10 off' unregisters the lockon."):format(tostring(registered)))
    end)
end

--- Makes a group with three prompts on tabs 0, 1 and 2.
---@param options table The group's options.
---@return NativeLibPromptGroup group
local function makeTabbedGroup(options)
    local group = Prompts.Group(GROUP, options)
    for tab, key in ipairs({ KEY, KEY_2, KEY_3 }) do
        Prompts.Press(key, ("Tab %d prompt"):format(tab - 1), { group = group, tab = tab - 1 })
    end

    group:Show(true)
    return group
end

-- 11: groups: fixed, empty title, entity and ambient
STEPS[11] = function(arguments)
    local what = arguments[1] or "fixed"

    if what == "title" and State.group then
        State.group:SetTitle("Titled now")
        say("11: the group has a title now; the prompts join it")
        return
    elseif what == "stop" and State.group then
        State.group:Show(false)
        say("11: the group is not set this frame on: the title disappears")
        return
    end

    reset()
    if what == "fixed" then
        State.group = makeTabbedGroup({ title = "Example group" })
        say("11: a group titled 'Example group' with three prompts. 'stop' stops drawing it.")
    elseif what == "empty" then
        State.group = makeTabbedGroup({})
        say("11: a group with no title: nothing is drawn and the prompts show alone, with no divider. '/prompt11 title' gives it one.")
    elseif what == "entity" then
        CreateThread(function()
            local prop = spawnProp()
            if not prop then return end

            State.group = Prompts.EntityGroup(prop, "Prop group")
            Prompts.Press(KEY, "Entity group", { group = State.group })
            State.group:Show(true)
            say("11: an entity group on a prop. Stand by it.")
        end)
    elseif what == "ambient" then
        State.group = Prompts.Ambient(PlayerPedId(), 3.0, AMBIENT_GROUP, "Ambient group")
        Prompts.Press(KEY, "Ambient prompt", { group = State.group })
        State.group:Show(true)
        say("11: an ambient group around you, radius 3, set every frame. 'stop' stops setting it and it disappears.")
    else
        say("11: fixed, empty, title, entity, ambient or stop")
    end
end

-- 12: tabs
STEPS[12] = function(arguments)
    reset()

    local options = { title = "Tabs", tabs = 3 }
    local what = arguments[1] or "tabs"
    if what == "default" then
        options.defaultTab = 2
    elseif what == "lock" then
        options.tabs = 5
        options.lockTabs = 4
    end

    local group = makeTabbedGroup(options)
    State.group = group

    local shown = nil
    watch(function()
        local tab = group:GetTab()
        if tab ~= shown then
            shown = tab
            say("12: the group shows tab " .. tab)
        end
    end)

    say("12: a group with " .. options.tabs .. " tabs and prompts on tabs 0, 1 and 2. Q cycles the tabs and the line follows; 'default' starts on tab 2; 'lock' passes 4 for the unknown argument: does Q stop?")
end

-- 13: priority and transport mode
STEPS[13] = function(arguments)
    reset()

    if arguments[1] == "transport" then
        local mode = tonumber(arguments[2]) or 1
        trackHold(
            Prompts.Hold(KEY, "Transport " .. mode, {
                transportMode = mode,
            }),
            "transport " .. mode
        )
        say(("13: a hold with transport mode %d (0 anywhere, 1 on foot, 2 in a vehicle). Check it on foot, on a horse and in a wagon."):format(mode))
        return
    end

    for _, priority in ipairs({ 1, 3 }) do
        local prompt = Prompts.Press(KEY, "Priority " .. priority, { priority = priority })
        prompt:OnDone(function()
            say(("priority %d completed"):format(priority))
        end)
    end

    say("13: two prompts on one control with priority 1 and 3. Which one draws, and which completes?")
end

-- The options of step 14, by the name its argument takes
local TYPE_VARIANTS <const> = {
    frontend = { attributes = { 18 }, control = FRONTEND_KEY },
    over = { attributes = { 14, 17, 18 } },
    plain = { attributes = { 18 } },
    a10 = { attributes = { 10 } },
    a17 = { attributes = { 17 } },
}

-- 14: types and attributes over a shop
STEPS[14] = function(arguments)
    reset()

    local what = arguments[1] or "over"
    if what == "hide" then
        Prompts.Press(KEY, "Hidden by the filter")
        watch(function()
            UiPrompt.DisablePromptsThisFrame()
        end)
        say("14: DisablePromptsThisFrame runs every frame: the prompt is gone. Run another step to stop it.")
        return
    end

    local options = TYPE_VARIANTS[what]
    if not options then
        say("14: frontend, over, plain, a10, a17 or hide")
        return
    end

    if what == "over" then
        Prompts.AllowOverShop(true)
    end

    local control = options.control or KEY
    Prompts.Press(control, "Attributes " .. what, { attributes = options.attributes })
    Prompts.AllowOverShop(false)
    say(("14: a type 0 prompt on %s with attributes %s. Open a shop (/demos): only a frontend or menu control draws over it ('frontend' does, the others should not)."):format(control, table.concat(options.attributes, ", ")))
end

-- 15: a disabled control
STEPS[15] = function(arguments)
    if arguments[1] == "off" then
        State.disabled = true
        say("15: the control is turned off every frame: the prompt hides")
        return
    elseif arguments[1] == "on" then
        State.disabled = false
        say("15: the control is back: the prompt shows")
        return
    end

    reset()
    local control = joaat(KEY)
    Prompts.Press(KEY, "Control prompt")
    watch(function()
        if State.disabled then
            DisableControlAction(0, control, true)
        end
    end)

    say("15: a press prompt. '/prompt15 off' disables its control every frame (it hides); '/prompt15 on' lets it come back.")
end

-- 16: an input let through while held
STEPS[16] = function()
    reset()

    trackHold(
        Prompts.Hold(KEY, "Hold and move", {
            allowedAction = "INPUT_MOVE_UD",
        }),
        "allowed action"
    )
    say("16: a hold that lets INPUT_MOVE_UD through. Hold it and press W or S: do you still move?")
end

-- 17: cleanup
STEPS[17] = function(arguments)
    if arguments[1] == "check" then
        local handles = json.decode(GetResourceKvpString(HANDLES_KVP) or "[]") or {}
        local valid = 0
        for _, handle in ipairs(handles) do
            if UiPrompt.IsValid(handle) then
                valid = valid + 1
            end
        end

        say(("17: %d of %d handles from before the restart are still valid; none should be"):format(valid, #handles))
        return
    end

    reset()

    if arguments[1] == "crash" then
        local prompt = Prompts.Press(KEY, "Crashing handler")
        prompt:OnDone(function()
            error("the example's handler fails on purpose")
        end)

        local other = Prompts.Press(KEY_2, "Healthy handler")
        other:OnDone(function()
            say("17: the healthy handler still runs")
        end)

        say(("17: press %s: the handler fails and an error line shows; press %s: the loop still runs the other handler."):format(KEY, KEY_2))
        return
    end

    local handles = {}
    local controls = { KEY, KEY_2, KEY_3 }
    local group = Prompts.Group(GROUP, { title = "Ten prompts" })
    for index = 1, 10 do
        local prompt = Prompts.Press(controls[index % #controls + 1], "Prompt " .. index, {
            group = index > 5 and group or nil,
        })
        handles[#handles + 1] = prompt:GetHandle()
    end

    group:Show(true)
    SetResourceKvp(HANDLES_KVP, json.encode(handles))
    say("17: ten prompts and a group. Now 'restart example-prompts', then '/prompt17 check'; '/prompt17 crash' tests a failing handler.")
end

-- 18: contention with a shop's footer
STEPS[18] = function()
    reset()

    local prompt = Prompts.Hold(SHOP_KEY, "Helper hold")
    trackHold(prompt, "helper hold")
    watch(function()
        if prompt:IsPressed() and UiPrompt.IsControlActionActive(SHOP_KEY) then
            say("18: the control is down and used by an active prompt")
        end
    end)

    say(("18: a hold on %s. Open a shop (/demos): do the footer's select and this hold both complete? Does closing the shop bring this prompt back?"):format(SHOP_KEY))
end

-- 19: texts
STEPS[19] = function(arguments)
    reset()

    local what = arguments[1] or "string"
    local text
    if what == "unloaded" or what == "loaded" then
        if what == "loaded" then
            Text.RequestBlocks({ "shop" })
        end

        text = Text.GetGameText("shop_buy")
    elseif what == "translated" then
        text = Text.Translate("translated")
    elseif what == "long" then
        text = LONG_TEXT
    else
        text = "Plain string"
    end

    CreateThread(function()
        if what == "loaded" then
            Wait(BLOCK_LOAD_WAIT_MS)
        end

        Prompts.Press(KEY, text)
        say(("19: text '%s' reads '%s'"):format(what, Text.ToString(text)))
    end)

    say("19: string, unloaded (a game label whose block is not loaded: reads empty), loaded (the fix), translated or long")
end

-- 20: many prompts
STEPS[20] = function(arguments)
    reset()

    local controls = { KEY, KEY_2, KEY_3 }
    local withHandlers = arguments[1] == "handlers"
    local count = tonumber(arguments[2]) or PERFORMANCE_COUNT
    for index = 1, count do
        local prompt = Prompts.Press(controls[index % #controls + 1], "Prompt " .. index)
        if withHandlers then
            prompt:OnDone(function() end)
        end
    end

    local total = 0.0
    local frames = 0
    watch(function()
        total = total + GetFrameTime()
        frames = frames + 1
        if frames == SAMPLE_FRAMES then
            say(("20: %d prompts, %s, average frame %.2f ms over %d frames"):format(count, withHandlers and "with handlers" or "no handlers", total / frames * 1000.0, frames))
        end
    end)

    say(("20: %d prompts%s; the average frame time prints after %d frames. Compare with and without 'handlers'."):format(count, withHandlers and " with handlers" or "", SAMPLE_FRAMES))
end

-- ===================================================================
-- Commands
-- ===================================================================

for number, step in ipairs(STEPS) do
    RegisterCommand("prompt" .. number, function(_, arguments)
        step(arguments)
    end, false)
end

RegisterCommand("prompts", function(_, arguments)
    if arguments[1] == "clear" then
        reset()
        say("everything removed")
        return
    end

    if arguments[1] == "status" then
        say("restart mode: " .. Prompts.GetRestartMode())
        for _, row in ipairs(Prompts.List()) do
            say(("prompt %s: %s on %s, visible %s, enabled %s, group %s"):format(tostring(row.handle), row.kind, tostring(row.control), tostring(row.visible), tostring(row.enabled), tostring(row.group)))
        end

        return
    end

    say("/prompt1 to /prompt20 run the steps of the test plan; /prompts clear removes what they made; /prompts status lists the prompts")
end, false)

-- The prompts, groups and props go with the example
AddEventHandler("onResourceStop", function(name)
    if name == GetCurrentResourceName() then
        reset()
    end
end)
