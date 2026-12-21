-- Integration tests for the all-in-one bundle: tools/bundle.lua builds it from
-- the repo plus a probe resource, and the bundle's loader runs every suite
-- resource on both sides against the mock, each in its own environment under
-- its own name

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Process = require("support.process")

local BUNDLE <const> = "native-suite"

-- tools/bundle.lua and the build here run POSIX shell commands (find, cp,
-- ln -s) that cmd.exe lacks
local SKIP_REASON <const> = "tools/bundle.lua runs POSIX shell commands; CI runs this on Linux"

-- A resource bundled for the test only: it runs after native-shop and keeps
-- what it sees as a bundled resource, for its GetProbe export
local PROBE_MANIFEST <const> = [=[
fx_version "cerulean"
game "rdr3"
name "native-probe"
version "1.0.0"
dependency "native-shop"
client_script "client.lua"
server_script "server.lua"
]=]

local PROBE_SERVER_SCRIPT <const> = [=[
TriggerClientEvent("native-probe:server", -1, GetCurrentResourceName(), GetResourceState("native-shop"))
]=]

local PROBE_SCRIPT <const> = [=[
exports("Echo", function(value)
    return value
end)

local seen = {
    name = GetCurrentResourceName(),
    shopState = GetResourceState("native-shop"),
    shopVersion = GetResourceMetadata("native-shop", "version", 0),
    shopFile = LoadResourceFile("native-shop", "namespace.lua") ~= nil,
    hasShopGlobal = NativeShop ~= nil,
}

exports["native-lib"]:DisableInterrupts("Probe")
seen.disabled = exports["native-lib"]:GetDisabledInterrupts()
exports["native-lib"]:EnableInterrupts()

local copied = { inner = {} }
seen.sameTable = exports["native-probe"]:Echo(copied) == copied
SetResourceKvp("probe", "1")

exports("GetProbe", function()
    return seen
end)
]=]

-- The build, made once for the file: { output, folder, built, names, data }
local build = nil

--- Writes a file.
---@param path string
---@param text string
local function writeFile(path, text)
    local handle = assert(io.open(path, "w"))
    handle:write(text)
    handle:close()
end

