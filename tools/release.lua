-- Versions, changelog and release zips for the suite. The release workflow
-- (.github/workflows/release.yml) runs these; they work the same by hand. Run from
-- the repo root:
--   lua5.4 tools/release.lua version
--       print the version every manifest shares
--   lua5.4 tools/release.lua bump <major|minor|patch>
--       raise it in every manifest, print it
--   lua5.4 tools/release.lua title <version>
--       print the release's title
--   lua5.4 tools/release.lua resources
--       print the suite's resources, one per line
--   lua5.4 tools/release.lua ships < paths.txt
--       print "yes" if a path is in a resource
--   lua5.4 tools/release.lua changes < paths.txt
--       print what the paths change, comma-separated
--   lua5.4 tools/release.lua notes <file>
--       add a pull request to release notes
--   lua5.4 tools/release.lua changelog <version> <file>
--       add the notes to docs/CHANGELOG.md
--   lua5.4 tools/release.lua package <version>
--       write the three release zips to dist/
--
-- A resource is a folder in resources/ with an fxmanifest.lua. The suite's
-- resources (native-lib, native-shop and the others) are the ones directly in
-- resources/; the rest are examples and demos in resources/[examples]/. Every
-- manifest shares one version. A release ships three zips:
-- native-suite-<version>-split.zip holds the suite's resources, each as a resource
-- of its own; native-suite-<version>-all-in-one.zip holds them as one resource,
-- native-suite (tools/bundle.lua builds it); and
-- native-suite-<version>-examples.zip holds the [examples] folder. Resources go in
-- as committed (git archive, so ignored files stay out), each with the license
-- inside, plus the main README in each suite resource that has no README of its
-- own, and nothing else. The zips hold the resources without the resources/ folder
-- around them. The split and examples zips also have the load guard
-- (tools/gen_guard.lua adds it to the staged copies); the all-in-one resource is
-- built before that and needs none

local NAME <const> = "native-suite"
local TITLE <const> = "Native Suite"
local LICENSE <const> = "LICENSE.md"
local README <const> = "README.md"
local EXAMPLES <const> = "examples"
local EXAMPLES_FOLDER <const> = "[examples]"
local RESOURCES <const> = "resources"
local CHANGELOG <const> = "docs/CHANGELOG.md"
local DIST <const> = "dist"

--- Stops with a message on stderr.
---@param message string
local function fail(message)
    io.stderr:write("release: " .. message .. "\n")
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
    local file = assert(io.open(path, "rb"))
    local source = file:read("a")
    file:close()
    return source
end

--- Writes a whole file.
---@param path string
---@param source string
local function write(path, source)
    local file = assert(io.open(path, "wb"))
    file:write(source)
    file:close()
end

--- Gets the manifest of every committed resource, sorted.
---@return string[]
local function getManifests()
    local manifests = lines(("git ls-files '%s/*fxmanifest.lua'"):format(RESOURCES))
    table.sort(manifests)

    if #manifests == 0 then
        fail("no fxmanifest.lua files found; run from the repo root")
    end

    return manifests
end

