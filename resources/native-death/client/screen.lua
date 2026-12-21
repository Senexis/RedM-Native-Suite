-- The death screen: the frozen frame of the moment the player died, with who
-- killed them, their posse, how they died and the kills between them. The MP HUD
-- shows it from the mp_death_screen_flow flow block (scene
-- mp_hud/mp_death_screen), which reads the mpDeathScreen datastore container.
-- As in Red Dead Online's scripts, the flow block loads once, the container and
-- its fields are made once and written in place, and showScreen shows or hides
-- it. The last resource to set a key wins

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Flow <const> = NativeLib.Flow
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys
local Handles <const> = NativeDeath.Handles

-- The container the screen reads
local ROOT <const> = "mpDeathScreen"

-- The flow block, by the names it may be requested with, in the order we try
-- them. The game's scripts request it by a hash we can't see, so we try the
-- flow file's path first, as the game requests the other flows in a folder
-- (MP_BOUNTY_BOARD/BOUNTY_BOARD_FLOW), then its bare name
local FLOW_BLOCKS <const> = {
    "mp_hud/mp_death_screen_flow",
    "mp_death_screen_flow",
}

-- The flow block's entry point, which shows the scene
local ENTRY <const> = `mp_death_screen`

-- The state machine Red Dead Online's net_main_offline creates on the flow block,
-- whose name isn't known
local STATE_MACHINE <const> = -2083910058

-- How long we wait for each flow block name to load
local FLOW_TIMEOUT_MS <const> = 5000

--- Sets the freeze frame: the game turns it on while its death screen shows, and
--- off when it hides.
---@param on boolean Whether the freeze frame shows.
local function setFreezeFrame(on)
    Citizen.InvokeNative(0xD9BC98B55BCFAA9B, on) -- _0xD9BC98B55BCFAA9B
end

-- How long after the pause menu closes the help text box is shown again, once the
-- screen's scene is back
local HELP_TEXT_RESHOW_MS <const> = 250

