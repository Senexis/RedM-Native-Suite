-- What the admin menu does to the local player: player modes (Noclip, Freecam,
-- God Mode, Super Jump), Guarma, healing, the horse or vehicle, weapons, the
-- player's model, and what admins send: heals, teleports, freezing, warnings,
-- messages, announcements and the troll effects. The toggles are in toggles.lua

local UiApps <const> = NativeLib.Natives.UiApps
local UiStateMachine <const> = NativeLib.Natives.UiStateMachine
local Config <const> = ExampleAdminMenu.Config
local Admin <const> = ExampleAdminMenu.Admin

-- How long the bolas thrower stays before it is deleted
local BOLAS_FLIGHT_MS <const> = 1000

-- How long the player gets to leave a vehicle
local LEAVE_VEHICLE_MS <const> = 300

-- How long the player fades during a haunt
local HAUNT_FLICKER_MS <const> = 150

-- How long a haunt waits between fades
local HAUNT_PAUSE_MS <const> = 1350

-- How long the cougar stares before it vanishes
local COUGAR_STARE_MS <const> = 1500

-- Where Travel to Guarma lands, and where coming back lands without a mainland
-- position to return to (Saint Denis)
local GUARMA <const> = { x = 1269.72, y = -6855.16, z = 43.17 }
local MAINLAND <const> = { x = 2717.04, y = -1435.52, z = 46.22 }

-- The game's attribute indexes: health, stamina, dead eye
local HEALTH <const> = 0
local STAMINA <const> = 1
local DEADEYE <const> = 2
local CORES <const> = { HEALTH, STAMINA, DEADEYE }

-- The animals of the wild attack, as the game names their models
local ANIMALS <const> = { "a_c_wolf_small", "a_c_bearblack_01", "a_c_dogrufus_01" }

-- The controls blocked while Noclip or Freecam is on. The ones their prompts
-- show (move, jump, duck, sprint, reload) stay on, as the game hides a prompt
-- whose control is off; keepStill stops the player acting on those
local FLY_CONTROLS <const> = {
    `INPUT_MOVE_LR`,
    `INPUT_ATTACK`,
    `INPUT_AIM`,
    `INPUT_ENTER`,
    `INPUT_HORSE_EXIT`,
}

-- The controls only Freecam reads: looking around
local LOOK_CONTROLS <const> = { `INPUT_LOOK_LR`, `INPUT_LOOK_UD` }

-- How far Freecam turns each frame with a look control all the way, in degrees
local LOOK_SPEED_DEG <const> = 4.0

-- The control that steps Noclip and Freecam through their speeds
local SPEED_CONTROL <const> = `INPUT_RELOAD`

-- The speed Noclip and Freecam fly at, as an index of Config.flySpeedsM
local flySpeed = Config.flySpeedIndex

-- The UI apps whose launch turns Noclip and Freecam off: the suite's screens and
-- the game's menus. rewards and role_progression are left out, as their toasts
-- launch them too
local MENU_APPS <const> = {
    "shop_menu",
    "satchel",
    "abilities",
    "player_menu",
    "lobbies_menu",
    "pause_menu",
    "map",
    "stats_menu",
    "progress_menu",
    "leaderboards",
    "mp_mission_info",
    "weapon_locker",
    "hud_quick_select",
    "FAST_TRAVEL_MENU",
    "CRAFTING",
    "TRADER",
    "TRANSLATION_OVERLAY",
}

-- The UI state machines of the suite's screens that run without a UI app: the
-- catalog book, the camp ledger, the journal and the bounty board
local MENU_MACHINES <const> = { 0xF9E9025D, -1802590239, 0x8DF884A4, 0xAA5FE152 }

-- Freecam's cameras and the prompt lists of the flying controls on screen, as
-- sets, for the cleanup when the resource stops
local freecamCameras = {}
local flyPrompts = {}

--- Sets a ped's health, stamina and dead eye cores to full.
---@param ped integer The ped, the player's or their horse.
function Admin.FillCores(ped)
    for _, attribute in ipairs(CORES) do
        SetAttributeCoreValue(ped, attribute, 100)
    end
end

local fillCores = Admin.FillCores

--- Heals the local player to full, bringing them back first if they are dead.
function Admin.HealSelf()
    local ped = PlayerPedId()
    if Admin.IsTrue(IsEntityDead(ped)) then
        local position = GetEntityCoords(ped)
        NetworkResurrectLocalPlayer(position.x, position.y, position.z, GetEntityHeading(ped), false, false)
        ped = PlayerPedId()
    end

    ResurrectPed(ped)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    ClearPedBloodDamage(ped)
    RestorePlayerStamina(PlayerId(), 100.0)
    fillCores(ped)
end

--- Gets the text of the Speed prompt, with the speed flying is at now.
---@return string text
local function getSpeedText()
    return NativeShop.Translate("actions.flySpeed", { speed = Config.flySpeedsM[flySpeed] })
