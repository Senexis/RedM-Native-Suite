-- Integration tests for changing a native-hud HUD, run against the mock:
-- updates that merge, every setter form, unchanged updates writing nothing,
-- parts that share a place, the corner's lines and layout changes

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hud = require("support.hud")

-- A HUD with a timer, both scores and the second meter
local SAMPLE <const> = {
    layout = "timerScoresMeters",
    timer = { text = "LAP 1" },
    scores = { left = { value = 3, color = "COLOR_YELLOW" }, right = { value = 1 } },
    meters = { [2] = { value = 0.5, color = "COLOR_RED" } },
}

--- Starts native-hud and shows the sample HUD as hud-first.
---@param self table The test class's instance; gets mock and hud.
local function showSample(self)
    self.mock = Hud.Start()
    self.hud = Hud.Call(self.mock, "hud-first", function(api)
        return api.Show(SAMPLE)
    end)
    self.mock.ticks(10)
end

--- Calls a method of the HUD as hud-first.
---@param self table The test class's instance.
---@param method string
---@param ... any Its arguments.
---@return any ... What it returns.
local function callHud(self, method, ...)
    local arguments = table.pack(...)
    return Hud.Call(self.mock, "hud-first", function()
        return self.hud[method](self.hud, table.unpack(arguments, 1, arguments.n))
    end)
end

TestHudUpdate = {}

function TestHudUpdate:setUp()
    showSample(self)
end

function TestHudUpdate:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudUpdate.CallHud = callHud

function TestHudUpdate:test_SetScore_changes_score()
    self:CallHud("SetScore", "left", 4)

    lu.assertEquals(Hud.Field(self.mock, "score.leftScore"), "4")
end

function TestHudUpdate:test_SetScore_keeps_score_color()
    self:CallHud("SetScore", "left", 4)

    lu.assertEquals(Hud.Field(self.mock, "score.leftScoreColor"), Hud.HashOf(self.mock, "COLOR_YELLOW"))
end

function TestHudUpdate:test_Update_hides_side_set_to_false()
    self:CallHud("Update", { scores = { right = false } })

    lu.assertFalse(Hud.Field(self.mock, "score.rightScoreVisible"))
end

function TestHudUpdate:test_Update_keeps_other_side_when_one_is_hidden()
    self:CallHud("Update", { scores = { right = false } })

    lu.assertTrue(Hud.Field(self.mock, "score.leftScoreVisible"))
end

function TestHudUpdate:test_SetMeter_merges_key()
    self:CallHud("SetMeter", 2, { thirds = true })

    lu.assertTrue(Hud.Field(self.mock, "meter1.meterThirdsVisible"))
end

function TestHudUpdate:test_SetMeter_keeps_other_keys()
    self:CallHud("SetMeter", 2, { thirds = true })

    lu.assertEquals(Hud.Field(self.mock, "meter1.meterValue"), 0.5)
end

function TestHudUpdate:test_SetMeter_shows_game_cross_when_overlay_is_true()
    self:CallHud("SetMeter", 2, { overlay = true })

    lu.assertTrue(Hud.Field(self.mock, "meter1.overlayVisible"))
    lu.assertEquals(Hud.Field(self.mock, "meter1.overlayTxn"), "SCORETIMER_GENERIC_CROSS")
end

function TestHudUpdate:test_SetMeter_colors_cross_as_meter()
    self:CallHud("SetMeter", 2, { overlay = true })

    lu.assertEquals(Hud.Field(self.mock, "meter1.overlayColor"), Hud.HashOf(self.mock, "COLOR_RED"))
end

function TestHudUpdate:test_SetMeter_clears_key_set_to_false()
    self:CallHud("SetMeter", 2, { overlay = true })

    self:CallHud("SetMeter", 2, { overlay = false })

    lu.assertFalse(Hud.Field(self.mock, "meter1.overlayVisible"))
end

function TestHudUpdate:test_SetMeter_writes_enabled_0_when_dimmed()
    self:CallHud("SetMeter", 2, { dimmed = true })

    lu.assertEquals(Hud.Field(self.mock, "meter1.enabled"), 0)
end

function TestHudUpdate:test_SetMeter_hides_meter_set_to_false()
    self:CallHud("SetMeter", 2, false)

    lu.assertFalse(Hud.Field(self.mock, "meter1.visible"))
end

function TestHudUpdate:test_Update_writes_nothing_when_nothing_changes()
    self:CallHud("SetScore", "left", 4)
    local writes = self.mock.writes

    self:CallHud("SetScore", "left", 4)
    self:CallHud("Update", {})

    lu.assertEquals(self.mock.writes, writes)
