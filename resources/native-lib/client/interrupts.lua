-- What keeps the player from using a UI, and what interrupts one in use: one set
-- of checks for every suite resource, matching the game's handheld catalog and
-- emote wheel (hurt, dead, fighting, restrained, mounted, swimming, a cutscene,
-- a fade to black, ...). Each check is on (blocks opening and closes), "open"
-- (only blocks opening), "close" (only closes) or off, set per resource with
-- NativeLib.SetInterrupts and per open. Any resource can turn every suite UI
-- off with a reason, which native-lib keeps for all of them

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Feed <const> = NativeLib.Feed
local GameEvents <const> = NativeLib.GameEvents
local UiApps <const> = NativeLib.Natives.UiApps

---@class NativeLibInterrupts
---@field damagedAt integer? The game time the player was last hurt, from the
--- game's damage events.
---@field disabled table<string, any> The reason text of each resource that
--- turned the suite's UIs off (false for none), as native-lib last sent it.
---@field OnDisable fun(text: any) Called when a resource turns the suite's UIs
--- off, so this resource closes what it has open.
local Interrupts = {
    damagedAt = nil,
    disabled = {},
    OnDisable = function() end,
}
NativeLib.Interrupts = Interrupts

-- The text each reason tells the player, by the key of its text in the library's
-- locales; the reasons the player can't see (the pause menu, a cutscene, the
-- screen fading to black) need no words
local TOLD <const> = {
    now = "now",
    notReady = "notReady",
    damage = "damage",
    app = "now",
    dead = "dead",
    combat = "combat",
    aiming = "combat",
    melee = "melee",
    restrained = "restrained",
    turret = "turret",
    mounted = "mounted",
    vehicle = "vehicle",
    inspecting = "inspecting",
    carrying = "carrying",
    looting = "looting",
    scenario = "scenario",
    crouching = "crouching",
    cover = "cover",
    water = "water",
    moving = "moving",
    horse = "horse",
    spectating = "spectating",
    flag = "now",
    idle = "idle",
}

-- The ped config flag the game's scripts set to keep the emote wheel and similar
-- UIs closed
local BLOCKING_CONFIG_FLAG <const> = 464

-- The weapon kinds IS_PED_ARMED counts for the aiming check: melee weapons, guns
-- and thrown weapons
local ARMED_KINDS <const> = 7

-- The melee action flag the game's emote wheel checks
local MELEE_ACTION_FLAG <const> = 0x8000

-- The loot states the game's emote wheel checks, any of which means looting or
-- being looted
local LOOT_STATE_TYPES <const> = { 0, 2, 1 }

-- The mounted guns, which count as a turret instead of a vehicle
local TURRETS <const> = {
    [Util.ToUnsigned(`BREACH_CANNON`)] = true,
    [Util.ToUnsigned(`GATLING_GUN`)] = true,
    [Util.ToUnsigned(`GATLINGMAXIM02`)] = true,
    [Util.ToUnsigned(`HOTCHKISS_CANNON`)] = true,
}

-- How near an enemy in combat with the player must be for them to count as in
-- combat
local COMBAT_RADIUS_M <const> = 30.0

-- How often an open UI checks the player's state; the damage events and a shot
-- fired are read every frame, as they only hold for the frame they happen in
local CHECK_INTERVAL_MS <const> = 100

-- How long a convar's value is kept before it is read again
local CONVAR_KEEP_MS <const> = 1000

-- The convars read, by name: { value, readAt }
local convars = {}

--- Gets a convar's value, reading it again at most every CONVAR_KEEP_MS.
---@param name string The convar's name.
---@param default string Its value when it is not set.
---@return string value
local function getConvar(name, default)
    local now = GetGameTimer()
    local kept = convars[name]
    if not kept then
        kept = {}
        convars[name] = kept
    end

    if kept.readAt == nil or now - kept.readAt >= CONVAR_KEEP_MS then
        kept.value = GetConvar(name, default)
        kept.readAt = now
    end

    return kept.value
