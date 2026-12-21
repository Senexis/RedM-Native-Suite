-- Unit tests of the mock's databinding tree: the array natives and the fields
-- added at the datastore's root, with the field paths each records for
-- --ui-paths

local lu = require("luaunit")
local Fixture = require("support.fixture")

-- The array natives: adding a hash or string array, inserting a hash or string,
-- and emptying an array
local ADD_HASH_ARRAY <const> = 0x52F5F08278EA5D75
local ADD_STRING_ARRAY <const> = 0x1B23E0627BDBFE85
local INSERT_HASH <const> = 0x7FC60C94C83C5CD7
local INSERT_STRING <const> = 0xC900CEC8A172375B
local CLEAR_ARRAY <const> = 0x3BF0767CF33FCC88

TestDatabindingArrays = {}

function TestDatabindingArrays:setUp()
    self.mock = Fixture.NewMock()
    self.mock.databinding.paths = {}
    self.container = self.mock.globals.DatabindingAddDataContainerFromPath("", "Lobby")
end

function TestDatabindingArrays:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls a native through Citizen.InvokeNative.
---@param hash integer The native's hash.
---@return any result
function TestDatabindingArrays:Invoke(hash, ...)
    return self.mock.globals.Citizen.InvokeNative(hash, ...)
end

function TestDatabindingArrays:test_hash_array_records_its_path()
    self:Invoke(ADD_HASH_ARRAY, self.container, "items")

    lu.assertEquals(self.mock.databinding.paths["ScriptDatastoreRoot.Lobby.items"], "hashArray")
end

function TestDatabindingArrays:test_string_array_records_its_path()
    self:Invoke(ADD_STRING_ARRAY, self.container, "names")

    lu.assertEquals(self.mock.databinding.paths["ScriptDatastoreRoot.Lobby.names"], "stringArray")
end

function TestDatabindingArrays:test_array_reads_by_path_with_its_kind()
    self:Invoke(ADD_STRING_ARRAY, self.container, "names")

    local array = self.mock.get("Lobby.names")

    lu.assertEquals(array.kind, "array")
    lu.assertEquals(array.arrayKind, "string")
end

function TestDatabindingArrays:test_adding_array_again_returns_same_array()
    local first = self:Invoke(ADD_HASH_ARRAY, self.container, "items")

    local second = self:Invoke(ADD_HASH_ARRAY, self.container, "items")

    lu.assertEquals(second, first)
end

function TestDatabindingArrays:test_array_handle_is_valid_entry()
    local handle = self:Invoke(ADD_HASH_ARRAY, self.container, "items")

    local valid = self.mock.globals.DatabindingIsEntryValid(handle)

    lu.assertEquals(valid, 1)
end

function TestDatabindingArrays:test_inserting_hashes_appends_them_in_order()
    local handle = self:Invoke(ADD_HASH_ARRAY, self.container, "items")

    self:Invoke(INSERT_HASH, handle, 11, -1)
    self:Invoke(INSERT_HASH, handle, 22, -1)

    lu.assertEquals(self.mock.get("Lobby.items").values, { 11, 22 })
end

function TestDatabindingArrays:test_inserting_strings_appends_them_in_order()
    local handle = self:Invoke(ADD_STRING_ARRAY, self.container, "names")

    self:Invoke(INSERT_STRING, handle, "Any", -1)
    self:Invoke(INSERT_STRING, handle, "Red", -1)

    lu.assertEquals(self.mock.get("Lobby.names").values, { "Any", "Red" })
end

function TestDatabindingArrays:test_clearing_array_empties_it()
    local handle = self:Invoke(ADD_HASH_ARRAY, self.container, "items")
    self:Invoke(INSERT_HASH, handle, 11, -1)

    self:Invoke(CLEAR_ARRAY, handle)

    lu.assertEquals(self.mock.get("Lobby.items").values, {})
end

function TestDatabindingArrays:test_inserting_into_container_raises_error()
    local container = self.container

    lu.assertErrorMsgContains("not an array", function()
        self:Invoke(INSERT_HASH, container, 11, -1)
    end)
end

TestDatabindingRootFields = {}

function TestDatabindingRootFields:setUp()
    self.mock = Fixture.NewMock()
    self.mock.databinding.paths = {}
end

function TestDatabindingRootFields:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestDatabindingRootFields:test_root_string_records_path_at_datastore_root()
    self.mock.globals.DatabindingAddDataStringFromPath("", "playerName", "Arthur")

    lu.assertEquals(self.mock.databinding.paths["ScriptDatastoreRoot.playerName"], "string")
end

function TestDatabindingRootFields:test_root_string_reads_by_root_fields_path()
    self.mock.globals.DatabindingAddDataStringFromPath("", "playerName", "Arthur")

    lu.assertEquals(self.mock.get("@root.playerName"), "Arthur")
end

TestDatabindingListItems = {}

function TestDatabindingListItems:setUp()
    self.mock = Fixture.NewMock()
    self.mock.databinding.paths = {}
    local globals = self.mock.globals
    local shop = globals.DatabindingAddDataContainerFromPath("", "Shop")
    self.list = globals.DatabindingAddUiItemList(shop, "Swatches")
    self.item = globals.DatabindingAddDataContainer(globals.DatabindingAddDataContainer(shop, "Entries"), "swatch_1")
end

function TestDatabindingListItems:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestDatabindingListItems:test_inserting_item_kept_outside_list_records_list_item_path()
    self.mock.globals.DatabindingInsertUiItemToListFromContextStringAlias(self.list, -1, "SWATCH", self.item)

    lu.assertEquals(self.mock.databinding.paths["ScriptDatastoreRoot.Shop.Swatches[]"], "item")
end

function TestDatabindingListItems:test_inserting_row_by_path_records_list_item_path()
    self.mock.globals.DatabindingInsertUiItemToListFromPathStringAlias(self.list, 0, "SWATCH", "ScriptDatastoreRoot.Shop.Entries.swatch_1")

    lu.assertEquals(self.mock.databinding.paths["ScriptDatastoreRoot.Shop.Swatches[]"], "item")
end

function TestDatabindingListItems:test_inserting_row_by_path_without_root_prefix_raises()
    local insert = self.mock.globals.DatabindingInsertUiItemToListFromPathStringAlias

    lu.assertErrorMsgContains("ScriptDatastoreRoot prefix", insert, self.list, 0, "SWATCH", "Shop.Entries.swatch_1")
end

os.exit(lu.LuaUnit.run())
