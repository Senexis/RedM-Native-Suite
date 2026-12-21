-- Fakes the game's side of the map for the tests of native-map and
-- example-map: blips, the map's center, a map that runs frames after its
-- launch, the MAP_MENU events the cursor sends and readers of the card

local Map = {}

--- Installs the game's side into the mock's globals.
---@param Mock table The mock.
---@return table game { blips, center, centerCleared, launchLag, app, pause }:
--- blips by handle { coords, sprite, name, cardInfo }, the map's center
--- { x, y, z, radius } and how often it was cleared, and the map and pause menu
--- apps. With launchLag set a launched map doesn't run until a test says so.
function Map.InstallGame(Mock)
    local globals = Mock.globals
    local u32 = Mock.u32
    local game = { blips = {}, center = nil, centerCleared = 0, launchLag = false }
    local nextBlip = 5000

    globals.BlipAddForCoords = function(_, x, y, z)
        nextBlip = nextBlip + 1
        game.blips[nextBlip] = { coords = { x = x, y = y, z = z } }
        return nextBlip
    end
    globals.SetBlipSprite = function(blip, sprite)
        if game.blips[blip] then
            game.blips[blip].sprite = u32(sprite)
        end
    end
    globals.SetBlipName = function(blip, name)
        if game.blips[blip] then
            game.blips[blip].name = name
        end
    end
    globals.RemoveBlip = function(blip)
        game.blips[blip] = nil
    end
    globals.DoesBlipExist = function(blip)
        return game.blips[blip] ~= nil
    end

    local invokeNative = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash == 0xE0884C184728C75B then -- _SET_PAUSEMAP_COORDS_WITH_RADIUS
            local x, y, z, radius = ...
            game.center = { x = x, y = y, z = z, radius = radius }
            return
        end

        if nativeHash == 0x02FF4CF43B7209D1 then -- the blip's map card info
            local blip, kind = ...
            if game.blips[blip] then
                game.blips[blip].cardInfo = kind
            end
            return
        end

        if nativeHash == 0x7C9F4CDF402CA82A then -- _CLEAR_PAUSEMAP_COORDS
            game.center = nil
            game.centerCleared = game.centerCleared + 1
            return
        end

        return invokeNative(nativeHash, ...)
    end

    game.app = Mock.GetApp("map")
    game.pause = Mock.GetApp("pause_menu")
    local launch = globals.LaunchUiappByHash
    globals.LaunchUiappByHash = function(hash)
        local result = launch(hash)
        if game.launchLag and Mock.apps[u32(hash)] == game.app then
            game.app.running = false
            game.app.active = false
        end

        return result
    end

    return game
end

--- Reads a field of the map's list, or of the card in it.
---@param Mock table The mock.
---@param path string The path under MapFocus.
---@return any
function Map.ReadField(Mock, path)
    return Mock.get("MapFocus." .. path)
end

--- Gets the text a label field of the card shows.
---@param Mock table The mock.
---@param name string The field's name.
---@return string?
function Map.ReadCardText(Mock, name)
    return Mock.text(Map.ReadField(Mock, "BLIP." .. name))
end

--- Gets the cards in the map's list.
---@param Mock table The mock.
---@return table[] items { template, entry }
function Map.GetListItems(Mock)
    local list = Mock.databinding.entries[Mock.databinding.roots.MapFocus or 0]
    return list and list.valid and list.items or {}
end

--- Checks whether the map asked for a transition since its list was emptied.
---@param Mock table The mock.
---@param game table The game's side.
---@param name string
---@return boolean
function Map.HasTransition(Mock, game, name)
    for _, transition in ipairs(game.app.transitions) do
        if Mock.u32(transition) == Mock.u32(Mock.joaat(name)) then return true end
    end

    return false
end

--- Posts one of the map's events and runs four frames.
---@param Mock table The mock.
---@param event string ITEM_FOCUSED, ITEM_UNFOCUSED or ITEM_SELECTED.
---@param about string BLIP, ZONE, TOWN, DISTRICT or CARD.
---@param int integer? The blip or the zone's hash.
function Map.Send(Mock, event, about, int)
    Mock.PostUiEvent("MAP_MENU", { event = event, hash = about, intParam = int or 0 })
    Mock.ticks(4)
end

--- Finds a blip whose card a resource set, by what the card is.
---@param Mock table The mock.
---@param game table The game's side.
---@param resource string The card's resource.
---@param match fun(card: table): boolean
---@return integer? blip
function Map.FindBlip(Mock, game, resource, match)
    local handles = {}
    for blip in pairs(game.blips) do
        handles[#handles + 1] = blip
    end
    table.sort(handles)

    for _, blip in ipairs(handles) do
        local card = Mock.run(resource, Mock.resources[resource].env.NativeMap.GetCard, blip)
        if card and match(card) then return blip end
    end
end

--- Finds a blip whose card a resource set, of a type that is not a town.
---@param Mock table The mock.
---@param game table The game's side.
---@param resource string The card's resource.
---@param kind string The card's type.
---@return integer? blip
function Map.FindBlipOfType(Mock, game, resource, kind)
    return Map.FindBlip(Mock, game, resource, function(card)
        return (card.type or "mission") == kind and card.town == nil
    end)
end

return Map