end

--- Checks whether a native the runtime may not define returns true.
---@param name string The native's global name.
---@param ... any The native's arguments.
---@return boolean
local function isNativeTrue(name, ...)
    return type(_G[name]) == "function" and Util.IsTrue(_G[name](...))
end

--- Calls a native the runtime may not define.
---@param name string The native's global name.
---@param ... any The native's arguments.
---@return any result Nil when the runtime has no such native.
local function callNative(name, ...)
    if type(_G[name]) ~= "function" then return nil end
    return _G[name](...)
end

-- The scenarios the player may sit or kneel in and still use a UI, as the catalog
-- allows
local SEAT_SCENARIOS <const> = {
    [Util.ToUnsigned(`WORLD_PLAYER_DYNAMIC_KNEEL`)] = true,
    [Util.ToUnsigned(`PROP_PLAYER_DYNAMIC_SEAT_CHAIR_TABLE`)] = true,
    [Util.ToUnsigned(`PROP_PLAYER_SEAT_CHAIR_DYNAMIC`)] = true,
}

--- Checks whether the player uses a mounted gun.
---@param ped integer The player's ped.
---@return boolean
local function isOnTurret(ped)
    local vehicle = callNative("GetVehiclePedIsUsing", ped)
    if not vehicle or vehicle == 0 or not Util.IsTrue(DoesEntityExist(vehicle)) then
        return false
    end

    return TURRETS[Util.ToUnsigned(GetEntityModel(vehicle))] == true
end

--- Checks whether the player is in combat: by default, whether an enemy near
--- fights them, as the game's own check misses a player standing in a menu. The
--- <resource>_combat_check convar picks "game" or "either" instead.
---@param ped integer The player's ped.
---@return boolean
local function isInCombat(ped)
    local mode = getConvar(NativeLib.GetConvarName("combat_check"), "enemies")
    local fighting = mode ~= "enemies" and (isNativeTrue("IsPedInCombat", ped, 0) or isNativeTrue("IsPedInMeleeCombat", ped))
    if mode == "either" and fighting then return true end
    if mode == "game" and not fighting then return false end

    local position = GetEntityCoords(ped)
    return (tonumber(callNative("CountPedsInCombatWithTargetWithinRadius", ped, position.x, position.y, position.z, COMBAT_RADIUS_M, 0)) or 0) > 0
end

--- Checks whether the player is looting a ransack point, or looting or being
--- looted.
---@param ped integer The player's ped.
---@return boolean
local function isLooting(ped)
    local point = callNative("GetRansackScenarioPointPedIsUsing", ped)
    if point ~= nil and point ~= 0 and point ~= false then return true end
    if isNativeTrue("IsPedInjured", ped) then return false end

    for _, lootType in ipairs(LOOT_STATE_TYPES) do
        local state = Citizen.InvokeNative(0x5463C962BC7777C3, ped, lootType, Citizen.PointerValueIntInitialized(0), 1, 1, Citizen.ResultAsInteger()) -- _REFRESH_LOOT_STATE_FOR_PED
        if state ~= nil and state ~= 0 then return true end
    end

    return Util.IsTrue(Citizen.InvokeNative(0x758F081DB204DDDE, ped, Citizen.ResultAsInteger())) -- _IS_PED_LOOTING
end

--- Checks whether one of the UI apps the checks name runs, such as another suite UI
--- that can't share the screen with this one.
---@param apps string[]? The apps' names.
---@return boolean
local function isAppRunning(apps)
    for _, app in ipairs(apps or {}) do
        if UiApps.IsRunning(app) then return true end
    end

    return false
end

