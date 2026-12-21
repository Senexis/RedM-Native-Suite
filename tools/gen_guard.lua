-- Gives every resource under a folder that includes "@<resource>/client/..." files
-- the load guard: tools/guard/dep_guard.lua copied in as dep_guard.lua, with the
-- list of resources the manifest includes from, and listed in the manifest right
-- after the last of those includes. The resources may sit in [category] folders.
-- The release packaging adds it to the split and examples zips; run it by hand
-- on a checkout to test it, and take it back out when done:
--   lua5.4 tools/gen_guard.lua <folder>           add the guard
--   lua5.4 tools/gen_guard.lua --remove <folder>  take it out

local SOURCE <const> = (arg[0]:match("^(.*)[/\\][^/\\]*$") or ".") .. "/guard/dep_guard.lua"
local MARKER <const> = "local DEPENDENCIES <const> = {} -- generated\n"
local ENTRY_PATTERN <const> = '    "dep_guard.lua",\r?\n'
local FILE <const> = "dep_guard.lua"
local LIBRARY <const> = "native-lib"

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

--- Writes a whole file.
---@param path string
---@param text string
local function write(path, text)
    local file = assert(io.open(path, "wb"))
    file:write(text)
    file:close()
end

--- Gets the manifests of every resource under a folder, wherever they are nested.
---@param root string
---@return string[]
local function getManifests(root)
    local manifests = {}
    local pipe = assert(io.popen(('find "%s" -name fxmanifest.lua'):format(root)))
    for line in pipe:lines() do
        manifests[#manifests + 1] = line:gsub("\\", "/")
    end

    pipe:close()
    table.sort(manifests)
    return manifests
end

--- Maps each resource's name to its folder.
---@param manifests string[]
---@return table<string, string>
local function getFolders(manifests)
    local folders = {}
    for _, manifest in ipairs(manifests) do
        local folder = manifest:match("^(.+)/fxmanifest%.lua$")
        folders[folder:match("([^/]+)$")] = folder
    end

    return folders
end

--- Gets the global a resource's client API or library defines in the resources
--- that load it.
---@param name string The resource.
---@param folders table<string, string> The resources' folders.
---@return string global
local function getGlobal(name, folders)
    if name == LIBRARY then return "NativeLib" end
    local path = ("%s/client/api.lua"):format(assert(folders[name], name .. " is not under the folder"))
    local text = assert(read(path), path .. " is missing")
    return assert(text:match("\n(Native%w+) = "), path .. " defines no global")
end

--- Gets the resources a manifest includes client files from, in manifest order,
--- and where the last include ends.
---@param text string The manifest.
---@return string[] names
---@return integer? stop The index of the last include's last character.
---@return string? eol The line ending the manifest uses, "\n" or "\r\n".
local function getIncludes(text)
    local names = {}
    local seen = {}
    local stop
    local eol
    local position = 1
    while true do
        local first, last, name, ending = text:find('    "@([%w%-]+)/client/[^"\r\n]+",(\r?\n)', position)
        if not first then
            break
        end
        if not seen[name] then
            seen[name] = true
            names[#names + 1] = name
        end

        stop = last
        eol = ending
        position = last + 1
    end

    return names, stop, eol
end

--- Builds the guard for a resource: the source with its dependency list.
---@param names string[] The resources the manifest includes from.
---@param source string The guard template.
---@param folders table<string, string> The resources' folders.
---@return string
local function build(names, source, folders)
    local included = {}
    for _, name in ipairs(names) do
        included[name] = true
    end

    local ordered = { LIBRARY }
    for _, name in ipairs(names) do
        if name ~= LIBRARY then
            ordered[#ordered + 1] = name
        end
    end

    local lines = { "local DEPENDENCIES <const> = {" }
    for _, name in ipairs(ordered) do
        lines[#lines + 1] = ('    { "%s", "%s", %s },'):format(name, getGlobal(name, folders), tostring(included[name] == true))
    end

    lines[#lines + 1] = "}\n"
    local start, stop = source:find(MARKER, 1, true)
    return source:sub(1, start - 1) .. table.concat(lines, "\n") .. source:sub(stop + 1)
end

local remove <const> = arg[1] == "--remove"
local root <const> = (arg[remove and 2 or 1] or ""):gsub("\\", "/"):gsub("/+$", "")
if root == "" then
    io.stderr:write("usage: lua5.4 tools/gen_guard.lua [--remove] <folder>\n")
    os.exit(1)
end

local manifests <const> = getManifests(root)
local folders <const> = getFolders(manifests)
local source <const> = assert(read(SOURCE), SOURCE .. " is missing")
assert(source:find(MARKER, 1, true), SOURCE .. " has no dependency list to fill")
local changed = {}

for _, manifest in ipairs(manifests) do
    local text = assert(read(manifest))
    local without = text:gsub(ENTRY_PATTERN, "")
    local names, stop, eol = getIncludes(without)
    local target = manifest:match("^(.+)/fxmanifest%.lua$") .. "/" .. FILE
    if remove then
        if without ~= text then
            write(manifest, without)
            changed[#changed + 1] = manifest
        end

        if os.remove(target) then
            changed[#changed + 1] = target
        end
    elseif not stop and without:find('\n[^%-\r\n]*"@[%w%-]+/client/') then
        error(manifest .. " includes client files, but not as a line of a client_scripts list ending in a comma: the guard cannot be placed", 0)
    elseif stop then
        local wanted = without:sub(1, stop) .. '    "dep_guard.lua",' .. eol .. without:sub(stop + 1)
        if wanted ~= text then
            write(manifest, wanted)
            changed[#changed + 1] = manifest
        end

        local guard = build(names, source, folders)
        if read(target) ~= guard then
            write(target, guard)
            changed[#changed + 1] = target
        end
    end
end

for _, path in ipairs(changed) do
    print((remove and "removed: " or "wrote: ") .. path)
end
