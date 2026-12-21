-- The honor bar: the level it shows, who set it, and each resource's shows. The
-- level is one int in the game's datastore (RPGStatusIcons.HonorIcon.State),
-- which places the icon on the bar and picks its texture and color. The bar is
-- up while the HUD context is enabled: while any resource holds it or a timed
-- show hasn't ended

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Config <const> = NativeHonor.Config

-- The datastore field every part of the bar reads
local STATE_PATH <const> = "RPGStatusIcons.HonorIcon.State"

-- The game's levels: 1 is the worst honor and 16 the best
local MIN_LEVEL <const> = 1
local MAX_LEVEL <const> = 16

-- The level the bar shows while no resource set one: the middle, the first good
-- level, where GetLevelFor puts the middle of a range
local DEFAULT_LEVEL <const> = 9

-- What the game's own scripts start the field at, written back when this resource
-- stops
local GAME_LEVEL <const> = 0

-- How long the bar shows when the level changes, as the game shows it, unless the
-- change says otherwise with showMs
local SHOW_MS <const> = 4000

---@class Honor
---@field level integer? The level a resource set; nil when none did, and the bar
--- shows the default level.
---@field owner string? The resource that set the level.
---@field holds table<string, boolean> The resources holding the bar up until they
--- hide it.
---@field showUntil table<string, integer> When each resource's timed show ends, in
--- game timer ms.
---@field shown boolean Whether the HUD context is enabled.
---@field waiting boolean Whether a thread waits for the timed shows to end.
local Honor = {
    level = nil,
    owner = nil,
    holds = {},
    showUntil = {},
    shown = false,
    waiting = false,
}
NativeHonor.Honor = Honor

--- Checks whether a level is one of the game's.
---@param level any
---@return boolean
function Honor.IsLevel(level)
    return math.type(level) == "integer" and level >= MIN_LEVEL and level <= MAX_LEVEL
end

--- Gets when the last timed show ends.
---@return integer? endsAt Nil when no timed show is on.
local function getLastEnd()
    local last = nil
    for _, endsAt in pairs(Honor.showUntil) do
        if not last or endsAt > last then
            last = endsAt
        end
    end

    return last
end

--- Enables or disables the HUD context to match the shows, and waits for the timed
--- ones to end.
function Honor.Refresh()
    local now = GetGameTimer()
    for resource, endsAt in pairs(Honor.showUntil) do
        if endsAt <= now then
            Honor.showUntil[resource] = nil
        end
    end

    local shown = next(Honor.holds) ~= nil or next(Honor.showUntil) ~= nil
    if shown ~= Honor.shown then
        Honor.shown = shown
        if shown then
            EnableHudContext(Util.GetHash(Config.hudContext))
        else
            DisableHudContext(Util.GetHash(Config.hudContext))
        end
    end

    if Honor.waiting or not next(Honor.showUntil) then return end

    Honor.waiting = true
    CreateThread(function()
        local endsAt = getLastEnd()
        while endsAt and endsAt > GetGameTimer() do
            Wait(endsAt - GetGameTimer())
            endsAt = getLastEnd()
        end

        Honor.waiting = false
        Honor.Refresh()
    end)
end

--- Writes the level to the datastore field: the one a resource set, else the
--- default.
local function writeLevel()
    Bind.Set(STATE_PATH, "int", Honor.level or DEFAULT_LEVEL)
end

--- Writes the default level when the resource starts, without showing the bar, so
--- the bar shows it the first time it comes up.
function Honor.Start()
    writeLevel()
end

--- Shows the bar for a resource: for a time, or until that resource hides it.
---@param resource string The resource.
---@param durationMs integer? How long; nil holds the bar up.
function Honor.Show(resource, durationMs)
    if durationMs == nil then
        Honor.holds[resource] = true
    else
        local endsAt = GetGameTimer() + math.max(0, math.floor(durationMs))
        Honor.showUntil[resource] = math.max(Honor.showUntil[resource] or 0, endsAt)
    end

    Honor.Refresh()
end

--- Drops a resource's shows. Other resources' shows stay.
---@param resource string The resource.
---@return boolean hid Whether the resource had a show on.
function Honor.Hide(resource)
    local had = Honor.holds[resource] ~= nil or Honor.showUntil[resource] ~= nil
    Honor.holds[resource] = nil
    Honor.showUntil[resource] = nil
    Honor.Refresh()
    return had
end

--- Sets the level, and shows the bar for a time when it changed.
---@param resource string The resource setting it.
---@param level integer? 1-16, or nil to give the bar back its default level.
---@param options table? show (false to not show the bar) and showMs.
---@return boolean ok False for a level that isn't one of the game's.
function Honor.SetLevel(resource, level, options)
    if level ~= nil and not Honor.IsLevel(level) then
        Util.DebugWarn(resource, "An honor level must be a whole number from 1 to 16, or nil to clear it, so it doesn't change:", { { "Level", tostring(level) } }, "level")
        return false
    end

    options = type(options) == "table" and options or {}
    local previous = Honor.level
    Honor.owner = level and resource or nil
    if level == previous then return true end

    -- The context goes on before the field changes, as the game does, so the icon
    -- moves on screen
    if level and options.show ~= false then
        local durationMs = tonumber(options.showMs) or SHOW_MS
        Honor.Show(resource, durationMs)
    end

    Honor.level = level
    writeLevel()
    TriggerEvent(NativeHonor.NAME .. ":levelChanged", level, previous, resource)
    return true
end

--- Forgets a resource that stopped: its shows, and the level when it set it.
---@param resource string The resource.
function Honor.Forget(resource)
    Honor.holds[resource] = nil
    Honor.showUntil[resource] = nil
    if Honor.owner == resource then
        Honor.SetLevel(resource, nil)
    end

    Honor.Refresh()
end

--- Puts the bar back as the game had it, when this resource stops.
function Honor.Release()
    Honor.holds = {}
    Honor.showUntil = {}
    Honor.Refresh()
    Honor.level = nil
    Bind.Set(STATE_PATH, "int", GAME_LEVEL)
end

--- Checks whether the bar is up.
---@return boolean
function Honor.IsShown()
    return Honor.shown
end