-- Each reason's check on the player's ped (and the checks that are on, for "app"),
-- in the order they are reported: the game's handheld catalog's checks and its
-- emote wheel's, as one set
local CHECKS <const> = {
    {
        "pause",
        function()
            return isNativeTrue("IsPauseMenuActive")
        end,
    },
    {
        "app",
        function(_, enabled)
            return isAppRunning(enabled.apps)
        end,
    },
    {
        "dead",
        function(ped)
            return Util.IsTrue(IsEntityDead(ped)) or isNativeTrue("IsPlayerDead", PlayerId()) or isNativeTrue("IsPedIncapacitated", ped)
        end,
    },
    {
        "combat",
        isInCombat,
    },
    {
        "aiming",
        function(ped)
            local player = PlayerId()
            return isNativeTrue("IsPedShooting", ped) or isNativeTrue("IsPlayerFreeAiming", player) or (isNativeTrue("IsPlayerTargettingAnything", player) and isNativeTrue("IsPedArmed", ped, ARMED_KINDS))
        end,
    },
    {
        "melee",
        function(ped)
            return isNativeTrue("IsPedInMeleeCombat", ped) or isNativeTrue("IsPedPerformingMeleeAction", ped, MELEE_ACTION_FLAG, 0) or isNativeTrue("GetPedIsGrappling", ped) or isNativeTrue("GetPedIsBeingGrappled", ped)
        end,
    },
    {
        "restrained",
        function(ped)
            return isNativeTrue("IsPedHogtied", ped) or isNativeTrue("IsPedHogtying", ped) or isNativeTrue("IsPedLassoed", ped)
        end,
    },
    {
        "turret",
        isOnTurret,
    },
    {
        "mounted",
        function(ped)
            return Util.IsTrue(IsPedOnMount(ped)) or Util.IsTrue(IsPedInAnyVehicle(ped, true)) or isNativeTrue("IsPedEnteringAnyTransport", ped) or isNativeTrue("IsPedInAnyTrain", ped)
        end,
    },
    {
        "vehicle",
        function(ped)
            return isNativeTrue("IsPedHangingOnToVehicle", ped) or isNativeTrue("IsPedGettingIntoAVehicle", ped)
        end,
    },
    {
        "inspecting",
        function(ped)
            return Util.IsTrue(IsPedRunningInspectionTask(ped))
        end,
    },
    {
        "carrying",
        function(ped)
            return isNativeTrue("IsPedCarryingSomething", ped)
        end,
    },
    {
        "looting",
        isLooting,
    },
    {
        "scenario",
        function(ped)
            if not Util.IsTrue(IsPedUsingAnyScenario(ped)) then return false end

            local scenario = callNative("GetScenarioPointTypePedIsUsing", ped)
            return not (scenario and SEAT_SCENARIOS[Util.ToUnsigned(scenario)])
        end,
    },
    {
        "crouching",
        function(ped)
            return isNativeTrue("GetPedCrouchMovement", ped)
        end,
    },
    {
        "cover",
        function(ped)
            return isNativeTrue("IsPedInCover", ped, false, true)
        end,
    },
    {
        "water",
        function(ped)
            return Util.IsTrue(IsPedSwimming(ped)) or isNativeTrue("IsPedSwimmingUnderWater", ped) or (tonumber(callNative("GetPlayerPedWaterDepth", ped)) or 0) >= 1.0
        end,
    },
    {
        "moving",
        function(ped)
            return Util.IsTrue(IsPedFalling(ped)) or Util.IsTrue(IsPedRagdoll(ped)) or isNativeTrue("IsPedClimbing", ped) or isNativeTrue("IsPedSliding", ped)
        end,
    },
    {
        "horse",
        function(ped)
            return isNativeTrue("IsAnimalInteractionRunning", ped)
        end,
    },
    {
        "spectating",
        function()
            return isNativeTrue("NetworkIsInSpectatorMode")
        end,
    },
    {
        "flag",
        function(ped)
            return isNativeTrue("GetPedConfigFlag", ped, BLOCKING_CONFIG_FLAG, true)
        end,
    },
    {
        "cinematic",
        function()
            return isNativeTrue("IsCinematicCamRendering")
        end,
    },
    {
        "fade",
        function()
            return Util.IsTrue(IsScreenFadedOut()) or Util.IsTrue(IsScreenFadingOut())
        end,
    },
}

