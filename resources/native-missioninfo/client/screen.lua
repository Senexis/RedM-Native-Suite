-- The game's mission info screen (the mp_mission_info UI app), which Red Dead
-- Online shows while the player waits for a story mission to start. It has the
-- menu at the left, the lobby panel at the right and the game details. They read
-- the lobby_data, lobby_details_data and lobby_player_data containers, which exist
-- only while the screen is open; the keys are kept and written when it opens. The
-- screen takes no input, so its Ready Up and profile hotkeys never fire: the core
-- draws them as script prompts instead

local Util <const> = NativeLib.Util
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Screens <const> = NativeLib.Screens
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys
local App <const> = NativeLib.App
local Interrupts <const> = NativeLib.Interrupts
local AppSession <const> = NativeLib.AppSession
local Consumers <const> = NativeLib.Consumers
local Prompts <const> = NativeLib.Prompts
local Config <const> = NativeMissionInfo.Config

-- The UI app, its entry point and the channel its prompts send on
local APP <const> = "mp_mission_info"
local ENTRY <const> = "mp_mission_info_screen"
local CHANNEL <const> = "MAIN_LOBBY_HOST"

-- The containers the screen's scenes read
local LOBBY <const> = "lobby_data"
local DETAILS <const> = "lobby_details_data"
local PLAYER <const> = "lobby_player_data"
local CONTAINERS <const> = { LOBBY, DETAILS, PLAYER }

-- The prompts' events, by the hash the screen sends
local PROMPT_EVENTS <const> = {
    [Util.ToUnsigned(`NET_UGC_LOBBY_UI_EVENT_READY_UP`)] = "readyUp",
    [Util.ToUnsigned(`NET_UGC_LOBBY_UI_EVENT_VIEW_PROFILE`)] = "profile",
}

-- The control Back is on, which closes the screen when Config.closeOnBack is set
local BACK <const> = "INPUT_GAME_MENU_CANCEL"

-- The prompt group the game's story mission intro uses for its options; it shows
-- the mission's name. A disabled prompt in it grays out instead of hiding
local PROMPT_GROUP <const> = 0xE4A3BF92

-- The profile prompt's text: the screen's own profile hotkey's
local PROFILE_TEXT <const> = "IB_GAMERCARD"

-- The team lock timer's text is a fixed text key, so we replace it with
-- AddTextEntry, and give the game's back when it's cleared
local LOCK_TIMER_TEXT_KEY <const> = "TEAMS_LOCK_TIMER"

--- Checks an ammo count.
---@param value any
---@return boolean ok
---@return string want
local function checkCount(value)
    return math.type(value) == "integer", "a whole number"
end

--- Checks the picture: { dict, texture } or { dict = ..., texture = ... }.
---@param value any
---@return boolean ok
---@return string want
local function checkImage(value)
    return Bind.ReadImage(value) ~= nil, "{ dict, texture }"
end

