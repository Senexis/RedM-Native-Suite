-- The wanted display: the law messages at the top right of the screen, the bounty
-- hunter warning at the bottom center and the bounty line under the cash. The
-- HUD reads the messages and the warning from one datastore container, "wanted",
-- and the bounty line from "BountyCash". The messages share one spot: each slides
-- in when it shows and out when it hides, so the next one replaces it. Each
-- property is a key of a handle: message1 to message3, warning and bounty. The
-- last resource to set a key wins; when it stops, the key goes back to its default

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys

-- The container the HUD reads, and each message's container in it
local ROOT <const> = "wanted"
local MESSAGE_PATHS <const> = {
    message1 = ROOT .. ".firstMessage",
    message2 = ROOT .. ".secondMessage",
    message3 = ROOT .. ".thirdMessage",
}

-- The container of every handle's fields
local HANDLE_PATHS <const> = {
    message1 = MESSAGE_PATHS.message1,
    message2 = MESSAGE_PATHS.message2,
    message3 = MESSAGE_PATHS.message3,
    warning = ROOT,
    bounty = "BountyCash",
}

-- The title's colors, as the game numbers them
local COLORS <const> = {
    white = 0,
    red = 1,
    darkRed = 2,
}

-- How many lines a message has, of which one shows at a time
local LINE_COUNT <const> = 4

-- The warning's texts are fixed text keys with no field to bind, so we replace
-- them with AddTextEntry, and give the game's back when they're cleared or their
-- resource stops. The warning keeps the texts it first showed until the player
-- rejoins: a text set before it first shows is the one shown
local WARNING_TEXT_KEYS <const> = {
    title = "LAW_UI_HUNTED",
    text = "LAW_UI_BOUNTY_HUNTERS",
}

--- Checks the title's color.
---@param value any
---@return boolean ok
---@return string want
local function checkColor(value)
    return COLORS[value] ~= nil, '"white", "red" or "darkRed"'
end

--- Checks which line shows.
---@param value any
---@return boolean ok
---@return string want
local function checkLine(value)
    return math.type(value) == "integer" and value >= 1 and value <= LINE_COUNT, "a whole number from 1 to 4"
end

--- Gets the title the game shows by default: WANTED, in the player's gender as
--- the game's scripts pick it.
---@return table text
local function getDefaultTitle()
    if IsPedMale(PlayerPedId()) then return Text.GetGameText("LAW_UI_WANTED_M") end
    return Text.GetGameText("LAW_UI_WANTED_F")
end

