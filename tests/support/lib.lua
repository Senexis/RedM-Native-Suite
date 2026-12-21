-- Fixtures for native-lib's integration tests: native-lib's service with two
-- suite resources that load the library and configure it with a script of
-- their own, and calls into a resource's copy of the library

local Fixture = require("support.fixture")

local Lib = {}

-- The client file a resource loads the library with, and the server's
Lib.CLIENT_INIT = "resources/native-lib/client/init.lua"
Lib.SERVER_INIT = "resources/native-lib/server/init.lua"

-- A resource's config: the menu preset, the library's defaults for the rest
Lib.MENU_CONFIG = [[
NativeLib.SetInterrupts("menu")
Config = {}
NativeLib.Configure({ config = Config })
]]

--- Writes a script to a temporary file, for a resource to load.
---@param source string
---@return string path
local function writeScript(source)
    local path = os.tmpname()
    local file = assert(io.open(path, "w"))
    file:write(source)
    file:close()
    return path
end

--- Starts a client resource that loads the library, then a script of its own.
---@param Mock table The mock.
---@param name string The resource's name.
---@param source string? The script; none when nil.
---@return table env The resource's globals.
function Lib.StartConsumer(Mock, name, source)
    local path = writeScript(source or "")
    local env = Mock.start(name, { Lib.CLIENT_INIT, path })
    os.remove(path)
    return env
end

--- Starts a server resource that loads the library, then a script of its own.
---@param Mock table The mock.
---@param name string The resource's name.
---@param source string The script.
---@return table env The server side's globals.
function Lib.StartServerConsumer(Mock, name, source)
    local path = writeScript(source)
    local env = Mock.startServer(name, { Lib.SERVER_INIT, path })
    os.remove(path)
    return env
end

--- Starts native-lib's service, then native-emotes and native-hud, each with
--- the library and the menu config, on a fresh mock.
---@return table Mock
function Lib.Start()
    local Mock = Fixture.NewMock()
    Fixture.StartLibrary(Mock)
    Lib.StartConsumer(Mock, "native-emotes", Lib.MENU_CONFIG)
    Lib.StartConsumer(Mock, "native-hud", Lib.MENU_CONFIG)
    return Mock
end

--- Gets a resource's copy of the library.
---@param Mock table The mock.
---@param resource string The resource's name.
---@return table NativeLib
function Lib.Get(Mock, resource)
    return Mock.resources[resource].env.NativeLib
end

--- Calls body as a resource, with that resource's copy of the library.
---@param Mock table The mock.
---@param resource string The resource's name.
---@param body function Gets NativeLib.
---@return any ... What body returns.
function Lib.Call(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeLib", body)
end

--- Counts the log lines that contain a text.
---@param Mock table The mock.
---@param text string
---@return integer count
function Lib.CountLog(Mock, text)
    local count = 0
    for _, line in ipairs(Mock.log) do
        if line:find(text, 1, true) then
            count = count + 1
        end
    end

    return count
end

return Lib
