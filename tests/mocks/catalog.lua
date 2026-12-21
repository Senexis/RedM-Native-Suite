-- Mocks of what the game's catalog book needs. For the handheld book: the item
-- interaction task and its states, the book's anim events (fired a few frames
-- after each state is set), anim scenes, the translation overlay, frontend
-- sounds and the page list's insert-by-path and remove-by-index natives, which
-- keep the four layers. For the counter book: the scene's playlists (each plays
-- for 20 frames, then rests in its base section), objects, weapons, the camera
-- and the scenario a shopkeeper uses

local Catalog = {}

-- The book's interaction states, by name
local STATES <const> = {
    "MP_CATALOGUE_UNHOLSTER_S1",
    "MP_CATALOGUE_UNHOLSTER_S2",
    "MP_CATALOGUE_SECT_NEXT_S1_TO_S2",
    "MP_CATALOGUE_SECT_PREV_S2_TO_S1",
    "MP_CATALOGUE_PAGE_NEXT_S2",
    "MP_CATALOGUE_PAGE_PREV_S2",
    "MP_CATALOGUE_HOLSTER_S1",
    "MP_CATALOGUE_HOLSTER_S2",
}

-- The section each counter playlist rests in once played
local BASE_SECTIONS <const> = {
    PBL_ENTER = "BASE_INDEX",
    PBL_ENTER_SECTION = "BASE_SECTION_R1",
    PBL_INDEX_2_SECTION = "BASE_SECTION_R1",
    PBL_SECTION_2_INDEX = "BASE_INDEX",
    PBL_FLIP_L1 = "BASE_SECTION_L1",
    PBL_FLIP_R1 = "BASE_SECTION_R1",
    PBL_SECTIONJUMP_L1 = "BASE_SECTION_L1",
    PBL_SECTIONJUMP_R1 = "BASE_SECTION_R1",
}

-- The player's clip once a weapon view playlist has played
local VIEW_CLIPS <const> = {
    PBL_BUY_PISTOL_VIEW_ENTER = "buy_pistol_view_loop_plyr",
    PBL_BUY_RIFLE_VIEW_ENTER = "buy_rifle_view_loop_plyr",
    PBL_BUY_BOW_VIEW_ENTER = "buy_rifle_view_loop_plyr",
    PBL_BUY_PISTOL_VIEW_EXIT = "buy_base_section_r2_plyr",
    PBL_BUY_RIFLE_VIEW_EXIT = "buy_base_section_r2_plyr",
    PBL_BUY_BOW_VIEW_EXIT = "buy_base_section_r2_plyr",
}

-- The book entity the item interaction holds
local BOOK_ENTITY <const> = 555

-- The shopkeeper and the book prop of his scenario
Catalog.KEEPER = 600
Catalog.PROP = 700

-- The first object id the counter hands out, less one
local FIRST_OBJECT <const> = 900

