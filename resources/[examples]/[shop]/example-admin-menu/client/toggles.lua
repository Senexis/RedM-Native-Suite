-- Toggles: what stays on until it is turned off, for the player (Toggles in
-- Yourself) and for their horse or vehicle (Toggles in Horse & Vehicle). Each
-- toggle runs a loop while it is on, and puts things back when it turns off

local Admin <const> = ExampleAdminMenu.Admin
local Config <const> = ExampleAdminMenu.Config

-- The game's attribute indexes: health, stamina, dead eye
local CORES <const> = { 0, 1, 2 }

-- The ped reset flag that lets a ped walk steep slopes without sliding
local STEEP_SLOPES_FLAG <const> = 204

-- The ped config flag that sets a horse's hooves on fire
local FLAMING_HOOVES_FLAG <const> = 207

-- The carrying flag that lets others hogtie a ped
local CAN_BE_HOGTIED_FLAG <const> = 0

-- The target action flags that let others attack a ped in melee
local MELEE_ACTION_FLAGS <const> = 35

-- The motivation state that makes a horse agitated
local AGITATION_STATE <const> = 3

-- The cleanliness of a ped with no damage, dirt or blood on it
local CLEANLINESS_PERFECT <const> = 2

-- How hard Super Run pushes a ped that runs, each frame
local SUPER_RUN_FORCE <const> = 20.0

-- Every ammo type Give All Ammo fills
local AMMO_TYPES <const> = {
    "AMMO_22",
    "AMMO_22_TRANQUILIZER",
    "AMMO_ARROW",
    "AMMO_ARROW_DYNAMITE",
    "AMMO_ARROW_FIRE",
    "AMMO_ARROW_IMPROVED",
    "AMMO_ARROW_POISON",
    "AMMO_ARROW_SMALL_GAME",
    "AMMO_ARROW_TRACKING",
    "AMMO_DYNAMITE",
    "AMMO_DYNAMITE_VOLATILE",
    "AMMO_HATCHET",
    "AMMO_HATCHET_ANCIENT",
    "AMMO_HATCHET_CLEAVER",
    "AMMO_HATCHET_DOUBLE_BIT",
    "AMMO_HATCHET_DOUBLE_BIT_RUSTED",
    "AMMO_HATCHET_HEWING",
    "AMMO_HATCHET_HUNTER",
    "AMMO_HATCHET_HUNTER_RUSTED",
    "AMMO_HATCHET_VIKING",
    "AMMO_LASSO",
    "AMMO_MOLOTOV",
    "AMMO_MOLOTOV_VOLATILE",
    "AMMO_PISTOL",
    "AMMO_PISTOL_EXPRESS",
    "AMMO_PISTOL_EXPRESS_EXPLOSIVE",
    "AMMO_PISTOL_HIGH_VELOCITY",
    "AMMO_PISTOL_SPLIT_POINT",
    "AMMO_REPEATER",
    "AMMO_REPEATER_EXPRESS",
    "AMMO_REPEATER_EXPRESS_EXPLOSIVE",
    "AMMO_REPEATER_HIGH_VELOCITY",
    "AMMO_REPEATER_SPLIT_POINT",
    "AMMO_REVOLVER",
    "AMMO_REVOLVER_EXPRESS",
    "AMMO_REVOLVER_EXPRESS_EXPLOSIVE",
    "AMMO_REVOLVER_HIGH_VELOCITY",
    "AMMO_REVOLVER_SPLIT_POINT",
    "AMMO_RIFLE",
    "AMMO_RIFLE_EXPRESS",
    "AMMO_RIFLE_EXPRESS_EXPLOSIVE",
    "AMMO_RIFLE_HIGH_VELOCITY",
    "AMMO_RIFLE_SPLIT_POINT",
    "AMMO_SHOTGUN",
    "AMMO_SHOTGUN_BUCKSHOT_INCENDIARY",
    "AMMO_SHOTGUN_SLUG",
    "AMMO_SHOTGUN_SLUG_EXPLOSIVE",
    "AMMO_THROWING_KNIVES",
    "AMMO_THROWING_KNIVES_IMPROVED",
    "AMMO_THROWING_KNIVES_POISON",
    "AMMO_TOMAHAWK",
    "AMMO_TOMAHAWK_ANCIENT",
    "AMMO_TOMAHAWK_HOMING",
    "AMMO_TOMAHAWK_IMPROVED",
}

