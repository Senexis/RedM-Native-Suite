-- DataView: byte buffers for natives that read or fill a struct, after
-- gottfriedleibniz's DataView (https://github.com/gottfriedleibniz). A view wraps
-- a string.blob: Set<Type> and Get<Type> write and read a value at a byte offset
-- (little-endian unless asked), and Buffer() gives the blob to pass to the native.
-- Every buffer a suite resource hands a native is made here

---@class DataView
---@field blob string The bytes.
---@field length integer How many bytes the view covers.
---@field offset integer Where the view starts in the blob, 1-based.
---@field canGrow boolean Whether writes past the end may grow the blob; false for
--- a subview.
local DataView = {
    BIG_ENDIAN = ">",
    LITTLE_ENDIAN = "<",

    -- Each type's string.pack code, and its size in bytes once known (-1 for a
    -- zero-terminated string)
    Types = {
        Int8 = { code = "i1" },
        Uint8 = { code = "I1" },
        Int16 = { code = "i2" },
        Uint16 = { code = "I2" },
        Int32 = { code = "i4" },
        Uint32 = { code = "I4" },
        Int64 = { code = "i8" },
        Uint64 = { code = "I8" },
        Float32 = { code = "f", size = 4 },
        Float64 = { code = "d", size = 8 },
        LuaInt = { code = "j" },
        UluaInt = { code = "J" },
        LuaNum = { code = "n" },
        String = { code = "z", size = -1 },
    },

    -- Types whose size each call gives: a string of that many bytes, or an integer of
    -- that many bytes
    FixedTypes = {
        String = { code = "c" },
        Int = { code = "i" },
        Uint = { code = "I" },
    },
}
DataView.__index = DataView
NativeLib.DataView = DataView

--- Makes a view over a new, zeroed buffer.
---@param length integer The size in bytes.
---@return DataView view
function DataView.ArrayBuffer(length)
    return setmetatable({
        blob = string.blob(length),
        length = length,
        offset = 1,
        canGrow = true,
    }, DataView)
end

--- Makes a view over bytes that already exist.
---@param blob string The bytes.
---@return DataView view
function DataView.Wrap(blob)
    return setmetatable({
        blob = blob,
        length = blob:len(),
        offset = 1,
        canGrow = true,
    }, DataView)
end

--- Gets the bytes to pass to a native.
---@return string blob
function DataView:Buffer()
    return self.blob
end

--- Gets how many bytes the view covers.
---@return integer length
function DataView:ByteLength()
    return self.length
end

--- Gets where the view starts in its bytes, 1-based.
---@return integer offset
function DataView:ByteOffset()
    return self.offset
end

--- Makes a view over part of this one's bytes. Writes to it may not grow the bytes.
---@param offset integer Where the subview starts, in bytes from this view's start.
---@param length integer? How many bytes it covers; this view's length when left
--- out.
---@return DataView view
function DataView:SubView(offset, length)
    return setmetatable({
        blob = self.blob,
        length = length or self.length,
        offset = 1 + offset,
        canGrow = false,
    }, DataView)
end

--- Gets the string.pack prefix for an endianness.
---@param bigEndian boolean? True for big-endian; little-endian otherwise.
---@return string prefix
local function getEndianPrefix(bigEndian)
    return bigEndian and DataView.BIG_ENDIAN or DataView.LITTLE_ENDIAN
end

--- Packs a value into the view's bytes. A subview only writes when that leaves its
--- bytes the same string as its parent's, so it can't grow them.
---@param view DataView
---@param position integer The 1-based position in the bytes.
---@param value any The value.
---@param code string The string.pack format, with the endianness prefix.
---@return boolean written
local function pack(view, position, value, code)
    local packed = view.blob:blob_pack(position, code, value)
    if not view.canGrow and packed ~= view.blob then return false end

    view.blob = packed
    view.length = packed:len()
    return true
end

for name, dataType in pairs(DataView.Types) do
    if not dataType.size then
        dataType.size = string.packsize(dataType.code)
    elseif dataType.size >= 0 and string.packsize(dataType.code) ~= dataType.size then
        error(("DataView: the pack size of %s (%d) does not match its size (%d)"):format(name, string.packsize(dataType.code), dataType.size))
    end

    --- Reads a value at a byte offset.
    ---@param offset integer? Bytes from the view's start; 0 when left out.
    ---@param bigEndian boolean? True to read big-endian.
    ---@return any value Nil for a negative offset.
    DataView["Get" .. name] = function(self, offset, bigEndian)
        offset = offset or 0
        if offset < 0 then return nil end

        return (self.blob:blob_unpack(self.offset + offset, getEndianPrefix(bigEndian) .. dataType.code))
    end

    --- Writes a value at a byte offset. Nil values and negative offsets write nothing.
    ---@param offset integer Bytes from the view's start.
    ---@param value any The value.
    ---@param bigEndian boolean? True to write big-endian.
    ---@return DataView view This view, for chaining.
    DataView["Set" .. name] = function(self, offset, value, bigEndian)
        if offset < 0 or value == nil then return self end

        local position = self.offset + offset
        local size = dataType.size < 0 and value:len() or dataType.size
        if not self.canGrow and position + size - 1 > self.length then
            error("DataView: the value does not fit in the view")
        end

        if not pack(self, position, value, getEndianPrefix(bigEndian) .. dataType.code) then
            error("DataView: a subview can't grow")
        end

        return self
    end
end

for name, dataType in pairs(DataView.FixedTypes) do
    dataType.size = -1

    --- Reads a value of a given size at a byte offset.
    ---@param offset integer Bytes from the view's start.
    ---@param size integer The value's size in bytes.
    ---@param bigEndian boolean? True to read big-endian.
    ---@return any value Nil when it is out of the view.
    DataView["GetFixed" .. name] = function(self, offset, size, bigEndian)
        if offset < 0 then return nil end

        local position = self.offset + offset
        if position + size - 1 > self.length then return nil end

        return (self.blob:blob_unpack(position, getEndianPrefix(bigEndian) .. dataType.code .. tostring(size)))
    end

    --- Writes a value of a given size at a byte offset. Nil values and negative offsets
    --- write nothing.
    ---@param offset integer Bytes from the view's start.
    ---@param size integer The value's size in bytes.
    ---@param value any The value.
    ---@param bigEndian boolean? True to write big-endian.
    ---@return DataView view This view, for chaining.
    DataView["SetFixed" .. name] = function(self, offset, size, value, bigEndian)
        if offset < 0 or value == nil then return self end

        local position = self.offset + offset
        if not self.canGrow and position + size - 1 > self.length then
            error("DataView: the value does not fit in the view")
        end

        if not pack(self, position, value, getEndianPrefix(bigEndian) .. dataType.code .. tostring(size)) then
            error("DataView: a subview can't grow")
        end

        return self
    end
end
