-- Fixtures for the tests that run resources against the mock of RedM: a fresh
-- mock for each test, resources started as their manifests list their files,
-- their commands and APIs, and assertions on what the mock logged

local lu = require("luaunit")

local Fixture = {}

-- The log levels of native-lib's lines, "[Name] Warning: ...", that a test
-- may forbid
local PROBLEM_LEVELS <const> = { Warning = true, Debug = true, Error = true }

--- Creates a fresh mock with nothing started, so no state carries over from an
--- earlier test. It installs the mocks of tests/mocks/lib.lua too.
---@return table Mock
function Fixture.NewMock()
    for name in pairs(package.loaded) do
        if name == "mocks" or name:find("^mocks%.") then
            package.loaded[name] = nil
        end
    end

    local Mock = require("mocks")
    require("mocks.lib").Install(Mock)
    return Mock
end

--- Gets the client files a resource's fxmanifest.lua loads, in order. Files of
--- another resource ("@native-lib/client/init.lua") map to that resource.
---@param folder string The resource's folder, relative to the repo root.
---@return string[] files
function Fixture.GetClientFiles(folder)
    local files = {}
    local inClientScripts = false
    for line in io.lines(folder .. "/fxmanifest.lua") do
        if line:match("^client_scripts%s*{") then
            inClientScripts = true
        elseif line:match("^}") then
            inClientScripts = false
        end

        local path = inClientScripts and line:match('^%s*"([^"]+%.lua)",')
        if path then
            local resource, file = path:match("^@([%w%-_]+)/(.+)$")
            files[#files + 1] = resource and ("resources/" .. resource .. "/" .. file) or (folder .. "/" .. path)
        end
    end

    return files
end

--- Starts native-lib's service, which every suite resource needs first.
---@param Mock table The mock.
function Fixture.StartLibrary(Mock)
    Mock.start("native-lib", { "resources/native-lib/service/client.lua" })
end

--- Starts a resource with the client files its manifest lists.
---@param Mock table The mock.
---@param folder string The resource's folder; its last part is the name.
---@return table env The resource's globals.
function Fixture.StartResource(Mock, folder)
    return Mock.start(folder:match("([^/]+)$"), Fixture.GetClientFiles(folder))
end

--- Calls body as a resource, with that resource's copy of an API namespace.
---@param Mock table The mock.
---@param resource string The resource's name.
---@param namespace string The API's global, such as "NativeCamera".
---@param body function Gets the namespace.
---@return any ... What body returns.
function Fixture.CallApi(Mock, resource, namespace, body)
    return Mock.run(resource, body, Mock.resources[resource].env[namespace])
end

--- Runs a registered command as the player typing it, then runs frames.
---@param Mock table The mock.
---@param name string The command, without its slash.
---@param arguments string[] Its arguments.
---@param frames integer? The frames to run after it; 3 when nil.
function Fixture.RunCommand(Mock, name, arguments, frames)
    local command = Mock.commands[name]
    lu.assertNotNil(command, ("/%s is registered"):format(name))
    Mock.run(command.resource, command.handler, 0, arguments, ("/%s %s"):format(name, table.concat(arguments, " ")))
    Mock.ticks(frames or 3)
end

--- Gets the log lines from a line on, joined by newlines.
---@param Mock table The mock.
---@param from integer? The line count before them; 0 when nil.
---@return string text
function Fixture.GetLogSince(Mock, from)
    return table.concat(Mock.log, "\n", (from or 0) + 1)
end

--- Fails the test when a thread raised an error or an error line was logged.
---@param Mock table The mock.
function Fixture.AssertNoErrors(Mock)
    if Mock.errors and #Mock.errors > 0 then
        lu.fail("A thread raised an error:\n" .. table.concat(Mock.errors, "\n"))
    end

    for _, line in ipairs(Mock.log) do
        if line:find("^%[[^%]]+%] Error: ") then
            lu.fail("An error was logged:\n" .. line)
        end
    end
end

--- Fails the test when a warning, debug warning or error line was logged from
--- a line on.
---@param Mock table The mock.
---@param from integer? The line count before them; 0 when nil.
function Fixture.AssertNoWarnings(Mock, from)
    for index = (from or 0) + 1, #Mock.log do
        local level = Mock.log[index]:match("^%[[^%]]+%] (%a+): ")
        if PROBLEM_LEVELS[level] then
            lu.fail("A warning was logged:\n" .. Mock.log[index])
        end
    end
end

--- Gets the server files a resource's fxmanifest.lua loads, in order. Files of
--- another resource ("@native-lib/server/init.lua") map to that resource.
---@param folder string The resource's folder, relative to the repo root.
---@return string[] files
function Fixture.GetServerFiles(folder)
    local files = {}
    local inServerScripts = false
    for line in io.lines(folder .. "/fxmanifest.lua") do
        if line:match("^server_scripts%s*{") then
            inServerScripts = true
        elseif line:match("^}") then
            inServerScripts = false
        end

        local path = inServerScripts and line:match('^%s*"([^"]+%.lua)",')
        if path then
            local resource, file = path:match("^@([%w%-_]+)/(.+)$")
            files[#files + 1] = resource and ("resources/" .. resource .. "/" .. file) or (folder .. "/" .. path)
        end
    end

    return files
end

--- Starts a resource's server side with the server files its manifest lists.
---@param Mock table The mock.
---@param folder string The resource's folder; its last part is the name.
---@return table env The server side's globals.
function Fixture.StartServerResource(Mock, folder)
    return Mock.startServer(folder:match("([^/]+)$"), Fixture.GetServerFiles(folder))
end

--- Takes every value a test stored on its class (mock, game, resource tables)
--- off it and gives the mock back. luaunit keeps each class alive, so what it
--- holds would stay in the heap every later garbage collection walks.
---@param test table The test class, with mock and maybe other values.
---@return table Mock
function Fixture.ReleaseMock(test)
    local Mock = test.mock
    for key, value in pairs(test) do
        if type(value) ~= "function" then
            test[key] = nil
        end
    end

    return Mock
end

--- Takes the log lines that contain a text out of the log, so a test that
--- expects an error line leaves none for AssertNoErrors.
---@param Mock table The mock.
---@param text string
---@return integer count The lines taken.
function Fixture.TakeLogLines(Mock, text)
    local count = 0
    for index = #Mock.log, 1, -1 do
        if Mock.log[index]:find(text, 1, true) then
            table.remove(Mock.log, index)
            count = count + 1
        end
    end

    return count
end

--- Creates a fresh mock with the native-shop fixture and without the mocks of
--- tests/mocks/lib.lua, so the shop's own app mock runs its menus.
---@return table Mock
function Fixture.NewShopMock()
    for name in pairs(package.loaded) do
        if name == "mocks" or name:find("^mocks%.") then
            package.loaded[name] = nil
        end
    end

    local Mock = require("mocks")
    require("mocks.native_shop").Install(Mock)
    return Mock
end

--- Gets the files one side of a resource loads: its shared and that side's
--- scripts, in manifest order, each once and without globs.
---@param folder string The resource's folder, relative to the repo root.
---@param side string "client" or "server".
---@return string[] files
function Fixture.GetScriptFiles(folder, side)
    local files = {}
    local seen = {}
    local inScripts = false
    for line in io.lines(folder .. "/fxmanifest.lua") do
        local block = line:match("^(%a+)_scripts%s*{")
        if block then
            inScripts = block == "shared" or block == side
        elseif line:match("^}") then
            inScripts = false
        end

        local path = inScripts and line:match('^%s*"([^"*]+%.lua)",')
        if path then
            local resource, file = path:match("^@([%w%-_]+)/(.+)$")
            path = resource and ("resources/" .. resource .. "/" .. file) or (folder .. "/" .. path)
            if not seen[path] then
                seen[path] = true
                files[#files + 1] = path
            end
        end
    end

    return files
end

return Fixture
