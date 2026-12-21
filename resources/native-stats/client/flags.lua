-- The pause menu's flags: bools at the datastore's root that show or enable pause
-- menu and player menu items (photo mode, saving, replaying and abandoning
-- missions, the mission checklists). The game's pause_menu script adds them when
-- the pause menu opens and removes them when it closes, so a flag a resource sets
-- is written again while the pause menu runs and once after it closed

local Util <const> = NativeLib.Util
local Databinding <const> = NativeLib.Natives.Databinding
local App <const> = NativeLib.App
local Watches <const> = NativeLib.Watches

---@class Flags
local Flags = {}
NativeStats.Flags = Flags

-- Each flag's name in the API and in the datastore
Flags.NAMES = {
    photoMode = "bEnablePauseMenuPhotoMode",
    photoModeVisible = "bPauseMenuPhotoModeVisible",
    save = "AllowedToSave",
    replay = "bAllowedToReplay",
    abandon = "bAllowedtoAbandon",
    storyReplay = "bPauseMenuAllowedToReplay",
    checklist = "bDisplayMissionChallengeChecklist",
    checklistToggle = "bAllowChecklistToggle",
    hubStar = "hub_new_star_visible",
    progressStar = "progress_new_star_visible",
}

-- The container of the flags not at the datastore's root, by API name
local STAR_ROOT <const> = "pause_menu_root"
Flags.CONTAINERS = {
    hubStar = STAR_ROOT,
    progressStar = STAR_ROOT,
}

-- The value that gives a flag back to the game
Flags.UNSET = "unset"

-- The game's pause menu, whose script adds and removes the flags
local PAUSE_APP <const> = "pause_menu"

-- How often the flags are written again while the pause menu runs, after its
-- script added them with its own values
local REWRITE_MS <const> = 500

-- The flags set, by API name: { value, resource }
local flags = {}

-- What each flag last wrote, by datastore name
local written = {}

-- Whether the pause menu ran at the last check, and when the flags were last
-- written while it ran
local pauseOpen = false
local rewrittenAt = 0

--- Writes one flag, at the datastore's root or in its container.
---@param key string API name.
---@param value boolean
local function writeFlag(key, value)
    local container = Flags.CONTAINERS[key]
    if container then
        Databinding.AddDataBool(Databinding.AddDataContainerFromPath("", container), Flags.NAMES[key], value)
    else
        Databinding.AddDataBoolFromPath("", Flags.NAMES[key], value)
    end
end

--- Writes the flags that are set. Writing what is already there does nothing
--- unless force is set.
---@param force boolean? Writes every flag.
local function write(force)
    for key, flag in pairs(flags) do
        local name = Flags.NAMES[key]
        if force or written[name] ~= flag.value then
            writeFlag(key, flag.value)
            written[name] = flag.value
        end
    end
end

--- Forgets a flag; a flag in a container no game script writes is hidden.
---@param key string API name.
local function release(key)
    flags[key] = nil
    written[Flags.NAMES[key]] = nil
    if Flags.CONTAINERS[key] then
        writeFlag(key, false)
    end
end

--- Sets flags for a resource, or gives them back to the game with Flags.UNSET.
--- Unknown keys and values other than booleans are skipped with a warning.
---@param resource string The resource that sets them.
---@param patch table API name -> true, false or Flags.UNSET.
---@return boolean ok False when a key or value was skipped.
function Flags.Set(resource, patch)
    if type(patch) ~= "table" then return false end

    local ok = true
    for key, value in pairs(patch) do
        if not Flags.NAMES[key] or (type(value) ~= "boolean" and value ~= Flags.UNSET) then
            Util.Warn("A pause menu flag isn't one there is, or its value isn't a boolean, so it is skipped:", {
                { "Resource", resource },
                { "Flag", tostring(key) },
                { "Value", tostring(value) },
            })
            ok = false
        elseif value == Flags.UNSET then
            release(key)
        else
            flags[key] = { value = value, resource = resource }
        end
    end

    write(false)
    Watches.Start()
    return ok
end

--- Gets the flags that are set.
---@return table<string, boolean> flags By API name.
function Flags.Get()
    local result = {}
    for key, flag in pairs(flags) do
        result[key] = flag.value
    end

    return result
end

--- Gives a stopped resource's flags back to the game.
---@param resource string
---@return integer count How many were given back.
function Flags.RemoveOf(resource)
    local count = 0
    for key, flag in pairs(flags) do
        if flag.resource == resource then
            release(key)
            count = count + 1
        end
    end

    return count
end

-- While a flag is set, write them again over the pause menu script's values
Watches.Add("stats pause flags", function()
    return next(flags) ~= nil
end, function()
    local open = App.IsRunning(PAUSE_APP)
    if open and (not pauseOpen or GetGameTimer() - rewrittenAt >= REWRITE_MS) then
        rewrittenAt = GetGameTimer()
        write(true)
    elseif not open and pauseOpen then
        write(true)
    end

    pauseOpen = open
end)
