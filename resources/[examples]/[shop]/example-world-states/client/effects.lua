-- Applies the world states to the game. It works out what every entry wants at
-- the values the server sent, compares that with what it applied before and
-- makes only the calls that differ, a few each frame. The first time it changes
-- something it remembers how the game had it, so it can put that back when no
-- entry wants it any more, and when the resource stops

local States <const> = ExampleWorldStates.States
local EntitySets <const> = ExampleWorldStates.EntitySets
local WorldStates <const> = ExampleWorldStates.WorldStates
local Config <const> = ExampleWorldStates.Config

---@class Effects
local Effects = {}
ExampleWorldStates.Effects = Effects

-- How often the pass loop looks for changes
local IDLE_INTERVAL_MS <const> = 100

-- The door states DoorSystemSetDoorState takes, by name
local DOOR_STATES <const> = { unlocked = 0, locked = 1, breakable = 2 }

-- The mainland's world settings, which Guarma and story mode's Colter change
local WORLD_DEFAULTS <const> = {
    waterType = 0,
    guarmaHorizon = false,
    minimapZone = `WORLD`,
    snowCoverage = 0,
}

-- How many times the interior check puts back a set that something else
-- switched while its interior stayed loaded, before it leaves that set alone
local MAX_SET_FIGHTS <const> = 3

-- The flags the online script gives its path and scenario blockers
local BLOCKER_FLAGS <const> = 7
local SCENARIO_BLOCKER_FLAGS <const> = 15

