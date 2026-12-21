-- Starts native-abilities with a consumer for the tests of native-abilities and
-- example-abilities, and drives the abilities app as the game does: its UI
-- events, its state machine and the datastore fields it reads

local Fixture = require("support.fixture")

local Abilities = {}

-- The consumer resource that loads client/api.lua and server/api.lua
Abilities.CONSUMER = "consumer"

-- The app's datastore root
local ROOT <const> = "ability_card_data"

-- The events native-abilities raises
local EVENTS <const> = {
    "open",
    "close",
    "focus",
    "category",
    "buy",
    "upgrade",
    "equip",
    "unequip",
    "start",
}

-- The frames a UI event gets to reach the app's loop and the consumer
local EVENT_FRAMES <const> = 10

--- Starts native-lib, native-abilities and the consumer, with the app's state
--- machine made as the game makes it when the app launches.
---@param Mock table The mock.
---@return table app The app's state, as Mock.GetApp gives it.
---@return table machine The app's state machine, as Mock.machines holds it.
---@return table server The consumer's server side globals.
function Abilities.Start(Mock)
    local globals = Mock.globals
    globals.DatabindingReadDataHashStringFromParent = function(handle, name)
        local record = Mock.databinding.entries[handle]
        local field = record and record.fields[name]
        return field and field.value or 0
    end

    Fixture.StartLibrary(Mock)
    globals.UiStateMachineCreate("abilities", 0)
    Fixture.StartResource(Mock, "resources/native-abilities")
    Mock.start(Abilities.CONSUMER, { "resources/native-abilities/client/api.lua" })
    local server = Mock.startServer(Abilities.CONSUMER, {
        "resources/native-abilities/server/api.lua",
    })
    return Mock.GetApp("abilities"), Mock.machines[Mock.u32(Mock.joaat("abilities"))], server
end

--- Makes the consumer listen to every event of native-abilities. An answer
--- set by name runs after an event is kept.
---@param Mock table The mock.
---@return table heard The events heard, as lists by name.
---@return table answers The handlers to run, by name; nil does nothing.
function Abilities.Listen(Mock)
    local heard = {}
    local answers = {}
    for _, name in ipairs(EVENTS) do
        heard[name] = {}
        Fixture.CallApi(Mock, Abilities.CONSUMER, "NativeAbilities", function(api)
            api.AddEventHandler(name, function(event)
                heard[name][#heard[name] + 1] = event
                if answers[name] then
                    answers[name](event)
                end
            end)
        end)
    end

    return heard, answers
end

--- Calls body as the consumer, with its NativeAbilities.
---@param Mock table The mock.
---@param body function Gets NativeAbilities.
---@return any ... What body returns.
function Abilities.CallApi(Mock, body)
    return Fixture.CallApi(Mock, Abilities.CONSUMER, "NativeAbilities", body)
end

--- Calls a method of a card, tier or slot handle as the consumer.
---@param Mock table The mock.
---@param handle table The handle.
---@param method string The method's name.
---@param ... any Its arguments.
---@return any ... What it returns.
function Abilities.CallMethod(Mock, handle, method, ...)
    local arguments = table.pack(...)
    return Mock.run(Abilities.CONSUMER, function()
        return handle[method](handle, table.unpack(arguments, 1, arguments.n))
    end)
end

--- Reads a datastore field under the app's root.
---@param Mock table The mock.
---@param path string The path under ability_card_data.
---@return any
function Abilities.Field(Mock, path)
    return Mock.get(ROOT .. "." .. path)
end

--- Gets a card's container path in the browser. Containers are numbered in
--- the cards' order, from 0.
---@param Mock table The mock.
---@param id string The card's id.
---@return string path The path under ability_card_data.
function Abilities.CardPath(Mock, id)
    local cards = Abilities.CallApi(Mock, function(api)
        return api.GetCards()
    end)

    for position, card in ipairs(cards) do
        if card.id == id then return "Ability_Card_Root_" .. (position - 1) end
    end

    error("no card " .. id)
end

--- Gets a container's databinding handle.
---@param Mock table The mock.
---@param path string The path under ability_card_data.
---@return integer?
function Abilities.GetHandle(Mock, path)
    local record = Abilities.Field(Mock, path)
    return type(record) == "table" and record.id or nil
end

--- Posts a UI event to the app's channel and runs frames for the app's loop
--- and the consumer to handle it.
---@param Mock table The mock.
---@param event string The event's type.
---@param parameter string Its hash parameter.
---@param container string? The container's path under ability_card_data.
function Abilities.Send(Mock, event, parameter, container)
    Mock.PostUiEvent("abilities", {
        event = event,
        hash = parameter,
        datastore = container and Abilities.GetHandle(Mock, container) or 0,
    })
    Mock.ticks(EVENT_FRAMES)
end

--- Gets the last transition the app's state machine was asked for.
---@param machine table The state machine.
---@return integer?
function Abilities.LastTransition(machine)
    return machine.transitions[#machine.transitions]
end

return Abilities
