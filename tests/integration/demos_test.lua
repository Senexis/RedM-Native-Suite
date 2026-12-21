-- Integration tests that play the base-demos menus that do something over
-- time, debug mode on: live updates, manual and grayed Back, server actions
-- and cooldowns, busy rows, a server's own menu, settings, the language and
-- Search, Sort & Filter. Then the consistency rules a look at the demos'
-- source can check

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Demos = require("support.demos")

-- The running test's mock and the client's saved ints
local Mock, kvp

--- Opens a demo menu and lets it settle.
---@param id string The menu's id.
local function openMenu(id)
    Demos.Call(Mock, "Open", id)
    Mock.ticks(8)
end

--- Switches the Checks & Results demo to a tab and lets it settle.
---@param tab string
local function setChecksTab(tab)
    Fixture.CallApi(Mock, "base-demos", "NativeShop", function(api)
        api.GetMenu("checks"):Set("tab", tab)
    end)
    Mock.ticks(8)
end

--- Gets the focused row's tooltip.
---@return string?
local function getTooltip()
    return Mock.get("GenericShop.Scene.ItemTooltip")
end

--- Gets a prompt's enabled state, or nil when the prompt doesn't show.
---@param name string
---@return boolean?
local function isPromptEnabled(name)
    local prompt = Mock.player.prompt(name)
    return prompt and prompt.enabled
end

--- Presses Select on a row and gives back its tooltip once the server
--- answered.
---@param index integer The row.
---@return string? tooltip
local function pressRow(index)
    Mock.player.focus(index)
    Mock.ticks(3)
    Mock.player.press("select")
    Mock.ticks(6)
    return getTooltip()
end

--- Focuses a row and lets it settle.
---@param index integer The row.
local function focusRow(index)
    Mock.player.focus(index)
    Mock.ticks(3)
end

--- Selects a row and lets the menu it opens settle.
---@param index integer The row.
local function selectRow(index)
    focusRow(index)
    Mock.player.press("select")
    Mock.ticks(8)
end

