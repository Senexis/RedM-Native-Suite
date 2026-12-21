-- The peds around the player: the one the player is turned to or locked on to, and
-- what a ped does in answer, looking at someone and saying one of the game's
-- speech lines to them, as the game's scripts play them

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local DataView <const> = NativeLib.DataView

---@class Peds
local Peds = {}
ExampleEmotes.Peds = Peds

-- How far to the side a ped may stand and still count as in front: the cosine of
-- the angle from where the player faces (0.5 is 60 degrees either side)
local FACING_MIN_COSINE <const> = 0.5

-- The size of the game's speech parameters: speech name, voice name, variation,
-- parameters hash, listener, sync over the network and one more flag, in 8-byte
-- fields
local SPEECH_PARAMS_SIZE <const> = 7 * 8

-- How speech plays when the caller doesn't say, as the game's scripts play spoken
-- lines
local DEFAULT_SPEECH_PARAMS <const> = "SPEECH_PARAMS_BEAT_SPOKEN_CLEAR"

-- The weapons IS_PED_ARMED counts as a gun in hand (the game's scripts pass 4 for
-- guns)
local ARMED_WITH_GUN <const> = 4

-- How a ped leaves when the caller doesn't say: how far, for how long, and at a
-- walk
local DEFAULT_LEAVE <const> = { distance = 15.0, durationMs = 6000, speed = 1.0 }

-- How a frightened ped flees, as the game's scripts frighten people off: far,
-- until it gets there, at a run
local FLEE <const> = { distance = 45.0, durationMs = -1, speed = 3.0 }

-- The combat attributes the game's street fights set, as the game numbers them
local COMBAT_CAN_USE_COVER <const> = 9
local COMBAT_ALWAYS_FIGHT <const> = 46
local COMBAT_FIGHT_ARMED_WHEN_UNARMED <const> = 77

--- Checks whether a ped can answer the player: a living person who isn't a player.
---@param ped integer The ped.
---@return boolean
local function canAnswer(ped)
    if ped == 0 or not Util.IsTrue(DoesEntityExist(ped)) then return false end
    if Util.IsTrue(IsPedAPlayer(ped)) or not Util.IsTrue(IsPedHuman(ped)) then return false end
    return not Util.IsTrue(IsPedDeadOrDying(ped, true))
end

--- Gets the ped the player is locked on to (holding the lock-on control on
--- someone), or targets.
---@param player integer? The player; this one when left out.
---@return integer? ped Nil when they aren't locked on to a ped that can answer.
function Peds.GetLockedOn(player)
    player = player or PlayerId()
    local locked, entity = GetPlayerInteractionTargetEntity(player, false, false)
    if not Util.IsTrue(locked) then
        locked, entity = GetPlayerTargetEntity(player)
    end

    if not Util.IsTrue(locked) or type(entity) ~= "number" or not Util.IsTrue(IsEntityAPed(entity)) then
        return nil
    end
    if not canAnswer(entity) then return nil end
    return entity
end

--- Gets the nearest ped in front of a ped, within a radius, that can answer: a
--- living person who isn't a player.
---@param ped integer The ped to look out from.
---@param radius number How far to look, in meters.
---@return integer? found Nil when nobody is there.
function Peds.GetFacing(ped, radius)
    local origin = GetEntityCoords(ped)
    local forward = GetEntityForwardVector(ped)
    local best = nil
    local bestDistance = radius
    for _, other in ipairs(GetGamePool("CPed")) do
        if other ~= ped and canAnswer(other) then
            local offset = GetEntityCoords(other) - origin
            local distance = #offset
            if distance > 0.0 and distance <= bestDistance then
                local cosine = (offset.x * forward.x + offset.y * forward.y) / distance
                if cosine >= FACING_MIN_COSINE then
                    best = other
                    bestDistance = distance
                end
            end
        end
    end

    return best
end

--- Gets the ped a player means: the one they are locked on to, else the nearest one
--- in front.
---@param radius number How far to look in front, in meters.
---@return integer? ped Nil when nobody is there.
function Peds.GetAddressed(radius)
    return Peds.GetLockedOn() or Peds.GetFacing(PlayerPedId(), radius)
end

--- Makes a ped look at an entity for a while.
---@param ped integer The ped.
---@param target integer The entity to look at.
---@param durationMs integer How long, in ms.
function Peds.LookAt(ped, target, durationMs)
    TaskLookAtEntity(ped, target, durationMs, 0, 51, 0)
