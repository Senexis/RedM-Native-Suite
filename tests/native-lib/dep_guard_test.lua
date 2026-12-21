-- Unit tests for the load guard every resource runs after its last
-- "@<resource>/client/..." include (tools/guard/dep_guard.lua): silent when the
-- includes loaded, one line per resource that did not load and an inert
-- resource, and the generator (tools/gen_guard.lua) that adds it to the resources
-- and takes it out again

local lu = require("luaunit")
local Shared = require("support.shared")

local GUARD <const> = "tools/guard/dep_guard.lua"
local COPY <const> = "dep_guard.lua"
local MARKER <const> = "local DEPENDENCIES <const> = {} -- generated\n"

-- The standard string functions as they are, which the guard replaces in place
local realString = {}
for name, value in pairs(string) do
    realString[name] = value
end

--- Reads a whole file.
---@param path string
---@return string?
local function read(path)
    local file = io.open(path, "rb")
    if not file then return nil end
    local text = file:read("a")
    file:close()
    return text
end

--- Builds the guard's source for a resource that includes files of these
--- resources.
---@param dependencies table[] { { resource, global, included } }
---@return string source
local function buildGuard(dependencies)
    local lines = {}
    for _, dependency in ipairs(dependencies) do
        lines[#lines + 1] = ("{ %q, %q, %s }"):format(dependency[1], dependency[2], tostring(dependency[3]))
    end

    local source = assert(read(GUARD))
    local start, stop = source:find(MARKER, 1, true)
    local list = "local DEPENDENCIES <const> = { " .. table.concat(lines, ", ") .. " }\n"
    return source:sub(1, start - 1) .. list .. source:sub(stop + 1)
end

--- Runs the guard in a client environment.
---@param dependencies table[] The resource's dependencies, as the manifest has
--- them.
---@param loaded table<string, boolean> Which resources' globals are there.
---@param states table<string, string> What GetResourceState answers per
--- resource, "started" by default.
---@param scripts table<string, integer>? How many client scripts each resource has
--- in its metadata, 1 by default.
---@param globals table? Globals the resource has when the guard runs, such as
--- natives or an API stub that loaded.
---@return table env The environment, with its printed lines and the guard's
--- globals.
local function runGuard(dependencies, loaded, states, scripts, globals)
    local env = Shared.NewEnvironment({
        GetCurrentResourceName = function()
            return "native-test"
        end,
        GetResourceState = function(name)
            return (states or {})[name] or "started"
        end,
        GetNumResourceMetadata = function(name, key)
            lu.assertEquals(key, "client_script")
            return (scripts or {})[name] or 1
        end,
        CreateThread = function()
            error("the real CreateThread ran")
        end,
        AddEventHandler = function()
            error("the real AddEventHandler ran")
        end,
    })

    env.NativeLib = nil
    for _, dependency in ipairs(dependencies) do
        if loaded[dependency[1]] then
            env[dependency[2]] = {}
        end
    end

    for name, value in pairs(globals or {}) do
        env[name] = value
    end

    assert(load(buildGuard(dependencies), "@" .. GUARD, "t", env))()
    return env
end

local LIBRARY_ONLY <const> = {
    { "native-lib", "NativeLib", true },
}

local LIBRARY_AND_SHOP <const> = {
    { "native-lib", "NativeLib", false },
    { "native-shop", "NativeShop", true },
}

TestDepGuard = {}

function TestDepGuard.tearDown()
    for name, value in pairs(realString) do
        rawset(string, name, value)
    end
end

function TestDepGuard.test_is_silent_when_the_includes_loaded()
    local env = runGuard(LIBRARY_AND_SHOP, { ["native-lib"] = true, ["native-shop"] = true })
    lu.assertEquals(env.printed, {})
end

function TestDepGuard.test_asks_the_game_nothing_when_the_includes_loaded()
    local env = Shared.NewEnvironment({
        GetCurrentResourceName = function()
            error("asked the resource")
        end,
        GetResourceState = function()
            error("asked the state")
        end,
    })

    local library = env.NativeLib
    env.NativeShop = {}
    assert(load(buildGuard(LIBRARY_AND_SHOP), "@" .. GUARD, "t", env))()
    lu.assertIs(env.NativeLib, library)
end

function TestDepGuard.test_keeps_the_real_globals_when_the_includes_loaded()
    local called = false
    local env = Shared.NewEnvironment({
        CreateThread = function()
            called = true
        end,
    })

    assert(load(buildGuard(LIBRARY_ONLY), "@" .. GUARD, "t", env))()
    env.CreateThread()
    lu.assertTrue(called)
    lu.assertEquals(string.format("%d", 5), "5")
    lu.assertIs(env.math, math)
end

function TestDepGuard.test_prints_one_line_when_native_lib_is_started_without_files()
    local env = runGuard(LIBRARY_ONLY, {}, { ["native-lib"] = "started" }, { ["native-lib"] = 0 })
    lu.assertEquals(env.printed, {
        "[native-test] native-lib did not load on this client (native-lib is started without its files); restart native-lib, then native-test.",
    })
end

function TestDepGuard.test_prints_the_state_when_an_included_resource_is_not_started()
    local env = runGuard(LIBRARY_ONLY, {}, { ["native-lib"] = "stopped" })
    lu.assertEquals(env.printed, {
        "[native-test] native-lib did not load on this client (native-lib is stopped); restart native-lib, then native-test.",
    })
end

function TestDepGuard.test_names_an_included_resource_started_without_its_files()
    local env = runGuard(LIBRARY_AND_SHOP, { ["native-lib"] = true }, {}, { ["native-shop"] = 0 })

    lu.assertEquals(env.printed, {
        "[native-test] native-shop did not load on this client (native-shop is started without its files); restart native-shop, then native-test.",
    })
    lu.assertNotNil(env.NativeShop)
    lu.assertNotNil(env.NativeLib)
end

function TestDepGuard.test_names_the_library_that_is_behind_an_api_that_did_not_load()
    -- native-shop's API fails when native-lib has no files, so both globals are nil
    local env = runGuard(LIBRARY_AND_SHOP, {}, {}, { ["native-lib"] = 0 })
    lu.assertEquals(env.printed, {
        "[native-test] native-lib did not load on this client (native-lib is started without its files); restart native-lib, then native-test.",
    })
    lu.assertNotNil(env.NativeShop)
    lu.assertNotNil(env.NativeLib)
end

function TestDepGuard.test_names_every_resource_started_without_its_files()
    local env = runGuard(LIBRARY_AND_SHOP, {}, {}, { ["native-lib"] = 0, ["native-shop"] = 0 })

    lu.assertEquals(#env.printed, 2)
end

function TestDepGuard.test_says_when_an_included_api_did_not_run()
    local env = runGuard(LIBRARY_AND_SHOP, { ["native-lib"] = true }, {})
    lu.assertEquals(env.printed, {
        "[native-test] native-shop did not load on this client (native-shop is started, but its API did not load); restart native-shop, then native-test.",
    })
end

function TestDepGuard.test_says_nothing_about_a_library_the_manifest_does_not_include()
    local env = runGuard(LIBRARY_AND_SHOP, {
        ["native-shop"] = true,
    }, {
        ["native-lib"] = "stopped",
    })
    lu.assertEquals(env.printed, {})
end

function TestDepGuard.test_replaces_the_missing_global_with_one_that_answers_everything()
    local env = runGuard(LIBRARY_ONLY, {}, {}, { ["native-lib"] = 0 })
    local library = env.NativeLib
    lu.assertNotNil(library)
    lu.assertIs(library.Configure({ name = "x" }), library)
    lu.assertIs(library.Natives.UiPrompt.Create(1, "a", 2), library)
    library.Anything = 5
    lu.assertIs(library.Anything, library)
    lu.assertEquals(#library, 0)
    lu.assertEquals("a" .. library .. "b", "ab")
    lu.assertEquals(tostring(library), "")
    lu.assertIs(library + 1, library)
    lu.assertIs(-library, library)
    lu.assertFalse(library < 1)
    lu.assertFalse(library <= 1)
end

function TestDepGuard.test_the_missing_globals_are_the_one_object()
    local env = runGuard(LIBRARY_AND_SHOP, {}, {}, { ["native-lib"] = 0 })
    lu.assertIs(env.NativeShop, env.NativeLib)
end

function TestDepGuard.test_the_inert_global_has_nothing_to_iterate()
    local env = runGuard(LIBRARY_ONLY, {}, {}, { ["native-lib"] = 0 })
    local count = 0
    for _ in pairs(env.NativeLib) do
        count = count + 1
    end

    for _ in ipairs(env.NativeLib) do
        count = count + 1
    end

    lu.assertEquals(count, 0)
end

function TestDepGuard.test_runs_no_thread_and_registers_no_handler()
    local env = runGuard(LIBRARY_ONLY, {}, {}, { ["native-lib"] = 0 })
    local names = {
        "CreateThread",
        "CreateThreadNow",
        "SetTimeout",
        "AddEventHandler",
        "RegisterNetEvent",
        "RegisterCommand",
        "RegisterKeyMapping",
        "RegisterNUICallback",
        "AddStateBagChangeHandler",
    }

    for _, name in ipairs(names) do
        local ran = false
        env[name](function()
            ran = true
        end)
        lu.assertFalse(ran, name)
    end
end

function TestDepGuard.test_replaces_a_stub_global_too()
    -- An API whose own library is missing defines its global as a stub
    local stub = { __api = true }
    local env = runGuard(LIBRARY_AND_SHOP, {
        ["native-shop"] = true,
    }, {}, { ["native-lib"] = 0 }, { NativeShop = stub })
    lu.assertNotIs(env.NativeShop, stub)
    lu.assertIs(env.NativeShop, env.NativeLib)
    lu.assertIs(env.NativeShop.AddEventHandler, env.NativeLib)
end

function TestDepGuard.test_a_native_does_nothing_for_the_inert_object()
    local calls = {}
    local env = runGuard(LIBRARY_ONLY, {}, {}, { ["native-lib"] = 0 }, {
        EnableHudContext = function(...)
            calls[#calls + 1] = table.pack(...)
            return "ran"
        end,
    })

    local inert = env.NativeLib
    lu.assertNil(env.EnableHudContext(inert))
    lu.assertNil(env.EnableHudContext(1, inert))
    lu.assertEquals(#calls, 0)
    lu.assertEquals(env.EnableHudContext(1, "a"), "ran")
    lu.assertEquals(calls[1], { 1, "a", n = 2 })
end

function TestDepGuard.test_a_native_resolved_through_the_environment_metatable_does_nothing_for_the_inert_object()
    local calls = {}
    local natives = {
        EnableHudContext = function(...)
            calls[#calls + 1] = table.pack(...)
            return "ran"
        end,
    }

    local env = setmetatable({
        GetCurrentResourceName = function()
            return "native-test"
        end,
        GetResourceState = function()
            return "stopped"
        end,
    }, {
        __index = function(_, name)
            return natives[name] or _G[name]
        end,
    })

    assert(load(buildGuard(LIBRARY_ONLY), "@" .. GUARD, "t", env))()
    lu.assertNil(rawget(env, "EnableHudContext"))
    local inert = env.NativeLib
    lu.assertNil(env.EnableHudContext(inert))
    lu.assertNil(env.EnableHudContext(1, inert))
    lu.assertEquals(#calls, 0)
    lu.assertEquals(env.EnableHudContext(1, "a"), "ran")
    lu.assertEquals(calls[1], { 1, "a", n = 2 })
    lu.assertIs(env.EnableHudContext, env.EnableHudContext)
end

function TestDepGuard.test_a_native_resolved_through_a_metatable_table_does_nothing_for_the_inert_object()
    local ran = false
    local env = setmetatable({
        GetCurrentResourceName = function()
            return "native-test"
        end,
        GetResourceState = function()
            return "stopped"
        end,
    }, {
        __index = setmetatable({
            EnableHudContext = function()
                ran = true
            end,
        }, { __index = _G }),
    })

    assert(load(buildGuard(LIBRARY_ONLY), "@" .. GUARD, "t", env))()
    env.EnableHudContext(env.NativeLib)
    lu.assertFalse(ran)
    env.EnableHudContext(1)
    lu.assertTrue(ran)
    lu.assertEquals(env.type, type)
end

function TestDepGuard.test_natives_run_as_they_do_when_the_includes_loaded()
    local called = false
    local env = Shared.NewEnvironment({
        EnableHudContext = function()
            called = true
        end,
    })

    env.NativeLib = {}
    assert(load(buildGuard(LIBRARY_ONLY), "@" .. GUARD, "t", env))()
    env.EnableHudContext({})
    lu.assertTrue(called)
end

function TestDepGuard.test_does_not_touch_the_global_table()
    runGuard(LIBRARY_ONLY, {}, {}, { ["native-lib"] = 0 })
    lu.assertNil(rawget(_G, "NativeLib"))
    lu.assertNil(rawget(_G, "CreateThread"))
    lu.assertEquals(math.floor(1.5), 1)
end

function TestDepGuard.test_math_reads_the_inert_global_as_zero()
    local env = runGuard(LIBRARY_ONLY, {}, {}, { ["native-lib"] = 0 })
    local math = env.math
    local inert = env.NativeLib
    lu.assertEquals(math.floor(inert), 0)
    lu.assertEquals(math.ceil(inert.Value), 0)
    lu.assertEquals(math.abs(inert), 0)
    lu.assertEquals(math.max(inert, 3), 3)
    lu.assertEquals(math.min(inert, 3), 0)
    lu.assertEquals(math.sqrt(inert), 0)
    lu.assertEquals(math.fmod(inert, 3), 0)
    lu.assertEquals(math.tointeger(inert), 0)
    lu.assertEquals(math.floor(2.5), 2)
    lu.assertEquals(math.huge, _G.math.huge)
    lu.assertEquals(env.tonumber(inert), 0)
    lu.assertEquals(env.tonumber("12"), 12)
end

function TestDepGuard.test_string_functions_read_the_inert_global_as_zero()
    local env = runGuard(LIBRARY_ONLY, {}, {}, { ["native-lib"] = 0 })
    local inert = env.NativeLib
    lu.assertEquals(string.format("%d-%d, %d", inert, inert, inert), "0-0, 0")
    lu.assertEquals(("%5.1f"):format(inert), "  0.0")
    lu.assertEquals(string.rep("a", inert), "")
    lu.assertEquals(("abc"):sub(inert, 2), "ab")
end

function TestDepGuard.test_rank_bar_pattern_runs_with_an_inert_library()
    -- native-rank's Bar.Write, run at load: values read from the library meet
    -- math and format strings
    local env = runGuard(LIBRARY_ONLY, {}, {}, { ["native-lib"] = 0 })
    local chunk = assert(load(
        [[
            local Values = NativeLib.Values
            local min = Values.Read({}, "min")
            local max = Values.Read({}, "max")
            local value = NativeLib.Util.Clamp(Values.Read({}, "value"), min, max)
            return math.floor(min), math.floor(max), math.floor(value),
                ("%d-%d, %d"):format(min, max, value)
        ]],
        "@bar.lua",
        "t",
        env
    ))

    local low, high, now, meter = chunk()
    lu.assertEquals({ low, high, now, meter }, { 0, 0, 0, "0-0, 0" })
end

--- Lists the client files that load native-lib when the library's files are
--- there: every resource's client API and the library's own client init.
---@return string[] paths
local function listLibraryLoaders()
    local pipe = assert(io.popen('find resources -path "*/client/api.lua" -o -path resources/native-lib/client/init.lua'))
    local paths = {}
    for line in pipe:lines() do
        paths[#paths + 1] = line
    end

    pipe:close()
    table.sort(paths)
    return paths
end

--- Runs a client API in an environment where native-lib has no files.
---@param path string The file.
---@param state string What GetResourceState answers for native-lib.
---@param scripts integer How many client scripts native-lib has in its metadata.
---@return boolean ok
---@return string? problem
local function runWithoutLibraryFiles(path, state, scripts)
    local env = Shared.NewEnvironment({
        GetCurrentResourceName = function()
            return "example-test"
        end,
        GetResourceState = function()
            return state
        end,
        GetNumResourceMetadata = function()
            return scripts
        end,
        LoadResourceFile = function() end,
    })

    env.NativeLib = nil
    return pcall(assert(load(assert(read(path)), "@" .. path, "t", env)))
end

function TestDepGuard.test_a_client_api_is_quiet_when_native_lib_is_started_without_its_files()
    local paths = listLibraryLoaders()
    lu.assertTrue(#paths > 30)
    for _, path in ipairs(paths) do
        local ok, problem = runWithoutLibraryFiles(path, "started", 0)
        lu.assertTrue(ok, path .. ": " .. tostring(problem))
    end
end

function TestDepGuard.test_a_client_api_still_fails_when_native_lib_is_missing_or_stopped()
    for _, path in ipairs(listLibraryLoaders()) do
        for _, state in ipairs({ "missing", "stopped", "stopping" }) do
            local ok, problem = runWithoutLibraryFiles(path, state, 0)
            lu.assertFalse(ok, path)
            lu.assertStrContains(problem, "native-lib isn't installed or isn't started before")
        end

        -- Started, with its client scripts, but its files are not readable
        local ok = runWithoutLibraryFiles(path, "started", 1)
        lu.assertFalse(ok, path)
    end
end

TestGenGuard = {}

local GENERATOR <const> = "tools/gen_guard.lua"

--- Runs a shell command and fails when it does not succeed.
---@param command string
---@return string output
local function run(command)
    local pipe = assert(io.popen(command .. " 2>&1"))
    local output = pipe:read("a")
    local ok = pipe:close()
    assert(ok, command .. "\n" .. output)
    return output
end

--- Lists the files under a folder, sorted.
---@param root string
---@return string[]
local function listFiles(root)
    local files = {}
    for line in run(('find "%s" -type f'):format(root)):gmatch("[^\r\n]+") do
        files[#files + 1] = line
    end

    table.sort(files)
    return files
end

--- Copies the manifests and client APIs of the resources into a new temporary
--- folder, nested the way they are.
---@return string folder
local function copyResources()
    local folder = run("mktemp -d"):gsub("%s+$", "")
    if package.config:sub(1, 1) == "\\" then
        -- A path Windows programs open too
        folder = run(('cygpath -m "%s"'):format(folder)):gsub("%s+$", "")
    end

    run(([[cd resources && find . \( -name fxmanifest.lua -o -path "*/client/api.lua" \) | tar -c -T - | tar -x -C "%s"]]):format(folder))
    return folder
end

--- Reads every manifest under a folder.
---@param root string
---@return table<string, string> texts By path.
local function readManifests(root)
    local texts = {}
    for _, path in ipairs(listFiles(root)) do
        if path:match("fxmanifest%.lua$") then
            texts[path] = assert(read(path))
        end
    end

    return texts
end

--- Gets the guard a resource should have: the template with the dependencies its
--- manifest's includes ask for.
---@param root string The folder the resources are in.
---@param text string The manifest's text.
---@return string? expected Nil when it includes nothing.
local function expectedGuard(root, text)
    local included = {}
    local order = {}
    for name in text:gmatch('    "@([%w%-]+)/client/[^"\r\n]+",\r?\n') do
        if not included[name] then
            included[name] = true
            order[#order + 1] = name
        end
    end

    if #order == 0 then return nil end

    local lines = {
        ('    { "native-lib", "NativeLib", %s },'):format(tostring(included["native-lib"] == true)),
    }
    for _, name in ipairs(order) do
        if name ~= "native-lib" then
            local path = run(('find "%s" -path "*/%s/client/api.lua"'):format(root, name)):gsub("%s+$", "")
            local global = assert(read(path)):match("\n(Native%w+) = ")
            lines[#lines + 1] = ('    { "%s", "%s", true },'):format(name, global)
        end
    end

    local source = assert(read(GUARD))
    local start, stop = source:find(MARKER, 1, true)
    return source:sub(1, start - 1) .. "local DEPENDENCIES <const> = {\n" .. table.concat(lines, "\n") .. "\n}\n" .. source:sub(stop + 1)
end

function TestGenGuard.test_adds_the_guard_to_every_including_resource_and_removes_it_again()
    local folder = copyResources()
    local before = readManifests(folder)
    local filesBefore = listFiles(folder)

    run(("lua5.4 %s %s"):format(GENERATOR, folder))
    local guarded = 0
    for path, text in pairs(before) do
        local after = assert(read(path))
        local expected = expectedGuard(folder, text)
        local copy = path:gsub("fxmanifest%.lua$", COPY)
        if expected then
            guarded = guarded + 1
            lu.assertEquals(read(copy), expected, copy)
            local _, last, eol = text:find('.*    "@[%w%-]+/client/[^"\r\n]+",(\r?\n)')
            lu.assertEquals(after, text:sub(1, last) .. '    "dep_guard.lua",' .. eol .. text:sub(last + 1), path)
        else
            lu.assertEquals(after, text, path)
            lu.assertNil(read(copy), copy)
        end
    end

    lu.assertTrue(guarded > 80)

    -- Adding again changes nothing
    local added = {}
    for _, path in ipairs(listFiles(folder)) do
        added[path] = assert(read(path))
    end

    lu.assertEquals(run(("lua5.4 %s %s"):format(GENERATOR, folder)), "")
    for path, text in pairs(added) do
        lu.assertEquals(read(path), text, path)
    end

    -- Removing restores the manifests byte for byte and deletes the copies
    run(("lua5.4 %s --remove %s"):format(GENERATOR, folder))
    lu.assertEquals(readManifests(folder), before)
    lu.assertEquals(listFiles(folder), filesBefore)
    run(('rm -rf "%s"'):format(folder))
end

--- Makes a temporary folder with a resource whose API defines NativeFoo and an
--- example whose manifest is the given text.
---@param manifest string The example's manifest.
---@return string folder
local function makeExample(manifest)
    local folder = run("mktemp -d"):gsub("%s+$", "")
    if package.config:sub(1, 1) == "\\" then
        folder = run(('cygpath -m "%s"'):format(folder)):gsub("%s+$", "")
    end

    run(([[sh -c "mkdir -p '%s/native-foo/client' '%s/example-foo'"]]):format(folder, folder))

    --- Writes a file as it is, without translating line endings.
    ---@param path string
    ---@param text string
    local function put(path, text)
        local file = assert(io.open(path, "wb"))
        file:write(text)
        file:close()
    end

    put(folder .. "/native-foo/fxmanifest.lua", "fx_version 'cerulean'\n")
    put(folder .. "/native-foo/client/api.lua", "\nNativeFoo = { __api = true }\n")
    put(folder .. "/example-foo/fxmanifest.lua", manifest)
    return folder
end

function TestGenGuard.test_keeps_the_line_ending_of_a_crlf_manifest()
    local lines = {
        "fx_version 'cerulean'",
        "client_scripts {",
        '    "@native-lib/client/init.lua",',
        '    "@native-foo/client/api.lua",',
        '    "main.lua",',
        "}",
        "",
    }
    local manifest = table.concat(lines, "\r\n")
    local folder = makeExample(manifest)
    local path = folder .. "/example-foo/fxmanifest.lua"

    run(("lua5.4 %s %s"):format(GENERATOR, folder))
    local expected = manifest:gsub('("@native%-foo/client/api.lua",\r\n)', '%1    "dep_guard.lua",\r\n')
    lu.assertEquals(read(path), expected)
    lu.assertStrContains(assert(read(folder .. "/example-foo/dep_guard.lua")), '{ "native-foo", "NativeFoo", true }')

    lu.assertEquals(run(("lua5.4 %s %s"):format(GENERATOR, folder)), "")
    run(("lua5.4 %s --remove %s"):format(GENERATOR, folder))
    lu.assertEquals(read(path), manifest)
    lu.assertNil(read(folder .. "/example-foo/dep_guard.lua"))
    run(('rm -rf "%s"'):format(folder))
end

function TestGenGuard.test_fails_for_a_manifest_it_cannot_place_the_guard_in()
    local manifest = 'fx_version "cerulean"\nclient_script "@native-foo/client/api.lua"\n'
    local folder = makeExample(manifest)
    local pipe = assert(io.popen(("lua5.4 %s %s 2>&1"):format(GENERATOR, folder)))
    local output = pipe:read("a")
    local ok = pipe:close()
    lu.assertNil(ok)
    lu.assertStrContains(output, "example-foo/fxmanifest.lua")
    lu.assertEquals(read(folder .. "/example-foo/fxmanifest.lua"), manifest)
    run(('rm -rf "%s"'):format(folder))
end

function TestGenGuard.test_needs_a_folder()
    local pipe = assert(io.popen(("lua5.4 %s 2>&1"):format(GENERATOR)))
    local output = pipe:read("a")
    local ok = pipe:close()
    lu.assertNil(ok)
    lu.assertStrContains(output, "usage")
end

TestReleaseGuard = {}

function TestReleaseGuard.test_package_adds_the_guard_after_the_bundle_is_built()
    local source = assert(read("tools/release.lua"))
    local bundle = assert(source:find("    buildAllInOne(split, allInOne)\n", 1, true))
    local guard = assert(source:find("    addGuard(split)\n", 1, true))
    local zips = assert(source:find("    writeZips(zips)\n", 1, true))
    lu.assertTrue(bundle < guard and guard < zips)
end

os.exit(lu.LuaUnit.run())