-- What each check can be set to: on, only keeping a UI from opening, only closing
-- it, or off
local MODES <const> = { [true] = true, [false] = true, open = true, close = true }

--- Checks whether a check is on for opening a UI.
---@param mode any The check's mode, from Interrupts.GetEnabled.
---@return boolean
local function isOnForOpening(mode)
    return mode == true or mode == "open"
end

--- Checks whether a check is on for closing an open UI.
---@param mode any The check's mode, from Interrupts.GetEnabled.
---@return boolean
local function isOnForClosing(mode)
    return mode == true or mode == "close"
end

--- Copies a table of checks onto the checks so far: each reason's mode, and the
--- apps the "app" check looks for.
---@param enabled table The checks so far.
---@param checks table? A table of reason to true, false, "open" or "close", with
--- apps as a list of UI app names.
local function applyChecks(enabled, checks)
    for reason, mode in pairs(checks or {}) do
        if reason == "apps" then
            if type(mode) == "table" then
                enabled.apps = Util.Copy(mode)
            end
        elseif MODES[mode] then
            enabled[reason] = mode
        end
    end
end

--- Gets which checks are on, and how: the resource's, then base, then the
--- open's override. Each reason is true, "open", "close" or false.
---@param override table|boolean|nil The open's interrupts option: a table of
--- reasons over the others, or false to turn every check off.
---@param base table<string, any>? A table over the config, such as a menu's own
--- over its shop's.
---@return table enabled Each reason's mode, by reason, and apps: the UI apps "app"
--- looks for.
function Interrupts.GetEnabled(override, base)
    local enabled = { apps = {} }
    applyChecks(enabled, NativeLib.GetInterrupts())
    applyChecks(enabled, base)
    if override == false then
        for reason in pairs(enabled) do
            if reason ~= "apps" then
                enabled[reason] = false
            end
        end
    elseif type(override) == "table" then
        applyChecks(enabled, override)
    end

    return enabled
end

--- Gets why the player cannot use a UI now, from their state.
---@param ped integer The player's ped.
---@param enabled table? The checks that are on, from Interrupts.GetEnabled; the
--- config's by default.
---@param closing boolean? Only the checks that close a UI count, as for a UI that
--- opens over one that closed.
---@return string? reason The first check that holds, such as "dead", "combat" or
--- "mounted"; nil when nothing keeps them.
function Interrupts.GetReason(ped, enabled, closing)
    enabled = enabled or Interrupts.GetEnabled()
    for _, check in ipairs(CHECKS) do
        local reason = check[1]
        local mode = enabled[reason]
        if isOnForOpening(mode) and (not closing or isOnForClosing(mode)) and check[2](ped, enabled) then
            return reason
        end
    end

    return nil
end

--- Gets why the player cannot open a UI now: the checks that are on, from the
--- resource's config over the open's option, against the player's state.
---@param override table|boolean|nil The open's interrupts option, as for
--- Interrupts.GetEnabled.
---@param base table<string, any>? A table over the config, as for
--- Interrupts.GetEnabled.
---@return string? reason The first check that holds; nil when the player may open
--- it.
---@return table enabled The checks that are on, to start a watch with.
function Interrupts.CheckOpen(override, base)
    local enabled = Interrupts.GetEnabled(override, base)
    return Interrupts.GetReason(PlayerPedId(), enabled), enabled
end

--- Gets what the player is told for a reason, in the library's texts. The screen
--- fading to black ("fade") needs no words.
---@param reason string A reason from Interrupts.GetReason or Interrupts.Check,
--- "now", "notReady", "idle" or "disabled".
---@return table? text A translated text; nil for a reason the player isn't told.
function Interrupts.GetReasonText(reason)
    if reason == "disabled" then return Interrupts.GetDisabledText() end
    if not TOLD[reason] then return nil end
    return Text.GetText("interrupts." .. TOLD[reason], nil, "native-lib")
