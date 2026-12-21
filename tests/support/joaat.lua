-- A fake of CfxLua's joaat: Jenkins' one-at-a-time hash of the lowercased
-- text, returned signed as joaat returns it

local Joaat = {}

local MASK <const> = 0xFFFFFFFF

--- Hashes a string as CfxLua's joaat does.
---@param text string The text to hash.
---@return integer hash The signed 32-bit hash.
function Joaat.Hash(text)
    local hash = 0
    for _, byte in ipairs({ text:lower():byte(1, -1) }) do
        hash = (hash + byte) & MASK
        hash = (hash + (hash << 10)) & MASK
        hash = hash ~ (hash >> 6)
    end

    hash = (hash + (hash << 3)) & MASK
    hash = hash ~ (hash >> 11)
    hash = (hash + (hash << 15)) & MASK
    if hash >= 0x80000000 then
        hash = hash - 0x100000000
    end

    return hash
end

return Joaat