--- Gets the player's horse: the one they ride, else the one they rode last.
---@return integer horse 0 when they have none.
function Admin.GetHorse()
    local ped = PlayerPedId()
    if Admin.IsTrue(IsPedOnMount(ped)) then return GetMount(ped) end

    local horse = Citizen.InvokeNative(0x4C8B59171957BCF7, ped, Citizen.ResultAsInteger()) -- _GET_LAST_MOUNT
    if not horse or horse == 0 or not Admin.IsTrue(DoesEntityExist(horse)) then return 0 end

    return horse
end

local getDraftAnimals <const> = Admin.GetDraftAnimals

--- Gets the vehicle the player is in.
---@return integer vehicle 0 when they are in none.
local function getVehicle()
    return GetVehiclePedIsIn(PlayerPedId(), false)
end

--- Gives or takes the golden cores and the overpowered health, stamina and dead
--- eye a tonic gives.
---@param ped integer The player's ped.
---@param on boolean Whether to give them or take them.
local function setOverpowered(ped, on)
    local amount = on and 5000.0 or 0.0
    for _, attribute in ipairs(CORES) do
        EnableAttributeCoreOverpower(ped, attribute, amount, on)
        EnableAttributeOverpower(ped, attribute, amount, on)
    end
end

--- Takes the dirt, blood and wetness off a ped.
---@param ped integer The ped.
local function clean(ped)
    SetPedDamageCleanliness(ped, CLEANLINESS_PERFECT)
    ClearPedWetness(ped)
    ClearPedEnvDirt(ped)
    ClearPedBloodDamage(ped)
    ClearPedDamageDecalByZone(ped, 10, "ALL")
end

--- Pushes a ped forward while it runs, so it runs faster.
---@param ped integer The ped, the player's or their horse.
local function pushRunning(ped)
    if Admin.IsTrue(IsPedRagdoll(ped)) then return end
    if not Admin.IsTrue(IsPedRunning(ped)) and not Admin.IsTrue(IsPedSprinting(ped)) then return end

    ApplyForceToEntity(ped, 1, 0.0, SUPER_RUN_FORCE, 0.0, 0.0, 0.0, 0.0, 1, true, true, true, false, true)
end

--- Keeps the player's weapon in hand clean: no wear, dirt or soot.
---@param ped integer The player's ped.
local function cleanWeapon(ped)
    local weapon = Citizen.InvokeNative(0x8425C5F057012DAB, ped, Citizen.ResultAsInteger()) -- _GET_PED_CURRENT_HELD_WEAPON
    if not weapon or not Admin.IsTrue(IsWeaponAGun(weapon)) then return end

    local object = Citizen.InvokeNative(0x6CA484C9A7377E4F, ped, true, Citizen.ResultAsInteger()) -- _GET_PED_WEAPON_OBJECT
    if not object or object == 0 then return end

    SetWeaponDegradation(object, 0.0)
    SetWeaponDirt(object, 0.0, true)
    SetWeaponSoot(object, 0.0, true)
end

--- Fills the player's health, stamina and dead eye bars.
---@param ped integer The player's ped.
local function fillBars(ped)
    if Admin.IsTrue(IsEntityDead(ped)) then return end

    local player = PlayerId()
    SetEntityHealth(ped, GetEntityMaxHealth(ped), 0)
    RestorePlayerStamina(player, 100.0)
    local maxDeadEye = Citizen.InvokeNative(0x592F58BC4D2A2CF3, player, 0, Citizen.ResultAsFloat()) or 0.0 -- _GET_PLAYER_MAX_DEAD_EYE
    SpecialAbilityRestoreByAmount(player, maxDeadEye + 0.0, 0, 0, 1)
end

--- Turns endless Eagle Eye on or off.
---@param on boolean Whether it is on.
local function setEagleEye(on)
    local player = PlayerId()
    if on then
        if not Admin.IsTrue(Citizen.InvokeNative(0x45AB66D02B601FA7, player, Citizen.ResultAsInteger())) then -- _IS_SECONDARY_SPECIAL_ABILITY_ACTIVE
            SecondarySpecialAbilitySetActive(player)
        end

        ModifyInfiniteTrailVision(player, true)
        return
    end

    ModifyInfiniteTrailVision(player, false)
    SecondarySpecialAbilitySetDisabled(player, true)
    SecondarySpecialAbilitySetDisabled(player, false)
end

