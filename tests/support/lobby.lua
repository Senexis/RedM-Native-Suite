-- Fakes the game's side of the lobbies menu for the tests of native-lobby and
-- example-lobby: the lobby's texts, its state machine, its UI events and readers
-- of its lists and steppers, whose arrays the mock's databinding tree holds

local Lobby = {}

-- The UI event a turned stepper sends
local STEPPER_CHANGED <const> = -1151569080

--- Installs the game's side into the mock's globals.
---@param Mock table The mock.
---@return table game An empty table the tests pass back to the readers.
function Lobby.InstallGame(Mock)
    local globals = Mock.globals
    local game = {}

    globals.AddTextEntry("MP_LOBBY_PLAYERS_TOOLTIP", "View players in the lobby")
    globals.AddTextEntry("MP_LOBBY_PLAYERS_ALL", "All")
    globals.AddTextEntry("MP_LOBBY_JOIN_TEAM", "Join Team")

    Mock.machines[Mock.u32(Mock.joaat("LOBBIES_MENU"))] = { transitions = {}, busyFrames = 0 }
    return game
end

--- Gets a stepper's array, as the mock's databinding tree holds it.
---@param Mock table The mock.
---@param path string The stepper's container.
---@return table? array The array's entry: values and arrayKind.
local function getArray(Mock, path)
    local array = Mock.get(path .. ".dynamic_list_item_option_stepper_items")
    return type(array) == "table" and array.kind == "array" and array or nil
end

--- Gets the values a stepper's array holds.
---@param Mock table The mock.
---@param _ table The game's side.
---@param path string The stepper's container.
---@return table values
function Lobby.GetStepperValues(Mock, _, path)
    local array = getArray(Mock, path)
    return array and array.values or {}
end

--- Gets the kind of a stepper's array: "hash" or "string".
---@param Mock table The mock.
---@param _ table The game's side.
---@param path string The stepper's container.
---@return string? kind
function Lobby.GetStepperKind(Mock, _, path)
    local array = getArray(Mock, path)
    return array and array.arrayKind
end

--- Gets the text a stepper shows at an index of its array, from 0, as the UI
--- shows a label hash.
---@param Mock table The mock.
---@param game table The game's side.
---@param path string The stepper's container.
---@param index integer
---@return string text
function Lobby.ReadStepperText(Mock, game, path, index)
    local value = Lobby.GetStepperValues(Mock, game, path)[index + 1]
    return value and Mock.globals.GetStringFromHashKey(value) or ""
end

--- Turns a one way stepper as the UI does: it wraps over the array's values
--- and writes the index it shows; the script's own writes to the index it
--- never reads.
---@param Mock table The mock.
---@param game table The game's side.
---@param path string The stepper's container.
---@param shown integer The index the UI shows, from 0.
---@param step integer 1 or -1.
---@return integer shown The index the UI shows now.
function Lobby.TurnStepper(Mock, game, path, shown, step)
    local count = #Lobby.GetStepperValues(Mock, game, path)
    shown = (shown + step) % count
    Mock.set(path .. ".dynamic_list_item_option_stepper_current_index", shown)
    Mock.PostUiEvent("MAIN_LOBBY_HOST", {
        event = Mock.u32(STEPPER_CHANGED),
        datastore = Mock.get(path).id,
    })
    Mock.ticks(2)
    return shown
end

--- Sets a stepper's index as the UI does and sends that it changed.
---@param Mock table The mock.
---@param channel string The channel the stepper's page sends on.
---@param path string The stepper's container.
---@param index integer
function Lobby.SetStepper(Mock, channel, path, index)
    Mock.set(path .. ".dynamic_list_item_option_stepper_current_index", index)
    Lobby.Post(Mock, channel, { event = Mock.u32(STEPPER_CHANGED), datastore = Mock.get(path).id })
end

--- Checks whether a transition was asked of the lobby's state machine.
---@param Mock table The mock.
---@param name string
---@return boolean
function Lobby.HasTransition(Mock, name)
    for _, transition in ipairs(Mock.machines[Mock.u32(Mock.joaat("LOBBIES_MENU"))].transitions) do
        if transition == Mock.u32(Mock.joaat(name)) then return true end
    end

    return false
end

--- Counts a list's rows.
---@param Mock table The mock.
---@param path string
---@return integer
function Lobby.CountRows(Mock, path)
    local list = Mock.get(path)
    return list and #list.items or 0
end

--- Gets a container's handle.
---@param Mock table The mock.
---@param path string
---@return integer
function Lobby.HandleOf(Mock, path)
    return Mock.get(path).id
end

--- Posts a UI event and runs two frames.
---@param Mock table The mock.
---@param channel string
---@param event table
function Lobby.Post(Mock, channel, event)
    Mock.PostUiEvent(channel, event)
    Mock.ticks(2)
end

--- Selects a prompt on the host's channel, with no container.
---@param Mock table The mock.
---@param hash string|integer
function Lobby.Select(Mock, hash)
    Lobby.Post(Mock, "MAIN_LOBBY_HOST", { event = "ITEM_SELECTED", hash = hash })
end

return Lobby
