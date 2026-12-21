-- Integration tests for native-hud's layouts, run against the mock: every
-- layout shows its parts and only those, enters its flow and HUD context, and
-- leaves them when hidden

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hud = require("support.hud")

--- Makes a definition that fills every part a layout has.
---@param layout table A layout from NativeHud.GetLayouts.
---@return table definition
local function fillLayout(layout)
    local meters = {}
    local avatars = {}
    for index = 1, layout.meters do
        meters[index] = {
            value = index / 10,
            icon = { "blips_mp", "blip_mp_base" },
            text = tostring(index),
        }
    end

    for index = 1, layout.avatars do
        avatars[index] = { icon = { "generic_textures", "TEMP_PEDSHOT" } }
    end

    local definition = { layout = layout.name, meters = meters, avatars = avatars }
    if layout.timer then
        definition.timer = { text = "1:00" }
        definition.message = "Message"
    end

    if layout.scores then
        definition.scores = { left = { value = 1 }, right = { value = 2 } }
    end

    if layout.tug then
        definition.tug = { left = { value = 30 }, right = { value = 70 } }
    end

    if layout.wrongWay then
        definition.wrongWay = true
    end

    return definition
end

TestHudLayouts = {}

function TestHudLayouts:setUp()
    self.mock = Hud.Start()
    self.layouts = Hud.Call(self.mock, "hud-first", function(api)
        return api.GetLayouts()
    end)
end

function TestHudLayouts:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Shows every layout with its parts filled, reads each, then hides it.
---@param read function Gets the layout and the HUD shown; returns what to keep.
---@param hidden function? Gets the layout once hidden; returns what to keep.
---@return table kept What read returned, by layout name.
---@return table keptHidden What hidden returned, by layout name.
function TestHudLayouts:ShowEach(read, hidden)
    local kept = {}
    local keptHidden = {}
    for _, layout in ipairs(self.layouts) do
        local hud = Hud.Call(self.mock, "hud-first", function(api)
            return api.Show(fillLayout(layout))
        end)
        self.mock.ticks(10)
        kept[layout.name] = read(layout, hud)

        Hud.Call(self.mock, "hud-first", function(api)
            api.Hide()
        end)
        self.mock.ticks(10)
        if hidden then
            keptHidden[layout.name] = hidden(layout)
        end
    end

    return kept, keptHidden
end

--- Makes a table of a value by layout name, for the layouts that pass a filter.
---@param value any The value, or a function of the layout that gives it.
---@param filter function? Gets the layout; every layout when nil.
---@return table
function TestHudLayouts:ByLayout(value, filter)
    local expected = {}
    for _, layout in ipairs(self.layouts) do
        if not filter or filter(layout) then
            if type(value) == "function" then
                expected[layout.name] = value(layout)
            else
                expected[layout.name] = value
            end
        end
    end

    return expected
end

