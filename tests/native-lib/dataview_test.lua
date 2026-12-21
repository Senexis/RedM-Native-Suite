-- Integration tests for native-lib's DataView in a resource, run against the
-- mock: values written and read by byte offset, and the buffer natives take

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

TestLibraryDataView = {}

function TestLibraryDataView:setUp()
    self.mock = Lib.Start()
    self.view = Lib.Get(self.mock, "native-emotes").DataView.ArrayBuffer(32)
end

function TestLibraryDataView:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibraryDataView:test_GetInt32_reads_negative_int()
    self.view:SetInt32(0, -5)

    lu.assertEquals(self.view:GetInt32(0), -5)
end

function TestLibraryDataView:test_GetInt32_reads_largest_int()
    self.view:SetInt32(8, 0x7FFFFFFF)

    lu.assertEquals(self.view:GetInt32(8), 0x7FFFFFFF)
end

function TestLibraryDataView:test_GetFloat32_reads_float()
    self.view:SetFloat32(16, 1.5)

    lu.assertEquals(self.view:GetFloat32(16), 1.5)
end

function TestLibraryDataView:test_GetUint8_reads_byte()
    self.view:SetUint8(24, 200)

    lu.assertEquals(self.view:GetUint8(24), 200)
end

function TestLibraryDataView:test_GetUint32_reads_negative_int_as_unsigned()
    self.view:SetInt32(0, -5)

    lu.assertEquals(self.view:GetUint32(0), 0xFFFFFFFB)
end

function TestLibraryDataView:test_ByteLength_returns_size()
    lu.assertEquals(self.view:ByteLength(), 32)
end

function TestLibraryDataView:test_Buffer_returns_buffer_for_natives()
    lu.assertNotNil(self.view:Buffer())
end

os.exit(lu.LuaUnit.run())
