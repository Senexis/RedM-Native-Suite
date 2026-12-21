-- The camera display: the camera roll line (such as 12 / 30) and four photo
-- mode lines the HUD shows while the player holds a camera. The HUD (hud/hud,
-- SP_PlayerCamera_UI) reads them from the playerCamera datastore container and
-- shows them in the slots HUD_CTX_PLAYER_CAMERA_MODE turns on. The last resource
-- to set a key wins; when it stops, the key goes back to its default

local Util <const> = NativeLib.Util
local Screens <const> = NativeLib.Screens
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys
local Config <const> = NativeCamera.Config

-- The container the HUD reads
local ROOT <const> = "playerCamera"

-- What the game writes for a line with nothing on it
local BLANK <const> = " "

-- Each key: its field (none for visible, which is the HUD context), how it's
-- checked and its default
local KEYS <const> = {
    visible = { check = OwnedKeys.CheckBoolean, default = false },
    roll = { field = "cameraRollCapacityLabel", check = OwnedKeys.CheckText, default = "" },
    label1 = { field = "photoModeLabel0", check = OwnedKeys.CheckText, default = "" },
    label2 = { field = "photoModeLabel1", check = OwnedKeys.CheckText, default = "" },
    label3 = { field = "photoModeLabel2", check = OwnedKeys.CheckText, default = "" },
    label4 = { field = "photoModeLabel3", check = OwnedKeys.CheckText, default = "" },
}

-- The key names, for the problem texts
local KEY_NAMES <const> = "visible, roll and label1-label4"

---@class Display
---@field keys NativeLibOwnedKeysInstance The keys resources set.
---@field context integer? The HUD context we turned on, or nil for none.
local Display = {
    keys = OwnedKeys.New(KEYS, "the display", KEY_NAMES),
    context = nil,
}
NativeCamera.Display = Display

--- Gets a key as it shows: the one a resource set, or its default.
---@param key string The key.
---@return any value
function Display.Get(key)
    return Display.keys:Get(key)
end

--- Turns the HUD context on or off, as visible says. A changed context turns the
--- old one off first.
local function writeContext()
    local wanted = nil
    if Display.Get("visible") and Config.hudContext then
        wanted = Util.GetHash(Config.hudContext)
    end

    if Display.context == wanted then return end

    if Display.context then
        DisableHudContext(Display.context)
    end

    if wanted then
        EnableHudContext(wanted)
    end

    Display.context = wanted
end

--- Writes one key: its field, or the HUD context for visible.
---@param key string The key.
local function write(key)
    local definition = KEYS[key]
    if not definition.field then
        writeContext()
        return
    end

    -- An empty line is written as the game writes it, a space
    local text = Text.ToString(Display.Get(key))
    Bind.Set(ROOT .. "." .. definition.field, "raw", text ~= "" and text or BLANK)
end

--- Writes every key, as they show.
local function writeAll()
    for key in pairs(KEYS) do
        write(key)
    end
end

--- Sets one of the display's keys, checking it, and writes it at once.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Display.Set(key, value, resource)
    return Screens.SetKey(Display.keys, "A camera display key was set:", key, value, resource, write)
end

--- Writes every key's default, so the HUD has the container from the start with
--- nothing on screen.
function Display.Start()
    Bind.GetContainer(ROOT)
    writeAll()
end

--- Gives back every key a resource set.
---@param resource string The resource.
function Display.Forget(resource)
    Screens.ForgetKeys(Display.keys, resource, write)
end

--- Takes the display off the screen and removes the container, when this resource
--- stops.
function Display.Release()
    Display.keys:Clear()
    writeContext()
    Bind.Remove(ROOT)
end

-- The texts follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    writeAll()
end)