--- Checks whether the footer (the focused row's tooltip) shows.
---@return boolean
local function isFooterShown()
    return Mock.get("GenericShop.Scene.ItemTooltipVisible") == true
end

--- Gets the language the demos' texts use and whether the player picked it.
---@return string language
---@return boolean picked
local function getLanguage()
    return Demos.Call(Mock, "GetLanguage")
end

TestDemosPlayed = {}

function TestDemosPlayed:setUp()
    Mock, kvp = Demos.Start(true)
    self.mock = Mock
end

function TestDemosPlayed:tearDown()
    -- Closing runs the shop's and the menus' close handlers too
    Demos.Call(Mock, "Close")
    Mock.ticks(3)
    Demos.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    kvp = nil
end

function TestDemosPlayed.test_live_cooldown_row_grays_out_after_use()
    openMenu("live")
    Mock.ticks(2)
    focusRow(2)

    Mock.player.press("select")
    Mock.ticks(40)

    lu.assertFalse(Mock.player.row(2).itemEnabled)
end

function TestDemosPlayed.test_live_cooldown_row_comes_back_after_its_cooldown()
    openMenu("live")
    Mock.ticks(2)
    focusRow(2)
    Mock.player.press("select")
    Mock.ticks(40)

    Mock.ticks(400)

    lu.assertNotEquals(Mock.player.row(2).itemEnabled, false)
end

function TestDemosPlayed.test_manual_back_hides_back()
    openMenu("nav_manual")

    lu.assertNil(Mock.player.prompt("back"))
end

function TestDemosPlayed.test_manual_back_stays_on_menu_when_back_pressed()
    openMenu("nav_manual")

    Mock.player.back()
    Mock.ticks(8)

    lu.assertEquals(Mock.player.title(), "NAVIGATION")
    lu.assertEquals(Mock.shopApp.size, 1)
end

function TestDemosPlayed.test_manual_back_row_goes_back()
    openMenu("nav_manual")

    Mock.player.press("select")
    Mock.ticks(8)

    lu.assertTrue(Mock.shopApp.size > 1)
end

function TestDemosPlayed.test_grayed_back_stays_on_menu_when_back_pressed()
    openMenu("nav_grayed")

    Mock.player.back()
    Mock.ticks(8)

    lu.assertEquals(Mock.shopApp.size, 1)
end

function TestDemosPlayed.test_server_bell_answers_on_its_row()
    openMenu("checks")
    setChecksTab("server")

    local tooltip = pressRow(0)

    lu.assertEquals(tooltip, "Rung once")
end

function TestDemosPlayed.test_server_bell_is_audited()
    openMenu("checks")
    setChecksTab("server")

    pressRow(0)

    lu.assertEquals(Fixture.TakeLogLines(Mock, "[BaseDemos] Audit: Sim Player (1) used ring"), 1)
end

function TestDemosPlayed.test_server_beans_answer_with_their_count()
    openMenu("checks")
    setChecksTab("server")

    local tooltip = pressRow(1)

    lu.assertStrMatches(tooltip or "", "Bought %d+, %$%d+ left")
end

function TestDemosPlayed.test_server_staff_door_refuses_without_its_ace()
    openMenu("checks")
    setChecksTab("server")

    local tooltip = pressRow(2)

    lu.assertEquals(tooltip, "~COLOR_RED~Staff only")
end

function TestDemosPlayed.test_server_counter_is_rate_limited()
    openMenu("checks")
    setChecksTab("server")
    for _ = 1, 3 do
        pressRow(3)
    end

    local tooltip = pressRow(3)

    lu.assertEquals(tooltip, "~COLOR_RED~Wait 10 s before trying again.")
    lu.assertFalse(isPromptEnabled("select"))
end

function TestDemosPlayed.test_pump_counts_down_after_a_press()
    openMenu("checks")
    setChecksTab("client")

    local tooltip = pressRow(7)

    lu.assertEquals(tooltip, "~COLOR_RED~Wait 5 s before trying again.")
    lu.assertFalse(isPromptEnabled("option"))
end

--- Uses the pump and the server counter until they wait, then presses Reset
--- Cooldowns.
---@return string? tooltip Reset Cooldowns' answer.
local function resetCooldowns()
    openMenu("checks")
    setChecksTab("server")
    for _ = 1, 4 do
        pressRow(3)
    end

    setChecksTab("client")
    pressRow(7)
    return pressRow(10)
end

function TestDemosPlayed.test_reset_cooldowns_answers_on_its_row()
    local tooltip = resetCooldowns()

    lu.assertEquals(tooltip, "Cooldowns ended")
end

function TestDemosPlayed.test_reset_cooldowns_ends_pump_cooldown()
    resetCooldowns()

    focusRow(7)

    lu.assertTrue(isPromptEnabled("select"))
end

function TestDemosPlayed.test_reset_cooldowns_ends_server_counter_cooldown()
    resetCooldowns()

    setChecksTab("server")
    focusRow(3)

    lu.assertTrue(isPromptEnabled("select"))
end

function TestDemosPlayed.test_pay_clerk_shows_spinner_after_its_delay()
    openMenu("checks")
    setChecksTab("busy")

    pressRow(0)

    lu.assertNil(Mock.spinner)
    Mock.ticks(12)
    lu.assertEquals(Mock.spinner, "Processing")
    lu.assertNil(Mock.player.prompt("select"))
end

function TestDemosPlayed.test_pay_clerk_spinner_goes_when_done()
    openMenu("checks")
    setChecksTab("busy")
    pressRow(0)
    Mock.ticks(12)

    Mock.ticks(200)

    lu.assertNil(Mock.spinner)
end

--- Pays the clerk on the Busy tab, then starts packing crates.
local function startCrates()
    openMenu("checks")
    setChecksTab("busy")
    pressRow(0)
    Mock.ticks(212)
    pressRow(2)
end

function TestDemosPlayed.test_horse_card_speed_shows_equipment_and_capacity()
    Fixture.CallApi(Mock, "base-demos", "NativeShop", function(api)
        api.ShowCard(Mock.resources["base-demos"].env.BaseDemos.Demo.HORSE_CARD)
    end)

    Mock.ticks(4)

    lu.assertEquals(Mock.get("InfoBox.HorseSpeedValue"), 6)
    lu.assertEquals(Mock.get("InfoBox.HorseSpeedEquipmentValue"), 7)
    lu.assertEquals(Mock.get("InfoBox.HorseSpeedCapacityValue"), 8)
end

function TestDemosPlayed.test_crates_count_on_their_row()
    startCrates()

    lu.assertEquals(Mock.player.row(2).rightRawText, "1 of 8")
    lu.assertEquals(Mock.player.prompt("back").label, "Stop")
end

function TestDemosPlayed.test_crates_count_on_over_time()
    startCrates()

    Mock.ticks(70)

    lu.assertEquals(Mock.player.row(2).rightRawText, "2 of 8")
end

function TestDemosPlayed.test_stopping_crates_leaves_shown_crate_unpacked()
    startCrates()
    Mock.ticks(70)

    Mock.player.back()
    Mock.ticks(70)

    lu.assertEquals(getTooltip(), "1 crate packed")
    lu.assertTrue(Mock.shopApp.running)
end

--- Opens the server's own menu from the Checks & Results demo's server tab.
local function openServerMenu()
    openMenu("checks")
    setChecksTab("server")
    pressRow(14)
    Mock.ticks(10)
end

function TestDemosPlayed.test_server_menu_opens_with_tooltips()
    openServerMenu()

    lu.assertEquals(Mock.player.title(), "SERVER MENU")
    lu.assertNotNil(Mock.player.subtitle())
    for index = 0, 5 do
        focusRow(index)
        lu.assertTrue(isFooterShown(), ("row %d has no tooltip"):format(index))
    end
end

function TestDemosPlayed.test_server_menu_rows_answer_from_server()
    openServerMenu()

    lu.assertEquals(pressRow(0), "Rung once")
    lu.assertEquals(pressRow(2), "Lantern lit")
end

function TestDemosPlayed.test_server_menu_builds_players_online()
    openServerMenu()

    pressRow(1)
    Mock.ticks(6)

    lu.assertEquals(Mock.player.title(), "PLAYERS ONLINE")
    lu.assertEquals(Mock.player.rowLabel(0), "Sim Player")
    lu.assertEquals(pressRow(0), "Waved at Sim Player")
end

function TestDemosPlayed.test_server_menu_reward_pick_answers()
    openServerMenu()
    pressRow(4)
    Mock.ticks(6)
    lu.assertEquals(Mock.player.title(), "REWARDS")

    Mock.player.press("select")
    Mock.ticks(12)

    lu.assertEquals(getTooltip(), "Took the Stetson")
end

function TestDemosPlayed.test_server_menu_back_goes_to_demo()
    openServerMenu()

    Mock.player.back()
    Mock.ticks(10)

    lu.assertEquals(Mock.player.title(), "CHECKS & RESULTS")
end

function TestDemosPlayed.test_settings_are_saved()
    openMenu("settings")
    focusRow(0)
    local before = kvp.setting_walk or 0

    Mock.player.adjust(1)
    Mock.ticks(5)

    lu.assertEquals(kvp.setting_walk, 1 - before)
end

--- Opens the core's settings menu from the index's Settings row.
local function openCoreSettings()
    openMenu("demos")
    local settingsRow = 0
    for index = 0, 30 do
        if Mock.player.row(index) and Mock.player.rowLabel(index) == "Settings" then
            settingsRow = index
        end
    end

    selectRow(settingsRow)
end

function TestDemosPlayed.test_index_settings_row_opens_core_settings()
    openCoreSettings()

    lu.assertEquals(Mock.player.title(), "SETTINGS")
    lu.assertEquals(Mock.player.rowLabel(0), "General")
    lu.assertEquals(Mock.player.rowLabel(1), "Demos")
end

function TestDemosPlayed.test_core_settings_demos_row_opens_demo_settings()
    openCoreSettings()

    selectRow(1)

    lu.assertEquals(Mock.player.title(), "DEMOS")
end

--- Opens the Language menu under the core's General settings.
local function openLanguage()
    openCoreSettings()
    selectRow(0)
    selectRow(0)
end

function TestDemosPlayed.test_language_menu_lists_game_language_first()
    openLanguage()

    lu.assertEquals(Mock.player.rowLabel(0), "Game Language")
end

function TestDemosPlayed.test_picking_french_switches_texts_and_goes_back()
    openLanguage()

    selectRow(2)
    Mock.ticks(2)

    local language, picked = getLanguage()
    lu.assertEquals(language, "fr")
    lu.assertTrue(picked)
    lu.assertEquals(Mock.player.rowLabel(0), "Langue")
end

function TestDemosPlayed.test_picked_language_has_tick()
    openLanguage()
    selectRow(2)
    Mock.ticks(2)

    Mock.player.press("select")
    Mock.ticks(8)

    lu.assertTrue(Mock.player.row(2).equipped)
end

function TestDemosPlayed.test_game_language_goes_back_to_game()
    openLanguage()
    selectRow(2)
    Mock.ticks(2)
    Mock.player.press("select")
    Mock.ticks(8)

    selectRow(0)
    Mock.ticks(2)

    local language, picked = getLanguage()
    lu.assertEquals(language, "en")
    lu.assertFalse(picked)
end

--- Steps the goods menu's row that shows a label and gives back its tooltip.
---@param label string "Sort" or "Filter".
---@return string? tooltip Nil when no row in the first three shows it.
local function stepGoodsRow(label)
    for index = 0, 2 do
        if Mock.player.rowLabel(index) == label then
            focusRow(index)
            Mock.player.adjust(1)
            Mock.ticks(8)
            return getTooltip()
        end
    end
end

function TestDemosPlayed.test_goods_sort_answers_on_its_row()
    openMenu("goods")

    local tooltip = stepGoodsRow("Sort")

    lu.assertEquals(tooltip, "Sorted by Name, A to Z")
end

function TestDemosPlayed.test_goods_filter_answers_on_its_row()
    openMenu("goods")
    stepGoodsRow("Sort")

    local tooltip = stepGoodsRow("Filter")

    lu.assertEquals(tooltip, "Filtered to Food")
end

function TestDemosPlayed.test_goods_search_drops_sort_result()
    openMenu("goods")
    stepGoodsRow("Sort")
    stepGoodsRow("Filter")

    Fixture.CallApi(Mock, "base-demos", "NativeShop", function(api)
        api.GetMenu("goods"):SetSearchText("an")
    end)
    Mock.ticks(8)

    local found = false
    for index = 0, 2 do
        if Mock.player.rowLabel(index) == "Sort" then
            found = true
            focusRow(index)
            lu.assertNotEquals(getTooltip(), "Sorted by Name, A to Z")
        end
    end

    lu.assertTrue(found)
end

function TestDemosPlayed.test_goods_post_no_notice_while_open()
    Mock.natives = {}
    openMenu("goods")

    stepGoodsRow("Sort")
    stepGoodsRow("Filter")

    for _, call in ipairs(Mock.natives) do
        -- A notice the game holds back until the shop closes
        lu.assertNotEquals(call.hash, 0x049D5C615BD38BAD)
    end
end

-- The consistency rules a look at the source can check
-- (docs/notes/consistency.md): results go through item:ShowResult or a
-- handler's return, on/off is a toggle, money and times use
-- NativeShop.Format*, and the one command goes through
-- NativeShop.RegisterCommand
local RULES <const> = {
    {
        "Demo%.Note",
        "a result written into the tooltip; return ok and a text, or use item:ShowResult",
    },
    {
        ":SetTooltip%(",
        "a result written into the tooltip; return ok and a text, or use item:ShowResult",
    },
    { '{ "Off", "On" }', "an Off/On stepper; use a toggle" },
    { '"%$%%', "a dollar amount formatted by hand; use NativeShop.FormatMoney or a price" },
    { '"%$%d', "a dollar amount written by hand; use NativeShop.FormatMoney or a price" },
    { '%%d s"', "seconds formatted by hand; use NativeShop.FormatDuration" },
    { "[^%.]RegisterCommand%(", "a command of its own; use NativeShop.RegisterCommand" },
}

TestDemosSource = {}

function TestDemosSource.test_demos_follow_consistency_rules()
    local broken = {}
    for _, path in ipairs(Fixture.GetScriptFiles(Demos.FOLDER, "client")) do
        if path:find("base%-demos/") then
            local lineNumber = 0
            for line in io.lines(path) do
                lineNumber = lineNumber + 1
                if not line:match("^%s*%-%-") then
                    for _, rule in ipairs(RULES) do
                        if line:find(rule[1]) then
                            broken[#broken + 1] = ("%s:%d: %s"):format(path, lineNumber, rule[2])
                        end
                    end
                end
            end
        end
    end

    lu.assertEquals(broken, {})
end

os.exit(lu.LuaUnit.run())
