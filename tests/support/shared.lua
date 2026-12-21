-- Loads native-lib's shared files for unit tests, each test in a fresh
-- environment with stubs for the few CfxLua globals they read, so the shared
-- code runs without RedM or the mock

local Joaat = require("support.joaat")

local Shared = {}

-- Where native-lib's shared files are, from the repo root
local SHARED_FOLDER <const> = "resources/native-lib/shared/"

--- Creates an environment for shared files: the standard library, a NativeLib
--- table for a server-side resource and joaat. Its print adds to env.printed.
---@param globals table? More globals or stubs, which replace the defaults.
---@return table env
function Shared.NewEnvironment(globals)
    local env = setmetatable({}, { __index = _G })
    env.printed = {}
    env.joaat = Joaat.Hash
    env.NativeLib = {
        RESOURCE = "test-resource",
        IS_SERVER = true,
        names = { logName = "TestResource" },
        GetConvarName = function(setting)
            return "test_resource_" .. setting
        end,
    }

    env.print = function(...)
        local parts = table.pack(...)
        for index = 1, parts.n do
            parts[index] = tostring(parts[index])
        end

        env.printed[#env.printed + 1] = table.concat(parts, "\t")
    end

    for name, value in pairs(globals or {}) do
        env[name] = value
    end

    return env
end

--- Runs shared files in an environment, in the order given, as the manifest
--- loads them.
---@param env table The environment from Shared.NewEnvironment.
---@param ... string The files' names in shared/, without .lua, such as "util".
---@return table NativeLib The environment's NativeLib table.
function Shared.Load(env, ...)
    for _, name in ipairs({ ... }) do
        local chunk = assert(loadfile(SHARED_FOLDER .. name .. ".lua", "t", env))
        chunk()
    end

    return env.NativeLib
end

return Shared
