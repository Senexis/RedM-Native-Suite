-- Fixtures for the tests of native-hud and example-hud: native-hud in debug
-- mode with consumer resources, calls through a consumer's NativeHud, and
-- readers of the HUD's fields, flow blocks, state machines and HUD contexts

local Fixture = require("support.fixture")

local Hud = {}

-- The core's folder, and the API file a consumer loads
Hud.CORE = "resources/native-hud"
Hud.API = "resources/native-hud/client/api.lua"

-- The datastore containers the HUD writes
Hud.STACK = "MpHudDataStore.bottomRightStack"

-- The generic HUD's flow block and state machine, by unsigned hash
local FLOW <const> = -119209833 & 0xFFFFFFFF
local MACHINE <const> = 1546991729 & 0xFFFFFFFF

-- The match screens' flow blocks and state machines, by unsigned hash
Hud.SPLASH_MACHINE = 190275865
Hud.TRANSITION_FLOW = 1781462046
Hud.CORONA_MACHINE = -470163491 & 0xFFFFFFFF

--- Starts native-lib and native-hud in debug mode on a fresh mock, with the
--- game's side of mocks/hud.lua, then the consumers given.
---@param ... string The consumers' names; "hud-first" and "hud-second" when
--- none is given.
---@return table Mock
function Hud.Start(...)
    local Mock = Fixture.NewMock()
    require("mocks.hud").Install(Mock)
    Mock.convars.native_hud_debug = "1"
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, Hud.CORE)

    local consumers = select("#", ...) > 0 and { ... } or { "hud-first", "hud-second" }
    for _, name in ipairs(consumers) do
        Mock.start(name, { Hud.API })
    end

    return Mock
end

--- Calls body as a consumer, with its NativeHud.
---@param Mock table The mock.
---@param resource string The consumer's name.
---@param body function Gets NativeHud.
---@return any ... What body returns.
function Hud.Call(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeHud", body)
end

--- Gets the unsigned hash of a name.
---@param Mock table The mock.
---@param name string
---@return integer
function Hud.HashOf(Mock, name)
    return Mock.u32(Mock.joaat(name))
end

--- Reads a field under centralInfoDatastore.
---@param Mock table The mock.
---@param path string
---@return any
function Hud.Field(Mock, path)
    return Mock.get("centralInfoDatastore." .. path)
end

--- Reads a field of the top right corner's lines, under helperTextfields.
---@param Mock table The mock.
---@param path string
---@return any
function Hud.Corner(Mock, path)
    return Mock.get("helperTextfields." .. path)
end

--- Reads a hash or int field as an unsigned hash.
---@param Mock table The mock.
---@param path string
---@return integer?
function Hud.HashField(Mock, path)
    local value = Mock.get(path)
    return value and Mock.u32(value) or nil
end

--- Gets the entry point the generic HUD's flow block was entered at, while its
--- state machine exists.
---@param Mock table The mock.
---@return integer?
function Hud.GetEntered(Mock)
    local flow = Mock.flows[FLOW]
    return Mock.machines[MACHINE] and flow and flow.entered or nil
end

--- Checks whether the generic HUD's state machine exists.
---@param Mock table The mock.
---@return boolean
function Hud.HasMachine(Mock)
    return Mock.machines[MACHINE] ~= nil
end

--- Checks whether a HUD context is enabled.
---@param Mock table The mock.
---@param name string The context's name.
---@return boolean
function Hud.IsContextOn(Mock, name)
    return Mock.hudContexts[Hud.HashOf(Mock, name)] == true
end

--- Gets the transitions flow block's state machine, named by the block's handle.
---@param Mock table The mock.
---@param flowHash integer? The flow block's hash; the transitions block when nil.
---@return table? machine
function Hud.GetTransitionMachine(Mock, flowHash)
    local flow = Mock.flows[Mock.u32(flowHash or Hud.TRANSITION_FLOW)]
    return flow and Mock.machines[Mock.u32(flow.handle)] or nil
end

--- Gets the last link the transitions state machine was asked to take.
---@param Mock table The mock.
---@param flowHash integer? The flow block's hash; the transitions block when nil.
---@return integer? link
function Hud.GetLastLink(Mock, flowHash)
    local machine = Hud.GetTransitionMachine(Mock, flowHash)
    return machine and machine.transitions[#machine.transitions] or nil
end

--- Lists the score stack's list entries, first inserted first, as
--- "template:container".
---@param Mock table The mock.
---@return string entries The entries joined by spaces.
function Hud.StackEntries(Mock)
    local list = Mock.get(Hud.STACK .. ".itemCreationList")
    local entries = {}
    for _, item in ipairs(list and list.items or {}) do
        local record = Mock.databinding.entries[item.entry]
        entries[#entries + 1] = item.template .. ":" .. (record and record.name or "?")
    end

    return table.concat(entries, " ")
end

--- Reads a field of a score stack row's container.
---@param Mock table The mock.
---@param container string The container's name, such as "row1_texts".
---@param name string The field.
---@return any
function Hud.StackField(Mock, container, name)
    return Mock.get(Hud.STACK .. "." .. container .. "." .. name)
end

--- Reads the bait counter's icon as an unsigned hash.
---@param Mock table The mock.
---@return integer?
function Hud.BaitIcon(Mock)
    local value = Mock.get("Fishing.LureTexture")
    if type(value) == "string" then return Hud.HashOf(Mock, value) end
    return value and Mock.u32(value) or nil
end

--- Checks whether a log line from a line on contains a text.
---@param Mock table The mock.
---@param from integer The line count before them.
---@param text string
---@return boolean
function Hud.HasLogged(Mock, from, text)
    return Fixture.GetLogSince(Mock, from):find(text, 1, true) ~= nil
end

return Hud
