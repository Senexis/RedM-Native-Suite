-- Mocks of what the game's bounty board needs: its prompt texts, the player's
-- and the props' places, props made and deleted, the entity mask's light, the
-- scripted cameras, the board's sounds and the help notices posted

local Bounties = {}

-- The game's prompt texts
local TEXTS <const> = {
    GFH_TAKE_POSTER = "Choose Bounty Poster",
    GFH_READ = "Read",
}

-- The natives the board calls through Citizen.InvokeNative
local PLAY_SOUND_FROM_ITEM <const> = 0xE8EAFF7B41EDD291
local ADD_TO_ENTITY_MASK <const> = 0x958DEBD9353C0935
local REMOVE_FROM_ENTITY_MASK <const> = 0x56A786E87FF53478
local UI_FEED_POST_HELP_TEXT <const> = 0x049D5C615BD38BAD

--- Installs the prop, light and camera mocks into the mock's globals. The game
--- table it returns keeps what they were given and takes where things stand.
---@param Mock table The mock, with tests/mocks/lib.lua installed.
---@return table game { player, places, world, light, cameras, sounds,
--- notices }: player { position, heading }, places { position, heading } by
--- entity, world { created, deleted, closest, imaps }, light { mask, lit,
--- effects }, cameras { nextCam, made, active, rendering, eased, blends,
--- control }.
function Bounties.Install(Mock)
    local globals = Mock.globals
    local vector3 = globals.vector3
    local game = {
        player = { position = vector3(0.0, 0.0, 0.0), heading = 0.0 },
        places = {},
        world = { nextEntity = 900, created = {}, deleted = {}, closest = 0, imaps = {} },
        light = { mask = false, lit = {}, effects = {} },
        cameras = {
            nextCam = 0,
            made = {},
            active = {},
            rendering = false,
            blends = {},
            control = true,
        },
        sounds = {},
        notices = 0,
    }
    local places = game.places
    local world = game.world
    local light = game.light
    local cameras = game.cameras

    for key, text in pairs(TEXTS) do
        globals.AddTextEntry(key, text)
    end

    globals.GetEntityCoords = function(entity)
        local place = places[entity]
        return place and place.position or game.player.position
    end

    globals.GetEntityRotation = function(entity)
        local place = places[entity]
        return vector3(0.0, 0.0, place and place.heading or 0.0)
    end

    globals.GetEntityHeading = function()
        return game.player.heading
    end

    globals.GetOffsetFromEntityInWorldCoords = function(_, x, y, z)
        return game.player.position + vector3(x, y, z)
    end

    globals.DoesEntityExist = function(entity)
        return entity ~= nil and entity ~= 0 and not world.deleted[entity]
    end

    globals.RequestModel = function() end
    globals.HasModelLoaded = function()
        return true
    end

    globals.SetModelAsNoLongerNeeded = function() end
    globals.SetEntityHeading = function(entity, heading)
        if places[entity] then
            places[entity].heading = heading
        end
    end

    globals.FreezeEntityPosition = function() end
    globals.CreateObjectNoOffset = function(model, x, y, z)
        world.nextEntity = world.nextEntity + 1
        places[world.nextEntity] = { position = vector3(x, y, z), heading = 0.0 }
        world.created[#world.created + 1] = {
            entity = world.nextEntity,
            model = Mock.u32(model),
            z = z,
        }
        return world.nextEntity
    end

    globals.DeleteEntity = function(entity)
        world.deleted[entity] = true
    end

    globals.GetClosestObjectOfType = function()
        return world.closest
    end

    globals.RequestImap = function(hash)
        world.imaps[Mock.u32(hash)] = true
    end

    globals.EnableEntitymask = function()
        light.mask = true
    end

    globals.DisableEntitymask = function()
        light.mask = false
    end

    globals.AnimpostfxPlay = function(name)
        light.effects[name] = true
    end

    globals.AnimpostfxStop = function(name)
        light.effects[name] = nil
    end

    globals.CreateCamera = function()
        cameras.nextCam = cameras.nextCam + 1
        cameras.made[cameras.nextCam] = { alive = true }
        return cameras.nextCam
    end

    globals.SetCamCoord = function(cam, x, y, z)
        cameras.made[cam].position = vector3(x, y, z)
    end

    globals.SetCamRot = function(cam, x, y, z)
        cameras.made[cam].rotation = vector3(x, y, z)
    end

    globals.SetCamFov = function(cam, fov)
        cameras.made[cam].fov = fov
    end

    globals.SetCamActive = function(cam, on)
        cameras.active[cam] = on or nil
    end

    globals.SetCamActiveWithInterp = function(to, from, duration)
        cameras.blends[#cameras.blends + 1] = { to = to, from = from, duration = duration }
    end

    globals.RenderScriptCams = function(on, ease)
        cameras.rendering = on
        cameras.eased = ease
    end

    globals.DoesCamExist = function(cam)
        return cameras.made[cam] ~= nil and cameras.made[cam].alive
    end

    globals.DestroyCam = function(cam)
        cameras.made[cam].alive = false
    end

    globals.SetPlayerControl = function(_, on)
        cameras.control = on
    end

    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local arguments = { ... }
        if nativeHash == PLAY_SOUND_FROM_ITEM then
            game.sounds[#game.sounds + 1] = Mock.u32(arguments[1])
            return
        elseif nativeHash == ADD_TO_ENTITY_MASK then
            light.lit[arguments[1]] = true
            return
        elseif nativeHash == REMOVE_FROM_ENTITY_MASK then
            light.lit[arguments[1]] = nil
            return
        elseif nativeHash == UI_FEED_POST_HELP_TEXT then
            game.notices = game.notices + 1
            return
        end

        return invoke(nativeHash, ...)
    end

    -- The translation overlay's HUD context and its Back, for example-bounties
    globals.EnableHudContextThisFrame = function() end
    globals.IsControlJustReleased = function()
        return false
    end

    globals.IsDisabledControlJustReleased = function()
        return false
    end

    return game
end

return Bounties
