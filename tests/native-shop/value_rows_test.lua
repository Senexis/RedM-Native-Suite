-- Integration tests for native-shop's value rows, run against the mock:
-- toggles, ranges, input rows and their checks, an option's own details,
-- debounce, disabled value rows and bad value keys

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- The rows of the menu, by their 0-based index
local GOD_ROW <const> = 0
local SPEED_ROW <const> = 1
local NAME_ROW <const> = 2
local COUNT_ROW <const> = 3
local SPOT_ROW <const> = 4
local NICK_ROW <const> = 5
local SERVER_ROW <const> = 6
local SIZE_ROW <const> = 7
local SLOW_ROW <const> = 8
local LOCKED_ROW <const> = 9

TestShopValueRows = {}

function TestShopValueRows:setUp()
    self.mock = ShopTest.Start()
    local Mock = self.mock
    self.keyboard = ShopTest.InstallKeyboard(Mock)
    local changes = {}
    local validated = {}
    self.changes = changes
    self.validated = validated
    self.menu = ShopTest.Call(Mock, function(shop)
        local menu = shop.CreateMenu({
            id = "values",
            title = "Values",
            scene = "description",
            onChange = function(event)
                changes[#changes + 1] = {
                    id = event.item:Get("id"),
                    value = event.value,
                    previous = event.previous,
                    text = event.text,
                }
            end,
            items = {
                { id = "god", label = "God Mode", toggle = true, tooltip = "God tip" },
                {
                    id = "speed",
                    label = "Speed",
                    range = { min = 0.5, max = 2, step = 0.5, format = "{value}x" },
                    value = 1,
                },
                {
                    id = "name",
                    label = "Name",
                    input = { title = "Name", required = true, placeholder = "None" },
                },
                {
                    id = "count",
                    label = "Count",
                    input = { min = 1, max = 10 },
                    validate = "integer",
                },
                { id = "spot", label = "Spot", input = {}, validate = "coords" },
                {
                    id = "nick",
                    label = "Nick",
                    input = {},
                    validate = function(event)
                        validated[#validated + 1] = event.value
                        if event.value == "bad" then return false, "Not allowed" end
                    end,
                },
                {
                    id = "server",
                    label = "Server",
                    input = {},
                    validate = function(event)
                        Mock.globals.Wait(100)
                        return event.value ~= "no", "Server says no"
                    end,
                },
                {
                    id = "size",
                    label = "Size",
                    description = "Row text",
                    tooltip = "Row tip",
                    options = {
                        {
                            label = "Small",
                            description = "Small text",
                            tooltip = "Small tip",
                            prompts = { select = "Buy" },
                        },
                        "Large",
                    },
                    onSelect = function() end,
                },
                { id = "slow", label = "Slow", range = { min = 0, max = 10 }, debounce = 200 },
                {
                    id = "locked",
                    label = "Locked",
                    toggle = { on = "Shown", off = "Hidden" },
                    value = true,
                    enabled = false,
                },
            },
        })
        menu:Open({ focus = "god" })
        return menu
    end)
    ShopTest.Settle(Mock)
end

function TestShopValueRows:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Focuses a row, then lets the screen follow.
---@param index integer
function TestShopValueRows:Focus(index)
    self.mock.player.focus(index)
    ShopTest.Settle(self.mock)
end

--- Steps the focused row, then runs frames.
---@param delta integer
---@param frames integer? 6 when nil.
function TestShopValueRows:Adjust(delta, frames)
    self.mock.player.adjust(delta)
    ShopTest.Settle(self.mock, frames)
end

--- Types a text into the focused row's keyboard.
---@param text string
---@param frames integer? 10 when nil.
function TestShopValueRows:Type(text, frames)
    ShopTest.Type(self.mock, self.keyboard, text, "select", frames)
end

--- Gets a row's value.
---@param id string
---@return any
function TestShopValueRows:GetValue(id)
    local menu = self.menu
    return ShopTest.Call(self.mock, function()
        return menu:GetItem(id):Get("value")
    end)
end

--- Gets the last change event's fields.
---@return table? change { id, value, previous, text }
function TestShopValueRows:GetLastChange()
    return self.changes[#self.changes]
end

--- Checks whether the server row is busy.
---@return boolean
function TestShopValueRows:IsServerRowBusy()
    local menu = self.menu
    return ShopTest.Call(self.mock, function()
        return menu:GetItem("server"):IsBusy()
    end)
end

function TestShopValueRows:test_toggle_starts_off_with_Select_saying_Enable()
    lu.assertEquals(ShopTest.GetStepperText(self.mock, GOD_ROW), "Off")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Enable")
end

function TestShopValueRows:test_Select_turns_toggle_on_and_says_Disable()
    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, GOD_ROW), "On")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Disable")
