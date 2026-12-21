-- Blobs: CfxLua's string buffers that natives write into, and the helpers the
-- native mocks fill the game's structs with

local Blobs = {}

--- Installs string.blob, and DataView and the struct helpers into the mock.
---@param Mock table The mock, from require("mocks").
function Blobs.Install(Mock)
    local Blob = {}

    Blob.__index = Blob

    --- Reads one little-endian value at a byte offset.
    ---@param offset integer 1-based.
    ---@param format string A string.unpack format, without the endianness prefix.
    ---@return any
    function Blob:blob_unpack(offset, format)
        return (string.unpack("<" .. format, self.bytes, offset))
    end

    --- Packs values little-endian at a byte offset, in place as CFX's blobs do, growing
    --- the blob when they go past its end.
    ---@param offset integer 1-based.
    ---@param format string A string.pack format, without the endianness prefix.
    ---@param ... any Values to pack.
    ---@return table blob The same blob.
    function Blob:blob_pack(offset, format, ...)
        local packed = string.pack("<" .. format, ...)
        local bytes = self.bytes
        if #bytes < offset - 1 then
            bytes = bytes .. string.rep("\0", offset - 1 - #bytes)
        end

        self.bytes = bytes:sub(1, offset - 1) .. packed .. bytes:sub(offset + #packed)
        return self
    end

    --- Gets the blob's length in bytes.
    ---@return integer
    function Blob:len()
        return #self.bytes
    end

    --- A blob of size zero bytes.
    ---@param size integer
    ---@return table
    string.blob = function(size)
        return setmetatable({ bytes = string.rep("\0", size) }, Blob)
    end

    -- native-lib's DataView, which the native mocks use to fill and read the code's
    -- buffers
    local dataViewEnv = setmetatable({ NativeLib = {} }, { __index = _G })
    assert(loadfile("resources/native-lib/shared/dataview.lua", "t", dataViewEnv))()
    Mock.DataView = dataViewEnv.NativeLib.DataView

    --- Converts to signed 32-bit, as the game's structs hold hashes.
    ---@param value integer
    ---@return integer
    local function i32(value)
        value = value & 0xFFFFFFFF
        if value >= 0x80000000 then
            value = value - 0x100000000
        end

        return value
    end

    Mock.i32 = i32

    --- Writes values into a buffer's 8-byte slots as the game fills its structs: each
    --- value in its slot's low 4 bytes and the high 4 bytes zeroed.
    ---@param buffer table The blob.
    ---@param offset integer The first slot's byte offset.
    ---@param values integer[] The values, one a slot.
    function Mock.fillSlots(buffer, offset, values)
        local view = Mock.DataView.Wrap(buffer)
        for index, value in ipairs(values) do
            local position = offset + (index - 1) * 8
            view:SetInt32(position, i32(value))
            view:SetInt32(position + 4, 0)
        end
    end
end

return Blobs