--- Lets others attack a ped in melee, or stops them.
---@param ped integer The player's ped.
---@param allowed boolean Whether melee attacks are allowed.
local function setMeleeAllowed(ped, allowed)
    for flag = 0, MELEE_ACTION_FLAGS - 1 do
        if allowed then
            ClearPedTargetActionDisableFlag(ped, flag)
        else
            SetPedTargetActionDisableFlag(ped, flag)
        end
    end
end

--- Calms a horse that is getting agitated.
---@param horse integer The horse.
local function calm(horse)
    local agitation = Citizen.InvokeNative(0x42688E94E96FD9B4, horse, AGITATION_STATE, 0, Citizen.ResultAsFloat()) -- _GET_PED_MOTIVATION
    if agitation and agitation > 0.0 then
        SetPedMotivation(horse, AGITATION_STATE, 0.0, 0)
    end
end

--- Gives the player's horse, and the animals pulling their wagon, flaming hooves
--- or puts the fire out.
---@param on boolean Whether the hooves burn.
local function setFlamingHooves(on)
    local horse = Admin.GetHorse()
    if horse ~= 0 then
        SetPedConfigFlag(horse, FLAMING_HOOVES_FLAG, on)
    end

    for _, animal in ipairs(getDraftAnimals(getVehicle())) do
        SetPedConfigFlag(animal, FLAMING_HOOVES_FLAG, on)
    end
end

--- Makes the player's vehicle, and the animals pulling it, take no damage, or take
--- it again.
---@param vehicle integer The vehicle.
---@param on boolean Whether they take no damage.
local function setVehicleInvincible(vehicle, on)
    SetEntityInvincible(vehicle, on)
    for _, animal in ipairs(getDraftAnimals(vehicle)) do
        SetEntityInvincible(animal, on)
    end
end

--- Keeps the animals pulling a wagon hitched to it, or lets them break loose.
---@param vehicle integer The vehicle.
---@param hitched boolean Whether they stay hitched.
local function setHitched(vehicle, hitched)
    if not Admin.IsTrue(IsDraftVehicle(vehicle)) then return end

    SetDraftVehicleAnimalsCanDetach(vehicle, not hitched)
    for _, animal in ipairs(getDraftAnimals(vehicle)) do
        SetPedCanRagdoll(animal, not hitched)
    end
end

--- Checks whether any of the given controls is held down.
---@param controls integer[] The controls' hashes.
---@return boolean
local function isAnyPressed(controls)
    for _, control in ipairs(controls) do
        if Admin.IsTrue(IsControlPressed(0, control)) then return true end
    end

    return false
end

-- The controls that drive a vehicle forward or brake it, for wagons and boats
-- alike
local ACCELERATE_CONTROLS <const> = {
    `INPUT_VEH_ACCELERATE`,
    `INPUT_VEH_DRAFT_ACCELERATE`,
    `INPUT_VEH_BOAT_ACCELERATE`,
}
local BRAKE_CONTROLS <const> = {
    `INPUT_VEH_BRAKE`,
    `INPUT_VEH_HANDBRAKE`,
    `INPUT_VEH_DRAFT_BRAKE`,
    `INPUT_VEH_BOAT_BRAKE`,
}

--- Pushes the player's vehicle forward while they drive it forward.
local function superDrive()
    local vehicle = getVehicle()
    if vehicle == 0 or not isAnyPressed(ACCELERATE_CONTROLS) then return end

    local forward = GetEntityForwardVector(vehicle)
    local force = Config.superDriveForce
    ApplyForceToEntity(vehicle, 1, forward.x * force, forward.y * force, forward.z * force, 0.0, 0.0, 0.0, -1, false, true, true, false, true)
end

--- Stops the player's vehicle at once while they brake.
local function superBrake()
    local vehicle = getVehicle()
    if vehicle == 0 or not isAnyPressed(BRAKE_CONTROLS) then return end
    if GetEntitySpeedVector(vehicle, true).y < 1.0 then return end

    SetVehicleForwardSpeed(vehicle, 0.0)
end