end

-- How long the notices that tell the player why a UI didn't open or closed show,
-- unless the resource gives a time
local NOTICE_MS <const> = 4000

--- Shows a short notice at the top left.
---@param text any A string or a text value.
---@param durationMs number? How long it shows; 4 seconds by default.
function Interrupts.Notify(text, durationMs)
    Feed.PostHelp(Text.ToString(text), math.floor(durationMs or NOTICE_MS))
end

--- Tells the player why a UI didn't open or closed, at the top left, when the
--- player is told for that reason.
---@param reason string A reason from Interrupts.GetReason or Interrupts.Check,
--- "now", "notReady", "idle" or "disabled".
---@param durationMs number? How long it shows; 4 seconds by default.
function Interrupts.ShowReason(reason, durationMs)
    local text = Interrupts.GetReasonText(reason)
    if text then
        Interrupts.Notify(text, durationMs)
    end
end

-- ===================================================================
-- Turning the Suite's UIs Off
-- ===================================================================

--- Turns every suite UI off (shops, catalogs, emotes, abilities, ...) until this
--- resource turns them on again. Each resource closes what it has open through its
--- Interrupts.OnDisable.
---@param text any? What the player is told when they try to open one: a text, a
--- game text or a translated text; "You can't use this right now." by default.
---@param owner string? The resource that turns them off, for a resource that does
--- it on another's behalf (as an export does); this resource by default.
function Interrupts.Disable(text, owner)
    exports["native-lib"]:DisableInterrupts(text, owner or NativeLib.RESOURCE)
end

--- Turns the suite's UIs on again, for this resource.
---@param owner string? The resource that turned them off, as for
--- Interrupts.Disable.
function Interrupts.Enable(owner)
    exports["native-lib"]:EnableInterrupts(owner or NativeLib.RESOURCE)
end

--- Checks whether any resource has turned the suite's UIs off. Reads what
--- native-lib last sent, so it is cheap enough for every frame.
---@return boolean disabled
---@return any text What the player is told, as Interrupts.GetDisabledText gives
--- it; nil while nothing is off.
function Interrupts.IsDisabled()
    if next(Interrupts.disabled) == nil then return false, nil end
    return true, Interrupts.GetDisabledText()
end

--- Gets what the player is told while the suite's UIs are off: the reason of a
--- resource that gave one, else the library's own text.
---@return any text A text, a game text or a translated text.
function Interrupts.GetDisabledText()
    for _, text in pairs(Interrupts.disabled) do
        if text ~= false then return text end
    end

    return Text.GetText("interrupts.now", nil, "native-lib")
end

--- Takes the resources that turned the suite's UIs off from native-lib, and calls
--- OnDisable when one just did.
---@param disabled table<string, any> The text each resource gave, by resource.
local function onDisabledChanged(disabled)
    local before = Interrupts.disabled
    Interrupts.disabled = type(disabled) == "table" and disabled or {}
    for owner, text in pairs(Interrupts.disabled) do
        if before[owner] == nil then
            Util.Trace("The suite's UIs are turned off:", { { "Resource", owner } })
            Util.CallSafely("Interrupts.OnDisable failed:", nil, nil, Interrupts.OnDisable, text)

            return
        end
    end
end

AddEventHandler("native-lib:interruptsChanged", onDisabledChanged)

-- Read what is off already, as this resource may start after another turned the
-- UIs off
CreateThread(function()
    if GetResourceState("native-lib") ~= "started" then return end

    local ok, disabled = pcall(function()
        return exports["native-lib"]:GetDisabledInterrupts()
    end)

    if ok and type(disabled) == "table" then
        Interrupts.disabled = disabled
    end
end)