end

function TestShopValueRows:test_toggle_onChange_gets_value_and_previous()
    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    lu.assertEquals({ self.changes[1].value, self.changes[1].previous }, { true, false })
end

function TestShopValueRows:test_right_flips_toggle_back_and_item_value_follows()
    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    self:Adjust(1)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, GOD_ROW), "Off")
    lu.assertFalse(self:GetValue("god"))
end

function TestShopValueRows:test_range_shows_value_in_its_format()
    self:Focus(SPEED_ROW)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, SPEED_ROW), "1.0x")
end

function TestShopValueRows:test_range_steps_by_its_step()
    self:Focus(SPEED_ROW)

    self:Adjust(1)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, SPEED_ROW), "1.5x")
end

function TestShopValueRows:test_range_stops_at_max()
    self:Focus(SPEED_ROW)

    self:Adjust(1)
    self:Adjust(1)
    self:Adjust(1)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, SPEED_ROW), "2.0x")
end

function TestShopValueRows:test_range_onChange_gets_number_and_text()
    self:Focus(SPEED_ROW)

    self:Adjust(1)
    self:Adjust(1)

    local change = self:GetLastChange()
    lu.assertEquals({ change.value, change.text }, { 2, "2.0x" })
end

function TestShopValueRows:test_empty_input_shows_placeholder_and_Select_says_Edit()
    self:Focus(NAME_ROW)

    lu.assertEquals(self.mock.player.row(NAME_ROW).rightRawText, "None")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Edit")
end

function TestShopValueRows:test_required_input_refuses_nothing_with_error_sound()
    self:Focus(NAME_ROW)

    self:Type("   ")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Enter a value.")
    lu.assertEquals(ShopTest.GetLastSound(self.mock), ShopTest.ERROR_SOUND)
end

function TestShopValueRows:test_input_shows_typed_text_trimmed_and_onChange_gets_it()
    self:Focus(NAME_ROW)

    self:Type(" Arthur ")

    lu.assertEquals(self.mock.player.row(NAME_ROW).rightRawText, "Arthur")
    lu.assertEquals(self:GetLastChange().value, "Arthur")
end

function TestShopValueRows:test_integer_refuses_fraction()
    self:Focus(COUNT_ROW)

    self:Type("2.5")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Enter a whole number.")
end

function TestShopValueRows:test_integer_refuses_number_out_of_bounds()
    self:Focus(COUNT_ROW)

    self:Type("12")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Enter a number from 1 to 10.")
end

function TestShopValueRows:test_integer_keeps_whole_number_as_number_and_shows_it()
    self:Focus(COUNT_ROW)

    self:Type("7")

    lu.assertEquals(self:GetLastChange().value, 7)
    lu.assertEquals(self.mock.player.row(COUNT_ROW).rightRawText, "7")
end

function TestShopValueRows:test_coords_refuses_two_numbers()
    self:Focus(SPOT_ROW)

    self:Type("1 2")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Enter coordinates as x, y, z.")
end

function TestShopValueRows:test_coords_hand_over_vector3_and_show_evenly()
    self:Focus(SPOT_ROW)

    self:Type("vector3(1.5, -2, 30)")

    local spot = self:GetLastChange().value
    lu.assertEquals({ spot.x, spot.y, spot.z }, { 1.5, -2, 30 })
    lu.assertEquals(self.mock.player.row(SPOT_ROW).rightRawText, "1.50, -2.00, 30.00")
end

function TestShopValueRows:test_validate_function_gets_text_and_its_reason_shows()
    self:Focus(NICK_ROW)

    self:Type("bad")

    lu.assertEquals(self.validated[1], "bad")
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Not allowed")
end

function TestShopValueRows:test_validate_function_returning_nothing_keeps_text()
    self:Focus(NICK_ROW)

    self:Type("good")

    lu.assertEquals(self.mock.player.row(NICK_ROW).rightRawText, "good")
end