-- The screen's keys: each one's field in the container, its kind, how it's
-- checked and its default, as the game's scripts make the container
local KEYS <const> = {
    visible = {
        field = "showScreen",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    action = {
        field = "labelAction",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = Text.GetGameText("DEATH_SCREEN_KILLED_BY"),
    },
    opponent = { field = "labelOpponent", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    posse = { field = "labelPosse", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    cause = { field = "labelDeathCause", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    kills = { field = "labelPlayerKills", kind = "int", check = Handles.CheckCount, default = 0 },
    deaths = { field = "labelPlayerDeaths", kind = "int", check = Handles.CheckCount, default = 0 },
    ratioVisible = {
        field = "showKillDeathRatio",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    helpText = {
        field = "labelHelpTextClone",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    helpTextVisible = {
        field = "showHelpTextClone",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    causeLines = {
        field = "showDeathCauseLines",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = true,
    },
    posseLines = {
        field = "showPosseLines",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = true,
    },
    opponentLines = {
        field = "showOpponentLines",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = true,
    },
    variation = { field = "variationId", kind = "int", check = Handles.CheckInteger, default = 0 },
    promptTitle = { check = OwnedKeys.CheckText, default = "" },
}

-- The key names, for the problem texts
local KEY_NAMES <const> = "visible, action, opponent, posse, cause, kills, deaths, ratioVisible, helpText, helpTextVisible, causeLines, posseLines, opponentLines, variation and promptTitle"

---@class Screen
---@field block integer? The flow block's handle while it is requested.
---@field flow string? The name of the flow block that loaded.
---@field machine boolean Whether we created the state machine.
---@field state string "loading", "ready" or "failed".
---@field writer table? The container's writer once it's made: each field added
--- once, then written in place.
---@field holding boolean Whether the freeze frame native runs every frame.
local Screen = {
    block = nil,
    flow = nil,
    machine = false,
    state = "loading",
    writer = nil,
    holding = false,
}
NativeDeath.Screen = Screen

--- Writes the help text box's text and whether it shows.
---@param visible boolean Whether it may show: false hides it, true shows it as its
--- key says.
local function writeHelpText(visible)
    if not Screen.writer then return end

    Screen.writer:Set("labelHelpTextClone", "raw", Text.ToString(Handles.Get("screen", "helpText")))
    Screen.writer:Set("showHelpTextClone", "bool", visible and Handles.Get("screen", "helpTextVisible") == true)
end

--- Checks whether the pause menu shows.
---@return boolean
local function isPaused()
    return type(IsPauseMenuActive) == "function" and Util.IsTrue(IsPauseMenuActive())
end

--- Hides the help text box while the pause menu is up, and shows it again a moment
--- after, as the game only brings it back on a change.
---@param state table paused (whether the pause menu was up last frame) and
--- reshowAt (when to show the help text again, or nil).
local function keepHelpTextBelowPause(state)
    local pausedNow = isPaused()
    if pausedNow ~= state.paused then
        state.paused = pausedNow
        writeHelpText(false)
        state.reshowAt = not pausedNow and GetGameTimer() + HELP_TEXT_RESHOW_MS or nil
    elseif state.reshowAt and GetGameTimer() >= state.reshowAt then
        state.reshowAt = nil
        writeHelpText(true)
    end
end

--- Calls the freeze frame native every frame while the screen shows, and once
--- with false when it hides. The help text box hides under the pause menu and
--- shows again a moment after, as the game only brings it back on a change.
---@param on boolean Whether the screen shows.
local function holdFreezeFrame(on)
    if not on then
        if Screen.holding then
            Screen.holding = false
            setFreezeFrame(false)
        end

        return
    end

    if Screen.holding then return end

    Screen.holding = true
    CreateThread(function()
        local state = { paused = false, reshowAt = nil }
        while Screen.holding do
            setFreezeFrame(true)
            keepHelpTextBelowPause(state)
            Wait(0)
        end
    end)
end

--- Writes one of the screen's keys to its field, as it shows. Nothing is written
--- until the flow block is entered and the container made; promptTitle has none.
---@param key string The key.
local function write(key)
    local definition = KEYS[key]
    if not definition.field or not Screen.writer then return end

    local value = Handles.Get("screen", key)
    if definition.kind == "raw" then
        value = Text.ToString(value)
    end

    Screen.writer:Set(definition.field, definition.kind, value)
    if key == "visible" then
        holdFreezeFrame(value == true)
    end
end

Handles.Add("screen", KEYS, KEY_NAMES, write)

--- Requests one name of the flow block and waits for it to load.
---@param name string The flow block's name.
---@return boolean loaded
local function load(name)
    Screen.block = Flow.Request(name)
    if Util.WaitFor(function()
        return Flow.IsLoaded(Screen.block)
    end, FLOW_TIMEOUT_MS) then
        return true
    end

    Flow.ReleaseBlock(Screen.block)
    Screen.block = nil
    return false
end

--- Loads the flow block, enters it and creates its state machine, as the game's
--- scripts do once a session. Runs in its own thread.
local function start()
    -- Try each name of the flow block until one loads
    for _, name in ipairs(FLOW_BLOCKS) do
        if load(name) then
            Screen.flow = name
            break
        end
    end

    if not Screen.block then
        Screen.state = "failed"
        Util.Warn("The death screen's flow block didn't load, so the screen doesn't show:", {
            { "Tried", table.concat(FLOW_BLOCKS, ", ") },
            { "Waited", FLOW_TIMEOUT_MS .. " ms each" },
        })
        return
    end

    -- Enter it at the screen's entry point, with its state machine
    local entered, created = Flow.Enter(Screen.block, ENTRY, STATE_MACHINE)
    if not entered then
        Screen.state = "failed"
        Util.Warn("The game refused to enter the death screen's flow block:", {
            { "Flow block", Screen.flow },
        })
        return
    end

    -- Make the container and add every field, as the game does once the machine
    -- runs; from then on each field is written in place
    Screen.machine = created
    Screen.state = "ready"
    Screen.writer = Bind.CreateRowWriter(Bind.GetContainer(ROOT), {})
    Handles.WriteAll()
    Util.Trace("The death screen's flow block loaded:", {
        { "Flow block", Screen.flow },
        { "State machine", created and "created" or "already there" },
    })
end

--- Loads the flow block, then makes the container with every key as it shows.
function Screen.Start()
    CreateThread(function()
        local ok, reason = pcall(start)
        if not ok then
            Screen.state = "failed"
            Util.Error("Loading the death screen failed:", { tostring(reason) })
        end
    end)
end

--- Hides the screen, lets the flow block go and removes the container, when this
--- resource stops, so a new start makes it and its fields afresh.
function Screen.Release()
    if Screen.writer then
        Screen.writer:Set("showScreen", "bool", false)
        Screen.writer:Set("showHelpTextClone", "bool", false)
    end

    holdFreezeFrame(false)
    Flow.Release(Screen, STATE_MACHINE)
    Bind.Remove(ROOT)
    Screen.writer = nil
    Screen.state = "loading"
end