-- ===================================================================
-- Watching a UI in Use
-- ===================================================================

--- Gets the weapon in the player's hand and its ammo, to notice a shot between
--- frames.
---@param ped integer The player's ped.
---@return integer? weapon The weapon's hash; nil when the runtime can't tell.
---@return integer? ammo Its ammo, the clip's included.
local function getHeldAmmo(ped)
    if type(_G.GetCurrentPedWeapon) ~= "function" then return nil, nil end

    local _, weapon = GetCurrentPedWeapon(ped, true, 0, false)
    if not weapon or weapon == 0 then return nil, nil end
    return weapon, tonumber(callNative("GetAmmoInPedWeapon", ped, weapon))
end

--- Checks whether the player fired since the last frame. IS_PED_SHOOTING holds for
--- the frame of the shot only, so it is read every frame; the ammo of the weapon in
--- hand dropping counts too, for a shot whose frame it missed.
---@param watch table The watch.
---@param ped integer The player's ped.
---@return boolean
local function hasFired(watch, ped)
    local weapon, ammo = getHeldAmmo(ped)
    local dropped = weapon ~= nil and weapon == watch.weapon and ammo ~= nil and watch.ammo ~= nil and ammo < watch.ammo
    watch.weapon = weapon
    watch.ammo = ammo
    return dropped or isNativeTrue("IsPedShooting", ped)
end

--- Starts watching for interrupts, from the player's state now: a reason that holds
--- already does not close what opens, until it has ended once.
---@param enabled table The checks that are on, from Interrupts.GetEnabled.
---@return table watch The state to pass to Interrupts.Check.
function Interrupts.Watch(enabled)
    local ped = PlayerPedId()
    if type(_G.ClearEntityLastDamageEntity) == "function" then
        _G.ClearEntityLastDamageEntity(ped)
    end

    local held = {}
    for _, check in ipairs(CHECKS) do
        if isOnForClosing(enabled[check[1]]) and check[2](ped, enabled) then
            held[check[1]] = true
        end
    end

    local weapon, ammo = getHeldAmmo(ped)
    return {
        enabled = enabled,
        startedAt = GetGameTimer(),
        health = GetEntityHealth(ped),
        held = held,
        weapon = weapon,
        ammo = ammo,
    }
end

-- The game's event queue the damage event is raised on, and how many 8-byte fields
-- its data has: the damaged entity, the one that did it, the weapon, the ammo, the
-- damage, and where
local EVENT_GROUP <const> = 0
local DAMAGE_EVENT_FIELDS <const> = 9

--- Reads this frame's damage events and remembers when one hurt the player.
---@param ped integer The player's ped.
local function readDamageEvents(ped)
    GameEvents.ForEach(EVENT_GROUP, "EVENT_ENTITY_DAMAGED", DAMAGE_EVENT_FIELDS, function(view)
        if view:GetInt32(0) == ped then
            Interrupts.damagedAt = GetGameTimer()
        end
    end)
end

--- Checks whether the player was hurt since the watch started or last checked.
--- The <resource>_damage_check convar picks "event" (EVENT_ENTITY_DAMAGED, the
--- default), "natives" (HAS_ENTITY_BEEN_DAMAGED_BY_ANY_*) or "health" (any
--- health drop, which also counts a golden core running out).
---@param watch table The watch.
---@param ped integer The player's ped.
---@return boolean
local function wasHurt(watch, ped)
    local mode = getConvar(NativeLib.GetConvarName("damage_check"), "event")
    if mode == "health" then
        local health = GetEntityHealth(ped)
        local hurt = health < watch.health
        watch.health = health
        return hurt
    end

    if mode == "natives" then
        local hurt = isNativeTrue("HasEntityBeenDamagedByAnyPed", ped) or isNativeTrue("HasEntityBeenDamagedByAnyObject", ped) or isNativeTrue("HasEntityBeenDamagedByAnyVehicle", ped)
        if hurt and type(_G.ClearEntityLastDamageEntity) == "function" then
            _G.ClearEntityLastDamageEntity(ped)
        end

        return hurt
    end

    readDamageEvents(ped)
    local damagedAt = Interrupts.damagedAt
    if damagedAt == nil or damagedAt < watch.startedAt then return false end

    watch.startedAt = damagedAt + 1
    return true
