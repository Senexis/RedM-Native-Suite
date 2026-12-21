-- Fakes the game's side of the quick select wheel for the tests of
-- native-quickselect and example-quickselect: the wheel key, the highlighted
-- item, the game inventory, the closest horse and the wheel's UI events

local Fixture = require("support.fixture")

local QuickSelect = {}

-- The wheel's UI event channel
local CHANNEL <const> = "HUD_QUICK_SELECT"

-- The events native-quickselect raises
QuickSelect.EVENTS = { "open", "close", "wheel", "slot", "highlight", "select", "putAway" }

--- Installs the fakes into the mock's globals. The game table it returns keeps
--- what they were given and takes how they answer.
---@param Mock table The mock.
---@return table game { highlighted, previewStops, currentWeapon, horse,
--- horseModel, attributes, inventory, slots, upgrades, disabledCalls, openControl }
--- with the inventory, the slot each item was added in, the items that fit
--- SLOTID_UPGRADE and disabledCalls by unsigned hash, and attributes { base,
--- bonus } by attribute.
function QuickSelect.InstallGame(Mock)
    local globals = Mock.globals
    local u32 = Mock.u32
    local game = {
        highlighted = 0,
        previewStops = 0,
        horse = 0,
        horseModel = Mock.joaat("A_C_HORSE_ARABIAN_WHITE"),
        attributes = { [5] = { 3, 2 }, [6] = { 9, 3 }, [7] = { 2, 0 } },
        inventory = {},
        slots = {},
        upgrades = {
            [u32(Mock.joaat("UPGRADE_FSH_BAIT_WORM"))] = true,
            [u32(Mock.joaat("UPGRADE_FSH_BAIT_LURE_RIVER"))] = true,
        },
        disabledCalls = {},
        openControl = u32(Mock.joaat("INPUT_OPEN_WHEEL_MENU")),
    }

    globals.IsDisabledControlPressed = function(_, control)
        return Mock.pressed[u32(control)] == true
    end

    globals.DisableControlAction = function(_, control)
        local hash = u32(control)
        game.disabledCalls[hash] = (game.disabledCalls[hash] or 0) + 1
    end

    globals.StopItemPreview = function()
        game.previewStops = game.previewStops + 1
    end

    globals.SetCurrentPedWeapon = function(_, weapon)
        game.currentWeapon = u32(weapon)
    end

    globals.DoesEntityExist = function(entity)
        return entity ~= 0 and entity == game.horse
    end

    globals.GetEntityModel = function()
        return game.horseModel
    end

    globals.GetAttributeBaseRank = function(_, attribute)
        return game.attributes[attribute][1]
    end

    globals.GetAttributeBonusRank = function(_, attribute)
        return game.attributes[attribute][2]
    end

    globals.GetAttributeRank = function(_, attribute)
        return game.attributes[attribute][1]
    end

    globals.InventoryGetInventoryItemCountWithItemid = function(_, item)
        return game.inventory[u32(item)] or 0
    end

    globals.InventoryRemoveInventoryItemWithItemid = function(_, item, quantity)
        local hash = u32(item)
        game.inventory[hash] = math.max(0, (game.inventory[hash] or 0) - quantity)
        return true
    end

    -- The natives called by hash, since RedM has no global for the HUD ones
    local natives = {
        -- _HUD_GET_INVENTORY_WHEEL_CURRENTLY_HIGHLIGHTED
        [0x9C409BBC492CB5B1] = function()
            return game.highlighted
        end,
        -- _HUD_CHECK_CLOSEST_HORSE
        [0x0501D52D24EA8934] = function()
            return game.horse
        end,
        -- _INVENTORY_ADD_ITEM_WITH_GUID
        [0xCB5D11F9508A928D] = function(_, _, _, item, slot, quantity)
            local hash = u32(item)
            game.inventory[hash] = (game.inventory[hash] or 0) + quantity
            game.slots[hash] = u32(slot)
            return 1
        end,
        -- _INVENTORY_FITS_SLOT_ID
        [0x780C5B9AE2819807] = function(item, slot)
            local fits = u32(slot) == u32(Mock.joaat("SLOTID_UPGRADE")) and game.upgrades[u32(item)] == true
            return fits and 1 or 0
        end,
    }

    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local native = natives[nativeHash]
        if native then return native(...) end
        return invoke(nativeHash, ...)
    end

    return game
end

--- Starts native-lib, native-quickselect and example-quickselect from their
--- manifests, with the fakes installed first.
---@param Mock table The mock.
---@return table game The fakes, as QuickSelect.InstallGame returns them.
function QuickSelect.Start(Mock)
    local game = QuickSelect.InstallGame(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, "resources/native-quickselect")
    Fixture.StartResource(Mock, "resources/[examples]/example-quickselect")
    return game
end

--- Makes a resource listen to every resource's events of the wheel.
---@param Mock table The mock.
---@param resource string The listening resource; it loads api.lua.
---@return table heard The events it hears, as lists by name.
function QuickSelect.ListenToAll(Mock, resource)
    local heard = {}
    for _, name in ipairs(QuickSelect.EVENTS) do
        heard[name] = {}
        Fixture.CallApi(Mock, resource, "NativeQuickSelect", function(api)
            api.AddEventHandler(name, function(event)
                heard[name][#heard[name] + 1] = event
            end, { allResources = true })
        end)
    end

    return heard
end

--- Posts a UI event on the wheel's channel.
---@param Mock table The mock.
---@param event string The event's kind.
---@param hash string|integer Its hash parameter.
---@param index integer? Its index; 0 when nil.
function QuickSelect.Post(Mock, event, hash, index)
    Mock.PostUiEvent(CHANNEL, { event = event, hash = hash, intParam = index or 0 })
end

--- Opens the wheel as the game does: the key held, the app running, the flow
--- launched, then the weapon wheel in focus, and runs frames for the watch loop.
---@param Mock table The mock.
---@param game table The fakes.
function QuickSelect.OpenWheel(Mock, game)
    Mock.pressed[game.openControl] = true
    Mock.GetApp("hud_quick_select").running = true
    QuickSelect.Post(Mock, "ITEM_SELECTED", "FLOW_LAUNCHED")
    QuickSelect.Post(Mock, "ITEM_FOCUSED", "WEAPON_WHEEL")
    Mock.ticks(5)
end

--- Lets the wheel key go, stops the app and runs frames until the wheel closed.
---@param Mock table The mock.
---@param game table The fakes.
function QuickSelect.Release(Mock, game)
    Mock.pressed[game.openControl] = nil
    Mock.GetApp("hud_quick_select").running = false
    Mock.ticks(3)
end

return QuickSelect
