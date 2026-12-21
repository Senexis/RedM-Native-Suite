-- The library's settings: their defaults, the interrupt presets, and one method
-- per setting to change it for the resource that loaded this copy. A resource's
-- config.lua calls the ones it changes, and an integrator changes them there:
--     NativeLib.SetInterrupt("mounted", true)
--     NativeLib.SetLaunchWaitMs(5000)

local Util <const> = NativeLib.Util

-- The interrupt checks, and the mode each preset gives them: true (keeps a UI from
-- opening and closes it when it starts), "open" (only keeps it from opening),
-- "close" (only closes it) or false
local NONE <const> = {
    damage = false, -- The player is hurt
    pause = false, -- The pause menu is open
    app = false, -- One of the UI apps in apps runs
    dead = false, -- Dead or incapacitated
    combat = false, -- Someone within 30 m is in combat with the player
    aiming = false, -- Aiming or firing a weapon
    melee = false, -- Fighting hand to hand, grappling or grappled
    restrained = false, -- Hogtied, hogtying someone, or lassoed
    turret = false, -- On a mounted gun
    mounted = false, -- On a mount, or in or getting into a vehicle or train
    vehicle = false, -- Hanging on to or getting into a vehicle
    inspecting = false, -- Inspecting something else
    carrying = false, -- Carrying something
    looting = false, -- Looting a ransack point, a body or a container, or being looted
    scenario = false, -- In a scenario other than sitting or kneeling
    crouching = false, -- Crouched
    cover = false, -- In cover
    water = false, -- Swimming, or in water a meter deep or more
    moving = false, -- Falling, climbing, sliding or ragdolled
    horse = false, -- Caring for a horse
    spectating = false, -- Spectating another player
    flag = false, -- The game's scripts flag the player busy (ped config flag 464)
    cinematic = false, -- The cinematic camera shows
    fade = false, -- The screen fades to black, as for a teleport
    idle = false, -- Shops only: a time in ms, such as 120000, a shop may go without input
    apps = {}, -- The UI apps the app check looks for, by name, such as "shop_menu"
}

-- The menu preset: the checks the game's own menus make
local MENU <const> = Util.Assign(Util.Copy(NONE), {
    damage = true,
    app = true,
    dead = true,
    combat = true,
    restrained = true,
    turret = true,
    inspecting = "open",
    carrying = true,
    looting = "open",
    scenario = "open",
    water = true,
    moving = true,
    horse = true,
    spectating = "open",
    fade = "close",
})