end

--- Shows the controls of Noclip or Freecam on screen, as prompts.
---@return integer[] prompts The prompts, for hideFlyControls.
---@return integer speedPrompt The Speed prompt, whose text follows the speed.
local function showFlyControls()
    local prompts = Admin.ShowControls({
        { "INPUT_MOVE_UD", NativeShop.GetText("actions.move") },
        { "INPUT_JUMP", NativeShop.GetText("actions.up") },
        { "INPUT_DUCK", NativeShop.GetText("actions.down") },
        { "INPUT_SPRINT", NativeShop.GetText("actions.faster") },
        { "INPUT_RELOAD", getSpeedText() },
    })
    flyPrompts[prompts] = true
    return prompts, prompts[#prompts]
end

--- Removes prompts showFlyControls showed.
---@param prompts integer[] The prompts.
local function hideFlyControls(prompts)
    Admin.HideControls(prompts)
    flyPrompts[prompts] = nil
end

--- Keeps the player from acting on the fly controls left on for their prompts.
--- Puts the weapon away and stands them up; the player is frozen in place.
---@param ped integer The player's ped.
local function keepStill(ped)
    local _, weapon = GetCurrentPedWeapon(ped, true, 0, false)
    if weapon and (weapon & 0xFFFFFFFF) ~= (`WEAPON_UNARMED` & 0xFFFFFFFF) then
        SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true, 0, false, false)
    end

    if Admin.IsTrue(GetPedCrouchMovement(ped)) then
        SetPedCrouchMovement(ped, false, 0, false)
    end
end

--- Blocks the controls flying reads for one frame, and steps to the next speed
--- when the Speed control is pressed.
---@param speedPrompt integer The Speed prompt.
local function readFlyControls(speedPrompt)
    for _, control in ipairs(FLY_CONTROLS) do
        DisableControlAction(0, control, false)
    end

    keepStill(PlayerPedId())

    if Admin.IsTrue(IsDisabledControlJustPressed(0, SPEED_CONTROL)) then
        flySpeed = flySpeed % #Config.flySpeedsM + 1
        Admin.SetControlText(speedPrompt, getSpeedText())
    end
end

--- Gets how far to fly this frame along a camera's direction, from the movement
--- controls.
---@param rotation vector3 The camera's rotation, in degrees.
---@return number x
---@return number y
---@return number z
local function getFlyStep(rotation)
    local pitch = math.rad(rotation.x)
    local heading = math.rad(rotation.z)
    local forward = GetDisabledControlNormal(0, `INPUT_MOVE_UD`) * -1.0
    local sideways = GetDisabledControlNormal(0, `INPUT_MOVE_LR`)
    local up = 0.0
    if Admin.IsTrue(IsDisabledControlPressed(0, `INPUT_JUMP`)) then
        up = 1.0
    elseif Admin.IsTrue(IsDisabledControlPressed(0, `INPUT_DUCK`)) then
        up = -1.0
    end

    local speed = Config.flySpeedsM[flySpeed] * GetFrameTime()
    if Admin.IsTrue(IsDisabledControlPressed(0, `INPUT_SPRINT`)) then
        speed = speed * Config.flySprintFactor
    end

    local x = (-math.sin(heading) * math.cos(pitch) * forward + math.cos(heading) * sideways) * speed
    local y = (math.cos(heading) * math.cos(pitch) * forward + math.sin(heading) * sideways) * speed
    local z = (math.sin(pitch) * forward + up) * speed
    return x, y, z
end

--- Checks whether a menu is on screen: a shop menu, the pause menu, or one of
--- MENU_APPS or MENU_MACHINES.
---@return boolean
local function isMenuOpen()
    if NativeShop.IsOpen() or Admin.IsTrue(IsPauseMenuActive()) then return true end

    for _, app in ipairs(MENU_APPS) do
        if UiApps.IsRunning(app) then return true end
    end

    for _, machine in ipairs(MENU_MACHINES) do
        if UiStateMachine.IsStateMachineCreated(machine) then return true end
    end

    return false
end

--- Creates a check for a menu opening, for a flying mode's loop. Only a menu
--- closed at the start and open later counts, so the admin menu still closing as
--- flying starts has to close first.
---@return fun(): boolean opened Whether a menu opened since the last call.
local function watchMenus()
    local open = isMenuOpen()
    return function()
        local now = isMenuOpen()
        local opened = now and not open
        open = now
        return opened
    end
end

--- Turns a flying mode off because a menu opened, as its blocked controls would
--- stay blocked under the menu. The notice is left out over a shop menu, which
--- shows no feed.
---@param mode string "noclip" or "freecam".
local function stopForMenu(mode)
    Admin.SetMode("normal")
    if not NativeShop.IsOpen() then
        NativeShop.Notify(NativeShop.GetText("actions.offForMenu", {
            label = Admin.MODE_NAMES[mode],
        }))
    end