-- Each toggle: how often its loop runs, in ms (0 is every frame), what it does
-- each run, and what it puts back when it turns off. Admin.SetToggle starts and
-- stops them; a toggle with set instead is applied once, on and off
local TOGGLES <const> = {
    -- Yourself: body
    cores = {
        intervalMs = 1000,
        run = function(ped, state)
            if state.ped ~= ped then
                setOverpowered(ped, true)
                state.ped = ped
            end

            Admin.FillCores(ped)
        end,
        stop = function(ped)
            setOverpowered(ped, false)
        end,
    },
    bars = { intervalMs = 250, run = fillBars },
    super_run = {
        intervalMs = 0,
        run = function(ped)
            if not Admin.IsTrue(IsPedOnMount(ped)) and getVehicle() == 0 then
                pushRunning(ped)
            end
        end,
    },
    no_ragdoll = {
        intervalMs = 1000,
        run = function(ped)
            SetPedCanRagdoll(ped, false)
        end,
        stop = function(ped)
            SetPedCanRagdoll(ped, Admin.state.mode ~= "god")
        end,
    },
    slopes = {
        intervalMs = 0,
        run = function(ped)
            SetPedResetFlag(ped, STEEP_SLOPES_FLAG, true)
        end,
    },
    punch = {
        intervalMs = 1000,
        run = function()
            SetPlayerMeleeWeaponDamageModifier(PlayerId(), Config.superPunchFactor + 0.0)
        end,
        stop = function()
            SetPlayerMeleeWeaponDamageModifier(PlayerId(), 1.0)
        end,
    },
    eagle_eye = {
        intervalMs = 500,
        run = function()
            setEagleEye(true)
        end,
        stop = function()
            setEagleEye(false)
        end,
    },
    clean = { intervalMs = 1000, run = clean },

    -- Yourself: weapons
    ammo = {
        intervalMs = 500,
        run = function(ped, state)
            state.given = state.given or {}
            local _, weapon = GetCurrentPedWeapon(ped, true, 0, false)
            if weapon and weapon ~= `WEAPON_UNARMED` and not state.given[weapon] then
                SetPedInfiniteAmmo(ped, true, weapon)
                state.given[weapon] = true
            end
        end,
        stop = function(ped, state)
            for weapon in pairs(state.given or {}) do
                SetPedInfiniteAmmo(ped, false, weapon)
            end
        end,
    },
    clip = {
        intervalMs = 500,
        run = function(ped)
            SetPedInfiniteAmmoClip(ped, true)
        end,
        stop = function(ped)
            SetPedInfiniteAmmoClip(ped, false)
        end,
    },
    aim = {
        intervalMs = 1000,
        run = function(ped)
            SetPedAccuracy(ped, 100)
        end,
        stop = function(ped)
            SetPedAccuracy(ped, 0)
        end,
    },
    clean_weapons = { intervalMs = 1000, run = cleanWeapon },

    -- Yourself: others
    invisible = {
        set = function(on)
            SetEntityVisible(PlayerPedId(), not on)
        end,
    },
    ignored = {
        intervalMs = 1000,
        run = function()
            SetEveryoneIgnorePlayer(PlayerId(), true)
        end,
        stop = function()
            SetEveryoneIgnorePlayer(PlayerId(), false)
        end,
    },
    no_hogtie = {
        intervalMs = 1000,
        run = function(ped)
            SetEntityCarryingFlag(ped, CAN_BE_HOGTIED_FLAG, false)
        end,
        stop = function(ped)
            SetEntityCarryingFlag(ped, CAN_BE_HOGTIED_FLAG, true)
        end,
    },
    no_melee = {
        intervalMs = 1000,
        run = function(ped)
            setMeleeAllowed(ped, false)
        end,
        stop = function(ped)
            setMeleeAllowed(ped, true)
        end,
    },
    waypoint = {
        intervalMs = 500,
        run = function(_, state)
            if not Admin.IsTrue(IsWaypointActive()) then return end

            local waypoint = GetWaypointCoords()
            local last = state.last
            local moved = not last or math.abs(waypoint.x - last.x) > 1.0 or math.abs(waypoint.y - last.y) > 1.0
            if moved and Admin.state.mode ~= "noclip" and Admin.state.mode ~= "freecam" and not Admin.GetSpectateTarget() then
                state.last = { x = waypoint.x, y = waypoint.y }
                Admin.Teleport(state.last)
            end
        end,
    },
    hud = {
        set = function(on)
            DisplayRadar(not on)
            DisplayHud(not on)
        end,
    },

    -- Horse
    horse_god = {
        intervalMs = 500,
        run = function(_, state)
            local horse = Admin.GetHorse()
            if horse == 0 then return end

            SetEntityInvincible(horse, true)
            state.horse = horse
        end,
        stop = function(_, state)
            if state.horse and Admin.IsTrue(DoesEntityExist(state.horse)) then
                SetEntityInvincible(state.horse, false)
            end
        end,
    },
    horse_run = {
        intervalMs = 0,
        run = function(ped)
            if Admin.IsTrue(IsPedOnMount(ped)) then
                pushRunning(GetMount(ped))
            end
        end,
    },
    horse_bars = {
        intervalMs = 500,
        run = function()
            local horse = Admin.GetHorse()
            if horse == 0 or Admin.IsTrue(IsEntityDead(horse)) then return end

            SetEntityHealth(horse, GetEntityMaxHealth(horse), 0)
            ChangePedStamina(horse, 100.0)
        end,
    },
    horse_cores = {
        intervalMs = 1000,
        run = function()
            local horse = Admin.GetHorse()
            if horse ~= 0 and not Admin.IsTrue(IsEntityDead(horse)) then
                Admin.FillCores(horse)
            end
        end,
    },
    horse_clean = {
        intervalMs = 1000,
        run = function()
            local horse = Admin.GetHorse()
            if horse ~= 0 then
                clean(horse)
            end
        end,
    },
    horse_no_ragdoll = {
        intervalMs = 500,
        run = function(_, state)
            local horse = Admin.GetHorse()
            if horse == 0 then return end

            SetPedCanRagdoll(horse, false)
            state.horse = horse
        end,
        stop = function(_, state)
            if state.horse and Admin.IsTrue(DoesEntityExist(state.horse)) then
                SetPedCanRagdoll(state.horse, true)
            end
        end,
    },
    horse_slopes = {
        intervalMs = 0,
        run = function(ped)
            if Admin.IsTrue(IsPedOnMount(ped)) then
                SetPedResetFlag(GetMount(ped), STEEP_SLOPES_FLAG, true)
            end
        end,
    },
    horse_calm = {
        intervalMs = 250,
        run = function()
            local horse = Admin.GetHorse()
            if horse ~= 0 and not Admin.IsTrue(IsEntityDead(horse)) then
                calm(horse)
            end
        end,
    },
    hooves = {
        intervalMs = 1000,
        run = function()
            setFlamingHooves(true)
        end,
        stop = function()
            setFlamingHooves(false)
        end,
    },

    -- Vehicle
    vehicle_god = {
        intervalMs = 500,
        run = function(_, state)
            local vehicle = getVehicle()
            if vehicle == 0 then return end

            setVehicleInvincible(vehicle, true)
            state.vehicle = vehicle
        end,
        stop = function(_, state)
            if state.vehicle and Admin.IsTrue(DoesEntityExist(state.vehicle)) then
                setVehicleInvincible(state.vehicle, false)
            end
        end,
    },
    super_drive = { intervalMs = 0, run = superDrive },
    super_brake = { intervalMs = 0, run = superBrake },
    hitched = {
        intervalMs = 1000,
        run = function(_, state)
            local vehicle = getVehicle()
            if vehicle == 0 then return end

            setHitched(vehicle, true)
            state.vehicle = vehicle
        end,
        stop = function(_, state)
            if state.vehicle and Admin.IsTrue(DoesEntityExist(state.vehicle)) then
                setHitched(state.vehicle, false)
            end
        end,
    },
}