---@class NativeLibDefaults
---@field PRESETS table<string, table> The interrupt checks of each preset: "none"
--- (every check off) and "menu" (the checks the game's own menus make).
---@field SETTINGS table Every setting with its default.
local Defaults = {
    PRESETS = {
        none = NONE,
        menu = MENU,
    },
    SETTINGS = {
        -- In debug mode, how long a handler may run before its first Wait without a
        -- warning
        slowWarningMs = 5,

        -- How often the shared watch loop runs its checks while nothing is open
        watchIntervalMs = 50,

        -- How long opening a UI app waits for the game to allow it before it gives
        -- up
        launchWaitMs = 3000,

        -- The units numbers show in for every player who didn't pick their own:
        -- true for metric (or the 24-hour clock), false for imperial (or the
        -- 12-hour clock), nil to follow each player's game settings
        units = {
            measurements = nil, -- Distances and speeds
            weight = nil,
            temperature = nil,
            clock = nil, -- The time of day: true is the 24-hour clock
        },

        -- The checks that keep a UI from opening and close it: the "none" preset
        interrupts = NONE,

        -- Whether the game's cash, gold and token display is hidden while this
        -- resource runs. The game's wallet always shows zeros in RedM
        walletHidden = false,
    },
}
NativeLib.Defaults = Defaults

-- What each check can be set to: on, only keeping a UI from opening, only closing
-- it, or off
local MODES <const> = { [true] = true, [false] = true, open = true, close = true }

-- The units settings a resource can set
local UNITS <const> = { measurements = true, weight = true, temperature = true, clock = true }

-- The settings in use for this resource
local settings = {
    slowWarningMs = Defaults.SETTINGS.slowWarningMs,
    watchIntervalMs = Defaults.SETTINGS.watchIntervalMs,
    launchWaitMs = Defaults.SETTINGS.launchWaitMs,
    units = {},
    interrupts = Util.Copy(NONE),
    walletHidden = Defaults.SETTINGS.walletHidden,
}

--- Checks that a setting's value is a number of milliseconds, warning when it
--- isn't.
---@param method string The method's name, for the warning.
---@param value any The value.
---@return boolean valid
local function isMilliseconds(method, value)
    if type(value) == "number" and value >= 0 then return true end
    Util.Warn(("NativeLib.%s takes a number of milliseconds, 0 or more. Ignoring it."):format(method), {
        { "Value", tostring(value) },
    })
    return false
end

--- Sets how long, in debug mode, a handler may run before its first Wait without a
--- warning. Default: 5.
---@param limitMs number The time in milliseconds.
function NativeLib.SetSlowWarningMs(limitMs)
    if not isMilliseconds("SetSlowWarningMs", limitMs) then return end
    settings.slowWarningMs = limitMs
end

--- Gets how long a handler may run before the slow warning.
---@return number milliseconds
function NativeLib.GetSlowWarningMs()
    return settings.slowWarningMs
end

--- Sets how often the shared watch loop runs its checks while nothing is open.
--- Default: 50.
---@param intervalMs number The time in milliseconds.
function NativeLib.SetWatchIntervalMs(intervalMs)
    if not isMilliseconds("SetWatchIntervalMs", intervalMs) then return end
    settings.watchIntervalMs = intervalMs
end

--- Gets how often the shared watch loop runs.
---@return number milliseconds
function NativeLib.GetWatchIntervalMs()
    return settings.watchIntervalMs
end

--- Sets how long opening a UI app waits for the game to allow it before it gives
--- up. Default: 3000.
---@param waitMs number The time in milliseconds.
function NativeLib.SetLaunchWaitMs(waitMs)
    if not isMilliseconds("SetLaunchWaitMs", waitMs) then return end
    settings.launchWaitMs = waitMs
end

--- Gets how long opening a UI app waits for the game.
---@return number milliseconds
function NativeLib.GetLaunchWaitMs()
    return settings.launchWaitMs
end

--- Sets the units one kind of number shows in for every player who didn't pick
--- their own. Default: nil, each player's game settings.
---@param kind string "measurements" (distances and speeds), "weight",
--- "temperature" or "clock" (the time of day).
---@param metric boolean? true for metric (or the 24-hour clock), false for
--- imperial (or the 12-hour clock), nil to follow each player's game settings.
function NativeLib.SetUnit(kind, metric)
    if not UNITS[kind] then
        Util.Warn("NativeLib.SetUnit names units that don't exist. Ignoring it.", {
            { "Units", tostring(kind) },
            { "Choices", "measurements, weight, temperature, clock" },
        })
        return
    end

    if metric ~= nil and type(metric) ~= "boolean" then
        Util.Warn("NativeLib.SetUnit takes true, false or nil. Ignoring it.", {
            { "Units", kind },
            { "Value", tostring(metric) },
        })
        return
    end

    settings.units[kind] = metric
end

--- Gets the units one kind of number shows in when the player picks nothing.
---@param kind string "measurements", "weight", "temperature" or "clock".
---@return boolean? metric true for metric, false for imperial, nil for the game's.
function NativeLib.GetUnit(kind)
    return settings.units[kind]
end

--- Sets one interrupt check.
---@param check string The check's name, such as "mounted"
--- (NativeLib.Defaults.PRESETS.none lists them all).
---@param mode boolean|string|number true (keeps a UI from opening and closes it
--- when it starts), "open" (only keeps it from opening), "close" (only closes it)
--- or false. idle takes a time in ms, or false.
function NativeLib.SetInterrupt(check, mode)
    if check == "apps" then
        NativeLib.SetInterruptApps(mode)
        return
    end

    if NONE[check] == nil then
        Util.Warn("NativeLib.SetInterrupt names a check that doesn't exist. Ignoring it.", {
            { "Check", tostring(check) },
        })
        return
    end

    local valid = MODES[mode] or (check == "idle" and type(mode) == "number" and mode > 0)
    if not valid then
        Util.Warn('NativeLib.SetInterrupt takes true, "open", "close" or false. Ignoring it.', {
            { "Check", check },
            { "Mode", tostring(mode) },
        })
        return
    end

    settings.interrupts[check] = mode
end

--- Sets the UI apps the app check looks for.
---@param apps string[] The apps' names, such as { "shop_menu", "satchel" }.
function NativeLib.SetInterruptApps(apps)
    if type(apps) ~= "table" then
        Util.Warn("NativeLib.SetInterruptApps takes a list of UI apps' names. Ignoring it.", {
            { "Value", tostring(apps) },
        })
        return
    end

    settings.interrupts.apps = Util.Copy(apps)
end

--- Sets every interrupt check at once: a preset, then the checks given over it.
---@param preset string|false The preset's name: "none" or "menu"; false is "none".
---@param checks table? Checks over the preset, as NativeLib.SetInterrupt takes
--- them, and apps.
function NativeLib.SetInterrupts(preset, checks)
    local presetName = preset or "none"
    local base = Defaults.PRESETS[presetName]
    if not base then
        Util.Warn('NativeLib.SetInterrupts names a preset that doesn\'t exist. Using "none".', {
            { "Preset", tostring(presetName) },
            { "Presets", "none, menu" },
        })
        base = NONE
    end

    settings.interrupts = Util.Copy(base)
    for check, mode in pairs(checks or {}) do
        NativeLib.SetInterrupt(check, mode)
    end
end

--- Gets every interrupt check's mode, and apps.
---@return table checks A copy: changing it changes nothing.
function NativeLib.GetInterrupts()
    return Util.Copy(settings.interrupts)
end

--- Sets whether the game's cash, gold and token display (zeros in RedM) is hidden,
--- through the HUD_CTX_IN_GUARMA_AND_BROKE context. It stays hidden while any
--- running resource sets it (default false).
---@param hidden boolean true to hide the display.
function NativeLib.SetWalletHidden(hidden)
    if type(hidden) ~= "boolean" then
        Util.Warn("NativeLib.SetWalletHidden takes true or false. Ignoring it.", {
            { "Value", tostring(hidden) },
        })
        return
    end

    settings.walletHidden = hidden
    if NativeLib.IS_SERVER then return end

    local ok = pcall(function()
        exports["native-lib"]:SetWalletHidden(hidden, NativeLib.RESOURCE)
    end)

    if not ok then
        Util.Warn("The wallet can't be hidden, as the native-lib resource isn't running.")
    end
end

--- Gets whether this resource hides the game's cash, gold and token display.
---@return boolean hidden
function NativeLib.GetWalletHidden()
    return settings.walletHidden
end
