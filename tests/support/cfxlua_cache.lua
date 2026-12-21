-- Caches the CfxLua work of a test process: chunks are turned into plain Lua
-- and compiled once, then loaded from their bytecode with each environment, and
-- each string is hashed once. It lives outside mocks/ so the fresh mock each
-- test makes keeps it

local CfxLua = require("mocks.cfxlua")

local CfxluaCache = {}

-- Dumped bytecode by chunk name, then by source
local dumps = {}

-- The joaat hash of each string hashed so far
local hashes = {}

--- Loads CfxLua source as a chunk running in env, as load does.
---@param source string The CfxLua source.
---@param chunkName string? The chunk's name, such as "@resources/x.lua".
---@param env table The chunk's environment.
---@return function? chunk
---@return string? problem Why it doesn't compile.
function CfxluaCache.Load(source, chunkName, env)
    local key = chunkName or source
    local byName = dumps[key]
    if not byName then
        byName = {}
        dumps[key] = byName
    end

    local dump = byName[source]
    if not dump then
        local chunk, problem = load(CfxLua.toPlainLua(source), chunkName, "t", env)
        if not chunk then return nil, problem end

        byName[source] = string.dump(chunk)
        return chunk
    end

    return load(dump, chunkName, "b", env)
end

--- Loads a file of CfxLua as a chunk named "@" .. path, running in env.
---@param path string The file, relative to the repo root.
---@param env table The chunk's environment.
---@return function chunk
function CfxluaCache.LoadFile(path, env)
    local handle = assert(io.open(path, "rb"))
    local source = handle:read("a")
    handle:close()
    return assert(CfxluaCache.Load(source, "@" .. path, env))
end

--- Gets CfxLua's joaat of a value, remembering the hash of each string.
---@param text any
---@return integer
function CfxluaCache.Joaat(text)
    if type(text) ~= "string" then return CfxLua.joaat(text) end

    local hash = hashes[text]
    if not hash then
        hash = CfxLua.joaat(text)
        hashes[text] = hash
    end

    return hash
end

return CfxluaCache