--- Installs the book's mocks into the mock's globals. The game table it returns
--- keeps what they were given and takes what the game does.
---@param Mock table The mock, from require("mocks").
---@return table game { book, counter, overlay, sounds, playing, origins,
--- grouped, layers, inserted, justReleased, PlayState, PhaseOf }: book {
--- running, state, events, health, setStates }, counter { scenes, objects,
--- nextScene, nextObject, visible, entries, zoom, fov, rendering, cams, audio,
--- timecycle, teleports, keeperPoint, held, lateFrames, linked }.
function Catalog.Install(Mock)
    local globals = Mock.globals
    local joaat = Mock.joaat
    local u32 = Mock.u32
    local IDLE <const> = joaat("MP_CATALOGUE_IDLE")

    local game = {
        book = { running = false, state = 0, events = {}, health = 200, setStates = {} },
        counter = {
            scenes = {},
            nextScene = 76,
            objects = {},
            nextObject = FIRST_OBJECT,
            visible = {},
            entries = {},
            zoom = 0.0,
            fov = nil,
            rendering = false,
            cams = {},
            audio = false,
            timecycle = nil,
            teleports = {},
            keeperPoint = nil,
            weaponRequests = {},
        },
        overlay = { running = false, launches = 0, entry = nil },
        sounds = {},
        playing = {},
        origins = {},
        grouped = { count = 0 },
        layers = {},
        inserted = {},
        justReleased = {},
    }
    local book = game.book
    local counter = game.counter
    local overlay = game.overlay

    -- The weapons the game knows here
    local weapons = {
        [u32(joaat("WEAPON_RIFLE_SPRINGFIELD"))] = { twoHanded = true },
        [u32(joaat("WEAPON_REVOLVER_SCHOFIELD"))] = {},
        [u32(joaat("WEAPON_BOW"))] = { bow = true, twoHanded = true },
    }

    -- Weapon components with the item database slot each fits
    local componentSlots = {
        [u32(joaat("COMPONENT_RIFLE_SPRINGFIELD_SIGHT_A"))] = u32(joaat("SLOTID_WEAPON_RIFLE_SPRINGFIELD_SIGHT")),
        [u32(joaat("COMPONENT_RIFLE_SPRINGFIELD_SIGHT_B"))] = u32(joaat("SLOTID_WEAPON_RIFLE_SPRINGFIELD_SIGHT")),
        [u32(joaat("COMPONENT_RIFLE_SPRINGFIELD_GRIP_A"))] = u32(joaat("SLOTID_WEAPON_RIFLE_SPRINGFIELD_GRIP")),
    }

    -- Items laid on the counter as a model
    local models = { [u32(joaat("P_AMMOBOX01X"))] = true }

    --- Stands in for natives whose result the catalog does not use.
    ---@return integer
    local function noop()
        return 0
    end

    --- Schedules an anim event a number of frames from now.
    ---@param name string|integer
    ---@param frames integer
    local function eventIn(name, frames)
        local hash = type(name) == "string" and joaat(name) or name
        book.events[#book.events + 1] = { hash = u32(hash), frame = Mock.frame + frames }
    end

    --- Plays an interaction state: backward turns raise prev_page first, every
    --- anim turn_end, and the state ends after 20 frames (the holsters end the
    --- task).
    ---@param state integer
    function game.PlayState(state)
        book.state = state
        book.setStates[#book.setStates + 1] = state
        local name
        for _, candidate in ipairs(STATES) do
            if u32(joaat(candidate)) == u32(state) then
                name = candidate
            end
        end

        if name and name:find("PREV") then
            eventIn("prev_page", 6)
        end

        eventIn("turn_end", 12)
        book.endsAt = Mock.frame + 20
        book.ending = name and name:find("^MP_CATALOGUE_HOLSTER") ~= nil
    end

    globals.StartTaskItemInteraction = function(_, _, state)
        book.running = true
        game.PlayState(joaat(state))
    end

    globals.GetItemInteractionState = function()
        if book.endsAt and Mock.frame >= book.endsAt then
            book.endsAt = nil
            if book.ending then
                book.running = false
                book.state = 0
            else
                book.state = IDLE
            end
        end

        return book.state
    end

    globals.IsPedRunningInspectionTask = function()
        globals.GetItemInteractionState()
        return book.running
    end

    globals.HasAnimEventFired = function(_, hash)
        for _, event in ipairs(book.events) do
            if event.hash == u32(hash) and event.frame == Mock.frame then return true end
        end

        return false
    end

    globals.GetItemInteractionEntityFromPed = function()
        return book.running and BOOK_ENTITY or 0
    end

    globals.GetEntityHealth = function()
        return book.health
    end

    globals.GetEntityCoords = function()
        return { x = 0.0, y = 0.0, z = 0.0 }
    end

    globals.GetEntityRotation = globals.GetEntityCoords

    for _, name in ipairs({
        "IsAnimSceneLoaded",
        "HasStreamedTextureDictLoaded",
        "UiPromptIsValid",
    }) do
        globals[name] = function()
            return 1
        end
    end

    for _, name in ipairs({
        "IsEntityDead",
        "IsPedOnMount",
        "IsPedInAnyVehicle",
        "IsPedSwimming",
        "IsPedFalling",
        "IsPedRagdoll",
        "IsAnimSceneRunning",
        "GetPedCrouchMovement",
        "IsUsingKeyboardAndMouse",
        "IsPauseMenuActive",
    }) do
        globals[name] = function()
            return false
        end
    end

    for _, name in ipairs({
        "LoadAnimScene",
        "StartAnimScene",
        "AttachAnimSceneToEntityPreservingLocation",
        "RequestStreamedTextureDict",
        "SetStreamedTextureDictAsNoLongerNeeded",
        "TextBlockDelete",
        "SetScriptGfxDrawOrder",
        "HidePedWeapons",
        "SetPedCrouchMovement",
        "UiFeedClearChannel",
        "EnableHudContext",
        "DisableHudContext",
        "DisplayRadar",
        "ResetObjectVelocity",
        "DisableCinematicModeThisFrame",
        "SetPedBlackboardBool",
        "SetMouseCursorThisFrame",
        "EnableHudContextThisFrame",
    }) do
        globals[name] = noop
    end

    -- Clearing the secondary task ends the item interaction
    globals.ClearPedSecondaryTask = function()
        book.running = false
        book.state = 0
    end

    globals.SetAnimSceneOrigin = function(scene, x, y, z)
        game.origins[scene] = { x = x, y = y, z = z }
    end

    globals.UiPromptSetGroup = function()
        game.grouped.count = game.grouped.count + 1
    end

    globals.GetEntityHeightAboveGround = function()
        return 1.0
    end

    -- Frontend sounds: game.sounds lists them as "name@soundset", and
    -- game.playing holds the ids still playing
    local nextSoundId = 0
    globals.GetSoundId = function()
        nextSoundId = nextSoundId + 1
        return nextSoundId
    end

    globals.PlaySoundFrontendWithSoundId = function(id, name, soundset)
        game.sounds[#game.sounds + 1] = name .. "@" .. soundset
        game.playing[id] = true
    end

    globals.StopSoundWithId = function(id)
        game.playing[id] = nil
    end

    globals.ReleaseSoundId = noop

    -- The translation overlay: running from launch until closed. Launches answer
    -- 0 (APP_LAUNCH_SUCCESS), as the game's catalog checks
    local launchByHash = globals.LaunchUiappByHashWithEntry
    globals.LaunchUiappByHashWithEntry = function(app, entry)
        if u32(app) == u32(joaat("shop_menu")) then return launchByHash(app, entry) end
        overlay.running = true
        overlay.entry = entry
        overlay.launches = overlay.launches + 1
        return 0
    end

    globals.IsUiappRunningByHash = function()
        return overlay.running and 1 or 0
    end

    globals.CloseUiappByHash = function()
        overlay.running = false
    end

    -- The by-name twins the library calls for the overlay's launch, running and
    -- close; the shop's app goes to the mock installed before this one
    local launchByName = globals.LaunchUiappWithEntry
    globals.LaunchUiappWithEntry = function(app, entry)
        if u32(joaat(app)) == u32(joaat("shop_menu")) then return launchByName(app, entry) end
        return globals.LaunchUiappByHashWithEntry(joaat(app), joaat(entry))
    end

    local runningByName = globals.IsUiappRunning
    globals.IsUiappRunning = function(app)
        if u32(joaat(app)) == u32(joaat("shop_menu")) then return runningByName(app) end
        return globals.IsUiappRunningByHash(joaat(app))
    end

    local closeByName = globals.CloseUiapp
    globals.CloseUiapp = function(app)
        if u32(joaat(app)) == u32(joaat("shop_menu")) then return closeByName(app) end
        return globals.CloseUiappByHash(joaat(app))
    end

    -- Controls that came up this frame, by unsigned hash, from game.justReleased
    globals.IsControlJustReleased = function(_, control)
        return game.justReleased[u32(control)] == true
    end

    globals.IsDisabledControlJustReleased = function()
        return false
    end

    --- Checks whether a shown prompt on a control is disabled: the game then
    --- holds the control, so only the disabled reads see it.
    ---@param control integer
    ---@return boolean
    local function heldByPrompt(control)
        for _, prompt in pairs(Mock.prompts) do
            if prompt.control == u32(control) and prompt.visible and prompt.enabled == false and not prompt.deleted then
                return true
            end
        end

        return false
    end

    globals.IsControlJustPressed = function(_, control)
        return Mock.justPressed[u32(control)] == true and not heldByPrompt(control)
    end

    globals.IsDisabledControlJustPressed = function(_, control)
        return Mock.justPressed[u32(control)] == true and heldByPrompt(control)
    end

    -- ===================================================================
    -- The Counter Book
    -- ===================================================================

    globals.IsWeaponValid = function(weapon)
        return weapons[u32(weapon)] ~= nil
    end

    globals.IsWeaponBow = function(weapon)
        return weapons[u32(weapon)] ~= nil and weapons[u32(weapon)].bow == true
    end

    globals.IsWeaponTwoHanded = function(weapon)
        return weapons[u32(weapon)] ~= nil and weapons[u32(weapon)].twoHanded == true
    end

    globals.GetWeaponComponentTypeModel = function()
        return 0
    end

    globals.IsModelValid = function(model)
        return models[u32(model)] == true
    end

    globals.CreateObject = function(model, x, y, z)
        counter.nextObject = counter.nextObject + 1
        counter.objects[counter.nextObject] = { model = u32(model), x = x, y = y, z = z }
        return counter.nextObject
    end

    globals.Citizen.PointerValueInt = globals.Citizen.PointerValueInt or function()
        return 0
    end

    local enterFlow = globals.UiflowblockEnter
    globals.UiflowblockEnter = function(block, entry)
        counter.entries[#counter.entries + 1] = u32(entry)
        return enterFlow(block, entry)
    end

    globals.CreateAnimScene = function(dict)
        counter.nextScene = counter.nextScene + 1
        counter.scenes[counter.nextScene] = { dict = dict, entities = {}, bools = {} }
        return counter.nextScene
    end

    globals.DoesAnimSceneExist = function(scene)
        return counter.scenes[scene] ~= nil and not counter.scenes[scene].deleted
    end

    globals.DeleteAnimScene = function(scene)
        if counter.scenes[scene] then
            counter.scenes[scene].deleted = true
        end
    end

    --- Gets the phase of a scene's playlist: 0 to 1 over 20 frames from when it
    --- starts. A playlist set while the scene is late (counter.lateFrames) starts
    --- that many frames later.
    ---@param scene table
    ---@return number
    local function phaseOf(scene)
        if not scene.playlist then return 0.0 end
        return math.max(0.0, math.min(1.0, (Mock.frame - scene.startFrame) * 0.05))
    end

    --- Checks whether a scene still rests in the last playlist's base section,
    --- its new one not started.
    ---@param scene table
    ---@return boolean
    local function isLate(scene)
        return scene.previous ~= nil and Mock.frame < scene.startFrame
    end

    globals.IsEntityPlayingAnim = function(_, dict, clip)
        if dict ~= "mech_inspection@catalog" then return false end
        for _, scene in pairs(counter.scenes) do
            if not scene.deleted and scene.entities.player and scene.playlist then
                return VIEW_CLIPS[scene.playlist] == clip and phaseOf(scene) >= 1.0
            end
        end

        return false
    end

    -- Playlists let go once played, as in the game, until they are asked for
    -- again
    local unloaded = {}
    globals.RequestAnimScenePlayList = function(_, playlist)
        unloaded[playlist] = nil
    end

    globals.SetAnimScenePlayList = function(id, playlist)
        local scene = counter.scenes[id]
        scene.played = scene.played or {}
        scene.played[#scene.played + 1] = playlist

        -- The scene ignores a playlist that isn't loaded
        if unloaded[playlist] then return end

        unloaded[playlist] = true
        scene.previous = scene.playlist
        scene.playlist = playlist
        scene.startFrame = Mock.frame + (counter.lateFrames or 0)
    end

    globals.TaskEnterAnimScene = function(_, id, entity, playlist)
        counter.scenes[id].entered = entity .. ":" .. playlist
    end

    globals.GetAnimScenePhase = function(id)
        local scene = counter.scenes[id]
        if isLate(scene) then return 1.0 end
        return phaseOf(scene)
    end

    globals.IsAnimSceneInSection = function(id, section)
        local scene = counter.scenes[id]
        if isLate(scene) then return BASE_SECTIONS[scene.previous] == section end
        return scene.playlist ~= nil and phaseOf(scene) >= 1.0 and BASE_SECTIONS[scene.playlist] == section
    end

    globals.SetAnimSceneEntity = function(id, name, entity)
        counter.scenes[id].entities[name] = entity
        local object = counter.objects[entity]
        if object and object.frozen then
            object.sceneWhileFrozen = true
        end
    end

    globals.RemoveAnimSceneEntity = function(id, name)
        counter.scenes[id].entities[name] = nil
    end

    globals.SetAnimSceneBool = function(id, name, value)
        counter.scenes[id].bools[name] = value
    end

    globals.IsAnimSceneMetadataLoaded = function()
        return true
    end

    globals.HasModelLoaded = function()
        return true
    end

    globals.CreateObjectNoOffset = function(model, x, y, z)
        counter.nextObject = counter.nextObject + 1
        counter.objects[counter.nextObject] = { model = model, x = x, y = y, z = z }
        return counter.nextObject
    end

    globals.DeleteEntity = function(entity)
        if counter.objects[entity] then
            counter.objects[entity].deleted = true
        end
    end

    globals.DoesEntityExist = function(entity)
        if entity == BOOK_ENTITY then return book.running end
        if entity == Catalog.KEEPER or entity == Catalog.PROP then return true end
        return counter.objects[entity] ~= nil and not counter.objects[entity].deleted
    end

    globals.SetEntityVisible = function(entity, visible)
        counter.visible[entity] = visible
    end

    globals.IsEntityVisible = function(entity)
        return counter.visible[entity] ~= false
    end

    globals.LinkNamedRendertarget = function(model)
        counter.linked = model
    end

    globals.GetControlNormal = function(_, control)
        if u32(control) == u32(joaat("INPUT_INSPECT_ZOOM")) then return counter.zoom end
        return 0.0
    end

    globals.CreateCamera = function()
        counter.cams[#counter.cams + 1] = { destroyed = false }
        return #counter.cams
    end

    globals.DestroyCam = function(cam)
        counter.cams[cam].destroyed = true
    end

    globals.RenderScriptCams = function(render)
        counter.rendering = render
    end

    globals.SetTimecycleModifier = function(name)
        counter.timecycle = name
    end

    globals.ClearTimecycleModifier = function()
        counter.timecycle = nil
    end

    globals.GetPropForScenarioPoint = function(point, name)
        if point == counter.keeperPoint and name == "mp001_s_mp_catalogue01x_noanim_PH_R_HAND" then
            return Catalog.PROP
        end
        return 0
    end

    globals.DoesScenarioPointExist = function(point)
        return point == counter.keeperPoint
    end

    globals.IsCamShaking = function()
        return false
    end

    for _, name in ipairs({
        "RequestModel",
        "SetModelAsNoLongerNeeded",
        "SetEntityCollision",
        "SetEntityRotation",
        "GetEntityHeading",
        "GetGameplayCamRelativeHeading",
        "GetGameplayCamRelativePitch",
        "SetGameplayCamRelativeHeading",
        "SetGameplayCamRelativePitch",
        "PlaceEntityOnGroundProperly",
        "ForcePedAiAndAnimationUpdate",
        "SetCamFocusDistance",
        "PointCamAtCoord",
        "StopCamPointing",
        "ShakeCam",
        "StopCamShaking",
        "SetScriptedCameraIsFirstPersonThisFrame",
    }) do
        globals[name] = noop
    end

    -- An object's place, whether it is frozen, and whether it was in a scene
    -- before it froze
    globals.SetEntityCoords = function(entity, x, y, z)
        local object = counter.objects[entity]
        if object then
            object.x = x
            object.y = y
            object.z = z
            object.placed = true
        end
    end

    globals.FreezeEntityPosition = function(entity, frozen)
        local object = counter.objects[entity]
        if object then
            object.frozen = frozen
        end
    end

    -- The player's weapon in hand
    globals.GetCurrentPedWeapon = function()
        return true, counter.held or joaat("WEAPON_UNARMED")
    end

    globals.SetCurrentPedWeapon = function(_, weapon)
        counter.held = weapon
    end

    local invoke = globals.Citizen.InvokeNative

    -- The natives the catalog calls by hash, each answering with a result; a
    -- table with multi gives several
    local byHash = {
        -- _IS_ANIM_SCENE_PLAYBACK_LIST_PHASE_ACTIVE
        [0x1F0E401031E20146] = function(arguments)
            local scene = counter.scenes[arguments[1]]
            if not scene or scene.playlist ~= arguments[2] then return false end
            return BASE_SECTIONS[scene.playlist] ~= nil or phaseOf(scene) < 1.0
        end,
        -- _IS_ANIM_SCENE_PLAYBACK_LIST_PHASE_LOADED
        [0x23E33CB9F4A3F547] = function(arguments)
            return not unloaded[arguments[2]]
        end,
        -- _SET_ENTITY_COORDS_AND_HEADING
        [0x203BEFFDBE12E96A] = function(arguments)
            counter.teleports[#counter.teleports + 1] = {
                x = arguments[2],
                y = arguments[3],
                heading = arguments[5],
            }
            return 0
        end,
        -- _START_AUDIO_SCENESET
        [0x6339C1EA3979B5F7] = function(arguments)
            counter.audio = arguments[1] .. "@" .. arguments[2]
            return true
        end,
        -- _STOP_AUDIO_SCENESET
        [0x9428447DED71FC7E] = function()
            counter.audio = false
            return 0
        end,
        -- _GET_SCENARIO_POINT_PED_IS_USING
        [0xDF7993356F52359A] = function(arguments)
            return arguments[1] == Catalog.KEEPER and counter.keeperPoint or -1
        end,
        -- SET_CAM_PARAMS
        [0xA47BBFFFB83D4D0A] = function(arguments)
            counter.fov = arguments[8]
            return 0
        end,
        -- _REQUEST_WEAPON_ASSET
        [0x72D4CB5DB927009C] = function(arguments)
            counter.weaponRequests[#counter.weaponRequests + 1] = u32(arguments[1])
            return 0
        end,
        -- _HAS_WEAPON_ASSET_LOADED
        [0xFF07CF465F48B830] = function()
            return true
        end,
        -- _CREATE_WEAPON_OBJECT
        [0x9888652B8BA77F73] = function(arguments)
            counter.nextObject = counter.nextObject + 1
            counter.objects[counter.nextObject] = { weapon = u32(arguments[1]), scale = 1.0 }
            return counter.nextObject
        end,
        -- _GET_WEAPON_SCALE
        [0x22084CA699219624] = function(arguments)
            return counter.objects[arguments[1]].scale
        end,
        -- _SET_WEAPON_SCALE
        [0xC3544AD0522E69B4] = function(arguments)
            counter.objects[arguments[1]].scale = arguments[2]
            return 0
        end,
        -- _GIVE_WEAPON_COMPONENT_TO_ENTITY
        [0x74C9090FDD1BB48E] = function(arguments)
            local object = counter.objects[arguments[1]]
            object.components = object.components or {}
            object.components[u32(arguments[2])] = true
            return 0
        end,
        -- REMOVE_WEAPON_COMPONENT_FROM_WEAPON_OBJECT
        [0xF7D82B0D66777611] = function(arguments)
            local object = counter.objects[arguments[1]]
            if object.components then
                object.components[u32(arguments[2])] = nil
            end

            return 0
        end,
        -- ITEMDATABASE_FILLOUT_ITEM_INFO: the item type is the item
        [0xFE90ABBCBFDC13B2] = function(arguments)
            if not componentSlots[u32(arguments[1])] then return false end
            Mock.DataView.Wrap(arguments[2]):SetInt32(8, Mock.i32(arguments[1]))
            return true
        end,
        -- _ITEMDATABASE_GET_FITS_SLOT_COUNT
        [0x2970D1D6BFCF9B46] = function(arguments)
            return componentSlots[u32(arguments[1])] and 1 or 0
        end,
        -- _ITEMDATABASE_GET_FITS_SLOT_INFO
        [0x77210C146CED5261] = function(arguments)
            return { multi = true, true, componentSlots[u32(arguments[1])] }
        end,
        -- _FIND_MODEL_FOR_ITEM
        [0xE47DD64B9F02677D] = function(arguments)
            return u32(arguments[1]) == u32(joaat("AMMO_RIFLE_AMMOBOX")) and joaat("P_AMMOBOX01X") or 0
        end,
        -- _UI_PROMPT_SET_HOLD_INDEFINITELY_MODE
        [0xEA5CCF4EEB2F82D1] = function(arguments)
            Mock.prompts[arguments[1]].mode = "indefinite"
            return 0
        end,
        -- _SET_ITEM_INTERACTION_STATE
        [0xB35370D5353995CB] = function(arguments)
            game.PlayState(arguments[2])
            return 0
        end,
        -- The page list: inserting at an index moves the entries after it up
        [0x5740774F608E4FC8] = function(arguments)
            local list = game.layers[arguments[1]] or {}
            game.layers[arguments[1]] = list
            table.insert(list, math.min(arguments[2] + 1, #list + 1), {
                template = arguments[3],
                path = arguments[4],
            })
            game.inserted[arguments[3]] = true
            -- The databinding tree's own mock checks the list and records its item path
            invoke(0x5740774F608E4FC8, table.unpack(arguments, 1, 4))
            return 0
        end,
        -- The page list: removing an index moves the entries after it down
        [0x6318FB3BE37E11B3] = function(arguments)
            local list = game.layers[arguments[1]]
            if list and list[arguments[2] + 1] then
                table.remove(list, arguments[2] + 1)
            end

            return 0
        end,
    }

    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local handler = byHash[nativeHash]
        if not handler then return invoke(nativeHash, ...) end

        local result = handler({ ... })
        if type(result) == "table" and result.multi then return table.unpack(result) end
        return result
    end

    -- The game's old-price text
    globals.AddTextEntry("CAT_OLD_PRICE", "WAS ~1$~")

    return game
end

return Catalog