function TestHudLayouts:test_GetLayouts_lists_every_entry_point()
    lu.assertEquals(#self.layouts, 16)
end

function TestHudLayouts:test_Show_returns_hud_for_each_layout()
    local shown = self:ShowEach(function(_, hud)
        return hud ~= nil
    end)

    lu.assertEquals(shown, self:ByLayout(true))
end

function TestHudLayouts:test_Show_enters_layout_entry_point()
    local entered = self:ShowEach(function()
        return Hud.GetEntered(self.mock)
    end)

    lu.assertEquals(
        entered,
        self:ByLayout(function(layout)
            return Hud.HashOf(self.mock, layout.entry)
        end)
    )
end

function TestHudLayouts:test_Show_creates_state_machine()
    local created = self:ShowEach(function()
        return Hud.HasMachine(self.mock)
    end)

    lu.assertEquals(created, self:ByLayout(true))
end

function TestHudLayouts:test_Show_enables_hud_context()
    local on = self:ShowEach(function()
        return Hud.IsContextOn(self.mock, "HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD")
    end)

    lu.assertEquals(on, self:ByLayout(true))
end

function TestHudLayouts:test_Show_makes_central_block_visible()
    local visible = self:ShowEach(function()
        return Hud.Field(self.mock, "isVisible")
    end)

    lu.assertEquals(visible, self:ByLayout(true))
end

function TestHudLayouts:test_Show_prints_no_warning_when_parts_fit_layout()
    self:ShowEach(function() end)

    Fixture.AssertNoWarnings(self.mock)
end

function TestHudLayouts:test_Show_shows_message_with_timer_empty_when_layout_has_timer()
    local lines = self:ShowEach(function(layout)
        if not layout.timer then return nil end
        return { Hud.Field(self.mock, "timerMessageString"), Hud.Field(self.mock, "timerString") }
    end)

    lu.assertEquals(
        lines,
        self:ByLayout({ "Message", "" }, function(layout)
            return layout.timer
        end)
    )
end

function TestHudLayouts:test_Show_shows_scores_when_layout_has_scores()
    local scores = self:ShowEach(function(layout)
        if not layout.scores then return nil end
        return {
            Hud.Field(self.mock, "score.leftScore"),
            Hud.Field(self.mock, "score.rightScoreVisible"),
            Hud.Field(self.mock, "score.leftScoreColor"),
        }
    end)

    lu.assertEquals(
        scores,
        self:ByLayout({ "1", true, Hud.HashOf(self.mock, "COLOR_BLUE") }, function(layout)
            return layout.scores
        end)
    )
end

function TestHudLayouts:test_Show_fills_tug_bar_when_layout_has_tug()
    local tug = self:ShowEach(function(layout)
        if not layout.tug then return nil end
        return {
            Hud.Field(self.mock, "fistingMeter.setRightMeter"),
            Hud.Field(self.mock, "fistingMeter.visible"),
            Hud.Field(self.mock, "fistingMeter.isVisible"),
        }
    end)

    lu.assertEquals(
        tug,
        self:ByLayout({ 70, true, true }, function(layout)
            return layout.tug
        end)
    )
end

function TestHudLayouts:test_Show_shows_wrong_way_when_layout_has_it()
    local wrongWay = self:ShowEach(function(layout)
        if not layout.wrongWay then return nil end
        return Hud.Field(self.mock, "wrongWay.isVisible")
    end)

    lu.assertEquals(
        wrongWay,
        self:ByLayout(true, function(layout)
            return layout.wrongWay
        end)
    )
end

function TestHudLayouts:test_Show_fills_each_meter_layout_has()
    local meters = self:ShowEach(function(layout)
        local read = {}
        for index = 1, layout.meters do
            local path = "meter" .. (index - 1)
            read[index] = {
                Hud.Field(self.mock, path .. ".visible"),
                Hud.Field(self.mock, path .. ".txn"),
                Hud.Field(self.mock, path .. ".meterValue"),
            }
        end
        return read
    end)

    lu.assertEquals(
        meters,
        self:ByLayout(function(layout)
            local expected = {}
            for index = 1, layout.meters do
                expected[index] = { true, "blip_mp_base", index / 10 }
            end
            return expected
        end)
    )
end

function TestHudLayouts:test_Show_shows_each_avatar_layout_has()
    local avatars = self:ShowEach(function(layout)
        local read = {}
        for index = 1, layout.avatars do
            read[index] = Hud.Field(self.mock, "dynamicIcon" .. (index - 1) .. ".visible")
        end
        return read
    end)

    lu.assertEquals(
        avatars,
        self:ByLayout(function(layout)
            local expected = {}
            for index = 1, layout.avatars do
                expected[index] = true
            end
            return expected
        end)
    )
end

function TestHudLayouts:test_Hide_hides_central_block()
    local _, visible = self:ShowEach(function() end, function()
        return Hud.Field(self.mock, "isVisible")
    end)

    lu.assertEquals(visible, self:ByLayout(false))
end

function TestHudLayouts:test_Hide_leaves_flow()
    local _, created = self:ShowEach(function() end, function()
        return Hud.HasMachine(self.mock)
    end)

    lu.assertEquals(created, self:ByLayout(false))
end

function TestHudLayouts:test_Hide_disables_hud_context()
    local _, on = self:ShowEach(function() end, function()
        return Hud.IsContextOn(self.mock, "HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD")
    end)

    lu.assertEquals(on, self:ByLayout(false))
end

os.exit(lu.LuaUnit.run())
