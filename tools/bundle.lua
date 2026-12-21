-- Builds the all-in-one bundle: one resource, native-suite, that runs every suite
-- resource (native-lib, native-shop and the others) for servers that want a single
-- resource for all of the suite's UI. The release workflow builds it through
-- tools/release.lua package; it works the same by hand. Run from the repo root:
--   lua5.4 tools/bundle.lua <source> <output>
--       build <output>/native-suite from the suite resources in <source>
--
-- <source> holds the suite resources as folders (the repo root, or a release's
-- staging folder). native-lib's files go at the bundle's root, so the paths other
-- resources read from it (@native-lib/client/init.lua, shared/loader.lua) stay the
-- same; every other resource goes in a folder of its own name. The bundle's
-- manifest provides every resource's name, and tools/bundle/loader.lua runs each
-- resource in its own environment under its own name. Each side gets a data file,
-- bundle/client.lua and bundle/server.lua, with the scripts to run in order and
-- each resource's manifest values. client/api.lua and server/api.lua at the root
-- load the APIs a resource's manifest asks for (from tools/bundle/api.lua)

local NAME <const> = "native-suite"
local LIBRARY <const> = "native-lib"
local LOADER <const> = "tools/bundle/loader.lua"
local API <const> = "tools/bundle/api.lua"
local SIDES <const> = { "client", "server" }

-- Manifest keys that hold lists, by their plural block name
local PLURALS <const> = {
    client_scripts = "client_script",
    server_scripts = "server_script",
    shared_scripts = "shared_script",
    files = "file",
    dependencies = "dependency",
    provides = "provide",
}

-- Manifest values the bundle's own manifest writes itself, so they aren't copied
-- from any resource
local OWN_KEYS <const> = {
    client_script = true,
    server_script = true,
    shared_script = true,
    file = true,
    dependency = true,
    provide = true,
}

--- Stops with a message on stderr.
---@param message string
local function fail(message)
    io.stderr:write("bundle: " .. message .. "\n")
    os.exit(1)
end