end

--- Makes the player and their carrier pass through everything, unseen and unhurt,
--- or solid and visible again.
---@param entity integer The horse or vehicle the player is on, or their ped.
---@param on boolean Whether Noclip is on.
local function setNoclipBody(entity, on)
    local ped = PlayerPedId()
    SetEntityCollision(entity, not on, not on)
    FreezeEntityPosition(entity, on)
    SetEntityInvincible(ped, on)
    SetEntityVisible(ped, not on and not Admin.toggles.invisible)
    if entity ~= ped then
        SetEntityInvincible(entity, on)
        SetEntityVisible(entity, not on)
    end
end

--- Flies the entity every frame while Noclip stays on, with its controls on screen.
---@param entity integer The horse or vehicle the player is on, or their ped.
local function runNoclip(entity)
    local prompts, speedPrompt = showFlyControls()
    local menuOpened = watchMenus()
    while Admin.state.mode == "noclip" do
        if menuOpened() then
            stopForMenu("noclip")
            break
        end

        readFlyControls(speedPrompt)
        local rotation = GetGameplayCamRot(2)
        local x, y, z = getFlyStep(rotation)
        local position = GetEntityCoords(entity)
        SetEntityCoordsNoOffset(entity, position.x + x, position.y + y, position.z + z, true, true, true)
        SetEntityHeading(entity, rotation.z)
        Wait(0)
    end

    hideFlyControls(prompts)
end

--- Drops an entity onto the ground below it.
---@param entity integer The entity.
local function dropToGround(entity)
    local position = GetEntityCoords(entity)
    local found, groundZ = GetGroundZAndNormalFor_3dCoord(position.x, position.y, position.z)
    if Admin.IsTrue(found) then
        SetEntityCoords(entity, position.x, position.y, groundZ, false, false, false, false)
    end
end

--- Turns Noclip on or off for the player and the horse or vehicle they are on.
--- Turning it off drops them onto the ground below.
---@param on boolean Whether Noclip is on.
local function setNoclip(on)
    local entity = Admin.GetCarrier()
    setNoclipBody(entity, on)

    -- Fly while Noclip stays on, in a thread of its own
    if on then
        Admin.lastPosition = GetEntityCoords(entity)
        CreateThread(function()
            runNoclip(entity)
        end)
        return
    end

    -- Drop onto the ground below when it turns off
    dropToGround(entity)
end

--- Hands the view back to the player from a Freecam camera and lets them move.
---@param camera integer The camera.
---@param easeMs integer How long the view takes to move back; 0 cuts.
local function endFreecam(camera, easeMs)
    RenderScriptCams(false, easeMs > 0, easeMs, true, true, 0)
    SetCamActive(camera, false)
    DestroyCam(camera, false)
    freecamCameras[camera] = nil
    ClearFocus()
    FreezeEntityPosition(PlayerPedId(), false)
end

--- Runs Freecam while it is on: a camera of its own that flies anywhere and looks
--- around, while the player stays where they stand.
local function runFreecam()
    -- Start the camera where the game's camera is, and keep the player still
    local ped = PlayerPedId()
    local position = GetGameplayCamCoord()
    local rotation = GetGameplayCamRot(2)
    local pitch = rotation.x
    local heading = rotation.z
    local camera = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    freecamCameras[camera] = true
    SetCamCoord(camera, position.x, position.y, position.z)
    SetCamRot(camera, pitch, 0.0, heading, 2)
    SetCamActive(camera, true)
    RenderScriptCams(true, true, 500, true, true, 0)
    FreezeEntityPosition(ped, true)

    -- Look and fly every frame, with the controls on screen
    local prompts, speedPrompt = showFlyControls()
    local menuOpened = watchMenus()
    while Admin.state.mode == "freecam" do
        if menuOpened() then
            stopForMenu("freecam")
            break
        end

        readFlyControls(speedPrompt)
        for _, control in ipairs(LOOK_CONTROLS) do
            DisableControlAction(0, control, true)
        end

        heading = heading - GetDisabledControlNormal(0, `INPUT_LOOK_LR`) * LOOK_SPEED_DEG
        pitch = math.max(-89.0, math.min(89.0, pitch - GetDisabledControlNormal(0, `INPUT_LOOK_UD`) * LOOK_SPEED_DEG))
        local x, y, z = getFlyStep(vector3(pitch, 0.0, heading))
        position = vector3(position.x + x, position.y + y, position.z + z)
        SetCamCoord(camera, position.x, position.y, position.z)
        SetCamRot(camera, pitch, 0.0, heading, 2)
        SetFocusPosAndVel(position.x, position.y, position.z, 0.0, 0.0, 0.0)
        Wait(0)
    end

    hideFlyControls(prompts)
    endFreecam(camera, 500)
end

