-- The bait counter: the HUD's top right line while fishing, with the bait or
-- lure, how many are left and an icon. The game's UI reads it from the Fishing
-- container (hud/fishing_bait_counter): BaitCounter.isVisible, LureName,
-- LureCount and LureTexture (an ammo_types texture). The last resource to set a
-- key wins; when it stops, the key goes back to its default. Showing writes the
-- fields, then enables the fishing HUD context, as fishing_core does. The same
-- LureTexture is the fishing wheel's tackle icon, which native-quickselect writes

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys
local Screens <const> = NativeLib.Screens
local Config <const> = NativeHud.Config

-- The container the counter reads
local ROOT <const> = "Fishing"

--- Checks a text key: a string, a number or a text value.
---@param value any
---@return boolean ok
---@return string want
local function checkText(value)
    if type(value) == "table" and type(value.gameText) == "string" then return true, "" end
    return Text.IsText(value), "a string, a number or a text"
end

--- Checks an icon key: a texture's name or hash.
---@param value any
---@return boolean ok
---@return string want
local function checkIcon(value)
    return type(value) == "string" or math.type(value) == "integer", "a texture name of the ammo_types dictionary"
end

-- Each key's field, kind, check and default. The defaults match the game's
-- long_update script, but for the icon: the fishing script writes a bobber
local KEYS <const> = {
    visible = {
        field = "BaitCounter.isVisible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = true,
    },
    name = { field = "LureName", kind = "raw", check = checkText, default = "" },
    count = { field = "LureCount", kind = "raw", check = checkText, default = "" },
    icon = {
        field = "LureTexture",
        kind = "hash",
        check = checkIcon,
        default = "FISHING_TYPE_BOBBER",
    },
}

-- The key names, for the problem texts
local KEY_NAMES <const> = "visible, name, count and icon"

---@class Bait
---@field keys NativeLibOwnedKeysInstance The keys resources set.
---@field shownBy string? The resource that showed the counter; nil while hidden.
---@field context integer? The HUD context we enabled, while the counter shows.
local Bait = {
    keys = OwnedKeys.New(KEYS, "the bait counter", KEY_NAMES),
    shownBy = nil,
    context = nil,
}
NativeHud.Bait = Bait

-- The string a text key shows, as the HUD's parts get it
local getText <const> = NativeHud.Render.GetText

--- Gets a key as it shows: the one a resource set, or its default.
---@param key string The key.
---@return any value
function Bait.Get(key)
    return Bait.keys:Get(key)
end

--- Writes one key to its field, as it shows.
---@param key string The key.
local function write(key)
    local definition = KEYS[key]
    local path = ROOT .. "." .. definition.field
    local value = Bait.Get(key)
    if definition.kind == "raw" then
        Bind.Set(path, "raw", getText(value))
    else
        Bind.Set(path, definition.kind, value)
    end
end

--- Writes every key, as it shows.
local function writeAll()
    for key in pairs(KEYS) do
        write(key)
    end
end

--- Sets one of the counter's keys, checking it, and writes it at once while the
--- counter shows.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Bait.Set(key, value, resource)
    local ok, problem = Bait.keys:Set(key, value, resource)
    if not ok then return false, problem end

    if Bait.shownBy then
        write(key)
    end

    Util.Trace("A bait counter key was set:", {
        { "Key", key },
        { "Value", value == nil and "default" or tostring(getText(value)) },
        { "Resource", resource },
    })
    return true
end

--- Shows the counter: writes its fields, then enables the HUD context. It stays
--- until a resource hides it, or the resource that showed it stops.
---@param resource string The resource that shows it.
function Bait.Show(resource)
    Bait.shownBy = resource
    writeAll()
    if Bait.context or not Config.baitHudContext then return end

    Bait.context = Util.GetHash(Config.baitHudContext)
    EnableHudContext(Bait.context)
end

--- Hides the counter by disabling the HUD context. Its fields stay as they are.
function Bait.Hide()
    Bait.shownBy = nil
    if not Bait.context then return end

    DisableHudContext(Bait.context)
    Bait.context = nil
end

--- Checks whether a resource asked for the counter to show.
---@return boolean
function Bait.IsShown()
    return Bait.shownBy ~= nil
end

--- Gives back every key a resource set, and hides the counter when it showed it.
---@param resource string The resource.
function Bait.Forget(resource)
    Screens.ForgetKeys(Bait.keys, resource, Bait.shownBy and write)

    if Bait.shownBy == resource then
        Bait.Hide()
    end
end

-- The texts follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    if Bait.shownBy then
        writeAll()
    end
end)
