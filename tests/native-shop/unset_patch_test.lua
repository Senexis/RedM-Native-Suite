-- Integration tests for NativeShop.unset inside a merged detail, run against
-- the mock: it removes one key of a price or prompts patch, the rest applies,
-- and a bad value beside it still warns

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestUnsetInsideDetail = {}

function TestUnsetInsideDetail:setUp()
    self.mock = Shop.Start()
    self.menu = Shop.Call(self.mock, function(api)
        return api.CreateMenu({
            id = "un",
            title = "Unset",
            items = { { id = "a", label = "A", price = { cash = 1, text = "Was" } } },
        })
    end)
end

function TestUnsetInsideDetail:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Calls body as the consumer with the row "a" and NativeShop.
---@param body function Gets the row and NativeShop.
---@return any result What body returns.
function TestUnsetInsideDetail:WithRow(body)
    return Shop.Call(self.mock, function(api)
        return body(self.menu:GetItem("a"), api)
    end)
end

--- Checks whether a warning says a value is invalid.
---@return boolean
function TestUnsetInsideDetail:HasInvalidWarning()
    for _, line in ipairs(self.mock.log) do
        if (line:find("Warning") or line:find("Debug:")) and line:find("has an invalid value") then
            return true
        end
    end

    return false
end

function TestUnsetInsideDetail:test_unset_in_a_price_patch_is_not_rejected()
    self:WithRow(function(row, api)
        row:Update({ price = { cash = 2, text = api.unset } })
    end)

    lu.assertFalse(self:HasInvalidWarning())
end

function TestUnsetInsideDetail:test_unset_removes_its_key_and_the_rest_applies()
    local price = self:WithRow(function(row, api)
        row:Update({ price = { cash = 2, text = api.unset } })
        return row:GetPrice()
    end)

    lu.assertEquals(price.cash, 2)
    lu.assertNil(price.text)
end

function TestUnsetInsideDetail:test_bad_value_inside_a_detail_warns_and_is_ignored()
    self:WithRow(function(row)
        row:Update({ price = { cash = 2 } })
    end)

    local price = self:WithRow(function(row)
        row:Update({ price = { cash = "x" } })
        return row:GetPrice()
    end)

    lu.assertTrue(self:HasInvalidWarning())
    lu.assertEquals(price.cash, 2)
end

function TestUnsetInsideDetail:test_unset_in_defined_merged_and_set_prompts_is_allowed()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "un2",
            title = "Unset",
            items = { { id = "b", label = "B", prompts = { select = "Buy", info = api.unset } } },
        })
    end)
    self:WithRow(function(row, api)
        row:Update({ prompts = { select = "Buy", option = api.unset } })
        row:Set("prompts", { info = api.unset, select = "Take" })
    end)

    lu.assertFalse(self:HasInvalidWarning())
end

function TestUnsetInsideDetail:test_unset_prompt_is_gone_and_the_rest_apply()
    local prompts = self:WithRow(function(row, api)
        row:Update({ prompts = { select = "Buy", option = api.unset } })
        row:Set("prompts", { info = api.unset, select = "Take" })
        return row:Get("prompts")
    end)

    lu.assertEquals(prompts.select, "Take")
    lu.assertNil(prompts.info)
end

os.exit(lu.LuaUnit.run())