function TestShopValueRows:test_row_is_busy_but_menu_not_while_validate_waits()
    self:Focus(SERVER_ROW)

    self:Type("no", 7)

    local menuBusy = ShopTest.Call(self.mock, function(shop)
        return shop.IsBusy()
    end)
    lu.assertTrue(self:IsServerRowBusy())
    lu.assertFalse(menuBusy)
end

function TestShopValueRows:test_validate_that_waits_refuses_and_row_is_no_longer_busy()
    self:Focus(SERVER_ROW)

    self:Type("no", 27)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Server says no")
    lu.assertFalse(self:IsServerRowBusy())
end

function TestShopValueRows:test_validate_that_waits_keeps_text()
    self:Focus(SERVER_ROW)

    self:Type("yes", 30)

    lu.assertEquals(self.mock.player.row(SERVER_ROW).rightRawText, "yes")
end

function TestShopValueRows:test_chosen_option_details_and_prompts_show_in_place_of_row()
    self:Focus(SIZE_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Small tip")
    lu.assertEquals(self.mock.text(self.mock.get(ShopTest.DESCRIPTION)), "Small text")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Buy")
end

function TestShopValueRows:test_option_without_details_shows_row_details_and_prompts()
    self:Focus(SIZE_ROW)

    self:Adjust(1)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Row tip")
    lu.assertEquals(self.mock.text(self.mock.get(ShopTest.DESCRIPTION)), "Row text")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Select")
end

function TestShopValueRows:test_debounce_runs_no_change_while_player_keeps_stepping()
    self:Focus(SLOW_ROW)
    local before = #self.changes

    self:Adjust(1, 2)
    self:Adjust(1, 2)
    self:Adjust(1, 2)

    lu.assertEquals(#self.changes, before)
end

function TestShopValueRows:test_debounce_runs_one_change_spanning_every_step()
    self:Focus(SLOW_ROW)
    local before = #self.changes

    self:Adjust(1, 2)
    self:Adjust(1, 2)
    self:Adjust(1, 22)

    local change = self:GetLastChange()
    lu.assertEquals(#self.changes, before + 1)
    lu.assertEquals({ change.value, change.previous }, { 3, 0 })
end

function TestShopValueRows:test_leaving_row_runs_held_change_at_once()
    self:Focus(SLOW_ROW)
    local before = #self.changes
    self:Adjust(1, 2)

    self:Focus(LOCKED_ROW)

    lu.assertEquals(#self.changes, before + 1)
end

function TestShopValueRows:test_toggle_shows_its_own_texts()
    self:Focus(LOCKED_ROW)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, LOCKED_ROW), "Shown")
end

function TestShopValueRows:test_disabled_value_row_grays_out_Adjust_and_keeps_value()
    self:Focus(LOCKED_ROW)

    self:Adjust(1)

    lu.assertFalse(ShopTest.IsPromptEnabled(self.mock, "adjust"))
    lu.assertEquals(ShopTest.GetStepperText(self.mock, LOCKED_ROW), "Shown")
end

function TestShopValueRows:test_before_change_handler_keeps_toggle_value()
    ShopTest.Call(self.mock, function(shop)
        shop.AddEventHandler("change", function(event)
            if event.item and event.item.id == "god" then return false end
        end, { phase = "before" })
    end)

    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, GOD_ROW), "Off")
end

function TestShopValueRows:test_removed_before_change_handler_lets_change_through()
    local stop = ShopTest.Call(self.mock, function(shop)
        return shop.AddEventHandler("change", function()
            return false
        end, { phase = "before" })
    end)
    ShopTest.Call(self.mock, function()
        stop()
    end)

    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, GOD_ROW), "On")
end

function TestShopValueRows:test_range_whose_max_is_below_min_warns()
    local menu = self.menu

    ShopTest.Call(self.mock, function()
        menu:GetItem("speed"):Update({ range = { min = 5, max = 1 } })
    end)
    ShopTest.Settle(self.mock)

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "Key 'range' has an invalid value"), 1)
end

function TestShopValueRows:test_unknown_check_warns()
    local menu = self.menu

    ShopTest.Call(self.mock, function()
        menu:GetItem("count"):Update({ validate = "email" })
    end)
    ShopTest.Settle(self.mock)

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "Key 'validate' has an invalid value"), 1)
end

os.exit(lu.LuaUnit.run())
