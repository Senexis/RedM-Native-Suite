-- Fakes the game's side of the documents for the tests of native-documents and
-- example-documents: the player's item interaction and the prop it holds, the
-- props made and deleted, the newspaper's edition scenes and the disabled controls

local Documents = {}

--- Installs the fakes into the mock's globals. The game table it returns keeps
--- what they were given and takes how they answer.
---@param Mock table The mock.
---@return table game { objects, scenes, interaction, disabled, models }:
--- objects by handle ({ model, made, network }), scenes by handle ({ screen,
--- request, target, pointed, released }, with viewReady that a test sets), the
--- interaction ({ running, started, held, away, cleared,
--- entity }, with startsRunning, keepsRunning and state that a test sets), disabled
--- controls by hash, and models ({ requested, released } by hash, with loads and
--- creates that a test sets).
function Documents.InstallGame(Mock)
    local globals = Mock.globals
    local u32 = Mock.u32
    local game = {
        objects = {},
        nextObject = 700,
        scenes = {},
        nextScene = 40,
        viewReady = true,
        disabled = {},
        events = {},
        blackboard = {},
        models = { requested = {}, released = {}, loads = true, creates = true },
        interaction = {
            running = false,
            startsRunning = true,
            keepsRunning = false,
        },
    }
    local interaction = game.interaction

    --- Ends the interaction; the prop the game made for it goes with it.
    local function stop()
        interaction.running = false
        if interaction.made then
            game.objects[interaction.made] = nil
            interaction.made = nil
        end
    end

    --- Takes the item out: the game makes its prop and holds it.
    globals.StartTaskItemInteraction = function(_, item, state)
        interaction.started = { item = u32(item), state = u32(state) }
        if not interaction.startsRunning then return end

        game.nextObject = game.nextObject + 1
        game.objects[game.nextObject] = { model = u32(item) }
        interaction.made = game.nextObject
        interaction.entity = game.nextObject
        interaction.running = true
    end

    -- Props made by the resource: a model loads unless a test stops it, and an
    -- object is made unless a test refuses it
    local models = game.models
    globals.RequestModel = function(model)
        models.requested[u32(model)] = true
    end
    globals.HasModelLoaded = function(model)
        return models.loads and models.requested[u32(model)] == true
    end
    globals.SetModelAsNoLongerNeeded = function(model)
        models.released[u32(model)] = true
    end
    globals.CreateObject = function(model, _, _, _, network)
        if not models.creates then return 0 end

        game.nextObject = game.nextObject + 1
        game.objects[game.nextObject] = { model = u32(model), made = true, network = network }
        return game.nextObject
    end
    globals.DeleteEntity = function(entity)
        game.objects[entity] = nil
    end
    globals.GetEntityModel = function(entity)
        local object = game.objects[entity]
        return object and object.model or 0
    end

    -- Placing a prop in front of the player
    game.placed = {}
    globals.GetOffsetFromEntityInWorldCoords = function(_, x, y, z)
        return { x = x, y = y, z = z }
    end
    globals.GetEntityHeading = function()
        return 90.0
    end
    globals.SetEntityHeading = function(entity, heading)
        game.placed[entity] = { heading = heading }
    end
    globals.FreezeEntityPosition = function(entity, frozen)
        local placed = game.placed[entity] or {}
        placed.frozen = frozen
        game.placed[entity] = placed
    end

    globals.IsPedRunningTaskItemInteraction = function()
        return interaction.running
    end
    globals.IsPedRunningInspectionTask = function()
        return interaction.running
    end
    -- The state the interaction rests in: the one a test sets, else the one it
    -- started in
    globals.GetItemInteractionState = function()
        if not interaction.running then return 0 end
        if interaction.state then return interaction.state end
        local started = interaction.held or interaction.started
        return started and started.state or 0
    end
    globals.GetItemInteractionEntityFromPed = function(_, slot)
        interaction.slot = u32(slot)
        return interaction.running and interaction.entity or 0
    end
    globals.ClearPedTasks = function()
        interaction.cleared = true
        stop()
    end

    -- Holding a given prop starts at once; putting away ends the interaction unless
    -- a test keeps it running
    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(hash, ...)
        local arguments = { ... }
        if hash == 0x72F52AA2D2B172CC then -- _TASK_ITEM_INTERACTION_2
            interaction.held = {
                item = u32(arguments[2]),
                entity = arguments[3],
                slot = u32(arguments[4]),
                state = u32(arguments[5]),
            }
            interaction.entity = arguments[3]
            interaction.running = interaction.startsRunning
            return 0
        elseif hash == 0xB6857100F8FD433C then -- UI_REQUEST_SCENE
            game.nextScene = game.nextScene + 1
            game.scenes[game.nextScene] = { screen = u32(arguments[1]), request = arguments[2] }
            return game.nextScene
        elseif hash == 0xBE1067CD1C9570F6 then -- UI_GET_SCENE_UIOBJECT
            local scene = game.scenes[arguments[1]]
            if not scene or scene.released or not game.viewReady then return 0 end
            return arguments[1] + 1000
        elseif hash == 0x51DE09A2196BD951 then -- UI_MOVIEVIEW_SET_RENDER_TARGET
            local scene = game.scenes[arguments[1] - 1000]
            scene.target = u32(arguments[2])
            scene.pointed = (scene.pointed or 0) + 1
            return 0
        elseif hash == 0xF1E6979C0B779985 then -- the scene's release
            game.scenes[arguments[1]].released = true
            return 0
        elseif hash == 0xB35370D5353995CB then -- _SET_ITEM_INTERACTION_STATE
            interaction.away = u32(arguments[2])
            if not interaction.keepsRunning then
                stop()
            end

            return 0
        end

        return invoke(hash, ...)
    end

    globals.DoesEntityExist = function(entity)
        return game.objects[entity] ~= nil
    end
    globals.DisableControlAction = function(_, control)
        game.disabled[u32(control)] = true
    end

    -- The interaction's anim events fire for the frames a test sets them; the
    -- blackboard keeps the frame each flag was last set in
    globals.HasAnimEventFired = function(_, event)
        return game.events[u32(event)] == true
    end
    globals.SetPedBlackboardBool = function(_, name, value)
        game.blackboard[name] = value and Mock.frame or nil
    end

    return game