end

--- Makes a ped say one of the game's speech lines, such as "GREET_GENERAL", in
--- their own voice, as the game's scripts do (PLAY_PED_AMBIENT_SPEECH_NATIVE).
---@param ped integer The ped.
---@param speech string The speech line's name.
---@param options table? Takes listener (the ped spoken to) and params (how it
--- plays, such as "SPEECH_PARAMS_BEAT_SHOUTED_CLEAR").
---@return boolean said Whether the game played it.
function Peds.Say(ped, speech, options)
    options = options or {}
    local speechParams = DataView.ArrayBuffer(SPEECH_PARAMS_SIZE)
    speechParams:SetInt64(0, Text.CreateVarString(speech))
    speechParams:SetInt64(8, 0)
    speechParams:SetInt32(16, 0)
    speechParams:SetInt32(24, joaat(options.params or DEFAULT_SPEECH_PARAMS))
    speechParams:SetInt32(32, options.listener or 0)
    speechParams:SetInt32(40, 1)
    speechParams:SetInt32(48, 1)
    return Util.IsTrue(Citizen.InvokeNative(0x8E04FEDD28D42462, ped, speechParams:Buffer(), Citizen.ResultAsInteger())) -- PLAY_PED_AMBIENT_SPEECH_NATIVE
end

--- Makes a ped say the first of several speech lines their voice has. A voice
--- without any of them plays nothing.
---@param ped integer The ped.
---@param lines string[] The speech lines' names, the one wanted first.
---@param options table? As Peds.Say.
---@return string? said The line the game played; nil when the voice has none of
--- them.
function Peds.SayAny(ped, lines, options)
    for _, line in ipairs(lines) do
        if Peds.Say(ped, line, options) then return line end
    end

    return nil
end

--- Checks whether a ped holds a gun.
---@param ped integer The ped.
---@return boolean
function Peds.IsArmed(ped)
    return Util.IsTrue(IsPedArmed(ped, ARMED_WITH_GUN))
end

--- Makes a ped turn to face an entity.
---@param ped integer The ped.
---@param target integer The entity to face.
---@param durationMs integer? How long to keep turned to it, in ms; 0 (the default)
--- until turned.
function Peds.TurnTo(ped, target, durationMs)
    TaskTurnPedToFaceEntity(ped, target, durationMs or 0, -1.0, -1.0, -1.0)
end

--- Makes a ped move away from an entity with TASK_SMART_FLEE_PED, at a walk unless
--- told otherwise. A fleeing ped runs 45 m and keeps the task until it gets there.
---@param ped integer The ped.
---@param from integer The entity to move away from.
---@param options table? Takes distance (m, 15; 45 fleeing), durationMs (6000; -1,
--- until there, fleeing), speed (1.0 walks, 3.0 runs) and fleeing.
function Peds.Leave(ped, from, options)
    options = options or {}
    local defaults = options.fleeing and FLEE or DEFAULT_LEAVE
    TaskSmartFleePed(ped, from, options.distance or defaults.distance, options.durationMs or defaults.durationMs, 0, options.speed or defaults.speed, 0)
    if options.fleeing then
        SetPedKeepTask(ped, true)
    end
end

--- Checks whether a ped is one of the world's own (not a resource's or a
--- mission's), whose weapons and tasks may be changed.
---@param ped integer The ped.
---@return boolean
function Peds.IsAmbient(ped)
    return not Util.IsTrue(IsEntityAMissionEntity(ped))
end

--- Makes a ped fight an entity with its fists, as the game's street fights do. Its
--- weapons are taken, since a ped draws a belt gun in combat otherwise.
---@param ped integer The ped.
---@param target integer The ped to fight.
function Peds.Brawl(ped, target)
    SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true, 0, false, false)
    RemoveAllPedWeapons(ped, true, true)
    SetPedCombatAttributes(ped, COMBAT_CAN_USE_COVER, false)
    SetPedCombatAttributes(ped, COMBAT_ALWAYS_FIGHT, true)
    SetPedCombatAttributes(ped, COMBAT_FIGHT_ARMED_WHEN_UNARMED, true)
    SetPedKeepTask(ped, true)
    TaskCombatPed(ped, target, 0, 0)
end
