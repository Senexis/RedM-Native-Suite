-- Integration tests for native-business's boards, run against the mock with two
-- consumer resources: the trader, stew pot and moonshine fields, merging bars,
-- clamping, refused keys, HUD contexts and ownership

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-business"
local API <const> = "resources/native-business/client/api.lua"

-- A trader board with every bar
local TRADER <const> = {
    business = "trader",
    materials = { value = 40, maximum = 100, preview = 55 },
    goods = { value = 10, maximum = 100, threshold = 25 },
}

-- A moonshine board with every bar
local MOONSHINE <const> = {
    business = "moonshine",
    mash = { value = 30, maximum = 50 },
    flavor = "wildCider",
    flavoring = { value = 120, maximum = 600 },
    bottles = { value = 12, maximum = 50, threshold = 50, low = true },
}

--- Starts native-lib, native-business in debug mode and the consumers "first"
--- and "second".
---@return table Mock
local function startBusiness()
    local Mock = Fixture.NewMock()
    Mock.convars.native_business_debug = "1"
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its NativeBusiness.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeBusiness.
---@return any ... What body returns.
local function callBusiness(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeBusiness", body)
end

--- Shows a board as a consumer.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param definition table The board's keys.
---@return table? board
local function show(Mock, resource, definition)
    return callBusiness(Mock, resource, function(api)
        return api.Show(definition)
    end)
end

--- Updates a board as "first".
---@param Mock table The mock.
---@param board table The board.
---@param changes table The keys to change.
---@return boolean ok
local function update(Mock, board, changes)
    return callBusiness(Mock, "first", function()
        return board:Update(changes)
    end)
end

--- Reads a trader board field.
---@param Mock table The mock.
---@param name string
---@return any
local function readTrader(Mock, name)
    return Mock.get("Trader_ProgressBars." .. name)
end

--- Reads a moonshine board field.
---@param Mock table The mock.
---@param name string
---@return any
local function readMoonshine(Mock, name)
    return Mock.get("Moonshine_ProgressBars." .. name)
end

--- Checks whether a HUD context is enabled.
---@param Mock table The mock.
---@param name string The context's name.
---@return boolean
local function isContextOn(Mock, name)
    return Mock.hudContexts[Mock.u32(Mock.joaat(name))] == true
end

TestBusinessTrader = {}

function TestBusinessTrader:setUp()
    self.mock = startBusiness()
    self.from = #self.mock.log
    self.board = show(self.mock, "first", TRADER)
end

function TestBusinessTrader:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestBusinessTrader:test_Show_returns_board()
    lu.assertNotNil(self.board)
end

function TestBusinessTrader:test_Show_enables_only_trader_context()
    lu.assertTrue(isContextOn(self.mock, "HUD_CTX_MP_TRADER"))
    lu.assertFalse(isContextOn(self.mock, "HUD_CTX_MP_MOONSHINE_BUSINESS"))
end

function TestBusinessTrader:test_Show_writes_materials_bar()
    lu.assertEquals(readTrader(self.mock, "TraderMaterialsValue"), 40)
    lu.assertEquals(readTrader(self.mock, "TraderMaterialsMaximum"), 100)
    lu.assertEquals(readTrader(self.mock, "TraderMaterialsDeltaValue"), 55)
    lu.assertEquals(readTrader(self.mock, "TraderMaterialsColorID"), 1)
end

function TestBusinessTrader:test_Show_writes_production_operational()
    lu.assertEquals(readTrader(self.mock, "ProductionOperational"), 1)
end

function TestBusinessTrader:test_Show_writes_goods_bar_with_cash_hidden()
    lu.assertEquals(readTrader(self.mock, "TraderGoodsValue"), 10)
    lu.assertEquals(readTrader(self.mock, "TraderGoodsThresholdValue"), 25)
    lu.assertEquals(readTrader(self.mock, "TraderGoodsColorID"), 1)
    lu.assertFalse(readTrader(self.mock, "TraderGoodsShowCash"))
end

function TestBusinessTrader:test_Show_prints_no_warning_when_board_is_valid()
    Fixture.AssertNoWarnings(self.mock, self.from)
end

function TestBusinessTrader:test_Update_merges_bar_keeping_keys_left_out()
    update(self.mock, self.board, { goods = { value = 30 } })

    lu.assertEquals(readTrader(self.mock, "TraderGoodsValue"), 30)
    lu.assertEquals(readTrader(self.mock, "TraderGoodsThresholdValue"), 25)
end

function TestBusinessTrader:test_Update_writes_only_field_that_changed()
    local writes = self.mock.writes

    update(self.mock, self.board, { goods = { value = 30 } })

    lu.assertEquals(self.mock.writes - writes, 1)
end

function TestBusinessTrader:test_Update_writes_nothing_when_nothing_changes()
    update(self.mock, self.board, { goods = { value = 30 } })
    local writes = self.mock.writes

    update(self.mock, self.board, { goods = { value = 30 } })

    lu.assertEquals(self.mock.writes, writes)
end

function TestBusinessTrader:test_Set_sets_key_when_given_key_and_value()
    callBusiness(self.mock, "first", function()
        return self.board:Set("goods", { value = 31 })
    end)

    lu.assertEquals(readTrader(self.mock, "TraderGoodsValue"), 31)
end

function TestBusinessTrader:test_Set_sets_keys_when_given_table()
    callBusiness(self.mock, "first", function()
        return self.board:Set({ goods = { value = 32 } })
    end)

    lu.assertEquals(readTrader(self.mock, "TraderGoodsValue"), 32)
end

function TestBusinessTrader:test_SetGoods_sets_goods()
    callBusiness(self.mock, "first", function()
        return self.board:SetGoods({ value = 30 })
    end)

    lu.assertEquals(readTrader(self.mock, "TraderGoodsValue"), 30)
end

function TestBusinessTrader:test_GetGoods_returns_bar_with_merged_keys()
    local goods = callBusiness(self.mock, "first", function()
        self.board:SetGoods({ value = 30 })
        return self.board:GetGoods()
    end)

    lu.assertEquals(goods.value, 30)
    lu.assertEquals(goods.threshold, 25)
end

function TestBusinessTrader:test_Get_returns_business()
    local business = callBusiness(self.mock, "first", function()
        return self.board:Get("business")
    end)

    lu.assertEquals(business, "trader")
end

function TestBusinessTrader:test_Update_halted_writes_production_zero()
    update(self.mock, self.board, { halted = true })

    lu.assertEquals(readTrader(self.mock, "ProductionOperational"), 0)
end

function TestBusinessTrader:test_Update_low_turns_bar_red()
    update(self.mock, self.board, { materials = { value = 0, low = true } })

    lu.assertEquals(readTrader(self.mock, "TraderMaterialsColorID"), 0)
end

function TestBusinessTrader:test_Update_clears_preview_when_preview_is_false()
    update(self.mock, self.board, { materials = { preview = false } })

    lu.assertEquals(readTrader(self.mock, "TraderMaterialsDeltaValue"), 0)
end

function TestBusinessTrader:test_SetBar_empties_bar_and_hides_threshold_when_false()
    callBusiness(self.mock, "first", function()
        return self.board:SetBar("goods", false)
    end)

    lu.assertEquals(readTrader(self.mock, "TraderGoodsValue"), 0)
    lu.assertEquals(readTrader(self.mock, "TraderGoodsThresholdValue"), 100)
end

function TestBusinessTrader:test_Update_clamps_value_to_maximum()
    update(self.mock, self.board, { materials = { value = 150.6, maximum = 120 } })

    lu.assertEquals(readTrader(self.mock, "TraderMaterialsValue"), 120)
end

function TestBusinessTrader:test_Update_clamps_negative_preview_to_zero()
    update(self.mock, self.board, { materials = { preview = -5 } })

    lu.assertEquals(readTrader(self.mock, "TraderMaterialsDeltaValue"), 0)
end

function TestBusinessTrader:test_Update_raises_zero_maximum_to_one_and_clamps_value()
    update(self.mock, self.board, { goods = { value = 2.4, maximum = 0 } })

    lu.assertEquals(readTrader(self.mock, "TraderGoodsMaximum"), 1)
    lu.assertEquals(readTrader(self.mock, "TraderGoodsValue"), 1)
end

function TestBusinessTrader:test_Update_warns_by_key_when_threshold_cant_show()
    callBusiness(self.mock, "first", function()
        return self.board:SetBar("goods", false)
    end)
    local from = #self.mock.log

    update(self.mock, self.board, { goods = { threshold = 75, preview = 10 } })

    local log = Fixture.GetLogSince(self.mock, from)
    lu.assertStrContains(log, "can't show")
    lu.assertNotStrContains(log, "TraderGoods")
    lu.assertEquals(readTrader(self.mock, "TraderGoodsThresholdValue"), 100)
end

function TestBusinessTrader:test_Update_warns_when_key_is_not_taken()
    local from = #self.mock.log

    update(self.mock, self.board, { flavor = "wildCider" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "doesn't take")
end

function TestBusinessTrader:test_Update_warns_when_bar_is_not_table()
    local from = #self.mock.log

    update(self.mock, self.board, { materials = 5 })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "must be a table")
end

TestBusinessStewPot = {}

function TestBusinessStewPot:setUp()
    self.mock = startBusiness()
    -- RedM has a text for the base line but none for the others
    local globals = self.mock.globals
    globals.AddTextEntry("STEW_POT_UI_BASE", "Game Stew")
    for _, key in ipairs({
        "STEW_POT_UI_LOW",
        "STEW_POT_UI_MED",
        "STEW_POT_UI_HIGH",
        "STEW_POT_UI_BEST",
        "STEW_POT_UI_DAILY",
    }) do
        globals.AddTextEntry(key, "")
    end

    self.trader = show(self.mock, "first", TRADER)
    self.stew = show(self.mock, "first", {
        business = "stewPot",
        quality = "best",
        showCash = true,
    })
    self.mock.ticks(150)
end

function TestBusinessStewPot:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestBusinessStewPot:test_Show_returns_board()
    lu.assertNotNil(self.stew)
end

function TestBusinessStewPot:test_keeps_game_text_when_it_has_one()
    local text = self.mock.globals.GetStringFromHashKey("STEW_POT_UI_BASE")

    lu.assertEquals(text, "Game Stew")
end

function TestBusinessStewPot:test_Show_writes_best_as_status_6()
    lu.assertEquals(readTrader(self.mock, "ProductionOperational"), 6)
end

function TestBusinessStewPot:test_Show_shows_cash_when_showCash_is_true()
    lu.assertTrue(readTrader(self.mock, "TraderGoodsShowCash"))
end

function TestBusinessStewPot:test_Show_keeps_trader_context_on()
    lu.assertTrue(isContextOn(self.mock, "HUD_CTX_MP_TRADER"))
end

function TestBusinessStewPot:test_replaced_board_returns_false()
    local ok = update(self.mock, self.trader, { halted = false })

    lu.assertFalse(ok)
end

function TestBusinessStewPot:test_Update_writes_status_by_quality()
    local statuses = {}

    for _, quality in ipairs({ "base", "low", "medium", "high", "best", "daily" }) do
        update(self.mock, self.stew, { quality = quality })
        statuses[#statuses + 1] = readTrader(self.mock, "ProductionOperational")
    end

    lu.assertEquals(statuses, { 2, 3, 4, 5, 6, 7 })
end

function TestBusinessStewPot:test_Update_warns_and_writes_nothing_when_quality_is_unknown()
    update(self.mock, self.stew, { quality = "daily" })
    local from = #self.mock.log

    update(self.mock, self.stew, { quality = "burnt" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "can't show")
    lu.assertEquals(readTrader(self.mock, "ProductionOperational"), 7)
end

TestBusinessMoonshine = {}

function TestBusinessMoonshine:setUp()
    self.mock = startBusiness()
    show(self.mock, "first", TRADER)
    self.still = show(self.mock, "first", MOONSHINE)
end

function TestBusinessMoonshine:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestBusinessMoonshine:test_Show_returns_board()
    lu.assertNotNil(self.still)
end

function TestBusinessMoonshine:test_Show_swaps_trader_context_for_moonshine()
    lu.assertTrue(isContextOn(self.mock, "HUD_CTX_MP_MOONSHINE_BUSINESS"))
    lu.assertFalse(isContextOn(self.mock, "HUD_CTX_MP_TRADER"))
end

function TestBusinessMoonshine:test_Show_writes_mash_bar()
    lu.assertEquals(readMoonshine(self.mock, "MoonshineMashValue"), 30)
    lu.assertEquals(readMoonshine(self.mock, "MoonshineMashMaximum"), 50)
end

function TestBusinessMoonshine:test_Show_writes_wild_cider_as_flavor_9()
    lu.assertEquals(readMoonshine(self.mock, "MoonshineFlavor"), 9)
end

function TestBusinessMoonshine:test_Show_writes_flavoring_time_bar()
    lu.assertFalse(readMoonshine(self.mock, "MoonshineFlavorTimeMeterShowLabel"))
    lu.assertEquals(readMoonshine(self.mock, "FlavoringTimeMeterValue"), 120)
    lu.assertEquals(readMoonshine(self.mock, "FlavoringTimeMeterMaximum"), 600)
    lu.assertEquals(readMoonshine(self.mock, "FlavoringTimeMeterFillColorID"), 1)
    lu.assertEquals(readMoonshine(self.mock, "FlavoringTimeMeterTrackColorID"), 1)
end

function TestBusinessMoonshine:test_Show_writes_bottles_bar_low()
    lu.assertEquals(readMoonshine(self.mock, "MoonshineBottlesValue"), 12)
    lu.assertEquals(readMoonshine(self.mock, "MoonshineBottlesThresholdValue"), 50)
    lu.assertEquals(readMoonshine(self.mock, "MoonshineBottlesColorID"), 0)
end

function TestBusinessMoonshine:test_Update_track_colors_track_apart_from_fill()
    update(self.mock, self.still, { flavoring = { track = "low" } })

    lu.assertEquals(readMoonshine(self.mock, "FlavoringTimeMeterTrackColorID"), 0)
    lu.assertEquals(readMoonshine(self.mock, "FlavoringTimeMeterFillColorID"), 1)
end

function TestBusinessMoonshine:test_Update_flavorLabel_shows_flavor_name_over_time_bar()
    update(self.mock, self.still, { flavorLabel = "shown" })

    lu.assertTrue(readMoonshine(self.mock, "MoonshineFlavorTimeMeterShowLabel"))
end

function TestBusinessMoonshine:test_Update_track_false_restores_track_color()
    update(self.mock, self.still, { flavoring = { track = "low" } })

    update(self.mock, self.still, { flavoring = { track = false } })

    lu.assertEquals(readMoonshine(self.mock, "FlavoringTimeMeterTrackColorID"), 1)
end

function TestBusinessMoonshine:test_Update_flavorLabel_false_gives_name_back_to_flavoring()
    update(self.mock, self.still, { flavorLabel = "shown" })

    update(self.mock, self.still, { flavorLabel = false })

    lu.assertFalse(readMoonshine(self.mock, "MoonshineFlavorTimeMeterShowLabel"))
end

function TestBusinessMoonshine:test_Update_flavoring_false_shows_flavor_name()
    update(self.mock, self.still, { flavoring = false })

    lu.assertTrue(readMoonshine(self.mock, "MoonshineFlavorTimeMeterShowLabel"))
end

function TestBusinessMoonshine:test_Update_writes_unflavored_as_flavor_0()
    update(self.mock, self.still, { flavor = "unflavored" })

    lu.assertEquals(readMoonshine(self.mock, "MoonshineFlavor"), 0)
end

function TestBusinessMoonshine:test_GetFlavors_lists_every_flavor_in_order()
    local flavors = callBusiness(self.mock, "first", function(api)
        return api.GetFlavors()
    end)

    lu.assertEquals(#flavors, 11)
    lu.assertEquals(flavors[1], "unflavored")
    lu.assertEquals(flavors[11], "wildCreek")
end

function TestBusinessMoonshine:test_Update_warns_when_flavor_is_unknown()
    local from = #self.mock.log

    update(self.mock, self.still, { flavor = "mint" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "can't show")
end

function TestBusinessMoonshine:test_Update_warns_when_key_is_trader_only()
    local from = #self.mock.log

    update(self.mock, self.still, { goods = { value = 1 } })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "goods")
end

function TestBusinessMoonshine:test_Update_warns_when_mash_has_preview()
    local from = #self.mock.log

    update(self.mock, self.still, { mash = { preview = 3 } })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "preview")
end

function TestBusinessMoonshine:test_Show_leaves_bar_left_out_empty_without_threshold()
    show(self.mock, "first", { business = "moonshine" })

    lu.assertEquals(readMoonshine(self.mock, "MoonshineMashMaximum"), 100)
    lu.assertEquals(readMoonshine(self.mock, "MoonshineBottlesThresholdValue"), 100)
end

function TestBusinessMoonshine:test_Hide_disables_context()
    callBusiness(self.mock, "first", function()
        return self.still:Hide()
    end)

    lu.assertFalse(isContextOn(self.mock, "HUD_CTX_MP_MOONSHINE_BUSINESS"))
end

function TestBusinessMoonshine:test_Show_returns_nil_when_business_is_unknown()
    local board = show(self.mock, "first", { business = "saloon" })

    lu.assertNil(board)
end

TestBusinessOwnership = {}

function TestBusinessOwnership:setUp()
    self.mock = startBusiness()
    show(self.mock, "first", { business = "moonshine" })
end

function TestBusinessOwnership:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestBusinessOwnership:test_Show_returns_board_of_another_resource()
    local theirs = show(self.mock, "second", { business = "trader", goods = { value = 5 } })

    lu.assertNotNil(theirs)
end

function TestBusinessOwnership:test_Show_fires_replaced_event_naming_both_owners()
    local replaced = {}
    self.mock.run("first", function()
        self.mock.globals.AddEventHandler("native-business:replaced", function(owner, by)
            replaced[#replaced + 1] = owner .. ">" .. by
        end)
    end)

    show(self.mock, "second", { business = "trader" })

    lu.assertEquals(replaced, { "first>second" })
end

function TestBusinessOwnership:test_Hide_leaves_board_of_another_resource()
    show(self.mock, "second", { business = "trader" })

    local ok, shown = callBusiness(self.mock, "first", function(api)
        return api.Hide(), api.IsShown()
    end)

    lu.assertFalse(ok)
    lu.assertTrue(shown)
end

function TestBusinessOwnership:test_IsShown_returns_true_for_board_on_screen()
    local theirs = show(self.mock, "second", { business = "trader" })

    local shown = callBusiness(self.mock, "second", function()
        return theirs:IsShown()
    end)

    lu.assertTrue(shown)
end

function TestBusinessOwnership:test_hides_board_when_its_resource_stops()
    show(self.mock, "second", { business = "trader" })

    self.mock.stop("second")

    local shown = callBusiness(self.mock, "first", function(api)
        return api.IsShown()
    end)
    lu.assertFalse(isContextOn(self.mock, "HUD_CTX_MP_TRADER"))
    lu.assertFalse(shown)
end

os.exit(lu.LuaUnit.run())