--- Builds the bundle into a temporary folder from the suite resources plus the
--- probe, once for the file.
---@return table build
local function getBuild()
    if build then return build end

    local output = os.tmpname()
    os.remove(output)
    local source = output .. "/source"
    assert(os.execute(("mkdir -p %s"):format(Process.Quote(source .. "/native-probe"))))
    local pipe = assert(io.popen("cd resources && ls -1 */fxmanifest.lua"))
    for line in pipe:lines() do
        local name = line:match("^(.+)/fxmanifest%.lua$")
        assert(os.execute(('ln -s "$PWD/resources/%s" %s'):format(name, Process.Quote(source .. "/" .. name))))
    end

    pipe:close()
    writeFile(source .. "/native-probe/fxmanifest.lua", PROBE_MANIFEST)
    writeFile(source .. "/native-probe/client.lua", PROBE_SCRIPT)
    writeFile(source .. "/native-probe/server.lua", PROBE_SERVER_SCRIPT)
    local _, lines = Process.RunLua("tools/bundle.lua", source, output)
    local folder = output .. "/" .. BUNDLE
    local handle = assert(io.open(folder .. "/bundle/client.lua"))
    local data = assert(load(handle:read("a")))()
    handle:close()

    local names = {}
    for _, resource in ipairs(data.resources) do
        names[#names + 1] = resource.name
    end

    build = { output = output, folder = folder, built = lines[1], names = names, data = data }
    return build
end

--- Reads a file of the bundle.
---@param path string The path inside the bundle.
---@return string? text Nil when the file isn't there.
local function readBundleFile(path)
    local handle = io.open(build.folder .. "/" .. path)
    if not handle then return nil end

    local text = handle:read("a")
    handle:close()
    return text
end

TestBundle = {}

function TestBundle:setUp()
    lu.skipIf(Process.IS_WINDOWS, SKIP_REASON)
    getBuild()
    local Mock = Fixture.NewMock()
    self.mock = Mock

    -- A control the emote wheel's prompt loop reads
    Mock.globals.IsDisabledControlJustPressed = function()
        return false
    end

    local getFolder = Mock.GetFolder
    Mock.GetFolder = function(resourceName)
        if resourceName == BUNDLE then return build.folder end
        return getFolder(resourceName)
    end

    -- Every start and stop event another resource sees
    self.events = {}
    Mock.start("example-consumer", {})
    Mock.run("example-consumer", function()
        for _, eventName in ipairs({
            "onResourceStart",
            "onClientResourceStart",
            "onResourceStop",
            "onClientResourceStop",
        }) do
            Mock.globals.AddEventHandler(eventName, function(resourceName)
                self.events[#self.events + 1] = eventName .. " " .. resourceName
            end)
        end

        Mock.globals.AddEventHandler("native-probe:server", function(name, shopState)
            self.events[#self.events + 1] = ("server %s %s"):format(name, shopState)
        end)
    end)

    -- The client side first, so the mock reads the bundle as started on the
    -- server too
    Mock.start(BUNDLE, { build.folder .. "/bundle/loader.lua" })
    Mock.startServer(BUNDLE, { build.folder .. "/bundle/loader.lua" })
    Mock.ticks(10)
end

function TestBundle:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    self.events = nil
    if Mock then
        Fixture.AssertNoErrors(Mock)
    end
end

--- Gets an export of a bundled resource the way another resource's exports
--- table looks it up: through the export's event under the resource's name.
---@param resource string
---@param exportName string
---@return function?
function TestBundle:GetExport(resource, exportName)
    local found = nil
    self.mock.run("example-consumer", function()
        self.mock.trigger(("__cfx_export_%s_%s"):format(resource, exportName), function(handler)
            found = handler
        end)
    end)

    return found
end

--- Checks whether another resource saw an event.
---@param event string
---@return boolean
function TestBundle:HasEvent(event)
    for _, seen in ipairs(self.events) do
        if seen == event then return true end
    end

    return false
end

function TestBundle.test_build_prints_bundle_folder()
    lu.assertEquals(build.built, build.folder)
end

function TestBundle.test_build_starts_native_lib_first()
    lu.assertEquals(build.names[1], "native-lib")
end

function TestBundle.test_build_bundles_every_suite_resource()
    local manifest = readBundleFile("fxmanifest.lua")

    lu.assertTrue(#build.names > 10)
    for _, name in ipairs(build.names) do
        lu.assertStrContains(manifest, ('\nprovide "%s"\n'):format(name))
    end
end

function TestBundle.test_build_writes_loader_and_api_files()
    for _, path in ipairs({
        "client/init.lua",
        "shared/loader.lua",
        "client/api.lua",
        "server/api.lua",
        "native-shop/client/api.lua",
        "bundle/loader.lua",
    }) do
        lu.assertNotNil(readBundleFile(path), path)
    end
end

function TestBundle.test_build_keeps_no_manifest_but_bundle_own()
    lu.assertNil(readBundleFile("native-shop/fxmanifest.lua"))
end

function TestBundle.test_build_sends_client_scripts_but_not_server_scripts()
    local manifest = readBundleFile("fxmanifest.lua")

    lu.assertStrContains(manifest, '"native-shop/client/menu/state.lua"')
    lu.assertNotStrContains(manifest, '"native-shop/server/')
end

function TestBundle:test_loading_logs_no_bundle_error()
    local errors = {}
    for _, line in ipairs(self.mock.log) do
        if line:find("[NativeSuite] Error", 1, true) then
            errors[#errors + 1] = line
        end
    end

    lu.assertEquals(errors, {})
end

function TestBundle:test_loading_starts_every_resource_for_others()
    for _, name in ipairs(build.names) do
        lu.assertTrue(self:HasEvent("onClientResourceStart " .. name), name)
    end
end

function TestBundle:test_loading_runs_server_side_as_resource_after_native_shop()
    lu.assertTrue(self:HasEvent("server native-probe started"))
end

function TestBundle:test_exports_live_under_each_resource_name()
    local isOpen = self:GetExport("native-emotes", "IsOpen")

    lu.assertIsFunction(isOpen)
    lu.assertFalse(isOpen())
    lu.assertIsFunction(self:GetExport("native-shop", "IsAllowed"))
end

function TestBundle:test_exports_live_not_under_bundle_name()
    lu.assertNil(self:GetExport(BUNDLE, "IsOpen"))
end

function TestBundle:test_resource_keeps_its_own_name()
    local seen = self:GetExport("native-probe", "GetProbe")()

    lu.assertEquals(seen.name, "native-probe")
end

function TestBundle:test_resource_sees_earlier_resource_started_with_manifest_and_files()
    local seen = self:GetExport("native-probe", "GetProbe")()

    lu.assertEquals(seen.shopState, "started")
    lu.assertEquals(seen.shopVersion, build.data.resources[1].metadata.version[1])
    lu.assertTrue(seen.shopFile)
end

function TestBundle:test_resource_globals_stay_its_own()
    local seen = self:GetExport("native-probe", "GetProbe")()

    lu.assertFalse(seen.hasShopGlobal)
end

function TestBundle:test_bundled_caller_invokes_export()
    local seen = self:GetExport("native-probe", "GetProbe")()

    lu.assertEquals(seen.disabled and seen.disabled["native-probe"], "Probe")
end

function TestBundle:test_values_are_copied_between_resources()
    local seen = self:GetExport("native-probe", "GetProbe")()

    lu.assertFalse(seen.sameTable)
end

function TestBundle:test_outside_caller_invokes_export()
    self.mock.run("example-consumer", function()
        self:GetExport("native-lib", "DisableInterrupts")("Busy")
    end)

    local disabled = self:GetExport("native-lib", "GetDisabledInterrupts")()

    lu.assertEquals(disabled["example-consumer"], "Busy")
end

function TestBundle:test_saved_keys_start_with_resource_name()
    local saved = self.mock.kvp[BUNDLE] or {}

    lu.assertEquals(saved["native-probe:probe"], "1")
    lu.assertNil(saved.probe)
end

function TestBundle:test_stopping_bundle_stops_every_resource_last_first()
    self.events = {}

    self.mock.stop(BUNDLE)

    local stops = {}
    for _, event in ipairs(self.events) do
        local name = event:match("^onResourceStop (.+)$")
        if name and name ~= BUNDLE then
            stops[#stops + 1] = name
        end
    end

    lu.assertEquals(#stops, #build.names)
    lu.assertEquals(stops[1], build.names[#build.names])
    lu.assertEquals(stops[#stops], "native-lib")
end

local status = lu.LuaUnit.run()
if build then
    os.execute(("rm -rf %s"):format(Process.Quote(build.output)))
end

os.exit(status)