-- Each message key: its field in the message's container, its kind, how it's
-- checked and its default (a function for one read when it's written)
local MESSAGE_KEYS <const> = {
    visible = {
        field = "showMessage",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    title = {
        field = "upperText",
        kind = "raw",
        check = OwnedKeys.CheckText,
        default = getDefaultTitle,
    },
    color = { field = "upperTextStyle", kind = "int", check = checkColor, default = "white" },
    line1 = { field = "lowerRawText0", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    line2 = { field = "lowerRawText1", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    line3 = { field = "lowerRawText2", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    line4 = { field = "lowerRawText3", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    line = { field = "switchLowerTextToIndex", kind = "int", check = checkLine, default = 1 },
    knownPulse = {
        field = "showKnownPulse",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    unknownPulse = {
        field = "showUnknownPulse",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    shortCooldown = {
        field = "showShortWantedCooldown",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    longCooldown = {
        field = "showLongWantedCooldown",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
}

-- Each warning key; the texts aren't fields but the UI file's text keys
local WARNING_KEYS <const> = {
    visible = {
        field = "showBountyHunterMessage",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    title = {
        check = OwnedKeys.CheckText,
        default = function()
            return Text.GetGameText(WARNING_TEXT_KEYS.title)
        end,
    },
    text = {
        check = OwnedKeys.CheckText,
        default = function()
            return Text.GetGameText(WARNING_TEXT_KEYS.text)
        end,
    },
}

-- Each bounty line key: State shows the ink and the text when it isn't 0, Text is
-- the red line
local BOUNTY_KEYS <const> = {
    visible = {
        field = "State",
        kind = "int",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    text = { field = "Text", kind = "raw", check = OwnedKeys.CheckText, default = "" },
}

-- The key names, for the problem texts
local MESSAGE_KEY_NAMES <const> = "visible, title, color, line1-line4, line, knownPulse, unknownPulse, shortCooldown and longCooldown"
local WARNING_KEY_NAMES <const> = "visible, title and text"
local BOUNTY_KEY_NAMES <const> = "visible and text"

---@class Display
---@field keys table<string, NativeLibOwnedKeysInstance> The keys resources set, by
--- handle.
---@field gameTexts table<string, string> The game's warning texts we replaced, by
--- text key.
---@field warningShown boolean Whether the warning has shown since this resource
--- started, after which its texts don't change on screen.
local Display = {
    keys = {
        message1 = OwnedKeys.New(MESSAGE_KEYS, "message1", MESSAGE_KEY_NAMES),
        message2 = OwnedKeys.New(MESSAGE_KEYS, "message2", MESSAGE_KEY_NAMES),
        message3 = OwnedKeys.New(MESSAGE_KEYS, "message3", MESSAGE_KEY_NAMES),
        warning = OwnedKeys.New(WARNING_KEYS, "warning", WARNING_KEY_NAMES),
        bounty = OwnedKeys.New(BOUNTY_KEYS, "bounty", BOUNTY_KEY_NAMES),
    },
    gameTexts = {},
    warningShown = false,
}
NativeWanted.Display = Display

--- Checks whether a handle is one of the display's.
---@param handle any
---@return boolean
function Display.IsHandle(handle)
    return Display.keys[handle] ~= nil
end

--- Gets a key as it shows: the one a resource set, or its default.
---@param handle string The handle.
---@param key string The key.
---@return any value
function Display.Get(handle, key)
    local keys = Display.keys[handle]
    if not keys then return nil end
    return keys:Get(key)
end

--- Writes one warning text: ours with AddTextEntry, or the game's back.
---@param key string "title" or "text".
local function writeWarningText(key)
    local textKey = WARNING_TEXT_KEYS[key]
    local value = Display.keys.warning.values[key]
    if Display.warningShown then
        Util.DebugWarn(nil, "The bounty hunter warning has already shown, so it keeps the texts it showed until the player rejoins:", {
            { "Key", key },
            { "Text key", textKey },
            { "New text", value == nil and "the game's" or Text.ToString(value) },
        }, "warningTextLocked:" .. key)
    end

    if value == nil then
        if Display.gameTexts[textKey] then
            AddTextEntry(textKey, Display.gameTexts[textKey])
            Display.gameTexts[textKey] = nil
        end

        return
    end

    if Display.gameTexts[textKey] == nil then
        Display.gameTexts[textKey] = GetStringFromHashKey(textKey) or ""
    end

    AddTextEntry(textKey, Text.ToString(value))
end

--- Writes one key to its field, as it shows.
---@param handle string The handle.
---@param key string The key.
local function write(handle, key)
    if handle == "warning" and WARNING_TEXT_KEYS[key] then
        writeWarningText(key)
        return
    end

    local definition = Display.keys[handle].definitions[key]
    local path = HANDLE_PATHS[handle] .. "." .. definition.field
    local value = Display.Get(handle, key)
    if handle == "bounty" and key == "visible" then
        value = value and 1 or 0
    elseif key == "color" then
        value = COLORS[value]
    elseif key == "line" then
        value = value - 1
    elseif definition.kind == "raw" then
        value = Text.ToString(value)
    end

    if handle == "warning" and key == "visible" and value then
        Display.warningShown = true
    end

    Bind.Set(path, definition.kind, value)
end

--- Writes every key of every handle, as they show.
local function writeAll()
    for handle, keys in pairs(Display.keys) do
        for key in pairs(keys.definitions) do
            write(handle, key)
        end
    end
end

--- Sets one of a handle's keys, checking it, and writes it at once.
---@param handle string The handle: "message1" to "message3", "warning" or
--- "bounty".
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Display.Set(handle, key, value, resource)
    local keys = Display.keys[handle]
    if not keys then
        return false, ('%q isn\'t a handle of the display: "message1" to "message3", "warning" or "bounty"'):format(tostring(handle))
    end

    local ok, problem = keys:Set(key, value, resource)
    if not ok then return false, problem end

    write(handle, key)
    Util.Trace("A wanted display key was set:", {
        { "Handle", handle },
        { "Key", key },
        { "Value", value == nil and "default" or Text.ToString(value) },
        { "Resource", resource },
    })
    return true
end

--- Plays a message's warning flash with the Wanted_Spotted sound. The HUD reads
--- the field once a frame, so it goes back to false a frame later, not at once.
---@param handle string "message1" to "message3".
---@return boolean ok False for a handle that isn't a message.
function Display.Flash(handle)
    local path = MESSAGE_PATHS[handle]
    if not path then return false end

    local field = path .. ".showWarningAnimation"
    Bind.ForceSet(field, "bool", true)
    CreateThread(function()
        Wait(0)
        Bind.ForceSet(field, "bool", false)
    end)
    return true
end

--- Writes every key's default, so the HUD has the container from the start with
--- nothing on screen.
function Display.Start()
    writeAll()
end

--- Gives back every key a resource set.
---@param resource string The resource.
function Display.Forget(resource)
    for handle, keys in pairs(Display.keys) do
        for _, key in ipairs(keys:Forget(resource)) do
            write(handle, key)
        end
    end
end

--- Takes everything off the screen and gives the game its warning texts back, when
--- this resource stops. The container stays: the messages slide out as their
--- fields turn false.
function Display.Release()
    for _, keys in pairs(Display.keys) do
        keys:Clear()
    end

    writeAll()
end

-- The texts follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    writeAll()
end)
