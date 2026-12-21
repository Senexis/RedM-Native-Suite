-- Integration tests for native-hud's score stack, run against the mock with
-- two consumers: its rows and their kinds, every setter form, adding, moving
-- and removing rows, visibility, unknown keys and ownership

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hud = require("support.hud")

-- The rows the stack starts with: one of each kind
local ROWS <const> = {
    { id = "score", text = "Posse", rightText = 12 },
    { kind = "time", text = "Lap", time = 65300 },
    { kind = "meter", text = "Stamina", value = 0.5, fillColor = "COLOR_YELLOW" },
}

-- The list entries of those rows, from the bottom one up
local ENTRIES <const> = "item_text_with_meter:row3_meter item_text_with_time:row2_time item_two_textfields:row1_texts"

TestHudStack = {}

function TestHudStack:setUp()
    self.mock = Hud.Start("hud-first", "hud-third")
    self.stack, self.rows = Hud.Call(self.mock, "hud-first", function(api)
        return api.ShowStack({ rows = ROWS })
    end)
end

function TestHudStack:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as hud-first, with the stack and its rows.
---@param body function Gets the stack, the rows and NativeHud.
---@return any ... What body returns.
function TestHudStack:CallStack(body)
    return Hud.Call(self.mock, "hud-first", function(api)
        return body(self.stack, self.rows, api)
    end)
end

--- Reads a field of a row's container.
---@param container string
---@param name string
---@return any
function TestHudStack:Read(container, name)
    return Hud.StackField(self.mock, container, name)
end

--- Adds a row on top as hud-first.
---@return table row
function TestHudStack:AddTop()
    return self:CallStack(function(stack)
        return stack:AddRow({ text = "Top", rightText = "1st" }, 1)
    end)
end

