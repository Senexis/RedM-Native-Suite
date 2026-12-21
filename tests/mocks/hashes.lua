-- The game's hashes: joaat as CfxLua has it, and the unsigned form the native
-- mocks compare hashes in

local CfxluaCache = require("support.cfxlua_cache")

local Hashes = {}

Hashes.Joaat = CfxluaCache.Joaat

--- Converts a hash to unsigned 32-bit.
---@param hash integer
---@return integer
function Hashes.U32(hash)
    return hash & 0xFFFFFFFF
end

--- Installs joaat and u32 into the mock.
---@param Mock table The mock, from require("mocks").
function Hashes.Install(Mock)
    Mock.joaat = Hashes.Joaat
    Mock.u32 = Hashes.U32
end

return Hashes