--- Runs a shell command and returns its output lines.
---@param command string
---@return string[]
local function lines(command)
    local out = {}
    local pipe = assert(io.popen(command))
    for line in pipe:lines() do
        out[#out + 1] = line
    end

    pipe:close()
    return out
end

--- Runs a shell command and stops if it fails.
---@param command string
local function run(command)
    if not os.execute(command) then
        fail("command failed: " .. command)
    end
end

--- Quotes a string for the shell.
---@param value string
---@return string
local function quote(value)
    return "'" .. value:gsub("'", "'\\''") .. "'"
end

--- Reads a whole file.
---@param path string
---@return string
local function read(path)
    local file = io.open(path, "rb")
    if not file then
        fail("can't read " .. path)
    end

    local source = file:read("a")
    file:close()
    return source
end

--- Writes a whole file, making its folder first.
---@param path string
---@param source string
local function write(path, source)
    local folder = path:match("^(.*)/[^/]+$")
    if folder then
        run("mkdir -p " .. quote(folder))
    end

    local file = assert(io.open(path, "wb"))
    file:write(source)
    file:close()
end

--- Reads a resource's fxmanifest.lua by running it with a stand-in for each
--- manifest call: every key gets the list of its values, in manifest order, and
--- the scripts keep their order across the three script keys.
---@param path string
---@return table manifest { metadata = { key = values }, scripts = { { key, entry }
--- } }
local function readManifest(path)
    local manifest = { metadata = {}, scripts = {} }
    local env = setmetatable({}, {
        __index = function(_, key)
            local name = PLURALS[key] or key
            return function(value)
                local values = type(value) == "table" and value or { value }
                manifest.metadata[name] = manifest.metadata[name] or {}
                for _, entry in ipairs(values) do
                    local list = manifest.metadata[name]
                    list[#list + 1] = entry
                    if name:match("_script$") then
                        manifest.scripts[#manifest.scripts + 1] = { key = name, entry = entry }
                    end
                end
            end
        end,
    })

    local chunk, reason = load(read(path), "@" .. path, "t", env)
    if not chunk then
        fail(reason)
    end

    chunk()
    return manifest
end

--- Turns a manifest glob into a Lua pattern: * stays inside a folder, ** crosses
--- folders.
---@param glob string
---@return string pattern
local function getGlobPattern(glob)
    local pattern = glob:gsub("[%^%$%(%)%%%.%[%]%+%-%?]", "%%%0")
    pattern = pattern:gsub("%*%*/?", "\1"):gsub("%*", "[^/]*"):gsub("\1", ".*")
    return "^" .. pattern .. "$"
end

--- Gets the files of a resource a manifest entry names: the entry itself, or every
--- file its glob matches, sorted.
---@param entry string
---@param files string[] Every file of the resource, relative to its folder.
---@return string[] paths
local function expand(entry, files)
    if not entry:find("*", 1, true) then return { entry } end

    local pattern = getGlobPattern(entry)
    local paths = {}
    for _, path in ipairs(files) do
        if path:match(pattern) then
            paths[#paths + 1] = path
        end
    end

    table.sort(paths)
    return paths
end

--- Reads every suite resource in a source folder: each folder with an
--- fxmanifest.lua, with its manifest and files.
---@param source string
---@return table[] resources { name, manifest, files }
local function readResources(source)
    local resources = {}
    for _, path in ipairs(lines(("cd %s && ls -1 */fxmanifest.lua"):format(quote(source)))) do
        local name = path:match("^(.+)/fxmanifest%.lua$")
        local files = {}
        for _, file in ipairs(lines(("cd %s && find . -type f | sort"):format(quote(source .. "/" .. name)))) do
            files[#files + 1] = file:gsub("^%./", "")
        end

        resources[#resources + 1] = {
            name = name,
            manifest = readManifest(source .. "/" .. path),
            files = files,
        }
    end

    return resources
end

--- Sorts the resources so each one comes after the suite resources it depends on,
--- native-lib first and in name order otherwise.
---@param resources table[]
---@return table[] sorted
local function sortByDependencies(resources)
    local byName = {}
    for _, resource in ipairs(resources) do
        byName[resource.name] = resource
    end

    table.sort(resources, function(left, right)
        return left.name < right.name
    end)

    local sorted = {}
    local state = {}

    --- Adds a resource after its dependencies.
    ---@param resource table
    local function visit(resource)
        if state[resource.name] == "done" then return end
        if state[resource.name] == "visiting" then
            fail("dependency loop through " .. resource.name)
        end

        state[resource.name] = "visiting"
        for _, dependency in ipairs(resource.manifest.metadata.dependency or {}) do
            if byName[dependency] then
                visit(byName[dependency])
            end
        end

        state[resource.name] = "done"
        sorted[#sorted + 1] = resource
    end

    if not byName[LIBRARY] then
        fail("no " .. LIBRARY .. " in the source folder")
    end

    visit(byName[LIBRARY])
    for _, resource in ipairs(resources) do
        visit(resource)
    end

    return sorted
end

--- Gets a resource's folder in the bundle: the root for native-lib, else its name.
---@param name string
---@return string folder Empty or ending in a slash.
local function getFolder(name)
    return name == LIBRARY and "" or name .. "/"
end

--- Writes a value as Lua source, keys sorted so builds are the same every time.
---@param value any
---@param indent string?
---@return string
local function serialize(value, indent)
    indent = indent or ""
    if type(value) == "string" then return ("%q"):format(value) end
    if type(value) ~= "table" then return tostring(value) end

    local inner = indent .. "    "
    local parts = {}
    if #value > 0 then
        for _, item in ipairs(value) do
            parts[#parts + 1] = inner .. serialize(item, inner) .. ","
        end
    else
        local keys = {}
        for key in pairs(value) do
            keys[#keys + 1] = key
        end

        table.sort(keys)
        for _, key in ipairs(keys) do
            local name = key:match("^[%a_][%w_]*$") and key or ("[%q]"):format(key)
            parts[#parts + 1] = ("%s%s = %s,"):format(inner, name, serialize(value[key], inner))
        end
    end

    if #parts == 0 then return "{}" end
    return "{\n" .. table.concat(parts, "\n") .. "\n" .. indent .. "}"
end

--- Gets the scripts one side of a resource runs, in manifest order: shared scripts
--- and the side's own, each as the resource it belongs to and its path there.
--- "@native-lib/client/init.lua" belongs to native-lib, so it runs from the
--- bundle's root.
---@param resource table
---@param side string
---@param byName table Every suite resource, by name.
---@return table[] scripts { { resource, path } }
local function getScripts(resource, side, byName)
    local scripts = {}
    for _, script in ipairs(resource.manifest.scripts) do
        if script.key == "shared_script" or script.key == side .. "_script" then
            local owner, path = script.entry:match("^@([^/]+)/(.+)$")
            if owner then
                if not byName[owner] then
                    fail(("%s loads %s, which isn't a suite resource"):format(resource.name, script.entry))
                end

                scripts[#scripts + 1] = { owner, path }
            else
                for _, file in ipairs(expand(script.entry, resource.files)) do
                    scripts[#scripts + 1] = { resource.name, file }
                end
            end
        end
    end

    return scripts
end

--- Gets the manifest values the loader answers GetResourceMetadata with for a
--- resource: everything but the script, file, dependency and provide lists.
---@param resource table
---@return table metadata
local function getMetadata(resource)
    local metadata = {}
    for key, values in pairs(resource.manifest.metadata) do
        if not OWN_KEYS[key] then
            metadata[key] = values
        end
    end

    return metadata
end

--- Gets the global an API file makes, from its first global assignment.
---@param source string
---@return string?
local function getApiGlobal(source)
    for line in source:gmatch("[^\n]+") do
        local global = line:match("^(%u[%w_]*) = ")
        if global then return global end
    end

    return nil
end

--- Builds the bundle's manifest.
---@param resources table[] Sorted.
---@param version string
---@return string
local function buildManifest(resources, version)
    local library = resources[1].manifest.metadata
    local out = {
        'fx_version "cerulean"',
        'game "rdr3"',
        ("rdr3_warning %q"):format(library.rdr3_warning and library.rdr3_warning[1] or ""),
        'lua54 "yes"',
        "",
        ("name %q"):format(NAME),
        'description "Every resource of the native suite in one: native-lib, native-shop and the rest, each with its own name, config and events"',
        ("author %q"):format(library.author and library.author[1] or ""),
        ("repository %q"):format(library.repository and library.repository[1] or ""),
        ("version %q"):format(version),
        "",
        "-- Stands in for every suite resource, so dependency lines, exports and",
        '-- "@native-shop/client/api.lua" includes find them here. Don\'t install the',
        "-- separate resources next to this one",
    }

    for _, resource in ipairs(resources) do
        out[#out + 1] = ("provide %q"):format(resource.name)
    end

    -- Every file a client reads: the data, the API loader and each resource's
    -- client files
    local files = { "bundle/client.lua", "client/api.lua" }
    local seen = { ["bundle/client.lua"] = true, ["client/api.lua"] = true }
    for _, resource in ipairs(resources) do
        for _, key in ipairs({ "file", "shared_script", "client_script" }) do
            for _, entry in ipairs(resource.manifest.metadata[key] or {}) do
                local path = getFolder(resource.name) .. entry
                if entry:sub(1, 1) ~= "@" and not seen[path] then
                    seen[path] = true
                    files[#files + 1] = path
                end
            end
        end
    end

    out[#out + 1] = ""
    out[#out + 1] = "files {"
    for _, path in ipairs(files) do
        out[#out + 1] = ("    %q,"):format(path)
    end

    out[#out + 1] = "}"
    out[#out + 1] = ""
    out[#out + 1] = "-- Runs every resource, each in its own environment"
    out[#out + 1] = 'client_script "bundle/loader.lua"'
    out[#out + 1] = 'server_script "bundle/loader.lua"'
    return table.concat(out, "\n") .. "\n"
end

--- Builds one side's API loader from tools/bundle/api.lua, with the APIs of that
--- side.
---@param resources table[]
---@param side string
---@param source string The suite resources' folder.
---@return string?
local function buildApi(resources, side, source)
    local apis = {}
    for _, resource in ipairs(resources) do
        local path = ("%s/%s/%s/api.lua"):format(source, resource.name, side)
        local file = io.open(path, "rb")
        if file then
            local text = file:read("a")
            file:close()

            local global = getApiGlobal(text)
            if not global then
                fail(path .. " makes no global")
            end

            apis[resource.name] = { folder = getFolder(resource.name), global = global }
        end
    end

    local template = read(API)
    local replaced = template:gsub('local BUNDLE <const> = "[^"]*"', ("local BUNDLE <const> = %q"):format(NAME), 1)
    replaced = replaced:gsub('local SIDE <const> = "[^"]*"', ("local SIDE <const> = %q"):format(side), 1)
    replaced = replaced:gsub("local APIS <const> = {}", function()
        return "local APIS <const> = " .. serialize(apis)
    end, 1)

    return replaced
end

--- Builds the bundle from the suite resources in source into output/native-suite.
---@param source string
---@param output string
local function build(source, output)
    local resources = sortByDependencies(readResources(source))
    local byName = {}
    for _, resource in ipairs(resources) do
        byName[resource.name] = resource
    end

    local version = resources[1].manifest.metadata.version and resources[1].manifest.metadata.version[1] or "0.0.0"
    local bundle = output .. "/" .. NAME
    run("rm -rf " .. quote(bundle))
    run("mkdir -p " .. quote(bundle))

    -- Copy native-lib to the root and every other resource into its own folder
    for _, resource in ipairs(resources) do
        if resource.name == LIBRARY then
            for _, path in ipairs(resource.files) do
                if path == "client/api.lua" or path == "server/api.lua" or path:match("^bundle/") then
                    fail(LIBRARY .. " has " .. path .. ", which the bundle needs for itself")
                end
            end
        end

        local target = bundle .. "/" .. getFolder(resource.name)
        run("mkdir -p " .. quote(target))
        run(("cp -R %s/. %s"):format(quote(source .. "/" .. resource.name), quote(target)))
        run("rm -f " .. quote(target .. "fxmanifest.lua"))
    end

    -- Write each side's data and API loader
    for _, side in ipairs(SIDES) do
        local data = {}
        for _, resource in ipairs(resources) do
            data[#data + 1] = {
                name = resource.name,
                folder = getFolder(resource.name),
                metadata = getMetadata(resource),
                scripts = getScripts(resource, side, byName),
            }
        end

        write(("%s/bundle/%s.lua"):format(bundle, side), "-- Built by tools/bundle.lua: the resources this side runs, in order\n\nreturn " .. serialize({ resources = data }) .. "\n")

        local api = buildApi(resources, side, source)
        write(("%s/%s/api.lua"):format(bundle, side), api)
    end

    write(bundle .. "/bundle/loader.lua", read(LOADER))
    write(bundle .. "/fxmanifest.lua", buildManifest(resources, version))
    print(bundle)
end

if arg[1] and arg[2] then
    build(arg[1], arg[2])
else
    fail("usage: lua5.4 tools/bundle.lua <source> <output>")
end
