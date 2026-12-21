-- Loads native-lib's UI natives layer (client/natives/) for unit tests, in an
-- environment whose natives only record their calls: each named native the test
-- reads (DatabindingAddDataString, ...) and Citizen.InvokeNative are stubs that
-- add { name, arguments } to env.calls and return what env.results gives

local Shared = require("support.shared")
local Blobs = require("mocks.blobs")

local Natives = {}

-- Where the layer's files are, from the repo root
local NATIVES_FOLDER <const> = "resources/native-lib/client/natives/"

-- The Citizen result markers the layer passes to InvokeNative, recorded by name
local RESULT_MARKERS <const> = {
    ResultAsInteger = "integer",
    ResultAsFloat = "float",
    ResultAsString = "string",
    ResultAsLong = "long",
    ReturnResultAnyway = "anyway",
}

--- Creates an environment with Util and DataView loaded and every native stubbed.
---
--- A native's result is env.results[name] (a value, or a function of the
--- arguments); InvokeNative's are keyed by hash. Unset results are nil.
---@return table env The environment; env.calls lists the calls in order.
function Natives.NewEnvironment()
    local env = Shared.NewEnvironment()
    env.NativeLib.IS_SERVER = false
    env.calls = {}
    env.results = {}

    --- Records a call and gives its stubbed result.
    local function record(name, ...)
        local arguments = table.pack(...)
        env.calls[#env.calls + 1] = {
            name = name,
            arguments = { table.unpack(arguments, 1, arguments.n) },
            count = arguments.n,
        }
        local result = env.results[name]
        if type(result) == "function" then return result(...) end
        return result
    end

    local citizen = {
        InvokeNative = function(hash, ...)
            return record(hash, ...)
        end,
        PointerValueIntInitialized = function(value)
            return { pointer = "int", value = value }
        end,
        PointerValueInt = function()
            return { pointer = "int" }
        end,
        PointerValueFloat = function()
            return { pointer = "float" }
        end,
    }
    for name, marker in pairs(RESULT_MARKERS) do
        citizen[name] = function()
            return { result = marker }
        end
    end
    env.Citizen = citizen

    -- Any other global a layer file reads that isn't defined is a named native
    setmetatable(env, {
        __index = function(_, key)
            local value = _G[key]
            if value ~= nil then return value end
            if type(key) == "string" and key:match("^%u") then
                return function(...)
                    return record(key, ...)
                end
            end
        end,
    })

    -- string.blob, which DataView builds its buffers on
    Blobs.Install({})

    Shared.Load(env, "util", "dataview")
    return env
end

--- Runs layer files in an environment, natives.lua first.
---@param env table The environment from Natives.NewEnvironment.
---@param ... string The files' names in client/natives/, without .lua, such as
--- "databinding".
---@return table Natives env.NativeLib.Natives.
function Natives.Load(env, ...)
    for _, name in ipairs({ "natives", ... }) do
        local chunk = assert(loadfile(NATIVES_FOLDER .. name .. ".lua", "t", env))
        chunk()
    end

    return env.NativeLib.Natives
end

--- Gets the last call recorded.
---@param env table The environment.
---@return table? call { name, arguments, count }
function Natives.GetLastCall(env)
    return env.calls[#env.calls]
end

return Natives