end

function TestHudUpdate:test_SetMeter_warns_when_index_is_past_layout_count()
    local from = #self.mock.log

    self:CallHud("SetMeter", 9, { value = 1 })

    lu.assertTrue(Hud.HasLogged(self.mock, from, "no such index"))
end

function TestHudUpdate:test_Update_warns_when_layout_lacks_part()
    local from = #self.mock.log

    self:CallHud("Update", { tug = { left = { value = 1 } } })

    lu.assertTrue(Hud.HasLogged(self.mock, from, "no such part"))
end

function TestHudUpdate:test_Update_warns_when_key_is_unknown()
    local from = #self.mock.log

    self:CallHud("Update", { colour = true })

    lu.assertTrue(Hud.HasLogged(self.mock, from, "doesn't take"))
end

function TestHudUpdate:test_Set_sets_part_by_key_and_value()
    self:CallHud("Set", "scores", { left = { value = 7 } })

    lu.assertEquals(Hud.Field(self.mock, "score.leftScore"), "7")
end

function TestHudUpdate:test_Set_sets_every_part_of_table()
    self:CallHud("Set", { scores = { left = { value = 8 } }, meters = { [2] = { value = 0.25 } } })

    lu.assertEquals(Hud.Field(self.mock, "score.leftScore"), "8")
    lu.assertEquals(Hud.Field(self.mock, "meter1.meterValue"), 0.25)
end

function TestHudUpdate:test_SetPart_sets_part()
    self:CallHud("SetScores", { left = { value = 9 } })

    lu.assertEquals(Hud.Field(self.mock, "score.leftScore"), "9")
end

function TestHudUpdate:test_GetPart_reads_part_back()
    self:CallHud("SetScores", { left = { value = 9 } })

    lu.assertEquals(self:CallHud("GetScores").left.value, 9)
end

function TestHudUpdate:test_Get_reads_meters_by_index()
    lu.assertEquals(self:CallHud("Get", "meters")[2].value, 0.5)
end

function TestHudUpdate:test_GetLayout_reads_layout_name()
    lu.assertEquals(self:CallHud("GetLayout"), "timerScoresMeters")
end

TestHudSharedPlaces = {}

function TestHudSharedPlaces:setUp()
    showSample(self)
end

function TestHudSharedPlaces:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudSharedPlaces.CallHud = callHud

--- Lists the string fields written while body runs.
---@param body function
---@return string written The writes, in order, joined by spaces.
function TestHudSharedPlaces:WrittenBy(body)
    local from = #self.mock.stringWrites
    body()
    return table.concat(self.mock.stringWrites, " ", from + 1)
end

function TestHudSharedPlaces:test_SetMessage_shows_message()
    self:CallHud("SetTimer", { text = "2:00" })

    self:CallHud("SetMessage", "Overtime")

    lu.assertEquals(Hud.Field(self.mock, "timerMessageString"), "Overtime")
end

function TestHudSharedPlaces:test_SetMessage_empties_timer_while_message_shows()
    self:CallHud("SetTimer", { text = "2:00" })

    self:CallHud("SetMessage", "Overtime")

    lu.assertEquals(Hud.Field(self.mock, "timerString"), "")
end

function TestHudSharedPlaces:test_SetMessage_empties_message_when_nil()
    self:CallHud("SetMessage", "Overtime")

    self:CallHud("SetMessage", nil)

    lu.assertEquals(Hud.Field(self.mock, "timerMessageString"), "")
end

function TestHudSharedPlaces:test_SetMessage_shows_timer_again_when_message_clears()
    self:CallHud("SetTimer", { text = "2:00" })
    self:CallHud("SetMessage", "Overtime")

    self:CallHud("SetMessage", nil)

    lu.assertEquals(Hud.Field(self.mock, "timerString"), "2:00")
end

function TestHudSharedPlaces:test_SetTimer_writes_message_empty_first_though_it_is_empty()
    local written = self:WrittenBy(function()
        self:CallHud("SetTimer", { text = "2:30" })
    end)

    lu.assertEquals(written, "timerMessageString= timerString=2:30")
end

function TestHudSharedPlaces:test_SetMessage_writes_timer_empty_first()
    local written = self:WrittenBy(function()
        self:CallHud("SetMessage", "Overtime")
    end)

    lu.assertStrContains(written, "timerString= timerMessageString=Overtime")
end

