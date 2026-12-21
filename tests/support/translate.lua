-- Fakes the game's side of the translation overlay for the tests of
-- native-translate and example-translate: the overlay's HUD context, the Back
-- control, texture dictionaries and text blocks that load slowly or never

local Translate = {}

-- The control that closes the overlay
local BACK_CONTROL <const> = "INPUT_GAME_MENU_CANCEL"

--- Installs the fakes into the mock's globals. The game table it returns keeps
--- what they were given and takes how they answer.
---@param Mock table The mock.
---@return table game { contextFrames, released, dicts, blocks }: dicts
--- { requested, released, slow, missing } and blocks { loaded, requested,
--- deleted, slow }, each by name.
function Translate.InstallGame(Mock)
    local globals = Mock.globals
    local context = Mock.u32(Mock.joaat("HUD_CTX_TRANSLATE_OVERLAY"))
    local game = {
        contextFrames = 0,
        released = {},
        dicts = { requested = {}, released = {}, slow = {}, missing = {} },
        blocks = { loaded = {}, requested = {}, deleted = {}, slow = {} },
    }
    local dicts = game.dicts
    local blocks = game.blocks

    globals.EnableHudContextThisFrame = function(hudContext)
        if Mock.u32(hudContext) == context then
            game.contextFrames = game.contextFrames + 1
        end
    end

    globals.IsControlJustReleased = function(_, control)
        return game.released[Mock.u32(control)] == true
    end

    globals.IsDisabledControlJustReleased = function()
        return false
    end

    globals.RequestStreamedTextureDict = function(dict)
        dicts.requested[dict] = true
    end

    globals.HasStreamedTextureDictLoaded = function(dict)
        return dicts.requested[dict] == true and not dicts.slow[dict] and not dicts.missing[dict]
    end

    globals.SetStreamedTextureDictAsNoLongerNeeded = function(dict)
        dicts.released[dict] = true
    end

    globals.TextBlockRequest = function(block)
        blocks.requested[block] = true
        if not blocks.slow[block] then
            blocks.loaded[block] = true
        end
    end

    globals.TextBlockIsLoaded = function(block)
        return blocks.loaded[block] == true and not blocks.slow[block]
    end

    globals.TextBlockDelete = function(block)
        blocks.deleted[block] = true
        blocks.loaded[block] = nil
    end

    return game
end

--- Releases Back for one frame, then runs two more.
---@param Mock table The mock.
---@param game table The fakes' game table.
function Translate.PressBack(Mock, game)
    local back = Mock.u32(Mock.joaat(BACK_CONTROL))
    game.released[back] = true
    Mock.tick()
    game.released[back] = nil
    Mock.ticks(2)
end

--- Gets the overlay app's state.
---@param Mock table The mock.
---@return table app { running, entry, launchResult, ... }
function Translate.GetApp(Mock)
    return Mock.GetApp("TRANSLATION_OVERLAY")
end

return Translate