function TestHudStack:test_ShowStack_returns_stack_and_rows()
    lu.assertNotNil(self.stack)
    lu.assertEquals(#self.rows, 3)
end

function TestHudStack:test_ShowStack_shows_stack_with_rows()
    lu.assertTrue(self.mock.get(Hud.STACK .. ".isVisible"))
end

function TestHudStack:test_ShowStack_lists_rows_bottom_up_under_kind_templates()
    lu.assertEquals(Hud.StackEntries(self.mock), ENTRIES)
end

function TestHudStack:test_ShowStack_writes_texts_row_left_text()
    lu.assertEquals(self:Read("row1_texts", "leftTextfield"), "Posse")
end

function TestHudStack:test_ShowStack_writes_number_as_number()
    lu.assertEquals(self:Read("row1_texts", "rightTextfield"), "12")
end

function TestHudStack:test_ShowStack_writes_time_as_milliseconds()
    lu.assertEquals(self:Read("row2_time", "time"), 65300)
end

function TestHudStack:test_ShowStack_writes_meter_value()
    lu.assertEquals(self:Read("row3_meter", "value"), 0.5)
end

function TestHudStack:test_ShowStack_writes_meter_fill_color()
    lu.assertEquals(self:Read("row3_meter", "fillColor"), Hud.HashOf(self.mock, "COLOR_YELLOW"))
end

function TestHudStack:test_ShowStack_writes_white_track_by_default()
    lu.assertEquals(self:Read("row3_meter", "trackColor"), Hud.HashOf(self.mock, "COLOR_WHITE"))
end

function TestHudStack:test_ShowStack_writes_black_background_by_default()
    lu.assertEquals(self:Read("row1_texts", "backgroundColor"), Hud.HashOf(self.mock, "COLOR_BLACK"))
end

function TestHudStack:test_ShowStack_prints_nothing_when_keys_are_known()
    Fixture.AssertNoWarnings(self.mock)
end

function TestHudStack:test_SetKey_sets_key()
    self:CallStack(function(_, rows)
        rows[1]:SetRightText(13)
    end)

    lu.assertEquals(self:Read("row1_texts", "rightTextfield"), "13")
end

function TestHudStack:test_Set_sets_key_and_value()
    self:CallStack(function(_, rows)
        rows[1]:Set("text", "Team")
    end)

    lu.assertEquals(self:Read("row1_texts", "leftTextfield"), "Team")
end

function TestHudStack:test_Set_sets_table_with_time_as_whole_milliseconds()
    self:CallStack(function(_, rows)
        rows[2]:Set({ time = 66049.7 })
    end)

    lu.assertEquals(self:Read("row2_time", "time"), 66049)
end

function TestHudStack:test_Update_clamps_meter_value()
    self:CallStack(function(_, rows)
        rows[3]:Update({ value = 2 })
    end)

    lu.assertEquals(self:Read("row3_meter", "value"), 1.0)
end

function TestHudStack:test_Update_writes_background_color()
    self:CallStack(function(_, rows)
        rows[3]:Update({ backgroundColor = "COLOR_RED" })
    end)

    lu.assertEquals(self:Read("row3_meter", "backgroundColor"), Hud.HashOf(self.mock, "COLOR_RED"))
end

function TestHudStack:test_GetKey_reads_key()
    local rightText = self:CallStack(function(_, rows)
        rows[1]:SetRightText(13)
        return rows[1]:GetRightText()
    end)

    lu.assertEquals(rightText, 13)
end

function TestHudStack:test_SetKey_writes_nothing_when_value_is_held()
    self:CallStack(function(_, rows)
        rows[1]:SetRightText(13)
    end)
    local writes = self.mock.writes

    self:CallStack(function(_, rows)
        rows[1]:SetRightText(13)
    end)

    lu.assertEquals(self.mock.writes, writes)
end

function TestHudStack:test_SetKey_false_gives_game_default_back()
    self:CallStack(function(_, rows)
        rows[3]:SetFillColor(false)
    end)

    lu.assertEquals(self:Read("row3_meter", "fillColor"), Hud.HashOf(self.mock, "COLOR_RED"))
end

function TestHudStack:test_SetTime_leaves_out_string()
    self:CallStack(function(_, rows)
        rows[2]:SetTime("1:07.0")
    end)

    lu.assertEquals(self:Read("row2_time", "time"), 65300)
end

function TestHudStack:test_SetTime_reports_string()
    local from = #self.mock.log

    self:CallStack(function(_, rows)
        rows[2]:SetTime("1:07.0")
    end)

    lu.assertTrue(Hud.HasLogged(self.mock, from, "Warning") or Hud.HasLogged(self.mock, from, "Debug"))
end

function TestHudStack:test_AddRow_at_1_puts_row_on_top()
    self:AddTop()

    lu.assertEquals(Hud.StackEntries(self.mock), ENTRIES .. " item_two_textfields:row4_texts")
end

function TestHudStack:test_GetPosition_counts_from_top()
    local added = self:AddTop()

    lu.assertEquals(
        self:CallStack(function()
            return added:GetPosition()
        end),
        1
    )
end

function TestHudStack:test_GetRow_finds_row_by_id()
    self:AddTop()

    local position = self:CallStack(function(stack)
        return stack:GetRow("score"):GetPosition()
    end)

    lu.assertEquals(position, 2)
end

function TestHudStack:test_MoveTo_moves_row_to_bottom()
    local added = self:AddTop()

    self:CallStack(function()
        added:MoveTo(4)
    end)

    lu.assertEquals(Hud.StackEntries(self.mock), "item_two_textfields:row4_texts " .. ENTRIES)
end

function TestHudStack:test_Remove_takes_row_out()
    local added = self:AddTop()

    self:CallStack(function()
        added:Remove()
    end)

    lu.assertEquals(Hud.StackEntries(self.mock), ENTRIES)
end

function TestHudStack:test_Remove_removes_row_container()
    local added = self:AddTop()

    self:CallStack(function()
        added:Remove()
    end)

    lu.assertNil(self.mock.get(Hud.STACK .. ".row4_texts"))
end

function TestHudStack:test_Exists_returns_false_when_row_was_removed()
    local added = self:AddTop()

    local exists = self:CallStack(function()
        added:Remove()
        return added:Exists()
    end)

    lu.assertFalse(exists)
end

function TestHudStack:test_SetKind_changes_template()
    self:CallStack(function(_, rows)
        rows[2]:SetKind("meter")
    end)

    lu.assertEquals(Hud.StackEntries(self.mock), "item_text_with_meter:row3_meter item_text_with_meter:row2_meter item_two_textfields:row1_texts")
end

function TestHudStack:test_SetKind_removes_old_kind_container()
    self:CallStack(function(_, rows)
        rows[2]:SetKind("meter")
    end)

    lu.assertNil(self.mock.get(Hud.STACK .. ".row2_time"))
end

function TestHudStack:test_SetKind_keeps_row_keys()
    self:CallStack(function(_, rows)
        rows[2]:SetKind("meter")
    end)

    lu.assertEquals(self:Read("row2_meter", "text"), "Lap")
end

function TestHudStack:test_SetVisible_false_hides_stack()
    self:CallStack(function(stack)
        stack:SetVisible(false)
    end)

    lu.assertFalse(self.mock.get(Hud.STACK .. ".isVisible"))
end

function TestHudStack:test_SetVisible_false_keeps_rows()
    self:CallStack(function(stack)
        stack:SetVisible(false)
    end)

    lu.assertEquals(Hud.StackEntries(self.mock), ENTRIES)
end

function TestHudStack:test_Set_visible_true_shows_stack_again()
    self:CallStack(function(stack)
        stack:SetVisible(false)
        stack:Set("visible", true)
    end)

    lu.assertTrue(self.mock.get(Hud.STACK .. ".isVisible"))
end

function TestHudStack:test_Update_warns_when_row_key_is_unknown()
    local from = #self.mock.log

    self:CallStack(function(_, rows)
        rows[1]:Update({ colour = "COLOR_RED" })
    end)

    lu.assertTrue(Hud.HasLogged(self.mock, from, "colour"))
end

function TestHudStack:test_Update_warns_when_kind_does_not_exist()
    local from = #self.mock.log

    self:CallStack(function(_, rows)
        rows[1]:Update({ kind = "pickups" })
    end)

    lu.assertTrue(Hud.HasLogged(self.mock, from, "kind"))
end

function TestHudStack:test_SetRows_returns_new_rows()
    local rows = select(
        2,
        self:CallStack(function(stack)
            return stack:SetRows({ { text = "Only" } })
        end)
    )

    lu.assertEquals(#rows, 1)
end

function TestHudStack:test_SetRows_replaces_every_row()
    self:CallStack(function(stack)
        stack:SetRows({ { text = "Only" } })
    end)

    lu.assertEquals(Hud.StackEntries(self.mock), "item_two_textfields:row4_texts")
end

function TestHudStack:test_SetRows_hides_stack_when_empty()
    self:CallStack(function(stack)
        stack:SetRows({})
    end)

    lu.assertFalse(self.mock.get(Hud.STACK .. ".isVisible"))
end

function TestHudStack:test_Hide_of_hud_leaves_stack()
    self:CallStack(function(stack, _, api)
        stack:SetRows({ { text = "Stays" } })
        api.Show({ layout = "timerScores" })
        api.Hide()
    end)
    self.mock.ticks(10)

    lu.assertTrue(self.mock.get(Hud.STACK .. ".isVisible"))
end

TestHudStackOwnership = {}

function TestHudStackOwnership:setUp()
    self.mock = Hud.Start("hud-first", "hud-third")
    self.stack, self.rows = Hud.Call(self.mock, "hud-first", function(api)
        return api.ShowStack({ rows = ROWS })
    end)
    self.mock.run("hud-first", function()
        self.mock.resources["hud-first"].env.AddEventHandler("native-hud:stackReplaced", function(owner, by)
            self.replaced = { owner, by }
        end)
    end)
    self.other = Hud.Call(self.mock, "hud-third", function(api)
        return api.ShowStack({ rows = { { text = "Third" } } })
    end)
end

function TestHudStackOwnership:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestHudStackOwnership:test_tells_replaced_stack_owner_who_replaced_it()
    lu.assertEquals(self.replaced, { "hud-first", "hud-third" })
end

function TestHudStackOwnership:test_SetKey_returns_false_when_stack_was_replaced()
    local set = Hud.Call(self.mock, "hud-first", function()
        return self.rows[1]:SetText("Stale")
    end)

    lu.assertFalse(set)
end

function TestHudStackOwnership:test_HideStack_returns_false_when_stack_is_another_resource()
    local hidden = Hud.Call(self.mock, "hud-first", function(api)
        return api.HideStack()
    end)

    lu.assertFalse(hidden)
end

function TestHudStackOwnership:test_HideStack_leaves_other_resource_stack()
    Hud.Call(self.mock, "hud-first", function(api)
        api.HideStack()
    end)

    lu.assertTrue(Hud.Call(self.mock, "hud-third", function()
        return self.other:IsShown()
    end))
end

function TestHudStackOwnership:test_hides_stack_when_owner_stops()
    self.mock.stop("hud-third")
    self.mock.ticks(10)

    lu.assertFalse(self.mock.get(Hud.STACK .. ".isVisible"))
end

function TestHudStackOwnership:test_removes_rows_when_owner_stops()
    self.mock.stop("hud-third")
    self.mock.ticks(10)

    lu.assertEquals(Hud.StackEntries(self.mock), "")
end

os.exit(lu.LuaUnit.run())