--- Writes a value out for the trace, tables with their fields.
---@param value any The value.
---@return string text
local function describeValue(value)
    if type(value) ~= "table" then return tostring(value) end

    local parts = {}
    for key, field in pairs(value) do
        parts[#parts + 1] = ("%s=%s"):format(tostring(key), describeValue(field))
    end

    table.sort(parts)
    return ("{ %s }"):format(table.concat(parts, ", "))
end

--- Prints a game call this resource makes, when the worldstates_trace convar
--- is 1, so the log before a crash shows what changed last.
---@param action string What it does, such as "set" or "revert".
---@param kind string The effect kind.
---@param target any The target.
---@param value any The value.
local function trace(action, kind, target, value)
    if GetConvarInt("worldstates_trace", 0) ~= 1 then return end

    local name = tostring(target)
    if math.type(target) == "integer" then
        name = kind == "native" and ("0x%016X"):format(target) or ("0x%08X"):format(target & 0xFFFFFFFF)
    end

    print(("[ExampleWorldStates] Trace %d: %s %s %s %s"):format(GetGameTimer(), action, kind, name, describeValue(value)))
end

--- Checks whether a native's answer means yes; natives answer true or 1.
---@param value any The native's answer.
---@return boolean
local function isTrue(value)
    return value == true or value == 1
end

Effects.IsTrue = isTrue

-- The overrides the server last sent, by entry id
local overrides = {}

-- Whether the server's overrides have arrived
local synced = false

-- Whether the overrides changed since the last pass started
local dirty = false

-- How many calls the current pass still has to make
local pending = 0

-- The clashes at the current values, see States.Resolve
local clashes = {}

-- What this resource set, as { value, original } by kind and target
local applied = {}
for _, kind in ipairs(States.targetKinds) do
    applied[kind] = {}
end

-- The value each entry had in the last pass, to run its natives on a change
local sides = {}

-- The blockers, volumes and zones this resource created, by kind and name
local created = {
    navmeshBlockers = {},
    navmeshVolumes = {},
    scenarioBlockers = {},
    volumes = {},
    speedZones = {},
}

-- The natives world_states.lua lists in an entry's natives, by the database name
-- each call starts with
local NATIVE_CALLS <const> = {
    CLEAR_AREA = function(x, y, z, radius, flags)
        ClearArea(x, y, z, radius, flags)
    end,
    _MAP_DISCOVER_REGION = function(discovery)
        MapDiscoverRegion(discovery)
    end,
    _MAP_DISCOVERY_SET_ENABLED = function(discovery)
        MapDiscoverySetEnabled(discovery)
    end,
    _0x4BDEBEA5702B97A9 = function(...)
        Citizen.InvokeNative(0x4BDEBEA5702B97A9, ...) -- _0x4BDEBEA5702B97A9
    end,
    _0x6C3F12ECEB6D2E2A = function(...)
        Citizen.InvokeNative(0x6C3F12ECEB6D2E2A, ...) -- _0x6C3F12ECEB6D2E2A
    end,
    _0xAFE2AE66F6251C66 = function(...)
        Citizen.InvokeNative(0xAFE2AE66F6251C66, ...) -- _0xAFE2AE66F6251C66
    end,
}

-- The guard zone natives that give a zone each of its volumes, by the zone's
-- field, in the order the location scripts set them
local GUARD_ZONE_ROLES <const> = {
    {
        field = "registrationStart",
        set = function(name, volume)
            SetGuardZoneVolumeRegistrationStart(name, volume)
        end,
    },
    {
        field = "restricted",
        set = function(name, volume)
            SetGuardZoneVolumeRestricted(name, volume)
        end,
    },
    {
        field = "warning",
        set = function(name, volume)
            SetGuardZoneVolumeWarning(name, volume)
        end,
    },
    {
        field = "threat",
        set = function(name, volume)
            SetGuardZoneVolumeThreat(name, volume)
        end,
    },
    {
        field = "registrationEnd",
        set = function(name, volume)
            SetGuardZoneVolumeRegistrationEnd(name, volume)
        end,
    },
}

-- The Map Pieces lists' values, which win over the world states: by kind,
-- then by piece key (hashes unsigned), see States.GetPieceKey
local pieces = {}

-- Whether each entity set should be active, by kind ("entitySets" or
-- "interiorSets") and key, as the interior check switches them whenever their
-- interior is loaded
local wantedSets = { entitySets = {}, interiorSets = {} }

-- The interior check's record of each wanted set: whether it matched with its
-- interior loaded last time, and how often something else switched it since
local settledSets = { entitySets = {}, interiorSets = {} }
local setFights = { entitySets = {}, interiorSets = {} }

-- The entity sets entity_sets.lua has no entry for, warned about once
local unknownSets = {}

-- How many times the map piece check asks again for a map piece the game
-- doesn't have as it was set, before leaving it
local MAX_IPL_TRIES <const> = 3

-- How many times the map piece check has asked again for each map piece since
-- it was last set, by hash
local iplTries = {}

-- ===================================================================
-- Entity Sets
-- ===================================================================

--- Gets the interior an entity set belongs to.
---@param entitySet table The set's entry in EntitySets.
---@return integer? interior Nil when it is not loaded.
local function getInterior(entitySet)
    local coords = entitySet.coords
    local interior
    if entitySet.interior then
        interior = GetInteriorAtCoordsWithTypehash(coords.x, coords.y, coords.z, entitySet.interior)
    else
        interior = GetInteriorAtCoords(coords.x, coords.y, coords.z)
    end

    if not isTrue(IsValidInterior(interior)) then return nil end
    if entitySet.refresh and not isTrue(IsInteriorReady(interior)) then return nil end

    return interior
end

--- Gets where an entity set is and its name: a world states' set by name from
--- EntitySets, or one of the Map Pieces lists' interior sets by its key.
---@param kind string "entitySets" or "interiorSets".
---@param key string The set's name, or its key in MapElements.interiorSets.
---@return table? entitySet { coords, interior, refresh }; nil when unknown.
---@return string name The set's name.
local function getSet(kind, key)
    if kind == "entitySets" then return EntitySets[key], key end

    local info = ExampleWorldStates.MapElements.interiorSets[key]
    if not info then return nil, key end

    info.definition = info.definition or { coords = info[2], interior = info[3] }
    return info.definition, info[1]
end

--- Switches an entity set on or off, when its interior is loaded.
---@param kind string "entitySets" or "interiorSets".
---@param key string The set's name or key, see getSet.
---@param on boolean Whether it should be active.
---@return string? result "switched", "matched", or nil (interior unloaded).
local function switchSet(kind, key, on)
    local entitySet, name = getSet(kind, key)
    if not entitySet then
        if not unknownSets[key] then
            unknownSets[key] = true
            print(("[ExampleWorldStates] Warning: The entity set is not in entity_sets.lua. Ignoring it.\n  Set: %s"):format(key))
        end

        return nil
    end

    local interior = getInterior(entitySet)
    if not interior then return nil end
    if isTrue(IsInteriorEntitySetActive(interior, name)) == on then return "matched" end

    trace("switch", kind, key, on)
    if on then
        ActivateInteriorEntitySet(interior, name, 0)
    else
        DeactivateInteriorEntitySet(interior, name, true)
    end

    -- Sets that change the interior's lights refresh it, as the script does
    if entitySet.refresh then
        Citizen.InvokeNative(0x2533F2AB0EB9C6F9, interior, on and 1 or 0) -- _0x2533F2AB0EB9C6F9
        Citizen.InvokeNative(0xFE2B3D5500B1B2E4, interior, on and 1 or 0) -- _0xFE2B3D5500B1B2E4
    end

    return "switched"
end

--- Switches one wanted set again and counts how often it was switched back by
--- something else, warning once when it keeps happening.
---@param kind string "entitySets" or "interiorSets".
---@param key string The set's name or key, see getSet.
---@param on boolean Whether the set is wanted on.
local function checkSet(kind, key, on)
    local settled = settledSets[kind]
    local fights = setFights[kind]
    local result = switchSet(kind, key, on)
    if result == "switched" and settled[key] then
        fights[key] = (fights[key] or 0) + 1
        if fights[key] == MAX_SET_FIGHTS then
            print(("[ExampleWorldStates] Warning: Something else keeps switching an entity set back. Leaving it alone.\n  Set: %s"):format(key))
        end
    end

    settled[key] = result ~= nil
end

--- Switches the wanted sets of one kind again, as their interiors load. A set
--- something else keeps switching back is left alone after a few tries.
---@param kind string "entitySets" or "interiorSets".
local function checkSets(kind)
    local fights = setFights[kind]
    for key, on in pairs(wantedSets[kind]) do
        if (fights[key] or 0) < MAX_SET_FIGHTS then
            checkSet(kind, key, on)
        end
    end
end

--- Gets whether an entity set is active now.
---@param kind string "entitySets" or "interiorSets".
---@param key string The set's name or key, see getSet.
---@return boolean? active Nil when its interior is not loaded.
local function isSetActive(kind, key)
    local entitySet, name = getSet(kind, key)
    local interior = entitySet and getInterior(entitySet)
    if not interior then return nil end

    return isTrue(IsInteriorEntitySetActive(interior, name))
end

-- ===================================================================
-- Doors
-- ===================================================================

--- Applies a door's value: its state, how far open it is, how fast it swings
--- and its flags. "released" hands the door back to the game.
---@param door integer The door's hash.
---@param value string|table The door's value, see world_states.lua.
local function setDoor(door, value)
    if value == "released" then
        if isTrue(IsDoorRegisteredWithSystem(door)) then
            RemoveDoorFromSystem(door)
        end

        return
    end

    if not isTrue(IsDoorRegisteredWithSystem(door)) then
        AddDoorToSystemNew(door, true, false, false, 0, 0, false)
    end

    local fields = type(value) == "string" and { state = value, openRatio = 0.0 } or value
    if fields.clearFlags then
        Citizen.InvokeNative(0x0C0A373D181BF900, door) -- _0x0C0A373D181BF900
    end

    if fields.rate then
        DoorSystemSetAutomaticRate(door, fields.rate)
    end

    if fields.openRatio then
        DoorSystemSetOpenRatio(door, fields.openRatio, true)
    end

    if fields.state then
        DoorSystemSetDoorState(door, DOOR_STATES[fields.state])
    end

    if fields.flags then
        Citizen.InvokeNative(0x7F458B543006C8FE, door, fields.flags) -- _0x7F458B543006C8FE
    end

    if fields.shut then
        DoorSystemForceShut(door, true)
    end
end

-- ===================================================================
-- Blockers
-- ===================================================================

--- Removes a blocker or volume this resource created.
---@param kind string "navmeshBlockers", "navmeshVolumes" or "scenarioBlockers".
---@param name string The blocker's name.
local function removeBlocker(kind, name)
    local handle = created[kind][name]
    if not handle then return end

    created[kind][name] = nil
    if kind == "navmeshBlockers" then
        -- The game can drop a blocker by itself, so it is checked first; the
        -- removal takes a pointer to the handle
        local ok, reason = pcall(function()
            if isTrue(Citizen.InvokeNative(0x0EAEB0DB4B132399, handle, Citizen.ResultAsInteger())) then -- DOES_NAVMESH_BLOCKING_OBJECT_EXIST
                Citizen.InvokeNative(0x46399A7895957C0E, Citizen.PointerValueIntInitialized(handle)) -- REMOVE_NAVMESH_BLOCKING_OBJECT
            end
        end)
        if not ok then
            print(("[ExampleWorldStates] Warning: A path blocker could not be removed.\n  Blocker: %s\n  %s"):format(name, tostring(reason)))
        end
    elseif kind == "navmeshVolumes" then
        RemoveNavmeshBlockingVolume(handle)
        DeleteVolume(handle)
    else
        RemoveScenarioBlockingArea(handle, false)
    end
end

--- Creates a blocker or volume, replacing the one this resource made before.
--- false only removes it.
---@param kind string "navmeshBlockers", "navmeshVolumes" or "scenarioBlockers".
---@param name string The blocker's name.
---@param value table|false The blocker, see world_states.lua.
local function setBlocker(kind, name, value)
    removeBlocker(kind, name)
    if not value then return end

    if kind == "navmeshBlockers" then
        local coords = value.coords
        local size = value.size
        created[kind][name] = Citizen.InvokeNative(0xFCD5C8E06E502F5A, coords.x + 0.0, coords.y + 0.0, coords.z + 0.0, size.x + 0.0, size.y + 0.0, size.z + 0.0, value.headingRad + 0.0, false, BLOCKER_FLAGS, Citizen.ResultAsInteger()) -- ADD_NAVMESH_BLOCKING_OBJECT
    elseif kind == "navmeshVolumes" then
        local coords = value.coords
        local rotation = value.rotation
        local scale = value.scale
        local volume = CreateVolumeCylinder(coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z)
        AddNavmeshBlockingVolume(volume, BLOCKER_FLAGS)
        created[kind][name] = volume
    else
        local min = value.min
        local max = value.max
        created[kind][name] = AddScenarioBlockingArea(min.x, min.y, min.z, max.x, max.y, max.z, false, SCENARIO_BLOCKER_FLAGS)
    end
end

-- ===================================================================
-- Volumes
-- ===================================================================

--- Adds one box, cylinder or sphere to a volume aggregate.
---@param handle integer The aggregate.
---@param part table The part, see world_states.lua.
local function addVolumePart(handle, part)
    local coords = part.coords
    local rotation = part.rotation
    local scale = part.scale
    if part.shape == "box" then
        AddBoxVolumeToVolumeAggregate(handle, coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z)
    elseif part.shape == "cylinder" then
        AddCylinderVolumeToVolumeAggregate(handle, coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z)
    else
        AddSphereVolumeToVolumeAggregate(handle, coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z)
    end
end

--- Makes one box, cylinder or sphere volume.
---@param value table The volume, see world_states.lua.
---@return integer handle The volume.
local function createVolume(value)
    local coords = value.coords
    local rotation = value.rotation
    local scale = value.scale
    if value.shape == "box" then
        return Citizen.InvokeNative(0xDF85637F22706891, coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z, Citizen.ResultAsInteger()) -- CREATE_VOLUME_BOX
    elseif value.shape == "cylinder" then
        return Citizen.InvokeNative(0x0522D4774B82E3E6, coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z, Citizen.ResultAsInteger()) -- CREATE_VOLUME_CYLINDER
    end

    return Citizen.InvokeNative(0xB3FB80A32BAE3065, coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z, Citizen.ResultAsInteger()) -- CREATE_VOLUME_SPHERE
end

--- Makes one box, cylinder or sphere volume with the name the location scripts
--- give it.
---@param value table The volume, see world_states.lua.
---@return integer handle The volume.
local function createNamedVolume(value)
    local coords = value.coords
    local rotation = value.rotation
    local scale = value.scale
    if value.shape == "box" then
        return Citizen.InvokeNative(0xF68485C7495D848E, coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z, value.name, Citizen.ResultAsInteger()) -- _CREATE_VOLUME_BOX_WITH_CUSTOM_NAME
    elseif value.shape == "cylinder" then
        return Citizen.InvokeNative(0xDF1E350EDDF06E59, coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z, value.name, Citizen.ResultAsInteger()) -- _CREATE_VOLUME_CYLINDER_WITH_CUSTOM_NAME
    end

    return Citizen.InvokeNative(0x10157BC3247FF3BA, coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z, value.name, Citizen.ResultAsInteger()) -- _CREATE_VOLUME_SPHERE_WITH_CUSTOM_NAME
end

--- Makes a volume's shape: one box, cylinder or sphere, an aggregate of them,
--- or an anti-grief volume.
---@param value table The volume, see world_states.lua.
---@return integer handle
local function createVolumeShape(value)
    if value.antiGrief then
        local coords = value.coords
        local rotation = value.rotation
        local scale = value.scale
        local volumeType = value.shape == "cylinder" and `VOLCYLINDER` or `VOLBOX`
        return Citizen.InvokeNative(0x0EB78C2B156635B1, volumeType, coords.x, coords.y, coords.z, rotation.x, rotation.y, rotation.z, scale.x, scale.y, scale.z, Citizen.ResultAsInteger()) -- _CREATE_ANTI_GRIEF_VOLUME
    end

    if value.shape == "aggregate" then
        local handle
        if value.name then
            handle = Citizen.InvokeNative(0x5D580DE6398BB162, value.name, Citizen.ResultAsInteger()) -- _CREATE_VOLUME_AGGREGATE_WITH_CUSTOM_NAME
        else
            handle = Citizen.InvokeNative(0x59F6F5C1D129F106, Citizen.ResultAsInteger()) -- CREATE_VOLUME_AGGREGATE
        end

        for _, part in ipairs(value.parts) do
            addVolumePart(handle, part)
        end

        return handle
    end

    if value.name then return createNamedVolume(value) end
    return createVolume(value)
end

-- The guard zones this resource made, by name: their values, to make them
-- again when one of their volumes is made again
local guardZoneValues = {}

--- Gets the names of the guard zones this resource made that use a volume.
---@param volume string The volume's name in the effects.
---@return string[] names
local function getGuardZonesUsing(volume)
    local names = {}
    for name, value in pairs(guardZoneValues) do
        for _, role in ipairs(GUARD_ZONE_ROLES) do
            if value[role.field] == volume then
                names[#names + 1] = name
                break
            end
        end
    end

    return names
end

--- Makes a guard zone from volumes this resource made: the law warns, then
--- turns on players who go further in.
---@param name string The zone's name.
---@param value table The zone, see world_states.lua.
local function setGuardZone(name, value)
    guardZoneValues[name] = value
    RemoveGuardZone(name)
    CreateGuardZone(name)
    for _, role in ipairs(GUARD_ZONE_ROLES) do
        local volume = value[role.field] and created.volumes[value[role.field]]
        if volume then
            role.set(name, volume.handle)
        end
    end

    if value.position then
        local position = value.position
        SetGuardZonePosition(name, position.x, position.y, position.z)
    end
end

--- Removes a volume this resource made, with what was done to it. Guard zones
--- using it go first, so the game never holds a deleted volume, and come back
--- with it.
---@param name string The volume's name in the effects.
local function removeVolume(name)
    local entry = created.volumes[name]
    if not entry then return end

    for _, zone in ipairs(getGuardZonesUsing(name)) do
        RemoveGuardZone(zone)
    end

    created.volumes[name] = nil
    local handle = entry.handle
    local value = entry.value
    if value.spawnRestriction then
        RemoveAmbientSpawnRestriction(handle)
    end

    if value.avoidance then
        RemoveAmbientAvoidanceRestriction(handle)
    end

    if value.pathBlocking then
        RemoveNavmeshBlockingVolume(handle)
    end

    if value.spawnExclusion then
        NetworkSpawnConfigRemoveExclusionVolume(handle)
    end

    DeleteVolume(handle)
end

--- Makes a volume, replacing this resource's earlier one, with the location
--- script's restrictions, path blocking, relationship and respawn exclusion.
---@param name string The volume's name in the effects.
---@param value table The volume, see world_states.lua.
local function setVolume(name, value)
    removeVolume(name)

    local handle = createVolumeShape(value)
    created.volumes[name] = { handle = handle, value = value }
    if value.spawnRestriction then
        AddAmbientSpawnRestriction(handle, table.unpack(value.spawnRestriction))
    end

    if value.avoidance then
        AddAmbientAvoidanceRestriction(handle, table.unpack(value.avoidance))
    end

    if value.populationRestriction then
        local arguments = value.populationRestriction
        Citizen.InvokeNative(0x2161278C6322F740, arguments[1], arguments[2], arguments[3], arguments[4], arguments[5], handle) -- _0x2161278C6322F740
    end

    if value.pathBlocking then
        AddNavmeshBlockingVolume(handle, value.pathBlocking)
    end

    if value.relationship then
        SetVolumeRelationship(handle, value.relationship)
    end

    if value.spawnExclusion then
        NetworkSpawnConfigAddExclusionVolume(handle)
    end

    if value.antiGrief then
        SetAntiGriefVolumeBlocksPlayer(handle, value.antiGrief.player == true)
        SetAntiGriefVolumeBlocksHorse(handle, value.antiGrief.horse == true)
    end

    for _, zone in ipairs(getGuardZonesUsing(name)) do
        setGuardZone(zone, guardZoneValues[zone])
    end
end

--- Removes a road speed zone this resource made.
---@param name string The zone's name in the effects.
local function removeSpeedZone(name)
    local handle = created.speedZones[name]
    if not handle then return end

    created.speedZones[name] = nil
    RemoveRoadNodeSpeedZone(handle)
end

-- ===================================================================
-- Kinds
-- ===================================================================

--- Creates the handlers of a blocker kind.
---@param kind string "navmeshBlockers", "navmeshVolumes" or "scenarioBlockers".
---@return table handlers { set, revert }
local function createBlockerKind(kind)
    return {
        set = function(name, value)
            setBlocker(kind, name, value)
        end,
        revert = function(name)
            removeBlocker(kind, name)
        end,
    }
end

--- Creates the handlers of a kind of entity sets, which the interior check
--- switches again whenever their interior loads.
---@param kind string "entitySets" or "interiorSets".
---@return table handlers { get, set, revert }
local function createSetKind(kind)
    return {
        get = function(key)
            return isSetActive(kind, key)
        end,
        set = function(key, on)
            wantedSets[kind][key] = on
            setFights[kind][key] = nil
            settledSets[kind][key] = switchSet(kind, key, on) ~= nil
        end,
        revert = function(key, original)
            wantedSets[kind][key] = nil
            setFights[kind][key] = nil
            settledSets[kind][key] = nil
            if original ~= nil then
                switchSet(kind, key, original)
            end
        end,
    }
end

-- How each kind of effect reads, sets and puts back its targets. get reads how
-- the game has a target, so revert can put it back; kinds the game can't tell
-- have their own revert, or are left as they are
local KINDS <const> = {
    ipls = {
        get = function(hash)
            return isTrue(IsIplActiveHash(hash))
        end,
        set = function(hash, on)
            if on then
                RequestIplHash(hash)
            else
                RemoveIplHash(hash)
            end
        end,
    },
    navmeshes = {
        get = function(name)
            return isTrue(Citizen.InvokeNative(0x5AC0944C156E5F44, name, Citizen.ResultAsInteger())) -- _NAVMESH_IS_SWAP_ACTIVE
        end,
        set = function(name, on)
            if on then
                NavmeshActivateSwap(name)
            else
                NavmeshDeactivateSwap(name)
            end
        end,
    },
    entitySets = createSetKind("entitySets"),
    interiorSets = createSetKind("interiorSets"),
    vegModifiers = {
        get = function(hash)
            return isTrue(Citizen.InvokeNative(0xDE9BAD3292AA6D5E, hash, Citizen.ResultAsInteger())) -- _IS_STATIC_VEG_MODIFIER_ENABLED
        end,
        set = function(hash, on)
            if on then
                EnableStaticVegModifier(hash)
            else
                DisableStaticVegModifier(hash)
            end
        end,
    },
    scenarioGroups = {
        get = function(group)
            if type(group) == "string" then return isTrue(IsScenarioGroupEnabled(group)) end

            return isTrue(Citizen.InvokeNative(0xDCC374913DE6AAA6, group, Citizen.ResultAsInteger())) -- _IS_SCENARIO_GROUP_ENABLED_HASH
        end,
        set = function(group, on)
            if type(group) == "string" then
                SetScenarioGroupEnabled(group, on)
            else
                SetScenarioGroupEnabledHash(group, on)
            end
        end,
    },
    ambientZones = {
        set = function(name, on)
            SetAmbientZoneStatePersistent(name, on, true)
        end,
        revert = function(name)
            ClearAmbientZoneState(name, true)
        end,
    },
    ambientZoneLists = {
        set = function(name, on)
            SetAmbientZoneListStatePersistent(name, on, true)
        end,
        revert = function(name)
            ClearAmbientZoneListState(name, true)
        end,
    },
    staticEmitters = {
        set = function(name, on)
            SetStaticEmitterEnabled(name, on)
        end,
    },
    cullboxes = {
        set = function(name, on)
            SetMapdatacullboxEnabled(name, on)
        end,
    },
    proxyLights = {
        get = function(index)
            return isTrue(Citizen.InvokeNative(0x113857D66A9CABE6, index, Citizen.ResultAsInteger())) -- _IS_PROXY_INTERIOR_INDEX_ARTIFICIAL_LIGHTS_ENABLED
        end,
        set = function(index, on)
            SetProxyInteriorIndexArtificialLightsState(index, on)
        end,
    },
    minimapProps = {
        set = function(hash, position)
            if position then
                AddPropToMinimap(hash, position.x, position.y, 0.0, 0)
            else
                RemovePropFromMinimap(hash)
            end
        end,
        revert = function(hash, _, position)
            if position then
                RemovePropFromMinimap(hash)
            end
        end,
    },
    doors = {
        get = function(door)
            local registered = isTrue(IsDoorRegisteredWithSystem(door))
            return {
                registered = registered,
                state = registered and DoorSystemGetDoorState(door) or nil,
            }
        end,
        set = setDoor,
        revert = function(door, original)
            if not original.registered then
                if isTrue(IsDoorRegisteredWithSystem(door)) then
                    RemoveDoorFromSystem(door)
                end
            elseif original.state then
                DoorSystemSetDoorState(door, original.state)
            end
        end,
    },
    navmeshBlockers = createBlockerKind("navmeshBlockers"),
    navmeshVolumes = createBlockerKind("navmeshVolumes"),
    scenarioBlockers = createBlockerKind("scenarioBlockers"),
    volumes = {
        set = setVolume,
        revert = removeVolume,
    },
    guardZones = {
        set = function(name, value)
            setGuardZone(name, value)
        end,
        revert = function(name)
            guardZoneValues[name] = nil
            RemoveGuardZone(name)
        end,
    },
    speedZones = {
        set = function(name, arguments)
            removeSpeedZone(name)
            created.speedZones[name] = Citizen.InvokeNative(0x4C221BAC54D735C3, arguments[1], arguments[2], arguments[3], arguments[4], arguments[5], arguments[6], arguments[7], arguments[8], arguments[9], arguments[10], arguments[11], Citizen.ResultAsInteger()) -- ADD_ROAD_NODE_SPEED_ZONE
        end,
        revert = removeSpeedZone,
    },
    modelHides = {
        set = function(_, value)
            local coords = value.coords
            CreateModelHide(coords.x, coords.y, coords.z, value.radius, value.model, value.keep == true)
        end,
        revert = function(_, _, value)
            local coords = value.coords
            RemoveModelHide(coords.x, coords.y, coords.z, value.radius, value.model, false)
        end,
    },
    world = {
        get = function(field)
            if field == "waterType" then
                return Citizen.InvokeNative(0x189739A7631C1867, Citizen.ResultAsInteger()) -- _GET_WORLD_WATER_TYPE
            end

            return WORLD_DEFAULTS[field]
        end,
        set = function(field, value)
            if field == "waterType" then
                SetWorldWaterType(value)
            elseif field == "guarmaHorizon" then
                SetGuarmaWorldhorizonActive(value)
            elseif field == "minimapZone" then
                SetMinimapZone(value)
            elseif field == "snowCoverage" then
                SetSnowCoverageType(value)
            end
        end,
    },
}

-- ===================================================================
-- Passes
-- ===================================================================

--- Puts a target back as the game had it before this resource changed it.
---@param kind string The effect kind.
---@param target any The target.
---@param state table What was applied: { value, original }.
local function revertTarget(kind, target, state)
    local handlers = KINDS[kind]
    if handlers.revert then
        handlers.revert(target, state.original, state.value)
    elseif handlers.get and state.original ~= nil then
        handlers.set(target, state.original)
    end
end

--- Lists the calls that bring the game to what the entries want now: the targets
--- to put back, the targets to change and the natives of entries that switched.
---@return table[] operations { kind, target, value, revert } or { native }
local function getOperations()
    local wanted = States.Resolve(overrides)

    -- The pieces set one at a time win, however the world states write them
    for kind, values in pairs(pieces) do
        local targets = wanted[kind]
        for target in pairs(targets) do
            if values[States.GetPieceKey(target)] ~= nil and target ~= States.GetPieceKey(target) then
                targets[target] = nil
            end
        end

        for key, value in pairs(values) do
            targets[key] = { value = value }
        end
    end

    -- Put back what no entry wants any more
    local operations = {}
    for _, kind in ipairs(States.targetKinds) do
        for target in pairs(applied[kind]) do
            if not wanted[kind][target] then
                operations[#operations + 1] = { kind = kind, target = target, revert = true }
            end
        end
    end

    -- Change what differs from what was applied
    for _, kind in ipairs(States.targetKinds) do
        for target, want in pairs(wanted[kind]) do
            local state = applied[kind][target]
            if not state or not States.IsSameValue(state.value, want.value) then
                operations[#operations + 1] = { kind = kind, target = target, value = want.value }
            end
        end
    end

    -- Run the natives of every entry whose value changed, last as they come
    -- after the map pieces they work on
    for _, entry in ipairs(WorldStates) do
        local value = States.GetValue(overrides, entry)
        if sides[entry.id] ~= value then
            sides[entry.id] = value
            for _, call in ipairs(States.GetEffects(entry, value).natives or {}) do
                operations[#operations + 1] = { native = call }
            end
        end
    end

    return operations
end

--- Makes one call of a pass and records what it changed.
---@param operation table The operation, as getOperations lists it.
local function runOperation(operation)
    if operation.native then
        trace("call", "native", operation.native[1], { table.unpack(operation.native, 2) })
        NATIVE_CALLS[operation.native[1]](table.unpack(operation.native, 2))
        return
    end

    local targets = applied[operation.kind]
    local state = targets[operation.target]
    if operation.revert then
        targets[operation.target] = nil
        trace("revert", operation.kind, operation.target, state.original)
        revertTarget(operation.kind, operation.target, state)
        return
    end

    -- Remember how the game had it the first time it changes
    local handlers = KINDS[operation.kind]
    if not state then
        state = { original = handlers.get and handlers.get(operation.target) }
        targets[operation.target] = state
    end

    state.value = operation.value
    if operation.kind == "ipls" then
        iplTries[operation.target] = nil
    end

    trace("set", operation.kind, operation.target, operation.value)
    handlers.set(operation.target, operation.value)
end

--- Asks again, a few times at most, for map pieces the game doesn't have as set.
--- A request or removal can get lost while many map pieces change at once.
local function checkIpls()
    if dirty or pending > 0 then return end

    for hash, state in pairs(applied.ipls) do
        local on = state.value == true
        local tries = iplTries[hash] or 0
        if tries < MAX_IPL_TRIES and isTrue(IsIplActiveHash(hash)) ~= on then
            iplTries[hash] = tries + 1
            trace("set", "ipls", hash, state.value)
            KINDS.ipls.set(hash, on)
        end
    end
end

--- Applies the current overrides, a few calls each frame. It starts over when
--- the overrides change halfway, from what it applied so far.
local function runPass()
    dirty = false
    local operations = getOperations()
    pending = #operations
    for index, operation in ipairs(operations) do
        if dirty then
            break
        end

        local ok, reason = pcall(runOperation, operation)
        if not ok then
            print(("[ExampleWorldStates] Error: A world state call failed:\n  %s"):format(tostring(reason)))
        end

        pending = #operations - index
        if index % Config.operationsPerFrame == 0 then
            Wait(0)

            -- Map pieces loaded during a load scene can go missing: wait it out
            NativeShop.WaitFor(function()
                return not isTrue(IsLoadSceneActive())
            end, 5000)
        end
    end

    pending = 0
end

-- ===================================================================
-- API
-- ===================================================================

--- Sets the overrides the server sent, and applies them.
---@param values table<string, any> The values changed from the defaults, by id.
function Effects.SetOverrides(values)
    overrides = values or {}
    clashes = select(2, States.Resolve(overrides))
    synced = true
    dirty = true
end

--- Sets one entry's override, and applies it.
---@param id string The entry's id.
---@param value any The value; nil goes back to the default.
function Effects.SetOverride(id, value)
    overrides[id] = value
    clashes = select(2, States.Resolve(overrides))
    dirty = true
end

--- Sets the Map Pieces lists' values the server sent, and applies them.
---@param values table<string, any> The values, by piece id (States.GetPieceId).
function Effects.SetPieces(values)
    pieces = {}
    for id, value in pairs(values or {}) do
        local kind, key = States.ParsePieceId(id)
        if kind and key ~= nil then
            pieces[kind] = pieces[kind] or {}
            pieces[kind][key] = value
        end
    end

    dirty = true
end

--- Sets one piece's value, and applies it.
---@param kind string The effect kind.
---@param key any The target's name or hash.
---@param value any The value; nil leaves it to the world states.
function Effects.SetPiece(kind, key, value)
    pieces[kind] = pieces[kind] or {}
    pieces[kind][States.GetPieceKey(key)] = value
    dirty = true
end

--- Gets a piece's value from the Map Pieces lists.
---@param kind string The effect kind.
---@param key any The target's name or hash.
---@return any value Nil when the world states decide it.
function Effects.GetPiece(kind, key)
    return pieces[kind] and pieces[kind][States.GetPieceKey(key)]
end

--- Counts the pieces the Map Pieces lists set.
---@return integer count
function Effects.CountPieces()
    local count = 0
    for _, values in pairs(pieces) do
        for _ in pairs(values) do
            count = count + 1
        end
    end

    return count
end

--- Gets the overrides the server last sent.
---@return table<string, any> overrides The changed values, by entry id.
function Effects.GetOverrides()
    return overrides
end

--- Gets the clashes at the current values.
---@return table[] clashes { winner, loser, count } each, see States.Resolve.
function Effects.GetClashes()
    return clashes
end

--- Gets the volumes this resource made, to outline them.
---@return table<string, table> volumes { handle, value } by name.
function Effects.GetVolumes()
    return created.volumes
end

--- Checks whether a point is inside a volume's shape: its scale is its full
--- size, turned by its z rotation.
---@param shape table { shape, coords, rotation, scale }
---@param position table { x, y, z }
---@return boolean
function Effects.IsInsideShape(shape, position)
    local heading = math.rad(shape.rotation.z)
    local cos = math.cos(heading)
    local sin = math.sin(heading)
    local dx = position.x - shape.coords.x
    local dy = position.y - shape.coords.y
    local x = (dx * cos + dy * sin) / (shape.scale.x / 2)
    local y = (dy * cos - dx * sin) / (shape.scale.y / 2)
    local z = (position.z - shape.coords.z) / (shape.scale.z / 2)
    if shape.shape == "box" then
        return math.abs(x) <= 1 and math.abs(y) <= 1 and math.abs(z) <= 1
    end
    if shape.shape == "sphere" then return x * x + y * y + z * z <= 1 end

    return x * x + y * y <= 1 and math.abs(z) <= 1
end

--- Gets what this resource set of a kind, to show it.
---@param kind string The effect kind, such as "speedZones".
---@return table<any, table> applied { value, original } by target.
function Effects.GetApplied(kind)
    return applied[kind] or {}
end

--- Reads how the game has a target now, for the kinds the game can tell.
---@param kind string The effect kind, such as "ipls".
---@param target any The target.
---@return any state Nil when the game can't tell, or the target isn't loaded.
function Effects.GetState(kind, target)
    local handlers = KINDS[kind]
    if kind == "world" or not (handlers and handlers.get) then return nil end

    local ok, state = pcall(handlers.get, target)
    if not ok then return nil end

    return state
end

--- Gets how many calls are left before the world matches the values.
---@return integer? pending Nil before the server's values arrive.
function Effects.GetPending()
    if not synced then return nil end
    if dirty and pending == 0 then return 1 end

    return pending
end

--- Puts back everything this resource changed, at once.
function Effects.RevertAll()
    for _, kind in ipairs(States.targetKinds) do
        for target, state in pairs(applied[kind]) do
            pcall(revertTarget, kind, target, state)
        end

        applied[kind] = {}
    end

    wantedSets = { entitySets = {}, interiorSets = {} }
    settledSets = { entitySets = {}, interiorSets = {} }
    setFights = { entitySets = {}, interiorSets = {} }
end

CreateThread(function()
    while true do
        if dirty then
            runPass()
        else
            Wait(IDLE_INTERVAL_MS)
        end
    end
end)

-- Interiors load and unload as the player moves, so switch their sets again,
-- and ask again for the map pieces the game dropped
CreateThread(function()
    while true do
        Wait(Config.interiorCheckMs)
        for kind in pairs(wantedSets) do
            checkSets(kind)
        end

        checkIpls()
    end
end)

AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end

    Effects.RevertAll()
end)