-- The toggles whose loop runs now, by id
local runningToggles = {}

--- Turns a toggle on or off.
---@param name string The toggle's id, a key of TOGGLES.
---@param on boolean Whether the toggle is on.
function Admin.SetToggle(name, on)
    local toggle = TOGGLES[name]
    if not toggle then return end

    Admin.toggles[name] = on
    if toggle.set then
        toggle.set(on)
        return
    end

    if not on or runningToggles[name] then return end

    -- Run the toggle while it stays on, then put things back
    runningToggles[name] = true
    CreateThread(function()
        local state = {}
        while Admin.toggles[name] do
            toggle.run(PlayerPedId(), state)
            Wait(toggle.intervalMs)
        end

        if toggle.stop then
            toggle.stop(PlayerPedId(), state)
        end

        runningToggles[name] = nil
    end)
end

-- Every toggle starts off
for name in pairs(TOGGLES) do
    Admin.toggles[name] = false
end

--- Gives the player every weapon on the list, with some ammo.
function Admin.GiveAllWeapons()
    for _, group in ipairs(Admin.WEAPONS) do
        for _, entry in ipairs(group.models) do
            Admin.GiveWeapon(entry[1])
        end
    end
end

--- Fills every kind of ammo the player can carry, special ammo included.
function Admin.GiveAllAmmo()
    local ped = PlayerPedId()
    for _, ammo in ipairs(AMMO_TYPES) do
        AddAmmoToPedByType(ped, joaat(ammo), Config.ammoRounds, `ADD_REASON_DEFAULT`)
    end
end
