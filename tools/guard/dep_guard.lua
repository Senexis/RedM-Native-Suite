-- Runs right after the last "@<resource>/client/..." include in a resource's
-- manifest. The game can start a resource without its files on a client (a
-- dependent starts while the resource's changed files are still downloading), so
-- the include fails and the resource's global stays nil. This prints one line per
-- such resource and makes this resource inert, so the scripts after it run quietly
-- instead of failing one by one.
-- A resource that uses a library's number in load-time code, such as a numeric
-- for limit, can still print one error while the library is missing: a number
-- takes no metamethods, so the inert object cannot stand in for it.
-- tools/gen_guard.lua copies this file into every resource as dep_guard.lua, with
-- that resource's own DEPENDENCIES

-- { resource, global it defines, whether the manifest includes its files } for
-- native-lib and each resource this one includes files from
local DEPENDENCIES <const> = {} -- generated

local missing = {}
for _, dependency in ipairs(DEPENDENCIES) do
    if _ENV[dependency[2]] == nil then
        missing[#missing + 1] = dependency
    end
end

if #missing == 0 then return end

local resource <const> = GetCurrentResourceName()
local tripped = false

--- Prints the line for a resource that did not load.
---@param name string The resource.
---@param reason string What is wrong with it.
local function report(name, reason)
    tripped = true
    print(("[%s] %s did not load on this client (%s); restart %s, then %s."):format(resource, name, reason, name, resource))
end

-- A resource the game started without its files is started and has no client
-- scripts. When one is, its dependents' globals are nil because of it
for _, dependency in ipairs(missing) do
    local name <const> = dependency[1]
    if GetResourceState(name) == "started" and GetNumResourceMetadata(name, "client_script") == 0 then
        report(name, name .. " is started without its files")
    end
end

-- Otherwise it is a resource this one includes that is not started, or whose API
-- did not run
if not tripped then
    for _, dependency in ipairs(missing) do
        local name <const> = dependency[1]
        local state <const> = GetResourceState(name)
        if dependency[3] and state == "started" then
            report(name, name .. " is started, but its API did not load")
        elseif dependency[3] then
            report(name, ("%s is %s"):format(name, state))
        end
    end
end

if not tripped then return end

-- Answers every index, call and operator, so the calls at load time do nothing
local inert = {}
--- Answers any call or operator with the inert object itself.
---@return table inert
local function same()
    return inert
end

setmetatable(inert, {
    __index = function(_, key)
        if type(key) == "number" then return nil end
        return inert
    end,
    __newindex = function() end,
    __call = same,
    __concat = function(left, right)
        return (type(left) == "string" and left or "") .. (type(right) == "string" and right or "")
    end,
    __tostring = function()
        return ""
    end,
    __len = function()
        return 0
    end,
    __pairs = function()
        return function() end
    end,
    __lt = function()
        return false
    end,
    __le = function()
        return false
    end,
    __add = same,
    __sub = same,
    __mul = same,
    __div = same,
    __mod = same,
    __pow = same,
    __unm = same,
    __idiv = same,
})

-- Every dependency's global, not only the missing ones: a global that exists can
-- be a stub, such as an API whose own library is missing
for _, dependency in ipairs(DEPENDENCIES) do
    _ENV[dependency[2]] = inert
end

--- Wraps a standard function so the inert object in its arguments reads as 0,
--- which numeric and string arguments both accept.
---@param original function
---@return function
local function wrap(original)
    return function(...)
        local args <const> = table.pack(...)
        for index = 1, args.n do
            if args[index] == inert then
                args[index] = 0
            end
        end

        return original(table.unpack(args, 1, args.n))
    end
end

-- Values read from the inert object reach these at load time. Every resource has
-- its own Lua state, so changing them affects no other resource
local mathLibrary = {}
for name, value in pairs(math) do
    if type(value) == "function" then
        value = wrap(value)
    end
    mathLibrary[name] = value
end

_ENV.math = mathLibrary
_ENV.tonumber = wrap(tonumber)
for name, value in pairs(string) do
    rawset(string, name, wrap(value))
end

-- Nothing may run or listen: its handlers and threads would call into the
-- dependencies
for _, name in ipairs({
    "CreateThread",
    "CreateThreadNow",
    "SetTimeout",
    "AddEventHandler",
    "RegisterNetEvent",
    "RegisterCommand",
    "RegisterKeyMapping",
    "RegisterNUICallback",
    "AddStateBagChangeHandler",
}) do
    _ENV[name] = same
end

-- The inert object must not reach a native: the game raises a script error for a
-- table argument. Natives are global functions, or resolve through the metatable
-- of _ENV, so both are wrapped to do nothing when an argument is the inert object
local guarded = {}

--- Wraps a global function so it does nothing for the inert object.
---@param original function
---@return function
local function guardCall(original)
    if guarded[original] then return guarded[original] end

    --- Calls the function unless an argument is the inert object.
    ---@param ... any
    ---@return any ...
    local function call(...)
        for index = 1, select("#", ...) do
            if select(index, ...) == inert then return end
        end

        return original(...)
    end

    guarded[original] = call
    return call
end

-- The lookup below runs for every global, so it must not read one itself
local typeOf <const> = type

--- Checks whether a global is a native: a function with an uppercase name.
---@param name any
---@param value any
---@return boolean
local function isNative(name, value)
    return typeOf(name) == "string" and typeOf(value) == "function" and name:find("^%u") ~= nil
end

for name, value in pairs(_ENV) do
    if isNative(name, value) then
        _ENV[name] = guardCall(value)
    end
end

local environment <const> = getmetatable(_ENV)
if typeOf(environment) == "table" then
    local index <const> = environment.__index
    if typeOf(index) == "function" or typeOf(index) == "table" then
        environment.__index = function(env, name)
            local value
            if typeOf(index) == "function" then
                value = index(env, name)
            else
                value = index[name]
            end

            if isNative(name, value) then return guardCall(value) end
            return value
        end
    end
end
