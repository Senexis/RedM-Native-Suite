-- Integration tests for native-shop's number badges on rows: the icon spot of
-- each style, clamping and its warnings, the row's own image, counts of the
-- menus rows open and the setters

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The rows of the badges menu, in order from 0
local ROW <const> = {
    text = 0,
    low = 1,
    high = 2,
    own = 3,
    stepper = 4,
    stable = 5,
    empty = 7,
    many = 8,
    set = 9,
}

TestShopNumberBadges = {}

function TestShopNumberBadges:setUp()
    local Mock = Shop.Start()
    self.menu = Shop.Call(Mock, function(api)
        api.SetDebug(true)
        api.CreateMenu({ id = "numbers_empty", title = "Empty", items = {} })
        local rows = {}
        for index = 1, 120 do
            rows[#rows + 1] = { label = "Row " .. index }
        end

        api.CreateMenu({ id = "numbers_many", title = "Many", items = rows })
        local menu = api.CreateMenu({
            id = "numbers",
            title = "Numbers",
            items = {
                { id = "text", label = "Text", number = 7 },
                { id = "low", label = "Low", number = 0 },
                { id = "high", label = "High", number = 100 },
                {
                    id = "own",
                    label = "Own",
                    number = 5,
                    icon = { "menu_textures", "menu_icon_tick" },
                },
                { id = "stepper", label = "Stepper", options = { "A", "B" }, number = 12 },
                { id = "stable", label = "Stable", style = "stable", number = 42 },
                { id = "hair", label = "Hair", style = "hair", number = 3 },
                { id = "empty", label = "Empty", opens = "numbers_empty", count = true },
                { id = "many", label = "Many", opens = "numbers_many", count = true },
                { id = "set", label = "Set" },
            },
        })
        menu:Open()
        return menu
    end)
    Mock.ticks(10)
    self.mock = Mock
end

function TestShopNumberBadges:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Checks whether a logged line contains a text.
---@param Mock table The mock.
---@param text string Found as plain text.
---@return boolean
local function hasLogText(Mock, text)
    for _, line in ipairs(Mock.log) do
        if line:find(text, 1, true) then return true end
    end

    return false
end

--- Checks whether a row's added icon is the texture of a name.
---@param Mock table The mock.
---@param index integer The row, from 0.
---@param name string
---@return boolean
local function isAddIcon(Mock, index, name)
    return Shop.IsHash(Mock, Mock.player.row(index).addIconTexture, name)
end

--- Calls a setter of the "set" row and runs frames.
---@param test table The test, with mock and menu.
---@param body function Gets the row.
local function changeSetRow(test, body)
    Shop.Call(test.mock, function()
        body(test.menu:GetItem("set"))
    end)
    test.mock.ticks(6)
end

function TestShopNumberBadges:test_Text_row_shows_badge_from_menu_numbers()
    local row = self.mock.player.row(ROW.text)

    lu.assertTrue(row.addIconVisible)
    lu.assertTrue(Shop.IsHash(self.mock, row.addIconTextureDict, "menu_numbers"))
    lu.assertTrue(isAddIcon(self.mock, ROW.text, "7"))
end

function TestShopNumberBadges:test_Zero_hides_badge_without_warning()
    lu.assertFalse(self.mock.player.row(ROW.low).addIconVisible)
    lu.assertFalse(hasLogText(self.mock, "Item: low"))
end

function TestShopNumberBadges:test_Above_99_shows_99_and_warns()
    lu.assertTrue(isAddIcon(self.mock, ROW.high, "99"))
    lu.assertTrue(hasLogText(self.mock, "so the row shows 99 instead"))
end

function TestShopNumberBadges:test_Own_icon_wins_with_debug_warning()
    lu.assertTrue(isAddIcon(self.mock, ROW.own, "menu_icon_tick"))
    lu.assertTrue(hasLogText(self.mock, "sets both number and icon"))
end

function TestShopNumberBadges:test_Stepper_row_shows_badge_as_its_icon()
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(ROW.stepper).iconTexture, "12"))
end

function TestShopNumberBadges:test_Stable_row_shows_badge_as_back_image()
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(ROW.stable).backTexture, "42"))
end

function TestShopNumberBadges:test_Style_without_badge_warns_in_debug_mode()
    lu.assertTrue(hasLogText(self.mock, "Style 'hair' does not show key 'number'"))
end

function TestShopNumberBadges:test_Count_of_empty_menu_shows_no_badge()
    lu.assertFalse(self.mock.player.row(ROW.empty).addIconVisible)
end

function TestShopNumberBadges:test_Count_above_99_shows_99_without_warning()
    lu.assertTrue(isAddIcon(self.mock, ROW.many, "99"))
    lu.assertFalse(hasLogText(self.mock, "Item: many"))
end

function TestShopNumberBadges:test_SetNumber_clamps_and_warns()
    self.mock.log = {}

    changeSetRow(self, function(item)
        item:SetNumber(250)
    end)

    lu.assertTrue(isAddIcon(self.mock, ROW.set, "99"))
    lu.assertTrue(hasLogText(self.mock, "so the row shows 99 instead"))
end

function TestShopNumberBadges:test_Set_number_changes_badge()
    changeSetRow(self, function(item)
        item:SetNumber(250)
    end)

    changeSetRow(self, function(item)
        item:Set("number", 4)
    end)

    lu.assertTrue(isAddIcon(self.mock, ROW.set, "4"))
end

function TestShopNumberBadges:test_SetNumber_below_zero_hides_badge_without_warning()
    changeSetRow(self, function(item)
        item:SetNumber(4)
    end)
    self.mock.log = {}

    changeSetRow(self, function(item)
        item:SetNumber(-3)
    end)

    lu.assertFalse(self.mock.player.row(ROW.set).addIconVisible)
    lu.assertFalse(hasLogText(self.mock, "Number: -3"))
end

function TestShopNumberBadges:test_Update_with_unset_hides_badge()
    changeSetRow(self, function(item)
        item:SetNumber(4)
    end)
    local unset = self.mock.resources[Shop.CONSUMER].env.NativeShop.unset

    changeSetRow(self, function(item)
        item:Update({ number = unset })
    end)

    lu.assertFalse(self.mock.player.row(ROW.set).addIconVisible)
end

function TestShopNumberBadges:test_SetDebug_false_and_Close_close_shop()
    Shop.Call(self.mock, function(api)
        api.SetDebug(false)
        api.Close()
    end)
    self.mock.ticks(10)

    lu.assertFalse(Shop.IsOpen(self.mock))
end

os.exit(lu.LuaUnit.run())
