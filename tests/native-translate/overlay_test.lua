-- Integration tests for native-translate's overlay, run against the mock with
-- two consumer resources: each page layout's fields, row styles and dividers,
-- the minigame page's card sets as they load, opening and closing, one page at
-- a time, a stopped owner and turning the suite's UIs off

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Translate = require("support.translate")

local CORE <const> = "resources/native-translate"
local API <const> = "resources/native-translate/client/api.lua"

-- The field the minigame page's cards are drawn from
local DECK_FIELD <const> = "MinigamesDataStore.gameSettings.gameTokenSetTextureDictionary"

-- The frames a card set that never loads is waited for, and a few more
local DECK_TIMEOUT_FRAMES <const> = 330

--- Creates a test class with native-lib, native-translate and the consumers
--- "first" and "second" started on a fresh mock.
---@return table class
local function newClass()
    local class = {}

    function class:setUp()
        self.mock = Fixture.NewMock()
        self.game = Translate.InstallGame(self.mock)
        Fixture.StartLibrary(self.mock)
        Fixture.StartResource(self.mock, CORE)
        self.mock.start("first", { API })
        self.mock.start("second", { API })
        self.app = Translate.GetApp(self.mock)
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Calls body as a consumer, with its NativeTranslate.
    ---@param body function Gets NativeTranslate.
    ---@param resource string? "first" when nil.
    ---@return any ... What body returns.
    function class:CallTranslate(body, resource)
        return Fixture.CallApi(self.mock, resource or "first", "NativeTranslate", body)
    end

    --- Opens a page as a consumer with interrupts off, keeping its close events
    --- in self.closes.
    ---@param page table|function The page, or a function that gets
    --- NativeTranslate and returns it.
    ---@param resource string? "first" when nil.
    ---@return table|false page
    ---@return string? reason
    function class:Open(page, resource)
        self.closes = {}
        local options = {
            interrupts = false,
            onClose = function(event)
                self.closes[#self.closes + 1] = event
            end,
        }

        return self:CallTranslate(function(api)
            return api.Open(type(page) == "function" and page(api) or page, options)
        end, resource)
    end

    --- Calls body on a page as "first".
    ---@param page table The page.
    ---@param body function Gets the page.
    ---@return any ... What body returns.
    function class:CallOnPage(page, body)
        return self:CallTranslate(function()
            return body(page)
        end)
    end

    --- Gets a text field's text as the game shows it.
    ---@param path string The field's path.
    ---@return string?
    function class:GetText(path)
        return self.mock.text(self.mock.get(path))
    end

    --- Checks whether a text field reads as empty.
    ---@param path string The field's path.
    ---@return boolean
    function class:IsEmpty(path)
        local value = self.mock.get(path)
        return value == 0 or value == "" or self.mock.text(value) == ""
    end

    --- Releases Back for one frame, then runs two more.
    function class:PressBack()
        Translate.PressBack(self.mock, self.game)
    end

    --- Checks whether any page is open, as "first" sees it.
    ---@return boolean
    function class:IsOpen()
        return self:CallTranslate(function(api)
            return api.IsOpen()
        end)
    end

    return class
end

TestTranslateGeneric = newClass()

local genericSetUp = TestTranslateGeneric.setUp

function TestTranslateGeneric:setUp()
    genericSetUp(self)
    self.page, self.reason = self:Open(function(api)
        return {
            rows = {
                { text = "A Letter", style = "header" },
                "Dear Arthur,",
                false,
                { text = "Come home.", style = "center", strike = "Come back." },
                { text = api.GetGameText(self.mock.joaat("CATALOG_READ")), style = 6 },
                { text = "Signed,", strike = "Yours,", strikeStyle = "header" },
            },
        }
    end)
end

function TestTranslateGeneric:test_Open_opens_overlay_at_generic_entry()
    lu.assertNil(self.reason)
    lu.assertTrue(self.app.running)
    lu.assertEquals(self.app.entry, self.mock.u32(self.mock.joaat("generic")))
end

function TestTranslateGeneric:test_Open_writes_header_row()
    lu.assertEquals(self.mock.get("Translate.Generic.textField0.style"), 0)
    lu.assertEquals(self:GetText("Translate.Generic.textField0.text"), "A Letter")
end

function TestTranslateGeneric:test_Open_writes_plain_row_as_left_body_text()
    lu.assertEquals(self.mock.get("Translate.Generic.textField1.style"), 2)
    lu.assertEquals(self:GetText("Translate.Generic.textField1.text"), "Dear Arthur,")
end

function TestTranslateGeneric:test_Open_leaves_row_empty_when_false()
    lu.assertNil(self.mock.get("Translate.Generic.textField2"))
end

function TestTranslateGeneric:test_Open_writes_style_by_name()
    lu.assertEquals(self.mock.get("Translate.Generic.textField3.style"), 3)
end

function TestTranslateGeneric:test_Open_writes_strike_in_row_styles_auto_length_style()
    lu.assertEquals(self:GetText("Translate.Generic.textField3Strike.text"), "Come back.")
    lu.assertEquals(self.mock.get("Translate.Generic.textField3Strike.style"), 6)
end

function TestTranslateGeneric:test_Open_writes_left_strike_in_left_auto_length_style()
    self:CallOnPage(self.page, function(page)
        page:SetRows({ { text = "Now", strike = "Before" } })
    end)

    lu.assertEquals(self.mock.get("Translate.Generic.textField0Strike.style"), 5)
end

function TestTranslateGeneric:test_Open_writes_header_strike_in_header_style()
    self:CallOnPage(self.page, function(page)
        page:SetRows({ { text = "Now", style = "header", strike = "Before" } })
    end)

    lu.assertEquals(self.mock.get("Translate.Generic.textField0Strike.style"), 0)
end

function TestTranslateGeneric:test_Open_writes_game_text_by_hash_and_style_by_number()
    local text = self.mock.u32(self.mock.get("Translate.Generic.textField4.text"))

    lu.assertEquals(text, self.mock.u32(self.mock.joaat("CATALOG_READ")))
    lu.assertEquals(self.mock.get("Translate.Generic.textField4.style"), 6)
end

function TestTranslateGeneric:test_Open_writes_strike_in_own_style_when_given_strikeStyle()
    lu.assertEquals(self.mock.get("Translate.Generic.textField5Strike.style"), 0)
end

function TestTranslateGeneric:test_Open_prints_no_warning_when_page_is_valid()
    Fixture.AssertNoWarnings(self.mock)
end

function TestTranslateGeneric:test_IsOpen_returns_true_whoever_opened_page()
    local open = self:CallTranslate(function(api)
        return api.IsOpen()
    end, "second")

    lu.assertTrue(open)
end

function TestTranslateGeneric:test_SetRows_writes_dropped_rows_and_strikes_empty()
    self:CallOnPage(self.page, function(page)
        page:SetRows({
            { text = "A Letter", style = "header" },
            "Dear Arthur,",
            false,
            "Come home.",
        })
    end)

    lu.assertTrue(self:IsEmpty("Translate.Generic.textField3Strike.text"))
    lu.assertTrue(self:IsEmpty("Translate.Generic.textField5.text"))
    lu.assertTrue(self:IsEmpty("Translate.Generic.textField5Strike.text"))
end

function TestTranslateGeneric:test_SetRows_writes_new_text_and_leaves_unshown_rows_unwritten()
    self:CallOnPage(self.page, function(page)
        page:SetRows({
            { text = "A Letter", style = "header" },
            "Dear Arthur,",
            false,
            "Come home.",
        })
    end)

    lu.assertEquals(self:GetText("Translate.Generic.textField3.text"), "Come home.")
    lu.assertNil(self.mock.get("Translate.Generic.textField6"))
end

function TestTranslateGeneric:test_Open_answers_busy_when_another_page_is_open()
    local ok, reason = self:Open({ rows = { "Other" } }, "second")

    lu.assertFalse(ok)
    lu.assertEquals(reason, "busy")
end

function TestTranslateGeneric:test_Close_leaves_page_of_another_resource()
    local ok = self:CallTranslate(function(api)
        return api.Close()
    end, "second")

    lu.assertFalse(ok)
end

function TestTranslateGeneric:test_enables_hud_context_each_frame_while_open()
    self.mock.ticks(2)

    lu.assertTrue(self.game.contextFrames >= 2)
    lu.assertTrue(self.app.running)
end

function TestTranslateGeneric:test_Back_closes_overlay()
    self:PressBack()

    lu.assertFalse(self.app.running)
    lu.assertFalse(self:IsOpen())
end

function TestTranslateGeneric:test_Back_runs_onClose_once_for_player()
    self:PressBack()

    lu.assertEquals(#self.closes, 1)
    lu.assertEquals(self.closes[1].reason, "player")
    lu.assertTrue(self.closes[1].shown)
end

function TestTranslateGeneric:test_Back_removes_page_rows()
    self:PressBack()

    lu.assertNil(self.mock.get("Translate"))
end

--- Stops the overlay under another app that took the screen: not running, still
--- active.
function TestTranslateGeneric:TakeOver()
    self.mock.ticks(2)
    self.app.running = false
    self.app.takenOver = true
end

function TestTranslateGeneric:test_stays_open_while_another_app_holds_it()
    self:TakeOver()

    self.mock.ticks(120)

    lu.assertTrue(self:IsOpen())
    lu.assertEquals(self.closes, {})
end

function TestTranslateGeneric:test_Back_closes_overlay_again_after_takeover()
    self:TakeOver()
    self.mock.ticks(20)
    self.app.takenOver = nil
    self.app.running = true
    self.mock.ticks(2)

    self:PressBack()

    lu.assertFalse(self.app.running)
    lu.assertEquals(self.closes[1].reason, "player")
end

function TestTranslateGeneric:test_Close_during_takeover_closes_overlay_when_it_returns()
    self:TakeOver()
    self.mock.ticks(20)
    self:CallTranslate(function(api)
        return api.Close()
    end)
    self.mock.ticks(2)

    self.app.takenOver = nil
    self.app.running = true
    self.app.active = true
    self.mock.ticks(3)

    lu.assertFalse(self.app.running)
    lu.assertEquals(self.closes[1].reason, "script")
end

TestTranslateCatalog = newClass()

local catalogSetUp = TestTranslateCatalog.setUp

function TestTranslateCatalog:setUp()
    catalogSetUp(self)
    self.page, self.reason = self:Open({
        layout = "catalog",
        rows = {
            { text = "Bailey's", style = "subHeader" },
            { text = "Beans", style = "header", divider = true },
            { text = "$2.00", style = "subHeader", divider = true },
            "Hearty.",
        },
    })
end

function TestTranslateCatalog:test_Open_opens_at_catalogue_entry()
    lu.assertNil(self.reason)
    lu.assertEquals(self.app.entry, self.mock.u32(self.mock.joaat("catalogue")))
end

function TestTranslateCatalog:test_Open_writes_sub_header_as_plain_string()
    lu.assertEquals(self.mock.get("Translate.Catalogue.textField0.text"), "Bailey's")
end

function TestTranslateCatalog:test_Open_writes_header_and_body_as_text_labels()
    lu.assertEquals(self:GetText("Translate.Catalogue.textField1.text"), "Beans")
    lu.assertEquals(self:GetText("Translate.Catalogue.textField3.text"), "Hearty.")
end

function TestTranslateCatalog:test_Open_writes_every_divider_shown_only_when_asked()
    lu.assertFalse(self.mock.get("Translate.Catalogue.divider0.isVisible"))
    lu.assertTrue(self.mock.get("Translate.Catalogue.divider1.isVisible"))
    lu.assertFalse(self.mock.get("Translate.Catalogue.divider24.isVisible"))
end

function TestTranslateCatalog:test_SetRows_writes_page_again()
    self:CallOnPage(self.page, function(page)
        page:SetRows({
            { text = "Bailey's", style = "subHeader" },
            { text = "Corn", style = "header" },
        })
    end)

    lu.assertEquals(self:GetText("Translate.Catalogue.textField1.text"), "Corn")
    lu.assertTrue(self:IsEmpty("Translate.Catalogue.textField3.text"))
    lu.assertFalse(self.mock.get("Translate.Catalogue.divider1.isVisible"))
end

function TestTranslateCatalog:test_Set_writes_page_again_when_given_table()
    self:CallOnPage(self.page, function(page)
        page:SetRows({ "Bailey's" })
    end)

    self:CallOnPage(self.page, function(page)
        page:Set({
            rows = {
                "Bailey's",
                { text = "Beans", style = "header", divider = true },
                "$2.00",
                "Hearty.",
            },
        })
    end)

    lu.assertEquals(self:GetText("Translate.Catalogue.textField3.text"), "Hearty.")
end

function TestTranslateCatalog:test_GetLayout_and_Get_return_keys()
    local layout, rows = self:CallOnPage(self.page, function(page)
        return page:GetLayout(), page:Get("rows")
    end)

    lu.assertEquals(layout, "catalog")
    lu.assertEquals(#rows, 4)
end

function TestTranslateCatalog:test_Update_export_refuses_page_of_another_resource()
    local ok = self:CallTranslate(function()
        return self.mock.resources.second.env.exports["native-translate"]:Update(self.page.id, {
            rows = {},
        })
    end, "second")

    lu.assertFalse(ok)
end

function TestTranslateCatalog:test_Close_closes_own_page_for_script()
    local ok = self:CallTranslate(function(api)
        return api.Close()
    end)
    self.mock.ticks(3)

    lu.assertTrue(ok)
    lu.assertEquals(self.closes[1].reason, "script")
    lu.assertNil(self.mock.get("Translate"))
end

TestTranslateJournal = newClass()

function TestTranslateJournal:test_Open_writes_journal_rows_and_dividers()
    local page = self:Open({
        layout = "journal",
        rows = { { text = "Day One", style = "header", divider = true }, "It rained." },
    })

    lu.assertNotEquals(page, false)
    lu.assertEquals(self.app.entry, self.mock.u32(self.mock.joaat("journal")))
    lu.assertEquals(self:GetText("Journal.textField0.text"), "Day One")
    lu.assertTrue(self.mock.get("Journal.divider0.isVisible"))
    lu.assertNil(self.mock.get("Journal.divider15"))
end

function TestTranslateJournal:test_Back_removes_journal_rows()
    self:Open({ layout = "journal", rows = { "It rained." } })

    self:PressBack()

    lu.assertNil(self.mock.get("Journal"))
end

function TestTranslateJournal:test_Open_writes_newspaper_fields()
    local page = self:Open({
        layout = "newspaper",
        heading = "THE NEW HANOVER GAZETTE",
        subheadings = { "Bank Robbed" },
        body = { "Outlaws struck at noon.", { text = "More on page two.", style = "center" } },
    })

    lu.assertNotEquals(page, false)
    lu.assertEquals(self.app.entry, self.mock.u32(self.mock.joaat("newspaper")))
    lu.assertEquals(self:GetText("Newspaper.ArticleHeading.text"), "THE NEW HANOVER GAZETTE")
    lu.assertEquals(self.mock.get("Newspaper.ArticleHeading.style"), 0)
    lu.assertTrue(self.mock.get("Newspaper.ArticleSubHeading1.isVisible"))
    lu.assertFalse(self.mock.get("Newspaper.ArticleSubHeading2.isVisible"))
    lu.assertEquals(self.mock.get("Newspaper.ArticleBody2.style"), 3)
    lu.assertFalse(self.mock.get("Newspaper.ArticleBody10.isVisible"))
end

--- Makes a page's rows, every one with a text and a style, and a strike when asked.
---@param count integer How many rows.
---@param strikes boolean? Whether each row has a strike.
---@return table rows "Row 1" to "Row <count>", struck through as "Was 1" and on.
local function makeRows(count, strikes)
    local rows = {}
    for index = 1, count do
        rows[index] = {
            text = "Row " .. index,
            style = "center",
            strike = strikes and ("Was " .. index) or nil,
        }
    end

    return rows
end

TestTranslateFullPages = newClass()

function TestTranslateFullPages:test_Open_writes_last_of_24_generic_rows()
    self:Open({ rows = makeRows(24, true) })

    lu.assertEquals(self:GetText("Translate.Generic.textField23.text"), "Row 24")
    lu.assertEquals(self.mock.get("Translate.Generic.textField23.style"), 3)
end

function TestTranslateFullPages:test_Open_writes_strike_of_every_generic_row()
    self:Open({ rows = makeRows(24, true) })

    for index = 1, 24 do
        lu.assertEquals(self:GetText(("Translate.Generic.textField%dStrike.text"):format(index - 1)), "Was " .. index)
    end
end

function TestTranslateFullPages:test_Open_writes_every_catalog_row()
    self:Open({ layout = "catalog", rows = makeRows(25) })

    for index = 1, 25 do
        lu.assertEquals(self:GetText(("Translate.Catalogue.textField%d.text"):format(index - 1)), "Row " .. index)
    end
end

function TestTranslateFullPages:test_Open_writes_every_journal_row()
    self:Open({ layout = "journal", rows = makeRows(16) })

    for index = 1, 16 do
        lu.assertEquals(self:GetText(("Journal.textField%d.text"):format(index - 1)), "Row " .. index)
    end
end

function TestTranslateFullPages:test_Open_writes_every_newspaper_subheading()
    self:Open({
        layout = "newspaper",
        heading = "GAZETTE",
        subheadings = { "One", "Two", "Three", "Four" },
    })

    lu.assertEquals(self:GetText("Newspaper.ArticleSubHeading4.text"), "Four")
    lu.assertEquals(self.mock.get("Newspaper.ArticleSubHeading4.style"), 1)
end

function TestTranslateFullPages:test_Open_writes_every_newspaper_paragraph()
    self:Open({ layout = "newspaper", heading = "GAZETTE", body = makeRows(10) })

    for index = 1, 10 do
        lu.assertEquals(self:GetText(("Newspaper.ArticleBody%d.text"):format(index)), "Row " .. index)
    end
end

TestTranslateMinigame = newClass()

local minigameSetUp = TestTranslateMinigame.setUp

function TestTranslateMinigame:setUp()
    minigameSetUp(self)
    self.page = self:Open({ layout = "minigame" })
    self.mock.ticks(2)
end

--- Calls a method on the open page as "first", then runs frames.
---@param method string The method's name.
---@param value any Its argument.
---@param frames integer? The frames; 2 when nil.
function TestTranslateMinigame:CallPage(method, value, frames)
    self:CallOnPage(self.page, function(page)
        if method == "Set" then
            page:Set("deck", value)
        else
            page[method](page, value)
        end
    end)
    self.mock.ticks(frames or 2)
end

function TestTranslateMinigame:test_Open_shows_minigame_entry()
    lu.assertTrue(self.app.running)
    lu.assertEquals(self.app.entry, self.mock.u32(self.mock.joaat("minigame")))
end

function TestTranslateMinigame:test_Open_draws_cards_from_card_set_one_by_default()
    lu.assertTrue(self.game.dicts.requested.card_set_1)
    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_1")
end

function TestTranslateMinigame:test_Open_prints_no_warning()
    Fixture.AssertNoWarnings(self.mock)
end

function TestTranslateMinigame:test_Open_loads_poker_text_block()
    lu.assertTrue(self.game.blocks.requested.MGPKR)
    lu.assertTrue(self.game.blocks.loaded.MGPKR)
end

function TestTranslateMinigame:test_SetDeck_changes_card_set()
    self:CallPage("SetDeck", 4)

    local deck = self:CallOnPage(self.page, function(page)
        return page:GetDeck()
    end)

    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_4")
    lu.assertEquals(deck, 4)
end

function TestTranslateMinigame:test_Set_keeps_cards_while_new_set_loads()
    self.game.dicts.slow.card_set_7 = true

    self:CallPage("Set", 7, 3)

    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_1")
end

function TestTranslateMinigame:test_Set_changes_cards_once_new_set_loaded()
    self.game.dicts.slow.card_set_7 = true
    self:CallPage("Set", 7, 3)

    self.game.dicts.slow.card_set_7 = nil
    self.mock.ticks(2)

    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_7")
end

function TestTranslateMinigame:test_Update_takes_texture_dictionary_by_name()
    self:CallOnPage(self.page, function(page)
        page:Update({ deck = "my_cards" })
    end)
    self.mock.ticks(2)

    lu.assertEquals(self.mock.get(DECK_FIELD), "my_cards")
end

function TestTranslateMinigame:test_SetDeck_warns_and_draws_set_one_when_past_nine()
    self:CallPage("SetDeck", 4)
    local from = #self.mock.log

    self:CallPage("SetDeck", 12)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "card set from 1 to 9")
    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_1")
end

function TestTranslateMinigame:test_Back_closes_page_and_removes_card_set_field()
    self:PressBack()

    lu.assertEquals(#self.closes, 1)
    lu.assertNil(self.mock.get("MinigamesDataStore"))
end

function TestTranslateMinigame:test_Back_closes_shown_page_for_player_though_scene_has_no_back()
    self:PressBack()

    lu.assertFalse(self.app.running)
    lu.assertEquals(self.closes[1].reason, "player")
    lu.assertTrue(self.closes[1].shown)
end

function TestTranslateMinigame:test_Back_lets_go_of_every_card_set_and_text_block()
    self:CallPage("SetDeck", 4)
    self:CallPage("SetDeck", "my_cards")

    self:PressBack()

    local released = self.game.dicts.released
    lu.assertTrue(released.card_set_1 and released.card_set_4 and released.my_cards)
    lu.assertTrue(self.game.blocks.deleted.MGPKR)
end

function TestTranslateMinigame:test_SetDeck_keeps_cards_when_set_does_not_exist()
    self.mock.unknownDicts.no_such_cards = true
    local from = #self.mock.log

    self:CallPage("SetDeck", "no_such_cards")

    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_1")
    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "cards stay as they were")
end

TestTranslateMinigameLoading = newClass()

function TestTranslateMinigameLoading:test_leaves_text_block_loaded_when_loaded_before()
    self.game.blocks.loaded.MGPKR = true
    self:Open({ layout = "minigame" })
    self.mock.ticks(2)
    local running = self.app.running

    self:PressBack()

    lu.assertTrue(running)
    lu.assertNil(self.game.blocks.deleted.MGPKR)
    lu.assertTrue(self.game.blocks.loaded.MGPKR)
end

function TestTranslateMinigameLoading:test_waits_for_slow_text_block()
    self.game.blocks.slow.MGPKR = true
    self:Open({ layout = "minigame" })
    self.mock.ticks(5)
    local running = self.app.running

    self.game.blocks.slow.MGPKR = nil
    self.game.blocks.loaded.MGPKR = true
    self.mock.ticks(3)

    lu.assertFalse(running)
    lu.assertTrue(self.app.running)
end

function TestTranslateMinigameLoading:test_waits_for_slow_card_set()
    self.game.dicts.slow.card_set_3 = true
    local page = self:Open({ layout = "minigame", deck = 3 })
    self.mock.ticks(5)
    local running = self.app.running

    self.game.dicts.slow.card_set_3 = nil
    self.mock.ticks(3)

    lu.assertNotEquals(page, false)
    lu.assertFalse(running)
    lu.assertTrue(self.app.running)
    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_3")
end

function TestTranslateMinigameLoading:test_Open_refuses_another_page_while_one_loads()
    self.game.dicts.slow.card_set_3 = true
    self:Open({ layout = "minigame", deck = 3 })
    self.mock.ticks(5)

    local ok = self:CallTranslate(function(api)
        return api.Open({ rows = { "Other" } })
    end, "second")

    lu.assertFalse(ok)
end

function TestTranslateMinigameLoading:test_page_closed_while_loading_never_shows()
    self.game.dicts.slow.card_set_5 = true
    local page = self:Open({ layout = "minigame", deck = 5 })
    self.mock.ticks(2)

    self:CallOnPage(page, function(opened)
        opened:Close()
    end)
    self.mock.ticks(2)

    lu.assertFalse(self.app.running)
    lu.assertEquals(self.closes[1].reason, "script")
    lu.assertFalse(self.closes[1].shown)
end

function TestTranslateMinigameLoading:test_card_set_that_never_loads_ends_page_as_error()
    self.game.dicts.missing.lost_cards = true
    local page = self:Open({ layout = "minigame", deck = "lost_cards" })

    self.mock.ticks(DECK_TIMEOUT_FRAMES)

    lu.assertNotEquals(page, false)
    lu.assertFalse(self.app.running)
    lu.assertEquals(self.closes[1].reason, "error")
    lu.assertStrContains(Fixture.GetLogSince(self.mock), "did not load")
    lu.assertFalse(self:IsOpen())
end

function TestTranslateMinigameLoading:test_card_set_game_lacks_ends_page_at_once()
    self.mock.unknownDicts.no_such_cards = true
    local page = self:Open({ layout = "minigame", deck = "no_such_cards" })

    self.mock.ticks(3)

    lu.assertNotEquals(page, false)
    lu.assertFalse(self.app.running)
    lu.assertEquals(self.closes[1].reason, "error")
    lu.assertStrContains(Fixture.GetLogSince(self.mock), "no texture dictionary has that name")
    lu.assertNil(self.game.dicts.requested.no_such_cards)
    lu.assertFalse(self:IsOpen())
end

function TestTranslateMinigameLoading:test_next_page_opens_after_card_set_game_lacks()
    self.mock.unknownDicts.no_such_cards = true
    self:Open({ layout = "minigame", deck = "no_such_cards" })
    self.mock.ticks(3)

    local page = self:Open({ layout = "minigame" })
    self.mock.ticks(2)

    lu.assertNotEquals(page, false)
    lu.assertTrue(self.app.running)
end

function TestTranslateMinigameLoading:test_Open_warns_when_minigame_page_has_rows()
    local page = self:Open({ layout = "minigame", rows = { "Hi" } })

    lu.assertNotEquals(page, false)
    lu.assertStrContains(Fixture.GetLogSince(self.mock), "doesn't show 'rows'")
end

TestTranslateRefusal = newClass()

function TestTranslateRefusal:test_Open_refuses_unknown_layout_and_says_why()
    local ok, reason = self:Open({ layout = "letter", rows = { "Hi" } })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "bad page")
    lu.assertStrContains(Fixture.GetLogSince(self.mock), "doesn't exist")
end

function TestTranslateRefusal:test_Open_leaves_out_rows_past_last_with_warning()
    local rows = {}
    for index = 1, 30 do
        rows[index] = "Line " .. index
    end

    local page = self:Open({ rows = rows })

    lu.assertNotEquals(page, false)
    lu.assertStrContains(Fixture.GetLogSince(self.mock), "Leaving out the rows past 24")
    lu.assertNil(self.mock.get("Translate.Generic.textField24"))
end

function TestTranslateRefusal:test_closes_page_as_error_when_overlay_never_shows()
    local page = self:Open({ rows = { "Lost" } })
    self.app.running = false

    self.mock.ticks(80)

    lu.assertNotEquals(page, false)
    lu.assertEquals(self.closes[1].reason, "error")
    lu.assertFalse(self.closes[1].shown)
end

function TestTranslateRefusal:test_Open_answers_busy_when_game_blocks_launch()
    self.app.launchResult = 1

    local ok, reason = self:Open({ rows = { "Blocked" } })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "busy")
