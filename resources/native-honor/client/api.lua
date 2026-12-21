-- Native Honor API, loaded in any resource with:
--     client_script "@native-honor/client/api.lua"
-- It defines the global NativeHonor in that resource. Every call goes to the
-- native-honor resource, which keeps the one bar on screen

if NativeHonor and NativeHonor.__api then return end

-- The core resource we talk to
local CORE <const> = "native-honor"

NativeHonor = { __api = true }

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

        error(("[NativeHonor] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeHonor",
    namespace = NativeHonor,
})
local getCore <const> = helpers.GetCore

--- Sets the level the bar shows, and shows the bar for 4 seconds when it
--- changed. Clearing the level or setting the one it has shows nothing.
---@param level integer? 1 (worst) to 16 (best), or nil for the default, 9.
---@param options table? `show` (false doesn't show the bar) and `showMs` (how
--- long it shows, 4000 by default).
---@return boolean ok False for a level that isn't a whole number from 1 to 16.
function NativeHonor.SetLevel(level, options)
    return getCore():SetLevel(level, options)
end

--- Gets the level the bar shows.
---@return integer? level Nil while no resource set one.
function NativeHonor.GetLevel()
    return getCore():GetLevel()
end

--- Sets the bar's one key, level, in every form the suite's handles take:
--- Set("level", 9), Set({ level = 9 }) and SetLevel(9) do the same.
---@param key string|table "level", or a table of key -> new value.
---@param value any The new value, or the options when key is a table.
---@param options table? As NativeHonor.SetLevel takes.
---@return boolean ok False for an unknown key or a level outside 1-16.
function NativeHonor.Set(key, value, options)
    if type(key) == "table" then
        if key.level == nil and next(key) ~= nil then return false end
        return NativeHonor.SetLevel(key.level, value)
    end

    if key ~= "level" then return false end
    return NativeHonor.SetLevel(value, options)
end

--- Sets several keys at once, as NativeHonor.Set(table) does.
---@param patch table Key -> new value.
---@param options table? As NativeHonor.SetLevel takes.
---@return boolean ok False for an unknown key or a level outside 1-16.
function NativeHonor.Update(patch, options)
    return NativeHonor.Set(type(patch) == "table" and patch or {}, options)
end

--- Gets one key, as NativeHonor.Get<Key>() does.
---@param key string "level".
---@return any value The key's value; nil for an unknown key.
function NativeHonor.Get(key)
    if key == "level" then return NativeHonor.GetLevel() end
    return nil
end

--- Turns a value in a range into a level: the range is cut into 16 equal parts,
--- values outside it count as its ends, and the middle of the range is level 9.
--- A range with max at or below min gives 9.
---@param value number The value, such as the player's honor points.
---@param min number The worst honor.
---@param max number The best honor.
---@return integer level 1-16.
function NativeHonor.GetLevelFor(value, min, max)
    if max <= min then return 9 end

    local fraction = (math.min(math.max(value, min), max) - min) / (max - min)
    return math.min(16, math.floor(fraction * 16) + 1)
end

--- Shows the bar, for a time or until NativeHonor.Hide.
---@param durationMs integer? How long it shows; nil until this resource hides it.
function NativeHonor.Show(durationMs)
    getCore():Show(durationMs)
end

--- Hides the bar this resource showed. Another resource's shows stay.
---@return boolean hid Whether this resource had a show on.
function NativeHonor.Hide()
    return getCore():Hide()
end

--- Checks whether the bar is up, for any resource.
---@return boolean shown Whether the bar is up.
function NativeHonor.IsShown()
    return getCore():IsShown()
end
