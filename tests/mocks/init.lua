-- A mock of RedM that runs resources offline with plain Lua 5.4. Resource
-- files are CfxLua; cfxlua.lua turns their `name` hashes into numbers as they
-- load. It mocks what the resources call: the databinding tree, UI apps and
-- their event channels, the paged collection, exports between resources
-- (copied as msgpack would), threads with Wait, resource start and stop, and a
-- one-player server side. It draws nothing; tests read the tree instead.
--
--   package.path = "tests/?.lua;tests/?/init.lua;" .. package.path
--   local Mock = require("mocks")
--
-- Flags, taken out of the test's arg table before it runs:
--   --verbose                prints the log lines
--   --debug                  turns the native_shop_debug convar on
--   --convar <name>=<value>  sets a string convar
--   --coverage <file>        appends each resources/ line run as "file:line"
--   --ui-paths <file>        appends each datastore field path written

local Coverage = require("support.coverage")

-- The mock's parts, installed in this order: each one may use what the ones
-- before it put in the mock and the shared context
local PARTS <const> = {
    "hashes",
    "runtime",
    "server",
    "blobs",
    "databinding",
    "text",
    "shop_app",
    "natives",
    "scheduler",
    "player",
}

-- Standard library names the game's client has no copy of
local CLIENT_MISSING <const> = { os = true }

--- Takes the flags out of the script's arg table.
---@return table flags verbose, debug, coverage, ui-paths and convars by name.
local function takeFlags()
    local taken = { convars = {} }
    local given = arg or {}
    local rest = {}
    local index = 1
    while index <= #given do
        local flag = given[index]
        if flag == "--verbose" or flag == "--debug" then
            taken[flag:sub(3)] = true
        elseif flag == "--coverage" or flag == "--ui-paths" or flag == "--convar" then
            index = index + 1
            local value = given[index]
            if value == nil then
                error(flag .. " needs a value", 0)
            end
            if flag == "--convar" then
                local name, setting = value:match("^([^=]+)=(.*)$")
                if not name then
                    error("--convar takes <name>=<value>", 0)
                end
                taken.convars[name] = setting
            else
                taken[flag:sub(3)] = value
            end
        else
            rest[#rest + 1] = flag
        end
        index = index + 1
    end

    for position = 1, math.max(#given, #rest) do
        given[position] = rest[position]
    end
    return taken
end

local flags <const> = takeFlags()

local Mock = { frame = 0, time = 0, log = {}, verbose = flags.verbose == true }

if flags.coverage then
    Coverage.RecordLines(flags.coverage)
end

-- What the parts share beyond the mock's own fields: the flags, the globals,
-- the running resource, the native mocks by hash and the work of each frame
local context = {
    flags = flags,
    nativeMocks = {},
    frameStart = {},
    frameEnd = {},
}

for _, part in ipairs(PARTS) do
    require("mocks." .. part).Install(Mock, context)
end

Coverage.SetFolderLookup(function(resource)
    return Mock.GetFolder(resource)
end)

-- Everything not mocked comes from the real standard library, but for what the
-- client lacks
for name, value in pairs(_G) do
    if context.globals[name] == nil and not CLIENT_MISSING[name] then
        context.globals[name] = value
    end
end

return Mock