function TestHudSharedPlaces:test_SetMessage_writes_timer_empty_again_when_message_changes()
    self:CallHud("SetMessage", "Overtime")

    local written = self:WrittenBy(function()
        self:CallHud("SetMessage", "Sudden Death")
    end)

    lu.assertEquals(written, "timerString= timerMessageString=Sudden Death")
end

function TestHudSharedPlaces:test_SetMeter_shows_icon_when_meter_has_icon_and_text()
    self:CallHud("SetMeter", 3, { icon = { "blips_mp", "blip_mp_base" }, text = "42" })

    lu.assertEquals(Hud.Field(self.mock, "meter2.txn"), "blip_mp_base")
end

function TestHudSharedPlaces:test_SetMeter_empties_text_when_meter_has_icon()
    self:CallHud("SetMeter", 3, { icon = { "blips_mp", "blip_mp_base" }, text = "42" })

    lu.assertEquals(Hud.Field(self.mock, "meter2.text"), "")
end

function TestHudSharedPlaces:test_SetMeter_shows_text_once_icon_goes()
    self:CallHud("SetMeter", 3, { icon = { "blips_mp", "blip_mp_base" }, text = "42" })

    self:CallHud("SetMeter", 3, { icon = false })

    lu.assertEquals(Hud.Field(self.mock, "meter2.text"), "42")
end

TestHudCorner = {}

function TestHudCorner:setUp()
    showSample(self)
    self:CallHud("Update", {
        corner = { { label = "Arthur", value = 3 }, { label = "Opponent", value = 1 } },
    })
end

function TestHudCorner:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudCorner.CallHud = callHud

function TestHudCorner:test_Update_shows_first_line()
    lu.assertEquals({
        Hud.Corner(self.mock, "rawLabel0"),
        Hud.Corner(self.mock, "rawValue0"),
    }, {
        "Arthur",
        "3",
    })
end

function TestHudCorner:test_Update_shows_second_line()
    lu.assertEquals({
        Hud.Corner(self.mock, "rawLabel1"),
        Hud.Corner(self.mock, "rawValue1"),
    }, {
        "Opponent",
        "1",
    })
end

function TestHudCorner:test_SetCorner_changes_value()
    self:CallHud("SetCorner", 1, { value = 4 })

    lu.assertEquals(Hud.Corner(self.mock, "rawValue0"), "4")
end

function TestHudCorner:test_SetCorner_keeps_label()
    self:CallHud("SetCorner", 1, { value = 4 })

    lu.assertEquals(Hud.Corner(self.mock, "rawLabel0"), "Arthur")
end

function TestHudCorner:test_SetCorner_shows_game_text_as_its_text()
    Hud.Call(self.mock, "hud-first", function(api)
        self.hud:SetCorner(2, { label = api.GetGameText("IB_PRICE"), value = 1 })
    end)

    lu.assertEquals(Hud.Corner(self.mock, "rawLabel1"), "Price")
end

function TestHudCorner:test_SetCorner_empties_line_set_to_false()
    self:CallHud("SetCorner", 2, false)

    lu.assertEquals({
        Hud.Corner(self.mock, "rawLabel1"),
        Hud.Corner(self.mock, "rawValue1"),
    }, {
        "",
        "",
    })
end

function TestHudCorner:test_SetCorner_warns_when_line_is_third()
    local from = #self.mock.log

    self:CallHud("SetCorner", 3, { label = "Third" })

    lu.assertTrue(Hud.HasLogged(self.mock, from, "no such index"))
end

function TestHudCorner:test_Update_empties_every_line_when_corner_is_false()
    self:CallHud("Update", { corner = false })

    lu.assertEquals(Hud.Corner(self.mock, "rawLabel0"), "")
end

TestHudLayoutChange = {}

function TestHudLayoutChange:setUp()
    showSample(self)
    self:CallHud("SetMeter", 5, { value = 1 })
    self:CallHud("SetLayout", "timerOneMeter", { meters = { [1] = { value = 0.25 } } })
    self.mock.ticks(10)
end

function TestHudLayoutChange:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudLayoutChange.CallHud = callHud

function TestHudLayoutChange:test_SetLayout_enters_new_entry_point()
    lu.assertEquals(Hud.GetEntered(self.mock), Hud.HashOf(self.mock, "cTimer_and_one_meter"))
end

function TestHudLayoutChange:test_SetLayout_exits_state_machine_first()
    lu.assertTrue(self.mock.machineExits >= 1)
end

function TestHudLayoutChange:test_SetLayout_takes_parts_at_same_time()
    lu.assertEquals(Hud.Field(self.mock, "meter0.meterValue"), 0.25)
end