--- Gets the folder of every committed resource inside resources/, sorted.
---@return string[]
local function getResources()
    local resources = {}
    for _, manifest in ipairs(getManifests()) do
        resources[#resources + 1] = manifest:sub(#RESOURCES + 2):match("^(.+)/fxmanifest%.lua$")
    end

    return resources
end

--- Checks whether a resource folder is one of the suite's, directly in resources/,
--- rather than an example.
---@param resource string
---@return boolean
local function isSuiteResource(resource)
    return not resource:find("/", 1, true)
end

--- Gets the folder of every suite resource (the ones directly in resources/),
--- sorted.
---@return string[]
local function getSuiteResources()
    local resources = {}
    for _, resource in ipairs(getResources()) do
        if isSuiteResource(resource) then
            resources[#resources + 1] = resource
        end
    end

    if #resources == 0 then
        fail("no resource directly in " .. RESOURCES .. "/")
    end

    return resources
end

--- Gets the version every manifest shares, and stops if they differ.
---@return string
local function getVersion()
    local shared, sharedBy
    for _, manifest in ipairs(getManifests()) do
        local version = read(manifest):match('\nversion "([^"]+)"')
        if not version then
            fail(manifest .. " has no version line")
        end

        if shared and version ~= shared then
            fail(("%s is version %s, but %s is %s"):format(manifest, version, sharedBy, shared))
        end

        shared = version
        sharedBy = manifest
    end

    if not shared:match("^%d+%.%d+%.%d+$") then
        fail("version " .. shared .. " is not major.minor.patch")
    end

    return shared
end

--- Gets the version after a bump.
---@param version string
---@param level string major, minor or patch.
---@return string
local function getBumped(version, level)
    local major, minor, patch = version:match("^(%d+)%.(%d+)%.(%d+)$")
    major = tonumber(major)
    minor = tonumber(minor)
    patch = tonumber(patch)

    if level == "major" then
        return ("%d.0.0"):format(major + 1)
    elseif level == "minor" then
        return ("%d.%d.0"):format(major, minor + 1)
    elseif level == "patch" then
        return ("%d.%d.%d"):format(major, minor, patch + 1)
    end

    fail("bump level must be major, minor or patch, not " .. tostring(level))
end

--- Raises the version in every manifest and prints the new one.
---@param level string major, minor or patch.
local function bump(level)
    local version = getBumped(getVersion(), level)
    for _, manifest in ipairs(getManifests()) do
        local source = read(manifest):gsub('\nversion "[^"]+"', '\nversion "' .. version .. '"', 1)
        write(manifest, source)
    end

    print(version)
end

--- Gets what the paths on stdin change: each suite resource with a path inside it,
--- in folder order, then "examples" if a path is inside any other resource. Paths
--- may leave out resources/, as the ones of pull requests merged before the
--- resources moved into it do.
---@return string[]
local function getChanges()
    local resources = getResources()
    local touched = {}
    for line in io.lines() do
        local path = line:sub(1, #RESOURCES + 1) == RESOURCES .. "/" and line:sub(#RESOURCES + 2) or line
        for _, resource in ipairs(resources) do
            if path:sub(1, #resource + 1) == resource .. "/" then
                touched[isSuiteResource(resource) and resource or EXAMPLES] = true
            end
        end
    end

    local changes = {}
    for _, resource in ipairs(getSuiteResources()) do
        if touched[resource] then
            changes[#changes + 1] = resource
        end
    end

    if touched[EXAMPLES] then
        changes[#changes + 1] = EXAMPLES
    end

    return changes
end

--- Prints "yes" if any path on stdin is inside a resource, otherwise "no".
local function ships()
    print(#getChanges() > 0 and "yes" or "no")
end

--- Prints what the paths on stdin change, comma-separated, such as "native-lib,
--- native-shop".
local function changes()
    print(table.concat(getChanges(), ", "))
end

--- Gets the bullet lines under a "## Changelog" heading in a pull request body.
---@param body string
---@return string[]
local function getChangelogSection(body)
    local bullets = {}
    local inside = false
    for line in (body .. "\n"):gmatch("(.-)\r?\n") do
        if line:match("^#+%s") then
            inside = line:lower():match("^##%s+changelog%s*$") ~= nil
        elseif inside and line:match("^%s*[-*]%s") then
            bullets[#bullets + 1] = line:gsub("^%s*[-*]%s+", "")
        end
    end

    return bullets
end

--- Adds a pull request to a release notes file, from RELEASE_TITLE, RELEASE_NUMBER,
--- RELEASE_URL, RELEASE_CHANGES (what `changes` printed for it) and RELEASE_BODY:
--- one line for the pull request, starting with what it changes, with the bullets
--- of its "## Changelog" section below it. The release workflow calls this once for
--- each pull request in the release.
---@param path string
local function notes(path)
    local title = os.getenv("RELEASE_TITLE") or ""
    local number = os.getenv("RELEASE_NUMBER") or ""
    local url = os.getenv("RELEASE_URL") or ""
    local changed = os.getenv("RELEASE_CHANGES") or ""
    local body = os.getenv("RELEASE_BODY") or ""

    if title == "" then
        fail("RELEASE_TITLE is empty")
    end

    local out = { "- " .. title }
    if changed ~= "" then
        out[1] = ("- %s: %s"):format(changed, title)
    end

    if number ~= "" and url ~= "" then
        out[1] = ("%s ([#%s](%s))"):format(out[1], number, url)
    end

    for _, bullet in ipairs(getChangelogSection(body)) do
        out[#out + 1] = "  - " .. bullet
    end

    local file = assert(io.open(path, "ab"))
    file:write(table.concat(out, "\n") .. "\n")
    file:close()
end

--- Adds a version's notes to the top of docs/CHANGELOG.md, below its introduction.
---@param version string
---@param path string The notes file.
local function changelog(version, path)
    local entry = ("## %s - %s\n\n%s\n"):format(version, os.date("!%Y-%m-%d"), read(path):gsub("%s+$", ""))
    local source = read(CHANGELOG)

    if source:find("\n## " .. version:gsub("%.", "%%.") .. " ", 1) then
        fail(CHANGELOG .. " already has " .. version)
    end

    local first = source:find("\n## ", 1, true)
    if first then
        source = source:sub(1, first) .. entry .. "\n" .. source:sub(first + 1)
    else
        source = source:gsub("%s+$", "") .. "\n\n" .. entry
    end

    write(CHANGELOG, source)
end

--- Stages the split resources in a folder: every committed resource as it is, with
--- the license inside, and the main README in each suite resource that has no
--- README of its own.
---@param split string The folder to stage them in.
---@param resources string[] Every committed resource.
---@param suite string[] The suite's resources.
local function stageSplit(split, resources, suite)
    -- Export the committed resource folders without resources/ around them; literal
    -- pathspecs keep [examples] from globbing
    local pathspecs = {}
    for _, resource in ipairs(resources) do
        pathspecs[#pathspecs + 1] = quote(":(literal)" .. RESOURCES .. "/" .. resource)
    end

    run("mkdir -p " .. quote(split))
    run(("git archive --format=tar HEAD -- %s | tar -x --strip-components=1 -C %s"):format(table.concat(pathspecs, " "), quote(split)))

    -- Put the license inside every resource
    for _, resource in ipairs(resources) do
        run(("cp %s %s"):format(quote(LICENSE), quote(split .. "/" .. resource .. "/" .. LICENSE)))
    end

    -- Put the main README inside every suite resource that has none of its own
    for _, resource in ipairs(suite) do
        local path = split .. "/" .. resource .. "/" .. README
        local own = io.open(path, "rb")
        if own then
            own:close()
        else
            run(("cp %s %s"):format(quote(README), quote(path)))
        end
    end
end

--- Builds the all-in-one resource from the split resources, with the license and
--- the main README at its root.
---@param split string The split resources' folder.
---@param allInOne string The folder to build the resource in.
local function buildAllInOne(split, allInOne)
    run(("lua5.4 tools/bundle.lua %s %s > /dev/null"):format(quote(split), quote(allInOne)))
    for _, file in ipairs({ LICENSE, README }) do
        run(("cp %s %s"):format(quote(file), quote(allInOne .. "/" .. NAME .. "/" .. file)))
    end
end

--- Adds the load guard to the staged split resources, after the all-in-one
--- resource was built from them, which needs none.
---@param split string The split resources' folder.
local function addGuard(split)
    run(("lua5.4 tools/gen_guard.lua %s > /dev/null"):format(quote(split)))
end

--- Zips each folder's contents into dist/ and prints each zip's path.
---@param zips table[] The zips: their file, folder and the contents to zip.
local function writeZips(zips)
    for _, zip in ipairs(zips) do
        run(("cd %s && zip -q -r -X %s %s"):format(quote(zip.folder), quote(("../../%s"):format(zip.file)), zip.contents))
        print(DIST .. "/" .. zip.file)
    end
end

--- Writes the release zips to dist/ and prints their paths, one per line:
--- native-suite-<version>-split.zip with each suite resource on its own,
--- native-suite-<version>-all-in-one.zip with all of them as one resource, and
--- native-suite-<version>-examples.zip with the [examples] folder. Every resource
--- is as committed, with the license, and each suite resource without a README of
--- its own gets the main README.
---@param version string
local function package(version)
    local name = NAME .. "-" .. version
    local staging = DIST .. "/" .. name
    local split = staging .. "/split"
    local allInOne = staging .. "/all-in-one"
    local resources = getResources()
    local suite = getSuiteResources()

    local quoted = {}
    for _, resource in ipairs(suite) do
        quoted[#quoted + 1] = quote(resource)
    end

    local zips = {
        { file = name .. "-split.zip", folder = split, contents = table.concat(quoted, " ") },
        { file = name .. "-all-in-one.zip", folder = allInOne, contents = quote(NAME) },
        { file = name .. "-examples.zip", folder = split, contents = quote(EXAMPLES_FOLDER) },
    }

    run("rm -rf " .. quote(staging))
    for _, zip in ipairs(zips) do
        run("rm -f " .. quote(DIST .. "/" .. zip.file))
    end

    stageSplit(split, resources, suite)
    buildAllInOne(split, allInOne)
    addGuard(split)
    writeZips(zips)
    run("rm -rf " .. quote(staging))
end

local command = arg[1]
if command == "version" then
    print(getVersion())
elseif command == "bump" then
    bump(arg[2])
elseif command == "title" and arg[2] then
    print(TITLE .. " " .. arg[2])
elseif command == "resources" then
    print(table.concat(getSuiteResources(), "\n"))
elseif command == "ships" then
    ships()
elseif command == "changes" then
    changes()
elseif command == "notes" and arg[2] then
    notes(arg[2])
elseif command == "changelog" and arg[2] and arg[3] then
    changelog(arg[2], arg[3])
elseif command == "package" and arg[2] then
    package(arg[2])
else
    fail("usage: lua5.4 tools/release.lua version|bump <level>|title <version>|resources|ships|changes|notes <file>|changelog <version> <file>|package <version>")
end