end

function TestTranslateRefusal:test_closes_page_when_suite_uis_are_turned_off()
    self:Open({ rows = { "Off" } })
    self.mock.ticks(2)

    self.mock.run("second", function()
        self.mock.resources.second.env.exports["native-lib"]:DisableInterrupts(nil, "second")
    end)
    self.mock.ticks(3)

    lu.assertEquals(self.closes[1].reason, "disabled")
end

function TestTranslateRefusal:test_closes_page_without_onClose_when_owner_stops()
    self:Open({ rows = { "Gone" } }, "second")
    self.mock.ticks(2)

    self.mock.stop("second")

    lu.assertFalse(self.app.running)
    lu.assertFalse(self:IsOpen())
    lu.assertEquals(#self.closes, 0)
end

function TestTranslateRefusal:test_closes_overlay_when_core_stops()
    self:Open({ rows = { "Stop" } })
    self.mock.ticks(2)

    self.mock.stop("native-translate")

    lu.assertFalse(self.app.running)
end

-- ===================================================================
-- Newspaper Articles
-- ===================================================================

-- A newspaper page of three articles
local ARTICLES <const> = {
    { heading = "BANK ROBBED", subheadings = { "Masked Men" }, body = { "Three riders." } },
    { heading = "COACH ROBBED", body = { "The strongbox is gone." } },
    { heading = "ON FISHING" },
}

TestTranslateArticles = newClass()

--- Opens a newspaper page of articles, then runs two frames.
---@param page table? Keys over the page's.
---@return table|false page
function TestTranslateArticles:OpenArticles(page)
    local merged = { layout = "newspaper", articles = ARTICLES }
    for key, value in pairs(page or {}) do
        merged[key] = value
    end

    local opened = self:Open(merged)
    self.mock.ticks(2)
    return opened
end

--- Gets the live prompts on a control and their texts.
---@param name string The control's name.
---@return string[] texts
function TestTranslateArticles:GetPromptTexts(name)
    local control = self.mock.u32(self.mock.joaat(name))
    local texts = {}
    for _, prompt in pairs(self.mock.prompts) do
        if prompt.control == control and not prompt.deleted then
            texts[#texts + 1] = tostring(self.mock.varText[prompt.text])
        end
    end

    return texts
end

--- Presses a control for one frame, then runs a frame.
---@param name string The control's name.
function TestTranslateArticles:Press(name)
    local control = self.mock.u32(self.mock.joaat(name))
    self.mock.justPressed[control] = true
    self.mock.tick()
    self.mock.justPressed[control] = nil
    self.mock.tick()
end

function TestTranslateArticles:test_shows_first_article()
    self:OpenArticles()

    lu.assertEquals({
        self:GetText("Newspaper.ArticleHeading.text"),
        self:GetText("Newspaper.ArticleSubHeading1.text"),
        self:GetText("Newspaper.ArticleBody1.text"),
    }, { "BANK ROBBED", "Masked Men", "Three riders." })
end

function TestTranslateArticles:test_article_picks_the_article_shown()
    self:OpenArticles({ article = 2 })

    lu.assertEquals(self:GetText("Newspaper.ArticleHeading.text"), "COACH ROBBED")
end

function TestTranslateArticles:test_shows_next_article_prompt_only_on_first()
    self:OpenArticles()

    lu.assertEquals({
        #self:GetPromptTexts("INPUT_DOCUMENT_PAGE_PREV"),
        #self:GetPromptTexts("INPUT_DOCUMENT_PAGE_NEXT"),
    }, { 0, 1 })
    lu.assertStrContains(self:GetPromptTexts("INPUT_DOCUMENT_PAGE_NEXT")[1], "NEWS_NEXT_ARTICLE")
end

function TestTranslateArticles:test_next_turns_to_next_article()
    local page = self:OpenArticles()

    self:Press("INPUT_DOCUMENT_PAGE_NEXT")

    lu.assertEquals({
        self:GetText("Newspaper.ArticleHeading.text"),
        self.mock.get("Newspaper.ArticleSubHeading1.isVisible"),
        self:CallOnPage(page, function(opened)
            return opened:GetArticle()
        end),
    }, { "COACH ROBBED", false, 2 })
end

function TestTranslateArticles:test_middle_article_shows_both_prompts()
    self:OpenArticles({ article = 2 })

    lu.assertEquals({
        #self:GetPromptTexts("INPUT_DOCUMENT_PAGE_PREV"),
        #self:GetPromptTexts("INPUT_DOCUMENT_PAGE_NEXT"),
    }, { 1, 1 })
    lu.assertStrContains(self:GetPromptTexts("INPUT_DOCUMENT_PAGE_PREV")[1], "NEWS_PREV_ARTICLE")
end

function TestTranslateArticles:test_last_article_drops_next_prompt()
    self:OpenArticles({ article = 2 })

    self:Press("INPUT_DOCUMENT_PAGE_NEXT")

    lu.assertEquals({
        self:GetText("Newspaper.ArticleHeading.text"),
        #self:GetPromptTexts("INPUT_DOCUMENT_PAGE_NEXT"),
    }, { "ON FISHING", 0 })
end

function TestTranslateArticles:test_previous_turns_back()
    self:OpenArticles({ article = 3 })

    self:Press("INPUT_DOCUMENT_PAGE_PREV")

    lu.assertEquals(self:GetText("Newspaper.ArticleHeading.text"), "COACH ROBBED")
end

function TestTranslateArticles:test_next_on_last_article_does_nothing()
    self:OpenArticles({ article = 3 })

    self:Press("INPUT_DOCUMENT_PAGE_NEXT")

    lu.assertEquals(self:GetText("Newspaper.ArticleHeading.text"), "ON FISHING")
end

function TestTranslateArticles:test_one_article_shows_no_turn_prompts()
    self:OpenArticles({ articles = { ARTICLES[1] } })

    lu.assertEquals({
        #self:GetPromptTexts("INPUT_DOCUMENT_PAGE_PREV"),
        #self:GetPromptTexts("INPUT_DOCUMENT_PAGE_NEXT"),
    }, { 0, 0 })
end

function TestTranslateArticles:test_SetArticle_turns_to_article()
    local page = self:OpenArticles()

    self:CallOnPage(page, function(opened)
        return opened:SetArticle(3)
    end)

    lu.assertEquals(self:GetText("Newspaper.ArticleHeading.text"), "ON FISHING")
end

function TestTranslateArticles:test_article_past_last_warns_and_shows_last()
    self:OpenArticles({ article = 9 })

    lu.assertEquals({
        self:GetText("Newspaper.ArticleHeading.text"),
        Fixture.TakeLogLines(self.mock, "article must be a whole number from 1 to its 3 articles"),
    }, { "ON FISHING", 1 })
end

function TestTranslateArticles:test_close_deletes_turn_prompts()
    self:OpenArticles({ article = 2 })

    self:PressBack()

    lu.assertEquals({
        #self:GetPromptTexts("INPUT_DOCUMENT_PAGE_PREV"),
        #self:GetPromptTexts("INPUT_DOCUMENT_PAGE_NEXT"),
    }, { 0, 0 })
end

function TestTranslateArticles:test_close_keeps_shared_newspaper_root()
    self:OpenArticles()

    self:PressBack()

    lu.assertEquals({
        self.mock.get("Newspaper.ArticleHeading") == nil,
        self.mock.get("Newspaper.ArticleBody1") == nil,
        self.mock.get("Newspaper") ~= nil,
    }, { true, true, true })
end

os.exit(lu.LuaUnit.run())