end

--- Gets the newspaper edition on show: the screen of the one scene not
--- released, and the model its movie view draws on.
---@param game table The game, as InstallGame returned it.
---@return table? edition { screen, target }; nil when none is on show.
function Documents.GetEdition(game)
    local found = nil
    for _, scene in pairs(game.scenes) do
        if not scene.released then
            assert(not found, "more than one edition scene is on show")
            found = { screen = scene.screen, target = scene.target }
        end
    end

    return found
end

--- Fires one of the interaction's anim events for a frame, then runs a frame.
---@param Mock table The mock.
---@param game table The game, as InstallGame returned it.
---@param event integer The event's hash.
function Documents.FireEvent(Mock, game, event)
    game.events[Mock.u32(event)] = true
    Mock.ticks(1)
    game.events[Mock.u32(event)] = nil
    Mock.ticks(1)
end

--- Checks whether a blackboard flag was set in the last frame.
---@param Mock table The mock.
---@param game table The game, as InstallGame returned it.
---@param name string The flag's name.
---@return boolean
function Documents.IsBlocked(Mock, game, name)
    return game.blackboard[name] == Mock.frame
end

--- Presses a control for one frame, then runs a frame.
---@param Mock table The mock.
---@param name string The control's name.
function Documents.Press(Mock, name)
    local control = Mock.u32(Mock.joaat(name))
    Mock.justPressed[control] = true
    Mock.ticks(1)
    Mock.justPressed[control] = nil
    Mock.ticks(1)
end

--- Presses Back for one frame, then runs a frame.
---@param Mock table The mock.
function Documents.PressBack(Mock)
    Documents.Press(Mock, "INPUT_GAME_MENU_CANCEL")
end

return Documents
