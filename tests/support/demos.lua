-- The demos in resources/[examples]/[shop]/base-demos run against the mock
-- with native-shop on both sides, and helpers that open their menus

local lu = require("luaunit")
local Fixture = require("support.fixture")

local Demos = {}

Demos.FOLDER = "resources/[examples]/[shop]/base-demos"

--- Starts native-shop and the demos on both sides in a fresh mock and lets
--- them settle; only the two count as started.
---@param debug boolean? Turns the demos' debug mode on.
---@return table Mock
---@return table kvp The client's saved ints, by key.
function Demos.Start(debug)
    local started = { ["native-shop"] = true, ["base-demos"] = true }
    local kvp = {}
    local Mock = Fixture.NewShopMock()
    Mock.globals.GetResourceState = function(name)
        return started[name] and "started" or "missing"
    end
    Mock.globals.GetResourceKvpInt = function(key)
        return kvp[key] or 0
    end
    Mock.globals.SetResourceKvpInt = function(key, value)
        kvp[key] = value
    end
    Mock.globals.HasStreamedTxdLoaded = function()
        return 1
    end

    Mock.start("native-shop", Fixture.GetScriptFiles("resources/native-shop", "client"))
    Mock.startServer("base-demos", Fixture.GetScriptFiles(Demos.FOLDER, "server"))
    Mock.start("base-demos", Fixture.GetScriptFiles(Demos.FOLDER, "client"))
    if debug then
        Demos.Call(Mock, "SetDebug", true)
    end

    Mock.ticks(60)
    return Mock, kvp
end

--- Calls a function of the demos' NativeShop API as the demos.
---@param Mock table The mock.
---@param method string The API function, such as "Open".
---@param ... any Its arguments.
---@return any ... What it returns.
function Demos.Call(Mock, method, ...)
    local arguments = table.pack(...)
    return Fixture.CallApi(Mock, "base-demos", "NativeShop", function(api)
        return api[method](table.unpack(arguments, 1, arguments.n))
    end)
end

--- Opens a demo menu and waits until it shows, for builders that wait too.
---@param Mock table The mock.
---@param id string The menu's id.
---@param frames integer? The frames to run after it shows; 30 when nil.
function Demos.Open(Mock, id, frames)
    Demos.Call(Mock, "Open", id)
    Mock.ticks(8)
    local core = Mock.resources["native-shop"].env.NativeShop
    for _ = 1, 200 do
        local session = core.Nav.session
        local current = session and session.current and core.State.GetMenu(session.current.key)
        if current and not current.loading and not session.requested then
            break
        end

        Mock.ticks(1)
    end

    Mock.ticks(frames or 30)
end

--- Fails the test on a thread error or a line with a warning, debug warning or
--- error anywhere in it.
---@param Mock table The mock.
function Demos.AssertClean(Mock)
    for _, line in ipairs(Mock.log) do
        if line:find("Warning:") or line:find("Error:") or line:find("Debug:") then
            lu.fail("A problem was logged:\n" .. line)
        end
    end

    if Mock.errors and #Mock.errors > 0 then
        lu.fail("A thread raised an error:\n" .. table.concat(Mock.errors, "\n"))
    end
end

return Demos