-- Each key: its field, its kind, how it's checked and its default. The picture is
-- two fields, and the team lock timer's text is the UI file's text key
local KEYS <const> = {
    -- The menu at the left
    title = {
        path = LOBBY .. ".main_title",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    footer = {
        path = LOBBY .. ".main_footer",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    menuVisible = {
        path = LOBBY .. ".lm_host_visibility",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = true,
    },
    subtitle = {
        path = LOBBY .. ".sub_title",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    image = { check = checkImage },
    description = {
        path = DETAILS .. ".job_description",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    players = {
        path = DETAILS .. ".playercount_requirement",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    readyVisible = {
        path = LOBBY .. ".ready_up_visible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    readyEnabled = {
        path = LOBBY .. ".ready_up_enabled",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    readyText = {
        path = LOBBY .. ".ready_up_text",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    profileVisible = {
        path = PLAYER .. ".show_gamercard_visible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },

    -- The panel at the right
    sideVisible = {
        path = LOBBY .. ".rm_host_visibility",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    walletVisible = {
        path = LOBBY .. ".currency_visibility",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    ammoVisible = {
        path = LOBBY .. ".ammo_visibility",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    ammoClip = { path = LOBBY .. ".ammo_in_clip", kind = "int", check = checkCount, default = 0 },
    ammoReserve = {
        path = LOBBY .. ".ammo_in_reserve",
        kind = "int",
        check = checkCount,
        default = 0,
    },
    startTimerVisible = {
        path = LOBBY .. ".game_start_timer_visible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = true,
    },
    startTimerEnabled = {
        path = LOBBY .. ".game_start_timer_enabled",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    startTimerText = {
        path = LOBBY .. ".game_start_timer_text",
        kind = "label",
        check = OwnedKeys.CheckText,
        default = Text.GetGameText("GAME_START_TIMER"),
    },
    startTimerTime = {
        path = LOBBY .. ".game_start_timer_time",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    lockTimerVisible = {
        path = LOBBY .. ".teams_lock_timer_visible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = true,
    },
    lockTimerEnabled = {
        path = LOBBY .. ".teams_lock_timer_enabled",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    lockTimerText = {
        check = OwnedKeys.CheckText,
        default = function()
            return Text.GetGameText(LOCK_TIMER_TEXT_KEY)
        end,
    },
    lockTimerTime = {
        path = LOBBY .. ".teams_lock_timer_time",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    teamName = {
        path = LOBBY .. ".team_name",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    teamCount = {
        path = LOBBY .. ".team_member_count",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
    queueVisible = {
        path = LOBBY .. ".nominated_queue_visible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    queueText = {
        path = LOBBY .. ".nominated_queue_text",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = "",
    },
}

-- The keys in the order they're written and printed
local KEY_ORDER <const> = {
    "title",
    "footer",
    "menuVisible",
    "subtitle",
    "image",
    "description",
    "players",
    "readyVisible",
    "readyEnabled",
    "readyText",
    "profileVisible",
    "sideVisible",
    "walletVisible",
    "ammoVisible",
    "ammoClip",
    "ammoReserve",
    "startTimerVisible",
    "startTimerEnabled",
    "startTimerText",
    "startTimerTime",
    "lockTimerVisible",
    "lockTimerEnabled",
    "lockTimerText",
    "lockTimerTime",
    "teamName",
    "teamCount",
    "queueVisible",
    "queueText",
}

---@class Screen
---@field keys NativeLibOwnedKeysInstance The keys resources set.
---@field session table? The open screen: owner, imageWaiting (the picture's
--- dictionary while it loads) and prompts (Ready Up's and the profile's, by name).
---@field gameLockTimerText string? The game's team lock timer text, while ours
--- replaces it.
local Screen = {
    keys = OwnedKeys.New(KEYS, "the mission info screen", table.concat(KEY_ORDER, ", ")),
    session = nil,
    gameLockTimerText = nil,
}
NativeMissionInfo.Screen = Screen

Screen.KEY_ORDER = KEY_ORDER

--- Gets a key as it shows: the one a resource set, or its default.
---@param key string The key.
---@return any value
function Screen.Get(key)
    return Screen.keys:Get(key)
end

--- Writes the team lock timer's text: ours with AddTextEntry, or the game's back.
local function writeLockTimerText()
    local value = Screen.keys.values.lockTimerText
    if value == nil then
        if Screen.gameLockTimerText then
            AddTextEntry(LOCK_TIMER_TEXT_KEY, Screen.gameLockTimerText)
            Screen.gameLockTimerText = nil
        end

        return
    end

    if Screen.gameLockTimerText == nil then
        Screen.gameLockTimerText = GetStringFromHashKey(LOCK_TIMER_TEXT_KEY) or ""
    end

    AddTextEntry(LOCK_TIMER_TEXT_KEY, Text.ToString(value))
end

--- Writes the picture's two fields once its dictionary has loaded, empty until
--- then.
local function writeImage()
    local dict, texture = Bind.ReadImage(Screen.Get("image"))
    local ready = dict ~= nil and Bind.IsDictReady(dict)
    local loading = nil
    if dict and not ready then
        if Bind.DoesDictExist(dict) then
            loading = dict
        else
            Util.Warn(("Texture dictionary '%s' does not exist, so the mission picture stays blank."):format(dict))
        end
    end

    Screen.session.imageWaiting = loading
    Bind.Set(LOBBY .. ".details_photo_dictionary", "raw", ready and dict or "")
    Bind.Set(LOBBY .. ".details_photo_image", "raw", ready and texture or "")
end

--- Sets the prompts' texts: Ready Up's from readyText, the profile's the game's.
local function writePromptTexts()
    local prompts = Screen.session and Screen.session.prompts
    if not prompts then return end

    Prompts.SetText(prompts.readyUp, Screen.Get("readyText"))
    Prompts.SetText(prompts.profile, Text.GetGameText(PROFILE_TEXT))
end

--- Writes one key to its field, as it shows. The fields are only there while the
--- screen is open, except for the team lock timer's text.
---@param key string The key.
local function write(key)
    if key == "lockTimerText" then
        writeLockTimerText()
        return
    end

    if not Screen.session then return end

    if key == "image" then
        writeImage()
        return
    end

    if key == "readyText" then
        writePromptTexts()
    end

    local definition = KEYS[key]
    local value = Screen.Get(key)
    if definition.kind == "raw" then
        value = Text.ToString(value)
    elseif definition.kind == "label" then
        -- The game writes this text's key as a string, so ours goes the same way
        local label = Bind.GetLabel(value)
        if math.type(label) == "integer" then
            label = Bind.GetLabel(Text.ToString(value))
        end

        Bind.Set(definition.path, "raw", label)
        return
    end

    Bind.Set(definition.path, definition.kind, value)
end

--- Writes every key, as they show.
local function writeAll()
    for _, key in ipairs(KEY_ORDER) do
        write(key)
    end
end

--- Removes the screen's containers, as the game's script does once it closed.
local function removeContainers()
    for _, container in ipairs(CONTAINERS) do
        Bind.Remove(container)
    end
end

--- Sets one key, checking it, and writes it at once when the screen is open.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Screen.Set(key, value, resource)
    return Screens.SetKey(Screen.keys, "A mission info key was set:", key, value, resource, write)
end

--- Gives back every key a resource set.
---@param resource string The resource.
function Screen.Forget(resource)
    Screens.ForgetKeys(Screen.keys, resource, write)
end

-- ===================================================================
-- Opening & Closing
-- ===================================================================

--- Sends an event to the resource that opened the screen.
---@param owner string The resource.
---@param name string The event: "opened", "closed", "readyUp" or "profile".
---@param event table? The event's fields.
local function send(owner, name, event)
    Consumers.Call(owner, { call = "event", name = name, event = event or {} })
end

--- Answers one of the screen's events: its prompts.
---@param event table As NativeLib.UiEvents reads it.
local function handle(event)
    local name = PROMPT_EVENTS[event.hash]
    Util.Trace("The mission info screen sent an event:", {
        { "Event", Util.ToHex(event.event) },
        { "Hash", Util.ToHex(event.hash) },
    })
    if name and Screen.session then
        send(Screen.session.owner, name)
    end
end

--- Makes the two prompts, press prompts in the prompt group. They start hidden.
---@param session table The open screen.
local function createPrompts(session)
    session.prompts = {
        readyUp = Prompts.Create(Config.readyControl, Screen.Get("readyText"), {
            press = true,
            visible = false,
        }),
        profile = Prompts.Create(Config.profileControl, Text.GetGameText(PROFILE_TEXT), {
            press = true,
            visible = false,
        }),
    }

    for _, prompt in pairs(session.prompts) do
        UiPrompt.SetGroup(prompt, PROMPT_GROUP, 0)
    end
end

--- Removes the prompts.
---@param session table The screen.
local function deletePrompts(session)
    for _, prompt in pairs(session.prompts or {}) do
        Prompts.Delete(prompt)
    end

    session.prompts = nil
end

--- Checks whether a prompt's control was just pressed.
---@param control string The control's name.
---@return boolean
local function isPressed(control)
    local hash = Util.GetHash(control)
    return Util.IsTrue(IsControlJustPressed(0, hash)) or Util.IsTrue(IsDisabledControlJustPressed(0, hash))
end

--- Shows the prompts this frame, as their keys say, with the mission's name over
--- them, and sends a press of one that shows to the screen's owner.
---@param session table The open screen.
local function runPrompts(session)
    local prompts = session.prompts
    if not prompts then return end

    local ready = Screen.Get("readyVisible") == true
    local readyEnabled = Screen.Get("readyEnabled") == true
    local profile = Screen.Get("profileVisible") == true
    UiPrompt.SetVisible(prompts.readyUp, ready)
    UiPrompt.SetEnabled(prompts.readyUp, readyEnabled)
    UiPrompt.SetVisible(prompts.profile, profile)
    if not ready and not profile then return end

    UiPrompt.SetActiveGroupThisFrame(PROMPT_GROUP, Text.CreateVarString(Text.ToString(Screen.Get("title"))))
    local pressed = nil
    if ready and readyEnabled and isPressed(Config.readyControl) then
        pressed = "readyUp"
    elseif profile and isPressed(Config.profileControl) then
        pressed = "profile"
    end

    if pressed then
        Util.Trace("A mission info prompt was pressed:", { { "Event", pressed } })
        send(session.owner, pressed)
    end
end

--- Runs a frame of the open screen: writes the picture once its dictionary has
--- loaded, draws the prompts and closes on Back.
---@return string? reason "back" to close.
local function runFrame()
    local session = Screen.session
    if session.imageWaiting and Bind.IsDictReady(session.imageWaiting) then
        writeImage()
    end

    runPrompts(session)
    if Screen.session ~= session then return nil end

    if not Config.closeOnBack then return nil end

    local back = Util.GetHash(BACK)
    if Util.IsTrue(IsControlJustReleased(0, back)) or Util.IsTrue(IsDisabledControlJustReleased(0, back)) then
        return "back"
    end
    return nil
end

-- The screen stays open through the pause menu, which stops the app but keeps it
-- active: the game runs it again after, on the containers we keep
local appSession = AppSession.Create({
    name = "mission info",
    app = APP,
    channel = CHANNEL,
    onEvent = handle,
    onFrame = runFrame,
    onFinish = function(reason, interrupt)
        local session = Screen.session
        Screen.session = nil
        deletePrompts(session)
        removeContainers()
        Util.Trace("The mission info screen closed:", {
            { "Owner", session.owner },
            { "Reason", reason },
            { "Interrupt", interrupt or "none" },
        })
        send(session.owner, "closed", { reason = reason, interrupt = interrupt })
    end,
})

--- Opens the screen with the keys as they are. Only a thread can call it: it
--- waits for the picture and for the game to launch the app.
---@param owner string The resource that opens it.
---@param options table? interrupts over the resource's, or false for none.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "busy" or an
--- interrupt's reason.
function Screen.Open(owner, options)
    options = type(options) == "table" and options or {}
    if Screen.session then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end
    if App.IsRunning(APP) or not App.CanLaunch(APP, ENTRY) then return false, "busy" end

    -- Wait for the picture, as the game's script does before it writes it
    local dict = Bind.ReadImage(Screen.Get("image"))
    if dict then
        Bind.WaitForDicts({ [dict] = true }, Config.imageWaitMs)
    end

    if Screen.session then return false, "open" end

    -- Write the screen, then launch it
    Screen.session = { owner = owner }
    writeAll()
    if not App.Launch(APP, ENTRY) then
        Screen.session = nil
        removeContainers()
        return false, "busy"
    end

    createPrompts(Screen.session)
    appSession:Begin(enabled)
    Util.Trace("The mission info screen opened:", { { "Owner", owner } })
    send(owner, "opened")
    return true
end

--- Closes the screen, with its close animation.
---@param reason string? Why: "script" by default.
---@return boolean closing False when it isn't open.
function Screen.Close(reason)
    return appSession:Close(reason)
end

--- Checks whether the screen is open.
---@return boolean open
---@return string? owner The resource that opened it.
function Screen.IsOpen()
    local session = Screen.session
    if not session then return false end
    return true, session.owner
end

--- Closes the screen at once, as when the resource stops and no frame follows. The
--- app closes even when this copy of the resource didn't open it.
function Screen.CloseNow()
    appSession:CloseNow()
end

--- Takes everything back when this resource stops: closes the screen and gives the
--- game its team lock timer text back.
function Screen.Release()
    Screen.CloseNow()
    Screen.keys:Clear()

    writeLockTimerText()
end

-- The texts follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    writeAll()
end)
