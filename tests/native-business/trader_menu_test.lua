-- Integration tests for native-business's trader menu, run against the mock with
-- two consumer resources: its fields, focus and distance, its prompts, merging
-- updates, keys that win over the worked-out values, closing and its board

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Dividers = require("support.dividers")

local CORE <const> = "resources/native-business"
local API <const> = "resources/native-business/client/api.lua"

-- A menu with every part: low materials, halted production and goods to deliver
local MENU <const> = {
    materials = { value = 20, maximum = 100 },
    production = { halted = true, supplies = { cash = 2.5, was = 3 } },
    goods = { value = 40, maximum = 100 },
    delivery = {
        wagon = "medium",
        payout = { ["local"] = 10, distant = 17.5 },
        worth = { ["local"] = 16, distant = 28 },
    },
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
    -- The one game text the menu fills, as the game has it
    Mock.globals.AddTextEntry("TRADER_GOODS_AMOUNT", "~1~/~2~")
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

--- Opens the trader menu as a consumer, keeping what its callbacks get.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param definition table The menu's parts.
---@return table? menu
---@return string? reason
---@return table heard actions, focus, distances and closes.
local function openMenu(Mock, resource, definition)
    local heard = { actions = {}, focus = {}, distances = {}, closes = {} }
    local menu, reason = callBusiness(Mock, resource, function(api)
        return api.OpenTrader(definition, {
            interrupts = false,
            onAction = function(action, details)
                heard.actions[#heard.actions + 1] = { action = action, distance = details.distance }
            end,
            onFocus = function(row)
                heard.focus[#heard.focus + 1] = row
            end,
            onDistance = function(distance)
                heard.distances[#heard.distances + 1] = distance
            end,
            onClose = function(event)
                heard.closes[#heard.closes + 1] = event.reason
            end,
        })
    end)
    return menu, reason, heard
end

--- Reads a trader menu field.
---@param Mock table The mock.
---@param name string
---@return any
local function readMenu(Mock, name)
    return Mock.get("TraderMenu." .. name)
end

--- Reads a trader board field.
---@param Mock table The mock.
---@param name string
---@return any
local function readTrader(Mock, name)
    return Mock.get("Trader_ProgressBars." .. name)
end

--- Sends one of the menu's events, then runs a frame.
---@param Mock table The mock.
---@param name string The event's name.
local function send(Mock, name)
    Mock.PostUiEvent("TRADER_MENU", { event = 0, hash = name })
    Mock.tick()
end

--- Checks whether the trader HUD context is enabled.
---@param Mock table The mock.
---@return boolean
local function isContextOn(Mock)
    return Mock.hudContexts[Mock.u32(Mock.joaat("HUD_CTX_MP_TRADER"))] == true
end

TestTraderMenuOpen = {}

function TestTraderMenuOpen:setUp()
    self.mock = startBusiness()
    self.from = #self.mock.log
    self.menu, self.reason, self.heard = openMenu(self.mock, "first", MENU)
end

function TestTraderMenuOpen:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestTraderMenuOpen:test_OpenTrader_returns_menu()
    lu.assertNotNil(self.menu)
    lu.assertNil(self.reason)
end

function TestTraderMenuOpen:test_OpenTrader_launches_trader_app()
    lu.assertTrue(self.mock.GetApp("TRADER").running)
end

function TestTraderMenuOpen:test_OpenTrader_prints_no_warning_when_menu_is_valid()
    Fixture.AssertNoWarnings(self.mock, self.from)
end

function TestTraderMenuOpen:test_shows_low_materials_in_red_with_donate_on()
    lu.assertEquals(readMenu(self.mock, "Materials.Description"), "~COLOR_RED~TRADER_MATERIALS_LOW")
    lu.assertEquals(readMenu(self.mock, "Materials.Progress"), 0.2)
    lu.assertTrue(readMenu(self.mock, "Materials.enabled"))
end

function TestTraderMenuOpen:test_shows_halted_production_with_resupply_on()
    lu.assertEquals(readMenu(self.mock, "Production.Description"), "~COLOR_RED~TRADER_PRODUCTION_HALT")
    lu.assertEquals(readMenu(self.mock, "Production.Progress"), 0.0)
    lu.assertTrue(readMenu(self.mock, "Production.quickResupplyEnabled"))
    lu.assertTrue(readMenu(self.mock, "Production.missionResupplyEnabled"))
end

function TestTraderMenuOpen:test_shows_goods_as_value_of_maximum_with_local_hint()
    lu.assertEquals(readMenu(self.mock, "Goods.Description"), "40/100")
    lu.assertTrue(readMenu(self.mock, "Goods.enabled"))
    lu.assertEquals(readMenu(self.mock, "Goods.deliveryHintText"), "TRADER_DONATE_LOCAL")
end

function TestTraderMenuOpen:test_shows_materials_info_while_materials_is_focused()
    lu.assertFalse(readMenu(self.mock, "Info.ShowDeliveryStats"))
    lu.assertEquals(readMenu(self.mock, "Info.Description"), "TRADER_MATERIALS_INFO")
    lu.assertFalse(readMenu(self.mock, "Info.Price.visible"))
end

function TestTraderMenuOpen:test_shows_red_donations_footer_when_materials_are_low()
    lu.assertEquals(readMenu(self.mock, "footer_tooltip_text"), "TRADER_MATERIALS_FOOTER_LOW")
    lu.assertEquals(readMenu(self.mock, "footer_tooltip_color"), self.mock.joaat("COLOR_RED"))
end

function TestTraderMenuOpen:test_shows_wagon_capacity_and_delivery_amount()
    lu.assertEquals(readMenu(self.mock, "Info.WagonSize"), "TRADER_WAGON_MEDIUM")
    lu.assertEquals(readMenu(self.mock, "Info.WagonCapacity"), "50")
    lu.assertEquals(readMenu(self.mock, "Info.DeliveryAmount"), "40")
end

function TestTraderMenuOpen:test_focus_production_calls_onFocus()
    send(self.mock, "FOCUS_PRODUCTION")

    lu.assertEquals(self.heard.focus, { "production" })
end

function TestTraderMenuOpen:test_focus_production_shows_supplies_price()
    send(self.mock, "FOCUS_PRODUCTION")

    lu.assertEquals(readMenu(self.mock, "Info.Description"), "TRADER_PRODUCTION_RS1")
    lu.assertTrue(readMenu(self.mock, "Info.Price.visible"))
    lu.assertEquals(readMenu(self.mock, "Info.Price.purchaseLabel"), "TRADER_PRODUCTION_QUICK")
    lu.assertEquals(readMenu(self.mock, "Info.Price.canBuy"), 1)
end

function TestTraderMenuOpen:test_focus_production_shows_price_and_struck_price_in_cents()
    send(self.mock, "FOCUS_PRODUCTION")

    lu.assertEquals(readMenu(self.mock, "Info.Price.purchasePrice"), 250)
    lu.assertEquals(readMenu(self.mock, "Info.Price.purchaseModifiedPrice"), 300)
    lu.assertTrue(readMenu(self.mock, "Info.Price.modifiedPriceVisible"))
end

function TestTraderMenuOpen:test_GetFocus_follows_menu()
    send(self.mock, "FOCUS_PRODUCTION")

    local focus = callBusiness(self.mock, "first", function()
        return self.menu:GetFocus()
    end)

    lu.assertEquals(focus, "production")
end

function TestTraderMenuOpen:test_focus_goods_shows_local_delivery_stats()
    send(self.mock, "FOCUS_GOODS")

    lu.assertTrue(readMenu(self.mock, "Info.ShowDeliveryStats"))
    lu.assertEquals(readMenu(self.mock, "Info.TotalGoods"), "$16.00")
    lu.assertEquals(readMenu(self.mock, "Info.Price.purchaseLabel"), "TRADER_PRODUCTION_L_DELIVERY")
    lu.assertEquals(readMenu(self.mock, "Info.Price.purchasePrice"), 1000)
end

function TestTraderMenuOpen:test_focus_goods_shows_white_lower_risk_footer()
    send(self.mock, "FOCUS_GOODS")

    lu.assertEquals(readMenu(self.mock, "footer_tooltip_text"), "TRADER_GOODS_LOW_RISK")
    lu.assertEquals(readMenu(self.mock, "footer_tooltip_color"), self.mock.joaat("COLOR_WHITE"))
end

function TestTraderMenuOpen:test_toggle_distance_calls_onDistance()
    send(self.mock, "FOCUS_GOODS")

    send(self.mock, "TOGGLE_DISTANT_DELIVERY")

    lu.assertEquals(self.heard.distances, { "distant" })
end

function TestTraderMenuOpen:test_toggle_distance_shows_distant_delivery()
    send(self.mock, "FOCUS_GOODS")

    send(self.mock, "TOGGLE_DISTANT_DELIVERY")

    lu.assertEquals(readMenu(self.mock, "Goods.deliveryHintText"), "TRADER_DONATE_DISTANT")
    lu.assertEquals(readMenu(self.mock, "Info.TotalGoods"), "$28.00")
    lu.assertEquals(readMenu(self.mock, "Info.Price.purchasePrice"), 1750)
    lu.assertEquals(readMenu(self.mock, "footer_tooltip_text"), "TRADER_GOODS_HIGH_RISK")
end

function TestTraderMenuOpen:test_donate_calls_onAction_and_keeps_menu_open()
    send(self.mock, "DONATE_MATERIALS")

    lu.assertEquals(self.heard.actions[1].action, "donate")
    lu.assertTrue(self.mock.GetApp("TRADER").running)
end

function TestTraderMenuOpen:test_order_supplies_calls_onAction()
    send(self.mock, "DONATE_QUICK_RESUPPLY")

    lu.assertEquals(self.heard.actions[1].action, "orderSupplies")
end

--- Finds the trader menu's dividers that show with nothing between them.
---@param Mock table The mock.
---@return string[]
local function findStacked(Mock)
    return Dividers.FindStacked(Dividers.TRADER, Mock.get)
end

function TestTraderMenuOpen:test_goods_shows_one_divider_between_stats_and_price()
    send(self.mock, "FOCUS_GOODS")

    lu.assertEquals(findStacked(self.mock), {})
end

function TestTraderMenuOpen:test_production_shows_one_divider_between_description_and_price()
    send(self.mock, "FOCUS_PRODUCTION")

    lu.assertEquals(findStacked(self.mock), {})
end

-- GRD_INFO's divider has no binding, so a row without a price leaves it on the
-- footer's (docs/spec/business.md)
function TestTraderMenuOpen:test_materials_without_price_leaves_info_divider_on_footer_divider()
    lu.assertEquals(findStacked(self.mock), { "info divider + footer divider" })
end

TestTraderMenuUpdate = {}

function TestTraderMenuUpdate:setUp()
    self.mock = startBusiness()
    self.menu = openMenu(self.mock, "first", MENU)
end

function TestTraderMenuUpdate:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Updates the menu as "first".
---@param changes table The parts to change.
---@return boolean ok
function TestTraderMenuUpdate:Update(changes)
    return callBusiness(self.mock, "first", function()
        return self.menu:Update(changes)
    end)
end

function TestTraderMenuUpdate:test_Update_writes_nothing_when_nothing_changes()
    local writes = self.mock.writes

    self:Update({ goods = { value = 40 } })

    lu.assertEquals(self.mock.writes, writes)
end

function TestTraderMenuUpdate:test_SetLeader_and_GetLeader_round_trip()
    local leader = callBusiness(self.mock, "first", function()
        self.menu:SetLeader(true)
        return self.menu:GetLeader()
    end)

    lu.assertTrue(leader)
end

function TestTraderMenuUpdate:test_Get_returns_part()
    local goods = callBusiness(self.mock, "first", function()
        return self.menu:Get("goods")
    end)

    lu.assertEquals(goods.value, 40)
end

function TestTraderMenuUpdate:test_Update_shows_operational_production_without_resupply()
    self:Update({ production = { halted = false } })

    lu.assertEquals(readMenu(self.mock, "Production.Description"), "TRADER_PRODUCTION_OPS")
    lu.assertFalse(readMenu(self.mock, "Production.quickResupplyEnabled"))
end

function TestTraderMenuUpdate:test_Update_disables_delivery_and_payout_without_goods()
    self:Update({ goods = { value = 0 } })

    lu.assertFalse(readMenu(self.mock, "Goods.enabled"))
    lu.assertFalse(readMenu(self.mock, "Info.Price.visible"))
end

function TestTraderMenuUpdate:test_Update_disables_donate_and_shows_plentiful_when_full()
    self:Update({ materials = { value = 100 } })

    lu.assertFalse(readMenu(self.mock, "Materials.enabled"))
    lu.assertEquals(readMenu(self.mock, "Materials.Description"), "TRADER_MATERIALS_PLENT")
end

function TestTraderMenuUpdate:test_Update_leader_false_lets_only_leader_deliver()
    send(self.mock, "FOCUS_GOODS")

    self:Update({ leader = false, goods = { value = 30 } })

    lu.assertEquals(readMenu(self.mock, "footer_tooltip_text"), "TRADER_GOODS_ONLY_LEADER")
    lu.assertFalse(readMenu(self.mock, "Goods.enabled"))
end

function TestTraderMenuUpdate:test_Update_locked_shows_red_on_mission_footer()
    self:Update({ leader = true, locked = true })

    lu.assertEquals(readMenu(self.mock, "footer_tooltip_text"), "TRADER_ON_MISSION")
    lu.assertEquals(readMenu(self.mock, "footer_tooltip_color"), self.mock.joaat("COLOR_RED"))
end

function TestTraderMenuUpdate:test_Update_footer_shows_own_text_and_color()
    self:Update({ footer = { text = "Cripps is asleep.", color = "COLOR_YELLOW" } })

    lu.assertEquals(readMenu(self.mock, "footer_tooltip_text"), "Cripps is asleep.")
    lu.assertEquals(readMenu(self.mock, "footer_tooltip_color"), self.mock.joaat("COLOR_YELLOW"))
end

function TestTraderMenuUpdate:test_Update_info_shows_own_text_as_label()
    send(self.mock, "FOCUS_GOODS")

    self:Update({ info = { goods = "Sell it all." } })

    lu.assertEquals(self.mock.text(self.mock.joaat(readMenu(self.mock, "Info.Description"))), "Sell it all.")
end

function TestTraderMenuUpdate:test_Update_materials_keys_win_over_worked_out_values()
    self:Update({ materials = { value = 100, progress = 0.5, enabled = true } })

    lu.assertEquals(readMenu(self.mock, "Materials.Progress"), 0.5)
    lu.assertTrue(readMenu(self.mock, "Materials.enabled"))
end

function TestTraderMenuUpdate:test_Update_goods_hint_sets_hint()
    self:Update({ goods = { hint = "Go now." } })

    lu.assertEquals(readMenu(self.mock, "Goods.deliveryHintText"), "Go now.")
end

function TestTraderMenuUpdate:test_Update_delivery_texts_set_wagon_and_amount_lines()
    self:Update({ delivery = { wagonText = "Cart", amountText = "Lots" } })

    lu.assertEquals(readMenu(self.mock, "Info.WagonSize"), "Cart")
    lu.assertEquals(readMenu(self.mock, "Info.DeliveryAmount"), "Lots")
end

function TestTraderMenuUpdate:test_Update_info_showStats_shows_stats()
    self:Update({ info = { showStats = true } })

    lu.assertTrue(readMenu(self.mock, "Info.ShowDeliveryStats"))
end

function TestTraderMenuUpdate:test_Update_price_shows_own_offer()
    self:Update({ price = { label = "Bribe", price = { cash = 3 } } })

    lu.assertEquals(readMenu(self.mock, "Info.Price.purchaseLabel"), "Bribe")
    lu.assertTrue(readMenu(self.mock, "Info.Price.visible"))
end

function TestTraderMenuUpdate:test_Update_price_rank_shows_badge_with_lock_texture()
    self:Update({ price = { label = "Bribe", price = { cash = 3, rank = 12 } } })

    lu.assertTrue(readMenu(self.mock, "Info.Price.rankLocked"))
    lu.assertEquals(readMenu(self.mock, "Info.Price.rank"), "12")
    lu.assertEquals(readMenu(self.mock, "Info.Price.rankTexture"), self.mock.joaat("STAMP_LOCKED_RANK"))
end

function TestTraderMenuUpdate:test_Update_price_rank_table_swaps_badge_texture()
    self:Update({
        price = {
            label = "Bribe",
            price = { cash = 3, rank = { level = 4, texture = "MENU_ICON_TICK" } },
        },
    })

    lu.assertEquals(readMenu(self.mock, "Info.Price.itemPriceRank"), 4)
    lu.assertEquals(readMenu(self.mock, "Info.Price.rankTexture"), self.mock.joaat("MENU_ICON_TICK"))
end

function TestTraderMenuUpdate:test_Update_refuses_price_whose_rank_is_not_number()
    self:Update({ price = { label = "Bribe", price = { cash = 3, rank = "12" } } })

    lu.assertNotEquals(readMenu(self.mock, "Info.Price.purchaseLabel"), "Bribe")
end

function TestTraderMenuUpdate:test_Update_false_clears_keys_back_to_worked_out_values()
    self:Update({
        price = { label = "Bribe", price = { cash = 3 } },
        materials = { progress = 0.5, enabled = true },
        goods = { hint = "Go now." },
        delivery = { wagonText = "Cart", amountText = "Lots" },
        info = { showStats = true },
    })

    self:Update({
        price = false,
        materials = { progress = false, enabled = false },
        goods = { hint = false },
        delivery = { wagonText = false, amountText = false },
        info = { showStats = false },
    })

    lu.assertEquals(readMenu(self.mock, "Materials.Progress"), 0.2)
    lu.assertEquals(readMenu(self.mock, "Goods.deliveryHintText"), "TRADER_DONATE_LOCAL")
    lu.assertEquals(readMenu(self.mock, "Info.WagonSize"), "TRADER_WAGON_MEDIUM")
    lu.assertFalse(readMenu(self.mock, "Info.Price.visible"))
end

function TestTraderMenuUpdate:test_Update_warns_when_key_is_not_taken()
    local from = #self.mock.log

    self:Update({ goods = { worth = 5 }, saloon = true })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "doesn't take")
end

function TestTraderMenuUpdate:test_Update_warns_when_wagon_is_unknown()
    local from = #self.mock.log

    self:Update({ delivery = { wagon = "huge" } })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "can't show")
end

function TestTraderMenuUpdate:test_OpenTrader_returns_busy_when_menu_is_open()
    local menu, reason = openMenu(self.mock, "second", {})

    lu.assertNil(menu)
    lu.assertEquals(reason, "busy")
end

function TestTraderMenuUpdate:test_CloseTrader_leaves_menu_of_another_resource()
    local ok, open = callBusiness(self.mock, "second", function(api)
        return api.CloseTrader(), api.IsTraderOpen()
    end)

    lu.assertFalse(ok)
    lu.assertTrue(open)
end

TestTraderMenuClose = {}

function TestTraderMenuClose:setUp()
    self.mock = startBusiness()
end

function TestTraderMenuClose:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestTraderMenuClose:test_distant_delivery_calls_onAction_with_distance()
    local _, _, heard = openMenu(self.mock, "first", MENU)
    send(self.mock, "TOGGLE_DISTANT_DELIVERY")

    send(self.mock, "START_DISTANT_DELIVERY")

    lu.assertEquals(heard.actions[#heard.actions], { action = "deliver", distance = "distant" })
end

function TestTraderMenuClose:test_delivery_closes_menu_for_deliver()
    local _, _, heard = openMenu(self.mock, "first", MENU)

    send(self.mock, "START_DISTANT_DELIVERY")
    self.mock.tick()

    lu.assertFalse(self.mock.GetApp("TRADER").running)
    lu.assertEquals(heard.closes, { "deliver" })
end

function TestTraderMenuClose:test_closing_removes_menu_fields()
    openMenu(self.mock, "first", MENU)

    send(self.mock, "START_DISTANT_DELIVERY")
    self.mock.tick()

    lu.assertNil(readMenu(self.mock, "Materials"))
end

function TestTraderMenuClose:test_closed_menu_returns_false()
    local menu = openMenu(self.mock, "first", MENU)
    send(self.mock, "START_DISTANT_DELIVERY")
    self.mock.tick()

    local ok = callBusiness(self.mock, "first", function()
        return menu:Update({ goods = { value = 1 } })
    end)

    lu.assertFalse(ok)
end

function TestTraderMenuClose:test_resupply_mission_calls_onAction_and_closes_menu()
    local menu, _, heard = openMenu(self.mock, "first", { production = { halted = true } })

    send(self.mock, "DONATE_RESUPPLY_MISSSION")
    self.mock.tick()

    lu.assertNotNil(menu)
    lu.assertEquals(heard.actions[1].action, "resupply")
    lu.assertEquals(heard.closes, { "resupply" })
end

function TestTraderMenuClose:test_app_closing_reads_as_player()
    local _, _, heard = openMenu(self.mock, "first", {})
    self.mock.tick()

    self.mock.GetApp("TRADER").running = false
    self.mock.tick()

    lu.assertEquals(heard.closes, { "player" })
end

function TestTraderMenuClose:test_Close_reads_as_script()
    local menu, _, heard = openMenu(self.mock, "first", {})

    callBusiness(self.mock, "first", function()
        return menu:Close()
    end)
    self.mock.ticks(2)

    lu.assertEquals(heard.closes, { "script" })
end

function TestTraderMenuClose:test_closes_menu_when_its_resource_stops()
    openMenu(self.mock, "second", {})

    self.mock.stop("second")

    lu.assertFalse(self.mock.GetApp("TRADER").running)
end

function TestTraderMenuClose:test_stays_open_while_another_app_holds_it()
    local _, _, heard = openMenu(self.mock, "first", {})
    self.mock.tick()
    local app = self.mock.GetApp("TRADER")

    app.running = false
    app.takenOver = true
    self.mock.ticks(120)

    lu.assertEquals(heard.closes, {})
end

function TestTraderMenuClose:test_acts_on_events_again_after_takeover()
    local _, _, heard = openMenu(self.mock, "first", MENU)
    self.mock.tick()
    local app = self.mock.GetApp("TRADER")
    app.running = false
    app.takenOver = true
    self.mock.ticks(20)

    app.takenOver = nil
    app.running = true
    self.mock.tick()
    send(self.mock, "START_DISTANT_DELIVERY")
    self.mock.tick()

    lu.assertEquals(heard.closes, { "deliver" })
    lu.assertFalse(app.running)
end

function TestTraderMenuClose:test_Close_during_takeover_closes_app_when_it_returns()
    local menu, _, heard = openMenu(self.mock, "first", {})
    self.mock.tick()
    local app = self.mock.GetApp("TRADER")
    app.running = false
    app.takenOver = true
    self.mock.ticks(20)

    callBusiness(self.mock, "first", function()
        return menu:Close()
    end)
    self.mock.ticks(2)
    app.takenOver = nil
    app.running = true
    app.active = true
    self.mock.ticks(3)

    lu.assertEquals(heard.closes, { "script" })
    lu.assertFalse(app.running)
end

TestTraderMenuBoard = {}

function TestTraderMenuBoard:setUp()
    self.mock = startBusiness()
    self.menu = openMenu(self.mock, "first", {
        board = true,
        materials = { value = 10 },
        goods = { value = 60 },
        delivery = { wagon = "small" },
    })
end

function TestTraderMenuBoard:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestTraderMenuBoard:test_board_true_shows_trader_board()
    lu.assertTrue(isContextOn(self.mock))
end

function TestTraderMenuBoard:test_board_shows_low_materials_in_red()
    lu.assertEquals(readTrader(self.mock, "TraderMaterialsValue"), 10)
    lu.assertEquals(readTrader(self.mock, "TraderMaterialsColorID"), 0)
end

function TestTraderMenuBoard:test_board_shows_small_wagon_threshold()
    lu.assertEquals(readTrader(self.mock, "TraderGoodsThresholdValue"), 25)
end

function TestTraderMenuBoard:test_board_follows_menu_updates()
    callBusiness(self.mock, "first", function()
        return self.menu:Update({ goods = { value = 70 }, delivery = { wagon = "medium" } })
    end)

    lu.assertEquals(readTrader(self.mock, "TraderGoodsValue"), 70)
    lu.assertEquals(readTrader(self.mock, "TraderGoodsThresholdValue"), 50)
end

function TestTraderMenuBoard:test_Close_hides_board()
    callBusiness(self.mock, "first", function()
        return self.menu:Close()
    end)
    self.mock.ticks(2)

    lu.assertFalse(isContextOn(self.mock))
end

os.exit(lu.LuaUnit.run())
