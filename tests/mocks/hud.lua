-- Mocks of the game's side that native-hud and example-hud need beyond lib.lua:
-- state machines that read as exiting for two frames, the network clock, the
-- string fields written in order, props and the weapon in the player's hand.
-- A test installs it after the mocks of lib.lua:
--   require("mocks.hud").Install(Mock)

local Hud = {}

-- The frames a state machine reads as exiting before it reads as exited
local EXIT_FRAMES <const> = 2

--- Installs the mocks into the mock's globals. Mock.machineExits counts the
--- exits asked for; Mock.networkTime is the network clock in ms;
--- Mock.stringWrites lists each string field added as "name=value";
--- Mock.entities holds each prop created, true while it exists and false once
--- deleted; Mock.heldWeapon is the hash of the weapon in hand, 0 for none.
---@param Mock table The mock, with the mocks of lib.lua installed.
function Hud.Install(Mock)
    local globals = Mock.globals
    Mock.machineExits = 0
    Mock.networkTime = 100000
    Mock.stringWrites = {}
    Mock.entities = {}
    Mock.heldWeapon = 0
    local exitedAt = nil

    local requestExit = globals.UiStateMachineRequestExit
    globals.UiStateMachineRequestExit = function(machine, ...)
        Mock.machineExits = Mock.machineExits + 1
        exitedAt = Mock.frame + EXIT_FRAMES
        return requestExit(machine, ...)
    end

    --- Answers 1 while a machine exits, then 0 (exited), as the game's scripts
    --- take _UI_STATE_MACHINE_IS_EXITED.
    globals.UiStateMachineIsExited = function()
        return (exitedAt and Mock.frame < exitedAt) and 1 or 0
    end

    globals.GetNetworkTime = function()
        return Mock.networkTime
    end

    local addString = globals.DatabindingAddDataString
    globals.DatabindingAddDataString = function(parent, name, value)
        Mock.stringWrites[#Mock.stringWrites + 1] = name .. "=" .. tostring(value)
        return addString(parent, name, value)
    end

    globals.IsModelValid = function()
        return true
    end
    globals.RequestModel = function() end
    globals.HasModelLoaded = function()
        return true
    end
    globals.SetModelAsNoLongerNeeded = function() end
    globals.GetOffsetFromEntityInWorldCoords = function()
        return { x = 1.0, y = 2.0, z = 3.0 }
    end

    --- Creates a prop in Mock.entities; its handle is its index.
    globals.CreateObject = function()
        Mock.entities[#Mock.entities + 1] = true
        return #Mock.entities
    end
    globals.PlaceObjectOnGroundProperly = function() end
    globals.DoesEntityExist = function(entity)
        return Mock.entities[entity] == true
    end
    globals.DeleteEntity = function(entity)
        Mock.entities[entity] = false
    end

    globals.GetCurrentPedWeapon = function()
        return Mock.heldWeapon ~= 0, Mock.heldWeapon
    end
end

return Hud
