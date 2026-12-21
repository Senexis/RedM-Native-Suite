-- Fakes the game's side of the death screen for the tests of native-death and
-- example-death: its texts, a world of peds that die and their killers, the
-- kill cam, the freeze frame native, the prompts' hold, group and control
-- context, and readers of the screen's fields and prompts

local Death = {}

-- The game's texts the screen and the example read
local TEXTS <const> = {
    DEATH_SCREEN_KILLED_BY = "Killed by",
    DEATH_SCREEN_KILLED_BY_F = "Killed by (f)",
    DEATH_SCREEN_KILLER_STRANGER = "Stranger",
    DEATH_SCREEN_DEATH_CAUSE_SHOT = "Shot ~1~",
    DEATH_SCREEN_DEATH_CAUSE_HEAD_SHOT = "Headshot ~1~",
    DEATH_SCREEN_WEAPON_REVOLVER_CATTLEMAN = "with a Cattleman Revolver",
    DEATH_SCREEN_DEATH_CAUSE_MAULED = "Mauled ~1~",
    DEATH_SCREEN_DEATH_CAUSE_MAULED_DEATH = "Mauled to death",
    DEATH_SCREEN_DEATH_CAUSE_FALL_SUICIDE = "Fell",
    DEATH_SCREEN_DEATH_CAUSE_FALL_PVP = "Fell (pvp)",
    DEATH_SCREEN_DEATH_CAUSE_BLEW_UP = "Blew up",
    SPEC_CAM_SPWN_CLOSE = "Respawn",
    SPEC_CAM_SPWN_CAMP = "Respawn at your Camp",
    SPEC_CAM_TOGGLE = "Toggle Respawn",
    PARLEY_PROMPT = "Parley",
    PRESS_CHARGES_PROMPT = "Press Charges",
    GF_FEUD_FEUD = "Feud",
    PARLEY_GENERIC_CHALLENGED_DEATHSCREEN_MEMBER_HELP = "~COLOR_ENEMY~~1p~~s~ killed you.",
}

-- The game's random death lines, DEATH_SCREEN_DEATH_RANDOM_1 to _12
local RANDOM_LINES <const> = 12