--- Sets whether the player can be hurt: no damage, critical hits, ragdolling,
--- lassoing or knockdowns.
---@param enabled boolean Whether God Mode is on.
local function setGodMode(enabled)
    local ped = PlayerPedId()
    SetEntityInvincible(ped, enabled)
    SetEntityCanBeDamaged(ped, not enabled)
    SetPlayerInvincible(PlayerId(), enabled)
    SetPedConfigFlag(ped, 2, enabled) -- PCF_NoCriticalHits
    SetPedCanRagdoll(ped, not enabled)
    SetPedCanBeLassoed(ped, not enabled)
    SetPedCanBeIncapacitated(ped, not enabled)
end

--- Runs every frame while Super Jump is on: higher jumps, faster running, full
--- stamina.
local function runSuperJump()
    while Admin.state.mode == "jump" do
        local player = PlayerId()
        SetSuperJumpThisFrame(player)
        SetPedMoveRateOverride(PlayerPedId(), Config.superJumpRunRate)
        RestorePlayerStamina(player, 100.0)
        Wait(0)
    end
end

--- Switches the player mode. Each mode turns the one before it off first.
---@param mode string "normal", "noclip", "freecam", "god" or "jump".
function Admin.SetMode(mode)
    local previous = Admin.state.mode
    if previous == mode then return end

    Admin.state.mode = mode
    if previous == "noclip" then
        setNoclip(false)
    elseif previous == "god" then
        setGodMode(false)
    end

    if mode == "noclip" then
        setNoclip(true)
    elseif mode == "freecam" then
        CreateThread(runFreecam)
    elseif mode == "god" then
        setGodMode(true)
    elseif mode == "jump" then
        CreateThread(runSuperJump)
    end
end

-- A stopping resource's threads end without their cleanup, so the player mode is
-- undone here: collision, visibility and movement back, the script camera off
AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end

    Admin.SetMode("normal")
    for prompts in pairs(flyPrompts) do
        hideFlyControls(prompts)
    end

    for camera in pairs(freecamCameras) do
        endFreecam(camera, 0)
    end
end)

-- Where the player was before Travel to Guarma
local mainlandPosition = nil

--- Travels to Guarma, or back to the mainland from there.
---@return boolean toGuarma True when the player went to Guarma.
function Admin.TravelGuarma()
    local here = GetEntityCoords(Admin.GetCarrier())
    if Admin.IsGuarma({ x = here.x, y = here.y, z = here.z }) then
        Admin.Teleport(mainlandPosition or MAINLAND)
        mainlandPosition = nil
        return false
    end

    mainlandPosition = { x = here.x, y = here.y, z = here.z }
    Admin.Teleport(GUARMA)
    return true
end

-- The horse or vehicle Spawn made last, removed by the next one
local spawned = nil

