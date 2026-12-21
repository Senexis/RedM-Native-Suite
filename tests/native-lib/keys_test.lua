-- Integration tests for native-lib's Keys in a resource, run against the
-- mock: the kinds a key takes, and definitions keeping the keys they take

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

-- A definition with a good key, a wrong kind, false and an unknown key
local DEFINITION <const> = { label = "Rope", count = "two", order = false, nope = true }

-- The kinds of the keys it takes
local KINDS <const> = { label = "text", count = { "number" }, order = "number" }

TestLibraryKeys = {}

function TestLibraryKeys:setUp()
    self.mock = Lib.Start()
end

function TestLibraryKeys:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes, with its Keys.
---@param body function Gets Keys and NativeLib.
---@return any ... What body returns.
function TestLibraryKeys:CallKeys(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.Keys, lib)
    end)
end

--- Checks the definition against the kinds.
---@return table checked
function TestLibraryKeys:Check()
    return self:CallKeys(function(Keys)
        return Keys.Check(DEFINITION, KINDS, { owner = "native-emotes", what = "An item" })
    end)
end

function TestLibraryKeys:test_IsKind_takes_number()
    local isNumber = self:CallKeys(function(Keys)
        return Keys.IsKind("number", 1)
    end)

    lu.assertTrue(isNumber)
end

function TestLibraryKeys:test_IsKind_refuses_nan_as_number()
    local isNumber = self:CallKeys(function(Keys)
        return Keys.IsKind("number", 0 / 0)
    end)

    lu.assertFalse(isNumber)
end

function TestLibraryKeys:test_IsKind_takes_image_as_list()
    local isImage = self:CallKeys(function(Keys)
        return Keys.IsKind("image", { "dict", "texture" })
    end)

    lu.assertTrue(isImage)
end

function TestLibraryKeys:test_IsKind_takes_image_as_keys()
    local isImage = self:CallKeys(function(Keys)
        return Keys.IsKind("image", { dict = "a", texture = "b" })
    end)

    lu.assertTrue(isImage)
end

function TestLibraryKeys:test_IsKind_takes_game_text_as_text()
    local isText = self:CallKeys(function(Keys, lib)
        return Keys.IsKind("text", lib.Text.GetGameText("IB_SELECT"))
    end)

    lu.assertTrue(isText)
end

function TestLibraryKeys:test_IsKind_takes_resource_own_kind()
    local isEven = self:CallKeys(function(Keys)
        return Keys.IsKind("even", 2, {
            even = function(value)
                return value % 2 == 0
            end,
        })
    end)

    lu.assertTrue(isEven)
end

function TestLibraryKeys:test_Check_keeps_key_of_right_kind()
    lu.assertEquals(self:Check().label, "Rope")
end

function TestLibraryKeys:test_Check_leaves_out_key_of_wrong_kind()
    lu.assertNil(self:Check().count)
end

function TestLibraryKeys:test_Check_keeps_false()
    lu.assertFalse(self:Check().order)
end

function TestLibraryKeys:test_Check_leaves_out_unknown_key()
    lu.assertNil(self:Check().nope)
end

os.exit(lu.LuaUnit.run())