--- Installs the game's side into the mock's globals. The player is ped 1 and
--- player 0, another player ped 2 and player 1, ped 3 a stranger and ped 4 a
--- bear.
---@param Mock table The mock.
---@return table game { dead, killers, causes, bones, animals, female,
--- resurrections, effects, contexts, textBlocks, camera, freezeFrame,
--- groupFrames, groupTitle }, each by ped where it is per ped. Set
--- camera.ready and camera.done for the kill cam's photo and its end. Fading
--- the screen sets Mock.faded.
function Death.InstallGame(Mock)
    local globals = Mock.globals
    local game = {
        dead = {},
        killers = {},
        causes = {},
        bones = {},
        animals = { [4] = true },
        female = false,
        resurrections = {},
        effects = {},
        contexts = {},
        textBlocks = {},
        camera = { target = nil, ready = false, done = false },
        freezeFrame = { on = false, calls = 0 },
        groupFrames = 0,
        groupTitle = nil,
    }
    local playerOfPed = { [1] = 0, [2] = 1 }
    local pedOfPlayer = { [0] = 1, [1] = 2 }

    for key, text in pairs(TEXTS) do
        globals.AddTextEntry(key, text)
    end
    for index = 1, RANDOM_LINES do
        globals.AddTextEntry("DEATH_SCREEN_DEATH_RANDOM_" .. index, "Random")
    end

    globals.IsEntityDead = function(ped)
        return game.dead[ped] == true
    end
    globals.GetPedSourceOfDeath = function(ped)
        return game.killers[ped] or 0
    end
    globals.GetPedCauseOfDeath = function(ped)
        return game.causes[ped] or 0
    end
    globals.GetPedLastDamageBone = function(ped)
        return game.bones[ped] ~= nil, game.bones[ped] or 0
    end
    globals.IsPedLassoed = function()
        return false
    end
    globals.GetIsAnimal = function(ped)
        return game.animals[ped] == true
    end
    globals.IsPedAPlayer = function(ped)
        return playerOfPed[ped] ~= nil
    end
    globals.NetworkGetPlayerIndexFromPed = function(ped)
        return playerOfPed[ped]
    end
    globals.GetPlayerServerId = function(player)
        return player + 100
    end
    globals.GetPlayerName = function(player)
        return player == 1 and "Rival" or "Sim Player"
    end
    globals.GetActivePlayers = function()
        return { 0, 1 }
    end
    globals.GetPlayerPed = function(player)
        return pedOfPlayer[player]
    end
    globals.IsEntityAPed = function(entity)
        return entity ~= nil and entity ~= 0
    end
    globals.DoesEntityExist = function(entity)
        return entity ~= nil and entity ~= 0
    end
    globals.IsPedMale = function()
        return not game.female
    end
    globals.GetEntityHeading = function()
        return 90.0
    end
    globals.AnimpostfxPlay = function(name)
        game.effects[name] = true
    end
    globals.AnimpostfxStop = function(name)
        game.effects[name] = nil
    end
    -- The mock's IsScreenFadedOut reads Mock.faded
    globals.DoScreenFadeOut = function()
        Mock.faded = true
    end
    globals.DoScreenFadeIn = function()
        Mock.faded = false
    end
    globals.NetworkResurrectLocalPlayer = function(x, y, z, heading)
        game.resurrections[#game.resurrections + 1] = { x = x, y = y, z = z, heading = heading }
        game.dead[1] = false
    end
    globals.SetEntityHealth = function(ped, health)
        if health == 0 then
            game.dead[ped] = true
        end
    end
    globals.SetControlContext = function(slot, context)
        game.contexts[slot] = context
    end
    globals.TextBlockRequest = function(block)
        game.textBlocks[block] = true
    end

    -- The natives called by hash: the filling hold, the active group, the kill
    -- cam and its photo, the freeze frame and the weapon's name
    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local arguments = { ... }
        if nativeHash == 0x3CE932E737C145D6 then -- _UI_PROMPT_SET_HOLD_AUTO_FILL_MODE
            local prompt = Mock.prompts[arguments[1]]
            prompt.mode = "hold"
            prompt.autoFillMs = arguments[2]
            prompt.holdMs = arguments[3]
            return nil
        end

        if nativeHash == 0xC65A45D4453C2627 then -- _UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME
            game.groupFrames = game.groupFrames + 1
            game.groupTitle = Mock.varText[arguments[2]]
            return nil
        end

        if nativeHash == 0x2F994CC29CAA9D22 then -- _CREATE_KILL_CAM
            game.camera.target = arguments[1]
            return nil
        end

        if nativeHash == 0xD9BC98B55BCFAA9B then -- the freeze frame native
            game.freezeFrame.on = arguments[1] == true
            game.freezeFrame.calls = game.freezeFrame.calls + 1
            return nil
        end

        if nativeHash == 0x6DFD37E586D4F44F then return game.camera.ready end
        if nativeHash == 0x80D7A3E39B120BC4 then return game.camera.done end
        if nativeHash == 0x89CF5FF3D363311E then
            return ""
        end -- _GET_WEAPON_NAME

        return invoke(nativeHash, ...)
    end

    return game
end

--- Reads one of the screen's fields.
---@param Mock table The mock.
---@param name string The field.
---@return any
function Death.ReadField(Mock, name)
    return Mock.get("mpDeathScreen." .. name)
end

--- Finds the newest live game prompt on a control.
---@param Mock table The mock.
---@param control string The control's name.
---@return table? prompt
function Death.FindPrompt(Mock, control)
    local hash = Mock.u32(Mock.joaat(control))
    for id = #Mock.prompts, 1, -1 do
        local prompt = Mock.prompts[id]
        if prompt.control == hash and not prompt.deleted then return prompt end
    end
end

--- Gets a game prompt's text.
---@param Mock table The mock.
---@param prompt table?
---@return string?
function Death.ReadPromptText(Mock, prompt)
    return prompt and Mock.varText[prompt.text]
end

--- Runs the frames of a time.
---@param Mock table The mock.
---@param durationMs integer
function Death.RunFor(Mock, durationMs)
    Mock.ticks(math.ceil(durationMs / 16))
end

return Death