function TestHudLayoutChange:test_SetLayout_keeps_timer()
    lu.assertEquals(Hud.Field(self.mock, "timerString"), "LAP 1")
end

function TestHudLayoutChange:test_SetLayout_drops_meters_past_smaller_layout_count()
    self:CallHud("SetLayout", "timerScoresMeters")
    self.mock.ticks(10)

    lu.assertFalse(Hud.Field(self.mock, "meter4.visible"))
end

TestHudWithoutLayout = {}

function TestHudWithoutLayout:setUp()
    self.mock = Hud.Start()
    self.hud = Hud.Call(self.mock, "hud-first", function(api)
        return api.Show({ corner = { { label = "You", value = 0 } } })
    end)
    self.mock.ticks(10)
end

function TestHudWithoutLayout:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudWithoutLayout.CallHud = callHud

--- Gives the HUD a layout, then runs frames.
---@param layout string|false
function TestHudWithoutLayout:SetLayout(layout)
    self:CallHud("SetLayout", layout)
    self.mock.ticks(10)
end

function TestHudWithoutLayout:test_Show_returns_hud()
    lu.assertNotNil(self.hud)
end

function TestHudWithoutLayout:test_Show_leaves_flow()
    lu.assertFalse(Hud.HasMachine(self.mock))
end

function TestHudWithoutLayout:test_Show_enables_hud_context()
    lu.assertTrue(Hud.IsContextOn(self.mock, "HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD"))
end

function TestHudWithoutLayout:test_Show_hides_central_block()
    lu.assertFalse(Hud.Field(self.mock, "isVisible"))
end

function TestHudWithoutLayout:test_Show_shows_corner()
    lu.assertEquals(Hud.Corner(self.mock, "rawLabel0"), "You")
end

function TestHudWithoutLayout:test_Update_warns_about_timer()
    local from = #self.mock.log

    self:CallHud("Update", { timer = { text = "1:00" } })

    lu.assertTrue(Hud.HasLogged(self.mock, from, "no such part"))
end

function TestHudWithoutLayout:test_SetLayout_gives_hud_a_layout()
    self:SetLayout("timer")

    lu.assertEquals(Hud.GetEntered(self.mock), Hud.HashOf(self.mock, "cTimer"))
end

function TestHudWithoutLayout:test_SetLayout_keeps_corner_when_layout_is_added()
    self:SetLayout("timer")

    lu.assertEquals(Hud.Corner(self.mock, "rawLabel0"), "You")
end

function TestHudWithoutLayout:test_SetLayout_keeps_hud_context_when_layout_is_added()
    self:SetLayout("timer")

    lu.assertTrue(Hud.IsContextOn(self.mock, "HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD"))
end

function TestHudWithoutLayout:test_SetLayout_false_leaves_flow()
    self:SetLayout("timer")

    self:SetLayout(false)

    lu.assertFalse(Hud.HasMachine(self.mock))
end

function TestHudWithoutLayout:test_SetLayout_false_keeps_hud_context_for_corner()
    self:SetLayout("timer")

    self:SetLayout(false)

    lu.assertTrue(Hud.IsContextOn(self.mock, "HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD"))
end

function TestHudWithoutLayout:test_SetLayout_false_hides_central_block()
    self:SetLayout("timer")

    self:SetLayout(false)

    lu.assertFalse(Hud.Field(self.mock, "isVisible"))
end

function TestHudWithoutLayout:test_Hide_disables_hud_context()
    self:CallHud("Hide")
    self.mock.ticks(10)

    lu.assertFalse(Hud.IsContextOn(self.mock, "HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD"))
end

function TestHudWithoutLayout:test_Hide_empties_corner()
    self:CallHud("Hide")
    self.mock.ticks(10)

    lu.assertEquals(Hud.Corner(self.mock, "rawLabel0"), "")
end

TestHudUnknownLayout = {}

function TestHudUnknownLayout:setUp()
    self.mock = Hud.Start()
end

function TestHudUnknownLayout:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestHudUnknownLayout:test_Show_returns_nil_when_layout_is_unknown()
    local hud = Hud.Call(self.mock, "hud-first", function(api)
        return api.Show({ layout = "noSuchLayout" })
    end)

    lu.assertNil(hud)
end

function TestHudUnknownLayout:test_Show_warns_when_layout_is_unknown()
    Hud.Call(self.mock, "hud-first", function(api)
        api.Show({ layout = "noSuchLayout" })
    end)

    lu.assertTrue(Hud.HasLogged(self.mock, 0, "no known layout"))
end

os.exit(lu.LuaUnit.run())