end

--- Checks whether something interrupts the watched UI: damage, or a reason that
--- did not hold when the watch started. Call it every frame, as damage events
--- and shots only hold for one frame.
---@param watch table The watch, from Interrupts.Watch.
---@return string? reason "damage" or another check that closes UIs; nil when
--- nothing did.
function Interrupts.Check(watch)
    local ped = PlayerPedId()
    local enabled = watch.enabled
    if isOnForClosing(enabled.damage) and wasHurt(watch, ped) then return "damage" end
    if isOnForClosing(enabled.aiming) and hasFired(watch, ped) then return "aiming" end

    local now = GetGameTimer()
    if watch.checkedAt and now - watch.checkedAt < CHECK_INTERVAL_MS then return nil end

    watch.checkedAt = now

    -- A reason held at the start is forgotten once it ends, so it interrupts when it
    -- starts again
    for _, check in ipairs(CHECKS) do
        local reason = check[1]
        if isOnForClosing(enabled[reason]) then
            if not check[2](ped, enabled) then
                watch.held[reason] = nil
            elseif not watch.held[reason] then
                return reason
            end
        end
    end

    return nil
end

--- Closes a UI for an interrupt: asks Interrupts.Check about the holder's watch
--- and, when something interrupts, keeps the reason as the holder's closeReason and
--- tells the player why when the holder asks for it. Nothing happens once it has a
--- closeReason.
---@param holder table The open UI: watch (from Interrupts.Watch), closeReason and
--- notify (whether to tell the player).
---@param durationMs number? How long the notice shows; 4 seconds by default.
function Interrupts.Poll(holder, durationMs)
    if holder.closeReason then return end

    local reason = holder.watch and Interrupts.Check(holder.watch)
    if not reason then return end

    holder.closeReason = reason
    if holder.notify then
        Interrupts.ShowReason(reason, durationMs)
    end
end

--- Checks whether a UI may open now, telling the player why when it may not
--- (false for the option turns every check off and tells nothing). Call
--- Interrupts.Watch with the checks once nothing else can stop the open.
---@param override table|boolean|nil The open's interrupts option, as for
--- Interrupts.GetEnabled.
---@param durationMs number? How long a notice shows; 4 seconds by default.
---@return table? enabled The checks to watch; nil when the UI may not open.
---@return string? reason "disabled" or an interrupt's reason, when it may not.
function Interrupts.Admit(override, durationMs)
    local tellPlayer = override ~= false
    if Interrupts.IsDisabled() then
        if tellPlayer then
            Interrupts.Notify(Interrupts.GetDisabledText(), durationMs)
        end

        return nil, "disabled"
    end

    local reason, enabled = Interrupts.CheckOpen(override)
    if reason then
        if tellPlayer then
            Interrupts.ShowReason(reason, durationMs)
        end

        return nil, reason
    end

    return enabled, nil
end

--- Checks whether a UI may open now and starts watching for the interrupts that
--- close it. The player is told why when it may not open (false for the option
--- turns every check off and tells nothing).
---@param override table|boolean|nil The open's interrupts option, as for
--- Interrupts.GetEnabled.
---@param durationMs number? How long a notice shows; 4 seconds by default.
---@return table? watch The state for Interrupts.Check; nil when the UI may not
--- open.
---@return string? reason "disabled" or an interrupt's reason, when it may not.
function Interrupts.Start(override, durationMs)
    local enabled, reason = Interrupts.Admit(override, durationMs)
    if not enabled then return nil, reason end
    return Interrupts.Watch(enabled), nil
end