--- Deletes a horse or vehicle, with a wagon's draft animals: here when this client
--- owns it, else by the server.
---@param entity integer? The horse or vehicle; nil or gone does nothing.
local function deleteCarrier(entity)
    if not entity or not Admin.IsTrue(DoesEntityExist(entity)) then return end

    local entities = Admin.GetDraftAnimals(entity)
    entities[#entities + 1] = entity
    for _, each in ipairs(entities) do
        SetEntityAsMissionEntity(each, true, true)
        DeleteEntity(each)
    end

    -- Those this client could not delete
    local left = {}
    for _, each in ipairs(entities) do
        if Admin.IsTrue(DoesEntityExist(each)) then
            left[#left + 1] = each
        end
    end

    if #left > 0 then
        Admin.DeleteEntities(left)
    end
end

--- Waits for a new vehicle to be ready to sit in: created, and a wagon's draft
--- animals in their harness, up to two seconds.
---@param vehicle integer The vehicle.
local function waitForVehicle(vehicle)
    local harnesses = Citizen.InvokeNative(0x5B1A26BB18E7D451, GetEntityModel(vehicle), Citizen.ResultAsInteger()) or 0 -- _GET_NUM_DRAFT_VEHICLE_HARNESS_PED
    NativeShop.WaitFor(function()
        if not Admin.IsTrue(DoesEntityExist(vehicle)) then return false end

        return not Admin.IsTrue(IsDraftVehicle(vehicle)) or #Admin.GetDraftAnimals(vehicle) >= harnesses
    end, 2000)
end

--- Warps the player into a vehicle's driver seat, trying again for up to a second.
---@param ped integer The player's ped.
---@param vehicle integer The vehicle.
---@return boolean seated
local function seatDriver(ped, vehicle)
    return NativeShop.WaitFor(function()
        if GetVehiclePedIsIn(ped, false) ~= vehicle then
            SetPedIntoVehicle(ped, vehicle, -1)
        end

        return GetVehiclePedIsIn(ped, false) == vehicle
    end, 1000)
end

--- Spawns a horse or a vehicle by its model name and puts the player on it,
--- replacing the one they are on and the one spawned before.
---@param model string Such as "a_c_horse_arabian_white" or "wagon02x".
---@return boolean ok Whether it spawned.
---@return string? problem What went wrong, for the tooltip.
function Admin.Spawn(model)
    local hash = joaat(model)
    local isVehicle = Admin.IsTrue(IsModelAVehicle(hash))
    local isHorse = Admin.IsTrue(IsThisModelAHorse(hash))
    if not isVehicle and not isHorse then
        return false, NativeShop.GetText("actions.notHorseOrVehicle", { model = model })
    end

    if not Admin.LoadModel(hash) then
        return false, NativeShop.GetText("actions.didNotLoad", { model = model })
    end

    -- Delete the horse or vehicle the player is on, and the one spawned before
    local ped = PlayerPedId()
    local position = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local current = Admin.GetCarrier()
    if current ~= ped then
        deleteCarrier(current)
    end

    deleteCarrier(spawned)
    spawned = nil

    if not isVehicle then
        -- Spawn the horse where the player stands and put them on it
        local horse = CreatePed(hash, position.x, position.y, position.z, heading, true, false)
        SetRandomOutfitVariation(horse, true)
        SetPedOntoMount(ped, horse, -1)
        SetModelAsNoLongerNeeded(hash)
        spawned = horse
        return true
    end

    -- Hold the player still and out of the way while the vehicle and its draft
    -- animals appear where they stand, so neither knocks the other over
    FreezeEntityPosition(ped, true)
    SetEntityCollision(ped, false, false)
    local vehicle = CreateVehicle(hash, position.x, position.y, position.z, heading, true, false, false)
    SetModelAsNoLongerNeeded(hash)
    waitForVehicle(vehicle)
    if Admin.IsTrue(DoesEntityExist(vehicle)) then
        PlaceEntityOnGroundProperly(vehicle, true)
    end

    FreezeEntityPosition(ped, false)
    SetEntityCollision(ped, true, true)
    if not Admin.IsTrue(DoesEntityExist(vehicle)) or not seatDriver(ped, vehicle) then
        deleteCarrier(vehicle)
        return false, NativeShop.GetText("actions.couldNotSeat", { model = model })
    end

    spawned = vehicle
    return true
end

--- Repairs the vehicle, or heals and revives the horse, the player is on.
---@return boolean ok False when they are on neither.
function Admin.Fix()
    local ped = PlayerPedId()
    local entity = Admin.GetCarrier()
    if entity == ped then return false end

    if Admin.IsTrue(IsPedOnMount(ped)) then
        ResurrectPed(entity)
        SetEntityHealth(entity, GetEntityMaxHealth(entity))
        fillCores(entity)
    else
        SetVehicleFixed(entity)
        SetEntityHealth(entity, GetEntityMaxHealth(entity))
    end

    return true
end

--- Deletes the horse or vehicle the player is on, with a wagon's draft animals.
--- Ones this client does not own are deleted by the server.
---@return boolean ok False when they are on neither.
function Admin.DeleteCarrier()
    local ped = PlayerPedId()
    local entity = Admin.GetCarrier()
    if entity == ped then return false end

    deleteCarrier(entity)
    return true
end

--- Gets the player's horse for Bring Horse and Teleport to Horse, when they are
--- not riding it.
---@return integer? horse Nil when there is none to bring or ride.
---@return string? problem Why not, for the tooltip.
local function getHorseAway()
    local ped = PlayerPedId()
    if Admin.IsTrue(IsPedOnMount(ped)) then
        return nil, NativeShop.GetText("actions.youAreAlreadyRiding")
    end

    local horse = Admin.GetHorse()
    if horse == 0 then return nil, NativeShop.GetText("actions.youHaveNoHorse") end
    if Admin.IsTrue(IsEntityDead(horse)) then
        return nil, NativeShop.GetText("actions.yourHorseIsDead")
    end

    return horse
end

--- Brings the horse the player rode last to stand next to them.
---@return boolean ok Whether the horse came.
---@return string? problem Why it did not, for the tooltip.
function Admin.BringHorse()
    local horse, problem = getHorseAway()
    if not horse then return false, problem end

    local ped = PlayerPedId()
    local position = GetOffsetFromEntityInWorldCoords(ped, 2.0, 0.0, 0.0)
    SetEntityCoords(horse, position.x, position.y, position.z, false, false, false, false)
    SetEntityHeading(horse, GetEntityHeading(ped))
    return true
end

--- Puts the player on the horse they rode last, wherever it is.
---@return boolean ok Whether they are on it.
---@return string? problem Why not, for the tooltip.
function Admin.RideHorse()
    local horse, problem = getHorseAway()
    if not horse then return false, problem end

    local ped = PlayerPedId()
    local from = GetEntityCoords(ped)
    Admin.lastPosition = { x = from.x, y = from.y, z = from.z }
    SetPedOntoMount(ped, horse, -1, true)
    return true
end

--- Overpowers the horse's health and stamina for a while, as the game's horse
--- tonics do.
---@return boolean ok Whether the horse was boosted.
---@return string? problem Why it was not, for the tooltip.
function Admin.Boost()
    local ped = PlayerPedId()
    if not Admin.IsTrue(IsPedOnMount(ped)) then
        return false, NativeShop.GetText("actions.youCanOnlyBoost")
    end

    local horse = GetMount(ped)
    if Admin.IsTrue(IsAttributeCoreOverpowered(horse, HEALTH)) then
        return false, NativeShop.GetText("actions.thisHorseIsAlready")
    end

    -- Overpower its health and stamina, as a tonic does
    for _, attribute in ipairs({ HEALTH, STAMINA }) do
        EnableAttributeCoreOverpower(horse, attribute, 4000.0, true)
        EnableAttributeOverpower(horse, attribute, 4000.0, true)
    end

    AnimpostfxPlay("PlayerOverpower")
    return true
end

-- The model the player had before Change Model, for Reset Model
local originalModel = nil

--- Changes the player into another person or animal, by its model name.
---@param model string Such as "a_m_m_valfarmer_01" or "a_c_horse_arabian_white".
---@return boolean ok Whether it changed.
---@return string? problem What went wrong, for the tooltip.
function Admin.ChangeModel(model)
    local hash = joaat(model)
    if not Admin.IsTrue(IsModelValid(hash)) or Admin.IsTrue(IsModelAVehicle(hash)) then
        return false, NativeShop.GetText("actions.notPersonOrAnimal", { model = model })
    end

    if not Admin.LoadModel(hash) then
        return false, NativeShop.GetText("actions.didNotLoad", { model = model })
    end

    originalModel = originalModel or GetEntityModel(PlayerPedId())
    SetPlayerModel(PlayerId(), hash, false)
    SetRandomOutfitVariation(PlayerPedId(), true)
    SetModelAsNoLongerNeeded(hash)
    Admin.ReapplyToPed()
    return true
end

--- Changes the player back into the model they had before Change Model.
---@return boolean ok False when the model was never changed.
function Admin.ResetModel()
    if not originalModel or not Admin.LoadModel(originalModel) then return false end

    SetPlayerModel(PlayerId(), originalModel, false)
    SetRandomOutfitVariation(PlayerPedId(), true)
    SetModelAsNoLongerNeeded(originalModel)
    originalModel = nil
    Admin.ReapplyToPed()
    return true
end

--- Puts the player mode and toggles back on a new ped, after a model change.
function Admin.ReapplyToPed()
    if Admin.state.mode == "god" then
        setGodMode(true)
    end

    if Admin.toggles.invisible then
        SetEntityVisible(PlayerPedId(), false)
    end
end

--- Gives the player a weapon by its name, with some ammo, in their hand.
---@param name string Such as "WEAPON_REVOLVER_CATTLEMAN".
---@return boolean ok Whether the game knows the weapon.
function Admin.GiveWeapon(name)
    local hash = joaat(name:upper())
    if not Admin.IsTrue(IsWeaponValid(hash)) then return false end

    GiveWeaponToPed(PlayerPedId(), hash, Config.ammoRounds, true, true, 0, false, 0.5, 1.0, `ADD_REASON_DEFAULT`, true, 0.0, false)
    return true
end

--- Gives the weapon in the player's hand more ammo.
---@return boolean ok False when they hold no weapon.
function Admin.RefillAmmo()
    local ped = PlayerPedId()
    local _, weapon = GetCurrentPedWeapon(ped, true, 0, false)
    if not weapon or weapon == `WEAPON_UNARMED` then return false end

    AddAmmoToPed(ped, weapon, Config.ammoRounds, `ADD_REASON_DEFAULT`)
    return true
end

--- Takes every weapon the player carries.
function Admin.RemoveWeapons()
    RemoveAllPedWeapons(PlayerPedId(), true, true)
end

--- Kills the player at once, ending God Mode first.
function Admin.KillSelf()
    Admin.SetMode("normal")
    local ped = PlayerPedId()
    SetEntityInvincible(ped, false)
    SetEntityHealth(ped, 0, 0)
end

--- Wraps the player in bolas, thrown by an unseen stranger a few meters away.
local function throwBolas()
    local ped = PlayerPedId()
    local hash = `cs_brendacrawley`
    if not Admin.LoadModel(hash) then return end

    local target = GetEntityCoords(ped)
    local thrower = CreatePed(hash, target.x - 5.0, target.y, target.z, 0.0, false, false)
    SetModelAsNoLongerNeeded(hash)
    SetEntityVisible(thrower, false)
    local from = GetEntityCoords(thrower)
    ShootSingleBulletBetweenCoords(from.x, from.y, from.z, target.x, target.y, target.z, 0, true, `WEAPON_THROWN_BOLAS_IRONSPIKED`, thrower, false, false, 100.0, true)
    Wait(BOLAS_FLIGHT_MS)
    DeleteEntity(thrower)
end

--- Makes the player drunk for a while: a blurred screen and a stagger.
local function makeDrunk()
    AnimpostfxPlay("PlayerDrunkAberdeen")
    SetPedDrunkness(PlayerPedId(), true, 1.0)
    Wait(Config.drunkSeconds * 1000)
    AnimpostfxStop("PlayerDrunkAberdeen")
    SetPedDrunkness(PlayerPedId(), false, 0.0)
end

--- Spawns an animal at an offset from the player, facing them.
---@param model string The animal's model name.
---@param ahead number Meters in front of the player; negative is behind.
---@return integer? animal Nil when the model did not load.
local function spawnAnimal(model, ahead)
    local ped = PlayerPedId()
    local hash = joaat(model)
    if not Admin.LoadModel(hash) then return nil end

    local spot = GetOffsetFromEntityInWorldCoords(ped, 0.0, ahead, 0.0)
    local _, groundZ = GetGroundZAndNormalFor_3dCoord(spot.x, spot.y, spot.z + 10.0)
    local heading = GetEntityHeading(ped) + (ahead > 0 and 180.0 or 0.0)
    local animal = CreatePed(hash, spot.x, spot.y, groundZ or spot.z, heading, true, false)
    EquipMetaPedOutfitPreset(animal, 1, 0)
    SetModelAsNoLongerNeeded(hash)
    return animal
end

--- Sends a wild animal at the player from behind.
local function sendWildAttack()
    local animal = spawnAnimal(ANIMALS[math.random(#ANIMALS)], -15.0)
    if not animal then return end

    SetPedFleeAttributes(animal, 0, false)
    TaskCombatPed(animal, PlayerPedId(), 0, 16)
end

--- Turns every person and animal near the player against them.
local function turnEveryone()
    local ped = PlayerPedId()
    local here = GetEntityCoords(ped)
    for _, other in ipairs(GetGamePool("CPed")) do
        local isPlayer = Admin.IsTrue(IsPedAPlayer(other))
        if other ~= ped and not isPlayer and not Admin.IsTrue(IsEntityDead(other)) and #(here - GetEntityCoords(other)) <= Config.attackRangeM then
            ClearPedTasks(other, false, false)
            SetPedFleeAttributes(other, 0, false)
            TaskCombatPed(other, ped, 0, 16)
        end
    end
end

--- Throws the player off their horse or out of their wagon, or up in the air on
--- foot.
local function buckOff()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle ~= 0 then
        TaskLeaveVehicle(ped, vehicle, 4160)
        Wait(LEAVE_VEHICLE_MS)
    end

    SetEntityVelocity(ped, 0.0, 0.0, 3.5)
    SetPedToRagdoll(ped, 1500, 1500, 0, false, false, false)
end

--- Shakes the player's view and makes them flicker for a while, as if haunted.
local function haunt()
    local ped = PlayerPedId()
    local endsAt = GetGameTimer() + Config.hauntSeconds * 1000
    while GetGameTimer() < endsAt do
        ShakeGameplayCam("DRUNK_SHAKE", 0.5)
        SetEntityAlpha(ped, 120, false)
        Wait(HAUNT_FLICKER_MS)
        ResetEntityAlpha(ped)
        Wait(HAUNT_PAUSE_MS)
    end

    StopGameplayCamShaking(true)
end

--- Makes a cougar leap up in the player's face, and gone again a moment later.
local function jumpScare()
    local cougar = spawnAnimal("a_c_cougar_01", 1.5)
    ShakeGameplayCam("SMALL_EXPLOSION_SHAKE", 1.2)
    if not cougar then return end

    SetBlockingOfNonTemporaryEvents(cougar, true)
    TaskTurnPedToFaceEntity(cougar, PlayerPedId(), COUGAR_STARE_MS, 0.0, 0.0, 0.0)
    Wait(COUGAR_STARE_MS)
    DeleteEntity(cougar)
end

--- Turns the player's handcuffs on or off.
local function toggleHandcuffs()
    local ped = PlayerPedId()
    SetEnableHandcuffs(ped, not Admin.IsTrue(IsPedCuffed(ped)), false)
end

--- Blurs and colors the player's screen for a while.
local function makeHigh()
    AnimpostfxPlay("MP_BountyLagrasSwamp")
    Wait(Config.highSeconds * 1000)
    AnimpostfxStop("MP_BountyLagrasSwamp")
end

-- What each troll does to the player it is sent to
local TROLLS <const> = {
    drunk = makeDrunk,
    high = makeHigh,
    fire = function()
        StartEntityFire(PlayerPedId())
    end,
    lightning = function()
        local position = GetEntityCoords(PlayerPedId())
        ForceLightningFlashAtCoords(position.x, position.y, position.z, -1.0)
    end,
    attack = sendWildAttack,
    everyone = turnEveryone,
    ragdoll = function()
        SetPedToRagdoll(PlayerPedId(), 5000, 5000, 0, false, false, false)
    end,
    buck = buckOff,
    stamina = function()
        ChangePedStamina(PlayerPedId(), -1000.0)
    end,
    heaven = function()
        local ped = PlayerPedId()
        local position = GetEntityCoords(ped)
        SetEntityCoords(ped, position.x, position.y, position.z + 200.0, false, false, false, false)
    end,
    cuff = toggleHandcuffs,
    invisible = function()
        local ped = PlayerPedId()
        SetEntityVisible(ped, not Admin.IsTrue(IsEntityVisible(ped)))
    end,
    haunt = haunt,
    scare = jumpScare,
    kill = function()
        SetEntityHealth(PlayerPedId(), 0, 0)
    end,
    bolas = throwBolas,
}

RegisterNetEvent(ExampleAdminMenu.NAME .. ":troll", function(kind)
    if TROLLS[kind] then
        TROLLS[kind]()
    end
end)

RegisterNetEvent(ExampleAdminMenu.NAME .. ":heal", function(adminName)
    Admin.HealSelf()
    NativeShop.Notify(NativeShop.GetText("actions.healedYou", { admin = adminName }))
end)

-- Go To moves the admin
-- Bring and Send Back move the player, and say who did it
RegisterNetEvent(ExampleAdminMenu.NAME .. ":teleport", function(position, notice)
    if notice then
        NativeShop.Notify(notice)
    end

    Admin.Teleport(position)
end)

-- Ride Along: the admin goes to the player, then takes a free seat in their
-- vehicle
RegisterNetEvent(ExampleAdminMenu.NAME .. ":rideAlong", function(networkId, position)
    -- Go there first, so the game streams the vehicle in
    Admin.Teleport(position)
    local vehicle = 0
    NativeShop.WaitFor(function()
        vehicle = Admin.IsTrue(NetworkDoesNetworkIdExist(networkId)) and NetworkGetEntityFromNetworkId(networkId) or 0
        return vehicle ~= 0
    end, 5000)

    -- Sit in the first free passenger seat
    for seat = 0, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        if vehicle ~= 0 and Admin.IsTrue(IsVehicleSeatFree(vehicle, seat)) then
            SetPedIntoVehicle(PlayerPedId(), vehicle, seat)
            return
        end
    end

    NativeShop.Notify(NativeShop.GetText("actions.theirVehicleHasNo"))
end)

RegisterNetEvent(ExampleAdminMenu.NAME .. ":frozen", function(isFrozen)
    local ped = PlayerPedId()
    if isFrozen then
        TaskLeaveAnyVehicle(ped, 0, 16)
    end

    FreezeEntityPosition(ped, isFrozen)
    NativeShop.Notify(isFrozen and NativeShop.GetText("actions.anAdminHasFrozen") or NativeShop.GetText("actions.anAdminHasUnfrozen"))
end)

-- Give Weapon, Refill Ammo and Remove Weapons, sent by an admin
RegisterNetEvent(ExampleAdminMenu.NAME .. ":weapons", function(action, weapon)
    if action == "give" then
        Admin.GiveWeapon(weapon)
    elseif action == "ammo" then
        Admin.RefillAmmo()
    elseif action == "remove" then
        Admin.RemoveWeapons()
    elseif action == "all" then
        Admin.GiveAllWeapons()
    elseif action == "allAmmo" then
        Admin.GiveAllAmmo()
    end
end)

RegisterNetEvent(ExampleAdminMenu.NAME .. ":announcement", function(adminName, message)
    Admin.ShowShard(NativeShop.GetText("actions.announcement", { admin = adminName }), message)
end)

RegisterNetEvent(ExampleAdminMenu.NAME .. ":warned", function(adminName, reason)
    Admin.ShowShard(NativeShop.GetText("actions.warning"), NativeShop.GetText("actions.warnedYou", { admin = adminName, reason = reason }), Config.warningMs)
end)

RegisterNetEvent(ExampleAdminMenu.NAME .. ":message", function(from, message)
    NativeShop.Notify(
        NativeShop.GetText("actions.message", {
            name = from,
            message = message,
        }),
        Config.messageMs
    )
end)

RegisterNetEvent(ExampleAdminMenu.NAME .. ":notice", function(text)
    NativeShop.Notify(text)
end)

RegisterNetEvent(ExampleAdminMenu.NAME .. ":staff", function(adminName, message)
    NativeShop.Notify(
        NativeShop.GetText("actions.staffMessage", {
            admin = adminName,
            message = message,
        }),
        Config.messageMs
    )
end)
