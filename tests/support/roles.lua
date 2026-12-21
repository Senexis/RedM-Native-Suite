-- Fakes the game's side of the role progression app for the tests of
-- native-roles and example-roles: the app with its state machine, the screen
-- effect, its UI events and readers of its datastore fields

local lu = require("luaunit")
local Fixture = require("support.fixture")

local Roles = {}
Roles.__index = Roles

-- The app's datastore containers
Roles.ROOT = "role_progression_data"
Roles.SELECT = Roles.ROOT .. ".roleSelectPage"
Roles.PAGE = Roles.ROOT .. ".currentRolePage"

-- The app's UI event channel
Roles.CHANNEL = "ui_event_channel_role_progression"

--- Starts native-lib and native-roles on a fresh mock. The fixture's effects
--- holds the screen effects that play, by name.
---@param class table? A class whose methods extend the fixture's.
---@return table roles The fixture: mock, app and effects.
function Roles.Start(class)
    local Mock = Fixture.NewMock()
    local self = setmetatable({ mock = Mock, effects = {} }, class or Roles)

    Mock.globals.AnimpostfxPlay = function(name)
        self.effects[name] = true
    end
    Mock.globals.AnimpostfxStop = function(name)
        self.effects[name] = nil
    end
    Mock.globals.GetFrameTime = function()
        return 0.05
    end

    Fixture.StartLibrary(Mock)

    -- The game makes the app's state machine as the app launches; the mock
    -- makes it once
    Mock.globals.UiStateMachineCreate("role_progression", 0)
    self.app = Mock.GetApp("role_progression")

    Fixture.StartResource(Mock, "resources/native-roles")
    return self
end

--- Makes a class whose methods extend the fixture's.
---@return table class
function Roles.NewClass()
    local class = setmetatable({}, { __index = Roles })
    class.__index = class
    return class
end

--- Calls a method of a handle as a resource.
---@param resource string
---@param handle table The handle.
---@param method string The method.
---@param ... any Its arguments.
---@return any ...
function Roles:CallAs(resource, handle, method, ...)
    local arguments = table.pack(...)
    return self.mock.run(resource, function()
        return handle[method](handle, table.unpack(arguments, 1, arguments.n))
    end)
end

--- Opens the app as a resource, in a thread, and runs frames until Open
--- returns.
---@param resource string
---@param options table?
---@return boolean ok
---@return string? reason
function Roles:OpenAs(resource, options)
    local results = nil
    self.mock.spawn(resource, function()
        results = table.pack(self.mock.resources[resource].env.NativeRoles.Open(options))
    end)
    for _ = 1, 100 do
        self.mock.tick()
        if results then
            break
        end
    end

    lu.assertNotNil(results, "Open returns")
    self.mock.ticks(1)
    return table.unpack(results, 1, results.n)
end

--- Gets a container's datastore handle.
---@param path string The full path.
---@return integer?
function Roles:HandleOf(path)
    local record = self.mock.get(path)
    return type(record) == "table" and record.id or nil
end

--- Posts a UI event to the app's channel and runs four frames.
---@param event string The event type.
---@param parameter string|integer? The hash parameter.
---@param container string? The container's full path.
---@param intParam integer?
function Roles:Send(event, parameter, container, intParam)
    self.mock.PostUiEvent(Roles.CHANNEL, {
        event = event,
        hash = parameter or 0,
        datastore = container and self:HandleOf(container) or 0,
        intParam = intParam,
    })
    self.mock.ticks(4)
end

--- Gets a datastore field under the app's root.
---@param name string
---@return any
function Roles:Root(name)
    return self.mock.get(Roles.ROOT .. "." .. name)
end

--- Gets a field under the role's page.
---@param name string
---@return any
function Roles:Page(name)
    return self.mock.get(Roles.PAGE .. "." .. name)
end

--- Gets a field of a role card.
---@param index integer The card's position.
---@param name string
---@return any
function Roles:Card(index, name)
    return self.mock.get(("%s.role_card_%d.%s"):format(Roles.SELECT, index, name))
end

--- Gets a list's entries.
---@param path string The full path.
---@return table[] items
function Roles:List(path)
    local list = self.mock.get(path)
    return type(list) == "table" and list.items or {}
end

--- Reads a label field's text.
---@param value any
---@return string
function Roles:Label(value)
    return self.mock.globals.GetStringFromHashKey(value)
end

--- Gets the unsigned hash of a name.
---@param name string
---@return integer
function Roles:Hash(name)
    return self.mock.u32(self.mock.joaat(name))
end

return Roles
