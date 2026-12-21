-- Integration tests for native-documents, run against the mock with two consumer
-- resources: the journal's pictures and gang take digits on both sheets, its
-- render target and flow block; the newspaper's articles and edition screen; the
-- item interaction that holds and puts away each; reading, closing, updates,
-- refusals and a stopped owner

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Documents = require("support.documents")

local CORE <const> = "resources/native-documents"
local API <const> = "resources/native-documents/client/api.lua"

-- The journal's flow block and state machine
local JOURNAL_FLOW <const> = "journal/flow_journal_content"
local JOURNAL_MACHINE <const> = 0x8DF884A4

--- Creates a test class with native-lib, native-documents and the consumers
--- "first" and "second" started on a fresh mock.
---@return table class
local function newClass()
    local class = {}

    function class:setUp()
        self.mock = Fixture.NewMock()
        self.game = Documents.InstallGame(self.mock)
        Fixture.StartLibrary(self.mock)
        Fixture.StartResource(self.mock, CORE)
        self.mock.start("first", { API })
        self.mock.start("second", { API })
        self.closes = {}
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Calls body as a consumer, with its NativeDocuments.
    ---@param body function Gets NativeDocuments.
    ---@param resource string? "first" when nil.
    ---@return any ... What body returns.
    function class:Call(body, resource)
        return Fixture.CallApi(self.mock, resource or "first", "NativeDocuments", body)
    end

    --- Opens a document as a consumer with interrupts off, keeping its close events
    --- in self.closes, then runs frames.
    ---@param document table The document.
    ---@param options table? Options over the test's.
    ---@param resource string? "first" when nil.
    ---@return table|false document
    ---@return string? reason
    function class:Open(document, options, resource)
        local merged = {
            interrupts = false,
            onClose = function(event)
                self.closes[#self.closes + 1] = event
            end,
        }
        for key, value in pairs(options or {}) do
            merged[key] = value
        end

        local opened, reason = self:Call(function(api)
            return api.Open(document, merged)
        end, resource)
        self.mock.ticks(3)
        return opened, reason
    end

    --- Calls body on a document as "first".
    ---@param document table The document's handle.
    ---@param body function Gets the handle.
    ---@return any ... What body returns.
    function class:On(document, body)
        return self:Call(function()
            return body(document)
        end)
    end

    --- Gets the hash of a name, as a hash field holds it.
    ---@param name string
    ---@return integer
    function class:Hash(name)
        return self.mock.joaat(name)
    end

    --- Gets the unsigned hash of a name, as the prop fakes keep models and screens.
    ---@param name string
    ---@return integer
    function class:U32(name)
        return self.mock.u32(self.mock.joaat(name))
    end

    return class
end

-- ===================================================================
-- The Journal
-- ===================================================================

-- A journal with a picture and three totals on the top sheet, and one picture on
-- the bottom sheet
local JOURNAL <const> = {
    kind = "journal",
    top = {
        images = {
            {
                texture = "journal_animal_badger_jn",
                top = 120,
                left = 820,
                width = 520,
                height = 380,
            },
        },
        takes = { 12, 1875, false, 15400 },
    },
    bottom = {
        images = {
            false,
            {
                texture = "journal_animal_armadillo_jn",
                top = 10,
                left = 20,
                width = 30,
                height = 40,
            },
        },
    },
}

TestDocumentsJournal = newClass()

function TestDocumentsJournal:test_picture_shows_with_its_texture()
    self:Open(JOURNAL)

    lu.assertTrue(self.mock.get("Journal.RtPagesTop.Image0.Visible"))
    lu.assertEquals(self.mock.get("Journal.RtPagesTop.Image0.Txd"), self:Hash("journal_animal_badger_jn"))
end

function TestDocumentsJournal:test_picture_sits_where_given()
    self:Open(JOURNAL)

    local place = {}
    for _, name in ipairs({ "Top", "Left", "Width", "Height" }) do
        place[#place + 1] = self.mock.get("Journal.RtPagesTop.Image0." .. name)
    end

    lu.assertEquals(place, { 120, 820, 520, 380 })
end

function TestDocumentsJournal:test_bottom_sheet_takes_its_own_pictures()
    self:Open(JOURNAL)

    lu.assertFalse(self.mock.get("Journal.RtPagesBottom.Image0.Visible"))
    lu.assertEquals(self.mock.get("Journal.RtPagesBottom.Image1.Height"), 40)
end

function TestDocumentsJournal:test_unused_picture_place_is_hidden_and_reset()
    self:Open(JOURNAL)

    local base = "Journal.RtPagesTop.Image19."
    lu.assertEquals({
        self.mock.get(base .. "Visible"),
        self.mock.get(base .. "Txd"),
        self.mock.get(base .. "Top"),
        self.mock.get(base .. "Left"),
        self.mock.get(base .. "Width"),
        self.mock.get(base .. "Height"),
    }, { false, 0, 0, 0, 1, 1 })
end

function TestDocumentsJournal:test_every_picture_place_of_both_sheets_is_written()
    self:Open(JOURNAL)

    local missing = {}
    for _, sheet in ipairs({ "RtPagesTop", "RtPagesBottom" }) do
        for index = 0, 19 do
            for _, name in ipairs({ "Visible", "Txd", "Top", "Left", "Width", "Height" }) do
                local path = ("Journal.%s.Image%d.%s"):format(sheet, index, name)
                if self.mock.get(path) == nil then
                    missing[#missing + 1] = path
                end
            end
        end
    end

    lu.assertEquals(missing, {})
end

function TestDocumentsJournal:test_take_draws_one_digit_texture_each()
    self:Open(JOURNAL)

    local base = "Journal.RtPagesTop.GangTakeTotal0."
    lu.assertEquals({
        self.mock.get(base .. "Image0.Txd"),
        self.mock.get(base .. "Image1.Txd"),
        self.mock.get(base .. "Image2.Visible"),
    }, { self:Hash("journal_gt_numbers_1a"), self:Hash("journal_gt_numbers_2a"), false })
end

function TestDocumentsJournal:test_thousands_digit_has_comma()
    self:Open(JOURNAL)

    lu.assertEquals(self.mock.get("Journal.RtPagesTop.GangTakeTotal1.Image0.Txd"), self:Hash("journal_gt_numbers_1a_comma"))
end

function TestDocumentsJournal:test_five_digit_take_has_comma_on_second_digit()
    self:Open(JOURNAL)

    lu.assertEquals(self.mock.get("Journal.RtPagesTop.GangTakeTotal3.Image1.Txd"), self:Hash("journal_gt_numbers_5a_comma"))
end

function TestDocumentsJournal:test_row_left_false_is_empty()
    self:Open(JOURNAL)

    lu.assertFalse(self.mock.get("Journal.RtPagesTop.GangTakeTotal2.Image0.Visible"))
end

function TestDocumentsJournal:test_digit_sits_where_game_places_it()
    self:Open(JOURNAL)

    local base = "Journal.RtPagesTop.GangTakeTotal1.Image2."
    lu.assertEquals({
        self.mock.get(base .. "Top"),
        self.mock.get(base .. "Left"),
        self.mock.get(base .. "Width"),
        self.mock.get(base .. "Height"),
    }, { 126, 617, 20, 33 })
end

function TestDocumentsJournal:test_last_row_takes_default_place()
    self:Open(JOURNAL)

    local base = "Journal.RtPagesBottom.GangTakeTotal16.Image4."
    lu.assertEquals({
        self.mock.get(base .. "Top"),
        self.mock.get(base .. "Left"),
        self.mock.get(base .. "Width"),
        self.mock.get(base .. "Height"),
    }, { 906, 634, 17, 30 })
end

function TestDocumentsJournal:test_every_take_digit_of_both_sheets_is_written()
    self:Open(JOURNAL)

    local missing = {}
    for _, sheet in ipairs({ "RtPagesTop", "RtPagesBottom" }) do
        for row = 0, 16 do
            for digit = 0, 4 do
                for _, name in ipairs({ "Visible", "Txd", "Top", "Left", "Width", "Height" }) do
                    local path = ("Journal.%s.GangTakeTotal%d.Image%d.%s"):format(sheet, row, digit, name)
                    if self.mock.get(path) == nil then
                        missing[#missing + 1] = path
                    end
                end
            end
        end
    end

    lu.assertEquals(missing, {})
end

function TestDocumentsJournal:test_takes_journal_out_as_game_does()
    self:Open(JOURNAL)

    lu.assertEquals(self.game.interaction.started, {
        item = self:U32("document_player_journal"),
        state = self:U32("book@w15-8_h20-6_infinite_pages_unholster"),
    })
end

function TestDocumentsJournal:test_GetObject_returns_held_journal()
    local opened = self:Open(JOURNAL)

    local object = self:On(opened, function(document)
        return document:GetObject()
    end)

    lu.assertEquals({ object, self.game.interaction.slot }, { 701, self:U32("PrimaryItem") })
end

function TestDocumentsJournal:test_back_holsters_journal()
    self:Open(JOURNAL)

    Documents.PressBack(self.mock)

    lu.assertEquals(self.game.interaction.away, self:U32("book@w15-8_h20-6_infinite_pages_holster_ab"))
end

function TestDocumentsJournal:test_registers_journal_render_target()
    self:Open(JOURNAL)

    lu.assertTrue(self.mock.renderTargets.journal01x_ct)
end

function TestDocumentsJournal:test_enters_journal_flow_block_at_zero()
    self:Open(JOURNAL)

    lu.assertEquals(self.mock.flows[self:U32(JOURNAL_FLOW)].entered, 0)
end

function TestDocumentsJournal:test_creates_journal_state_machine()
    self:Open(JOURNAL)

    lu.assertNotNil(self.mock.machines[JOURNAL_MACHINE])
end

function TestDocumentsJournal:test_waits_for_flow_block_to_load()
    self.mock.flowLoadFrames = 100

    self:Open(JOURNAL)

    lu.assertNil(self.mock.get("Journal.RtPagesTop"))
end

function TestDocumentsJournal:test_waits_for_picture_dictionary_to_load()
    self.mock.missingDicts.journal_animal_badger_jn = true

    self:Open(JOURNAL)

    lu.assertNil(self.game.interaction.started)
end

function TestDocumentsJournal:test_closes_when_assets_never_load()
    self.mock.flowLoadFrames = 100000

    self:Open(JOURNAL)
    self.mock.ticks(700)

    lu.assertEquals(self.closes[1], { reason = "error", shown = false })
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "did not load in time"), 1)
end

function TestDocumentsJournal:test_SetTop_draws_new_takes()
    local opened = self:Open(JOURNAL)

    self:On(opened, function(document)
        return document:SetTop({ takes = { 7 } })
    end)
    self.mock.ticks(2)

    lu.assertEquals(self.mock.get("Journal.RtPagesTop.GangTakeTotal0.Image0.Txd"), self:Hash("journal_gt_numbers_7a"))
end

function TestDocumentsJournal:test_SetTop_hides_pictures_left_out()
    local opened = self:Open(JOURNAL)

    self:On(opened, function(document)
        return document:SetTop({ takes = { 7 } })
    end)
    self.mock.ticks(2)

    lu.assertFalse(self.mock.get("Journal.RtPagesTop.Image0.Visible"))
end

function TestDocumentsJournal:test_GetTop_returns_sheet_as_set()
    local opened = self:Open(JOURNAL)

    local top = self:On(opened, function(document)
        return document:GetTop()
    end)

    lu.assertEquals(top.takes, { 12, 1875, false, 15400 })
end

function TestDocumentsJournal:test_bad_take_warns_and_leaves_row_empty()
    self:Open({ kind = "journal", top = { takes = { 100000 } } })

    lu.assertFalse(self.mock.get("Journal.RtPagesTop.GangTakeTotal0.Image0.Visible"))
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "whole number from 0 to 99999"), 1)
end

function TestDocumentsJournal:test_picture_without_texture_warns_and_stays_empty()
    self:Open({ kind = "journal", top = { images = { { top = 5 } } } })

    lu.assertFalse(self.mock.get("Journal.RtPagesTop.Image0.Visible"))
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "needs a texture's name"), 1)
end

function TestDocumentsJournal:test_picture_without_dictionary_warns_and_stays_empty()
    self.mock.unknownDicts.journal_unknown = true

    self:Open({ kind = "journal", top = { images = { { texture = "journal_unknown" } } } })

    lu.assertFalse(self.mock.get("Journal.RtPagesTop.Image0.Visible"))
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "no dictionary of the same name"), 1)
end

function TestDocumentsJournal:test_too_many_pictures_warns()
    local images = {}
    for index = 1, 21 do
        images[index] = { texture = "journal_animal_badger_jn" }
    end

    self:Open({ kind = "journal", top = { images = images } })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "20 pictures at most"), 1)
end

function TestDocumentsJournal:test_too_many_takes_warns()
    local takes = {}
    for index = 1, 18 do
        takes[index] = index
    end

    self:Open({ kind = "journal", top = { takes = takes } })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "17 gang take rows at most"), 1)
end

function TestDocumentsJournal:test_sheet_that_is_no_table_warns()
    self:Open({ kind = "journal", bottom = 5 })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "must be a table of images and takes"), 1)
end

function TestDocumentsJournal:test_unknown_key_warns()
    self:Open({ kind = "journal", heading = "Tuesday" })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "doesn't show 'heading'"), 1)
end

-- ===================================================================
-- The Take Page and Bank Debt Page
-- ===================================================================

-- A take page: its key icon, a row with a label and total, and a row with a
-- label alone
local TAKE_PAGE <const> = {
    kind = "journal",
    top = {
        images = {
            { texture = "journal_animal_badger_jn", top = 1, left = 2, width = 3, height = 4 },
        },
        takes = {
            { label = "journal_gt_winter_4" },
            { label = "journal_gt_home_rob", total = 150 },
        },
        takesIcon = true,
    },
}

--- Gets the fields of one picture place of the top sheet.
---@param mock table The mock.
---@param index integer The place, from 0.
---@return table place { Visible, Txd, Top, Left, Width, Height }
local function getPlace(mock, index)
    local base = ("Journal.RtPagesTop.Image%d."):format(index)
    return {
        mock.get(base .. "Visible"),
        mock.get(base .. "Txd"),
        mock.get(base .. "Top"),
        mock.get(base .. "Left"),
        mock.get(base .. "Width"),
        mock.get(base .. "Height"),
    }
end

function TestDocumentsJournal:test_take_icon_follows_sheets_pictures()
    self:Open(TAKE_PAGE)

    lu.assertEquals(getPlace(self.mock, 1), { true, self:Hash("gang_takes_icon"), 11, 386, 81, 46 })
end

function TestDocumentsJournal:test_special_take_icon()
    self:Open({ kind = "journal", top = { takesIcon = "special" } })

    lu.assertEquals(self.mock.get("Journal.RtPagesTop.Image0.Txd"), self:Hash("gang_takes_special_icon"))
end

function TestDocumentsJournal:test_take_label_spans_its_row()
    self:Open(TAKE_PAGE)

    lu.assertEquals(getPlace(self.mock, 3), {
        true,
        self:Hash("journal_gt_home_rob"),
        123,
        42,
        684,
        52,
    })
end

function TestDocumentsJournal:test_label_without_total_leaves_digits_empty()
    self:Open(TAKE_PAGE)

    lu.assertEquals({
        self.mock.get("Journal.RtPagesTop.Image2.Txd"),
        self.mock.get("Journal.RtPagesTop.GangTakeTotal0.Image0.Visible"),
        self.mock.get("Journal.RtPagesTop.GangTakeTotal1.Image0.Txd"),
    }, { self:Hash("journal_gt_winter_4"), false, self:Hash("journal_gt_numbers_1a") })
end

function TestDocumentsJournal:test_bad_take_label_warns_and_keeps_total()
    self:Open({ kind = "journal", top = { takes = { { label = 5, total = 7 } } } })

    lu.assertEquals({
        self.mock.get("Journal.RtPagesTop.Image0.Visible"),
        self.mock.get("Journal.RtPagesTop.GangTakeTotal0.Image0.Txd"),
        Fixture.TakeLogLines(self.mock, "label must be a texture's name"),
    }, { false, self:Hash("journal_gt_numbers_7a"), 1 })
end

function TestDocumentsJournal:test_empty_take_row_table_leaves_row_empty()
    self:Open({ kind = "journal", top = { takes = { {} } } })

    lu.assertFalse(self.mock.get("Journal.RtPagesTop.GangTakeTotal0.Image0.Visible"))
end

function TestDocumentsJournal:test_bad_take_icon_warns()
    self:Open({ kind = "journal", top = { takesIcon = "gold" } })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, 'takesIcon must be true or "special"'), 1)
end

function TestDocumentsJournal:test_debt_page_takes_layout_a_on_left_page()
    self:Open({ kind = "journal", top = { debt = { body = "journal_beechers_debt_a_4" } } })

    lu.assertEquals({ getPlace(self.mock, 0), getPlace(self.mock, 1) }, {
        { true, self:Hash("journal_beechers_debt_a"), 21, 51, 672, 113 },
        { true, self:Hash("journal_beechers_debt_a_4"), 173, 50, 671, 808 },
    })
end

function TestDocumentsJournal:test_debt_page_takes_layout_b_on_right_page()
    self:Open({
        kind = "journal",
        top = { debt = { body = "journal_beechers_debt_b_10", page = "right" } },
    })

    lu.assertEquals({ getPlace(self.mock, 0), getPlace(self.mock, 1) }, {
        { true, self:Hash("journal_beechers_debt_a"), 27, 804, 672, 113 },
        { true, self:Hash("journal_beechers_debt_b_10"), 159, 804, 667, 803 },
    })
end

function TestDocumentsJournal:test_debt_page_without_body_warns()
    self:Open({ kind = "journal", top = { debt = { page = "left" } } })

    lu.assertEquals({
        self.mock.get("Journal.RtPagesTop.Image0.Visible"),
        Fixture.TakeLogLines(self.mock, "bank debt page needs its body"),
    }, { false, 1 })
end

function TestDocumentsJournal:test_debt_page_on_bad_page_warns_and_goes_left()
    self:Open({
        kind = "journal",
        top = { debt = { body = "journal_beechers_debt_a_4", page = "middle" } },
    })

    lu.assertEquals({
        self.mock.get("Journal.RtPagesTop.Image0.Left"),
        Fixture.TakeLogLines(self.mock, 'must be "left" or "right"'),
    }, { 51, 1 })
end

function TestDocumentsJournal:test_labels_past_twentieth_picture_warn()
    local images = {}
    local takes = {}
    for index = 1, 18 do
        images[index] = false
    end

    for index = 1, 3 do
        takes[index] = { label = "journal_gt_home_rob" }
    end

    self:Open({ kind = "journal", top = { images = images, takes = takes } })

    lu.assertEquals({
        self.mock.get("Journal.RtPagesTop.Image19.Visible"),
        Fixture.TakeLogLines(self.mock, "take labels, icon and bank debt page included"),
    }, { true, 1 })
end

-- ===================================================================
-- The Toggle
-- ===================================================================

-- A journal whose toggle shows the bank debt page in place of the take page
local TOGGLED <const> = {
    kind = "journal",
    top = { takes = { 5 } },
    toggle = { sheet = { debt = { body = "journal_beechers_debt_a_4" } } },
}

--- Gets the toggle's prompt: the live one on Extra Option.
---@param mock table The mock.
---@return table? prompt
local function getTogglePrompt(mock)
    local control = mock.u32(mock.joaat("INPUT_GAME_MENU_EXTRA_OPTION"))
    for _, prompt in pairs(mock.prompts) do
        if prompt.control == control and not prompt.deleted then return prompt end
    end

    return nil
end

--- Gets the text the toggle's prompt reads.
---@param mock table The mock.
---@return string text
local function getToggleText(mock)
    return tostring(mock.varText[getTogglePrompt(mock).text])
end

function TestDocumentsJournal:test_toggle_prompt_offers_bank_debt()
    self:Open(TOGGLED)
    self.mock.ticks(1)

    lu.assertStrContains(getToggleText(self.mock), "JOURNAL_SHOW_DEBT")
end

function TestDocumentsJournal:test_toggle_prompt_joins_item_interaction_group()
    self:Open(TOGGLED)
    self.mock.ticks(1)

    lu.assertEquals(getTogglePrompt(self.mock).group, self:U32("item_interaction_prompts"))
end

function TestDocumentsJournal:test_toggle_shows_its_sheet_on_top()
    self:Open(TOGGLED)

    Documents.Press(self.mock, "INPUT_GAME_MENU_EXTRA_OPTION")

    lu.assertEquals({
        self.mock.get("Journal.RtPagesTop.Image0.Txd"),
        self.mock.get("Journal.RtPagesTop.GangTakeTotal0.Image0.Visible"),
    }, { self:Hash("journal_beechers_debt_a"), false })
end

function TestDocumentsJournal:test_toggle_prompt_offers_to_hide_once_shown()
    self:Open(TOGGLED)

    Documents.Press(self.mock, "INPUT_GAME_MENU_EXTRA_OPTION")

    lu.assertStrContains(getToggleText(self.mock), "JOURNAL_HIDE_DEBT")
end

function TestDocumentsJournal:test_toggle_pressed_again_shows_top_again()
    self:Open(TOGGLED)

    Documents.Press(self.mock, "INPUT_GAME_MENU_EXTRA_OPTION")
    Documents.Press(self.mock, "INPUT_GAME_MENU_EXTRA_OPTION")

    lu.assertEquals(self.mock.get("Journal.RtPagesTop.GangTakeTotal0.Image0.Txd"), self:Hash("journal_gt_numbers_5a"))
end

function TestDocumentsJournal:test_GetToggle_says_whether_shown()
    local opened = self:Open(TOGGLED)

    Documents.Press(self.mock, "INPUT_GAME_MENU_EXTRA_OPTION")

    lu.assertTrue(self:On(opened, function(document)
        return document:GetToggle().shown
    end))
end

function TestDocumentsJournal:test_takes_toggle_offers_gang_savings()
    self:Open({
        kind = "journal",
        toggle = { sheet = { takes = { 5 } }, prompt = "takes", shown = true },
    })
    self.mock.ticks(1)

    lu.assertStrContains(getToggleText(self.mock), "JOURNAL_HIDE_GANG_TAKES")
end

function TestDocumentsJournal:test_bad_toggle_warns()
    self:Open({ kind = "journal", toggle = { sheet = {}, prompt = "bounty" } })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "toggle must be"), 1)
end

function TestDocumentsJournal:test_toggle_removed_by_update_deletes_prompt()
    local opened = self:Open(TOGGLED)

    self:On(opened, function(document)
        return document:SetToggle(false)
    end)
    self.mock.ticks(2)

    lu.assertNil(getTogglePrompt(self.mock))
end

function TestDocumentsJournal:test_put_away_deletes_toggle_prompt()
    self:Open(TOGGLED)

    Documents.PressBack(self.mock)

    lu.assertNil(getTogglePrompt(self.mock))
end

-- ===================================================================
-- Turning Pages
-- ===================================================================

-- The interaction's anim events: a turn forward or back, and a turn's end
local TURN_NEXT <const> = 0xA3FD6E28
local TURN_PREV <const> = 0xAA0E2DAD
local TURN_END <const> = 0xC95271F6

-- A journal of three pages, each told apart by its first total
local PAGED <const> = {
    kind = "journal",
    pages = { { takes = { 1 } }, { takes = { 2 } }, { takes = { 3 } } },
    page = 2,
}

--- Gets the digit texture of a sheet's first total.
---@param mock table The mock.
---@param side string "Top" or "Bottom".
---@return integer? txd
local function getFirstDigit(mock, side)
    return mock.get(("Journal.RtPages%s.GangTakeTotal0.Image0.Txd"):format(side))
end

function TestDocumentsJournal:test_pages_show_open_page_on_both_sheets()
    self:Open(PAGED)

    lu.assertEquals({ getFirstDigit(self.mock, "Top"), getFirstDigit(self.mock, "Bottom") }, {
        self:Hash("journal_gt_numbers_2a"),
        self:Hash("journal_gt_numbers_2a"),
    })
end

function TestDocumentsJournal:test_turn_forward_lays_next_page_under_leaf()
    self:Open(PAGED)

    self.game.events[self.mock.u32(TURN_NEXT)] = true
    self.mock.ticks(1)
    self.game.events[self.mock.u32(TURN_NEXT)] = nil

    lu.assertEquals({ getFirstDigit(self.mock, "Top"), getFirstDigit(self.mock, "Bottom") }, {
        self:Hash("journal_gt_numbers_2a"),
        self:Hash("journal_gt_numbers_3a"),
    })
end

function TestDocumentsJournal:test_turn_back_lays_previous_page_on_top()
    self:Open(PAGED)

    Documents.FireEvent(self.mock, self.game, TURN_PREV)

    lu.assertEquals({ getFirstDigit(self.mock, "Top"), getFirstDigit(self.mock, "Bottom") }, {
        self:Hash("journal_gt_numbers_1a"),
        self:Hash("journal_gt_numbers_2a"),
    })
end

function TestDocumentsJournal:test_turn_end_shows_new_page_on_both_sheets()
    local opened = self:Open(PAGED)

    Documents.FireEvent(self.mock, self.game, TURN_PREV)
    Documents.FireEvent(self.mock, self.game, TURN_END)

    lu.assertEquals({
        getFirstDigit(self.mock, "Bottom"),
        self:On(opened, function(document)
            return document:GetPage()
        end),
    }, { self:Hash("journal_gt_numbers_1a"), 1 })
end

function TestDocumentsJournal:test_blocks_chapter_turns()
    self:Open(PAGED)

    lu.assertEquals({
        Documents.IsBlocked(self.mock, self.game, "JOURNAL_BLOCK_CHAPTER_NEXT"),
        Documents.IsBlocked(self.mock, self.game, "JOURNAL_BLOCK_CHAPTER_PREV"),
        Documents.IsBlocked(self.mock, self.game, "JOURNAL_BLOCK_PAGE_NEXT"),
        Documents.IsBlocked(self.mock, self.game, "JOURNAL_BLOCK_PAGE_PREV"),
    }, { true, true, false, false })
end

function TestDocumentsJournal:test_blocks_turn_past_last_page()
    self:Open({ kind = "journal", pages = PAGED.pages, page = 3 })

    Documents.FireEvent(self.mock, self.game, TURN_NEXT)

    lu.assertEquals({
        Documents.IsBlocked(self.mock, self.game, "JOURNAL_BLOCK_PAGE_NEXT"),
        getFirstDigit(self.mock, "Bottom"),
    }, { true, self:Hash("journal_gt_numbers_3a") })
end

function TestDocumentsJournal:test_blocks_turn_before_first_page()
    self:Open({ kind = "journal", pages = PAGED.pages })

    lu.assertTrue(Documents.IsBlocked(self.mock, self.game, "JOURNAL_BLOCK_PAGE_PREV"))
end

function TestDocumentsJournal:test_blocks_turns_while_one_runs()
    self:Open(PAGED)

    Documents.FireEvent(self.mock, self.game, TURN_NEXT)

    lu.assertEquals({
        Documents.IsBlocked(self.mock, self.game, "JOURNAL_BLOCK_PAGE_NEXT"),
        Documents.IsBlocked(self.mock, self.game, "JOURNAL_BLOCK_PAGE_PREV"),
    }, { true, true })
end

function TestDocumentsJournal:test_blocks_turns_while_toggle_shown()
    self:Open({
        kind = "journal",
        pages = PAGED.pages,
        page = 2,
        toggle = { sheet = {}, shown = true },
    })

    lu.assertEquals({
        Documents.IsBlocked(self.mock, self.game, "JOURNAL_BLOCK_PAGE_NEXT"),
        Documents.IsBlocked(self.mock, self.game, "JOURNAL_BLOCK_PAGE_PREV"),
    }, { true, true })
end

function TestDocumentsJournal:test_SetPage_opens_that_page()
    local opened = self:Open(PAGED)

    self:On(opened, function(document)
        return document:SetPage(3)
    end)
    self.mock.ticks(2)

    lu.assertEquals(getFirstDigit(self.mock, "Top"), self:Hash("journal_gt_numbers_3a"))
end

function TestDocumentsJournal:test_bad_page_warns_and_opens_first()
    self:Open({ kind = "journal", pages = PAGED.pages, page = 9 })

    lu.assertEquals({
        getFirstDigit(self.mock, "Top"),
        Fixture.TakeLogLines(self.mock, "page must be a whole number from 1 to 3"),
    }, { self:Hash("journal_gt_numbers_1a"), 1 })
end

function TestDocumentsJournal:test_pages_with_top_warns()
    self:Open({ kind = "journal", pages = PAGED.pages, top = { takes = { 9 } } })

    lu.assertEquals({
        getFirstDigit(self.mock, "Top"),
        Fixture.TakeLogLines(self.mock, "so its top and bottom do nothing"),
    }, { self:Hash("journal_gt_numbers_1a"), 1 })
end

function TestDocumentsJournal:test_empty_pages_warn()
    self:Open({ kind = "journal", pages = {} })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "pages must be a list of sheets"), 1)
end

-- ===================================================================
-- The Newspaper
-- ===================================================================

-- A newspaper with one dynamic article and the fishing article
local NEWSPAPER <const> = {
    kind = "newspaper",
    paper = "nh",
    edition = 1,
    articles = { "D_RBRAN" },
    fishing = "FISHING_PERCH",
}

TestDocumentsNewspaper = newClass()

function TestDocumentsNewspaper:test_article_shows_with_paper_prefix()
    self:Open(NEWSPAPER)

    lu.assertTrue(self.mock.get("Newspaper.DynamicArticle_01.Visible"))
    lu.assertEquals(self.mock.get("Newspaper.DynamicArticle_01.Texture"), "NH_D_RBRAN")
end

function TestDocumentsNewspaper:test_article_left_out_is_hidden()
    self:Open(NEWSPAPER)

    lu.assertFalse(self.mock.get("Newspaper.DynamicArticle_02.Visible"))
end

function TestDocumentsNewspaper:test_second_article_shows()
    self:Open({ kind = "newspaper", articles = { false, "D_CACR01" } })

    lu.assertEquals(self.mock.get("Newspaper.DynamicArticle_02.Texture"), "NH_D_CACR01")
end

function TestDocumentsNewspaper:test_fishing_article_shows()
    self:Open(NEWSPAPER)

    lu.assertTrue(self.mock.get("Newspaper.FishingArticle.Visible"))
    lu.assertEquals(self.mock.get("Newspaper.FishingArticle.Texture"), "NH_FISHING_PERCH")
end

function TestDocumentsNewspaper:test_fishing_article_left_out_is_hidden()
    self:Open({ kind = "newspaper" })

    lu.assertFalse(self.mock.get("Newspaper.FishingArticle.Visible"))
end

function TestDocumentsNewspaper:test_holds_made_prop_as_editions_item()
    self:Open(NEWSPAPER)

    lu.assertEquals(self.game.interaction.held, {
        item = self:U32("document_newspaper_ed_01_nh"),
        entity = 701,
        slot = self:U32("PrimaryItem"),
        state = self:U32("document_inspect@newspaper_base"),
    })
    lu.assertNil(self.game.interaction.started)
end

function TestDocumentsNewspaper:test_makes_networked_newspaper_prop()
    self:Open(NEWSPAPER)

    lu.assertEquals(self.game.objects[701], {
        model = self:U32("p_cs_newspaper_02x"),
        made = true,
        network = true,
    })
end

function TestDocumentsNewspaper:test_waits_for_prop_model_to_load()
    self.game.models.loads = false

    self:Open(NEWSPAPER)

    lu.assertEquals({ self.game.interaction.held, next(self.game.objects) }, { nil, nil })
end

function TestDocumentsNewspaper:test_closes_when_prop_model_never_loads()
    self.game.models.loads = false

    self:Open(NEWSPAPER)
    self.mock.ticks(700)

    lu.assertEquals(self.closes, { { reason = "error", shown = false } })
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "did not load in time"), 1)
end

function TestDocumentsNewspaper:test_prop_not_made_takes_item_out_instead()
    self.game.models.creates = false

    self:Open(NEWSPAPER)

    lu.assertEquals(self.game.interaction.started, {
        item = self:U32("document_newspaper_ed_01_nh"),
        state = self:U32("document_inspect@newspaper_intro"),
    })
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "prop could not be made"), 1)
end

function TestDocumentsNewspaper:test_close_deletes_made_prop_and_releases_model()
    local opened = self:Open(NEWSPAPER)

    self:On(opened, function(document)
        return document:Close()
    end)
    self.mock.ticks(2)

    lu.assertEquals({
        self.game.objects[701],
        self.game.models.released[self:U32("p_cs_newspaper_02x")],
    }, { nil, true })
end

function TestDocumentsNewspaper:test_given_entity_makes_no_prop()
    self.game.objects[555] = { model = 0 }

    self:Open(NEWSPAPER, { entity = 555 })

    lu.assertNil(self.game.models.requested[self:U32("p_cs_newspaper_02x")])
end

function TestDocumentsNewspaper:test_blackwater_item_has_no_suffix()
    self:Open({ kind = "newspaper", paper = "bl", edition = 10 })

    lu.assertEquals(self.game.interaction.held.item, self:U32("document_newspaper_ed_10"))
end

function TestDocumentsNewspaper:test_waits_for_held_prop_before_setting_screen()
    self.game.interaction.startsRunning = false

    self:Open(NEWSPAPER)

    lu.assertEquals({
        next(self.game.scenes),
        self.mock.get("Newspaper.DynamicArticle_01.Texture"),
    }, { nil, nil })
end

function TestDocumentsNewspaper:test_writes_articles_once_held()
    self.game.interaction.startsRunning = false
    self:Open(NEWSPAPER)

    self.game.interaction.running = true
    self.mock.ticks(2)

    lu.assertEquals({
        self.mock.get("Newspaper.DynamicArticle_01.Texture"),
        self.mock.get("Newspaper.FishingArticle.Visible"),
    }, { "NH_D_RBRAN", true })
end

function TestDocumentsNewspaper:test_rewrites_articles_removed_before_held()
    self.game.interaction.startsRunning = false
    self:Open(NEWSPAPER)
    local globals = self.mock.globals
    local root = globals.DatabindingAddDataContainerFromPath("", "Newspaper")
    globals.DatabindingRemoveDataEntry(globals.DatabindingAddDataContainer(root, "DynamicArticle_01"))

    self.game.interaction.running = true
    self.mock.ticks(2)

    lu.assertTrue(self.mock.get("Newspaper.DynamicArticle_01.Visible"))
end

function TestDocumentsNewspaper:test_back_puts_newspaper_away()
    self:Open(NEWSPAPER)

    Documents.PressBack(self.mock)

    lu.assertEquals({
        self.game.interaction.away,
        self.game.objects[701],
    }, {
        self:U32("document_inspect@newspaper_outro"),
        nil,
    })
end

function TestDocumentsNewspaper:test_requests_edition_scene_as_game_does()
    self:Open(NEWSPAPER)

    lu.assertEquals(self.game.scenes[41].request, -2)
end

function TestDocumentsNewspaper:test_points_edition_view_at_prop_model()
    self:Open(NEWSPAPER)

    lu.assertEquals(Documents.GetEdition(self.game).target, self:U32("p_cs_newspaper_02x"))
end

function TestDocumentsNewspaper:test_points_view_once_it_is_there()
    self.game.viewReady = false
    self:Open(NEWSPAPER)
    local before = Documents.GetEdition(self.game).target

    self.game.viewReady = true
    self.mock.ticks(1)

    lu.assertEquals({
        before,
        Documents.GetEdition(self.game).target,
    }, {
        nil,
        self:U32("p_cs_newspaper_02x"),
    })
end

function TestDocumentsNewspaper:test_stops_pointing_view_once_inspecting()
    self:Open(NEWSPAPER)

    self.mock.ticks(5)

    lu.assertEquals(self.game.scenes[41].pointed, 1)
end

function TestDocumentsNewspaper:test_keeps_pointing_view_while_not_inspecting()
    self.game.objects[555] = { model = 0 }
    self:Open(NEWSPAPER, { entity = 555, read = false })
    local before = self.game.scenes[41].pointed

    self.mock.ticks(5)

    lu.assertEquals(self.game.scenes[41].pointed, before + 5)
end

function TestDocumentsNewspaper:test_registers_no_render_target_or_dictionary()
    self.mock.missingDicts.NH_E01_MAIN = true

    self:Open(NEWSPAPER)

    lu.assertEquals({
        self.mock.renderTargets.p_newpaper01x,
        self.mock.requestedDicts.NH_E01_MAIN,
        Documents.GetEdition(self.game).screen,
    }, { nil, nil, self:U32("newspapers/newspaper_nh_01") })
end

function TestDocumentsNewspaper:test_close_releases_edition_scene()
    local opened = self:Open(NEWSPAPER)

    self:On(opened, function(document)
        return document:Close()
    end)
    self.mock.ticks(2)

    lu.assertEquals({
        Documents.GetEdition(self.game),
        self.game.scenes[41].released,
    }, {
        nil,
        true,
    })
end

function TestDocumentsNewspaper:test_SetEdition_releases_old_scene()
    local opened = self:Open(NEWSPAPER)

    self:On(opened, function(document)
        return document:SetEdition(9)
    end)
    self.mock.ticks(2)

    lu.assertEquals({
        self.game.scenes[41].released,
        Documents.GetEdition(self.game),
    }, {
        true,
        {
            screen = self:U32("newspapers/newspaper_nh_09"),
            target = self:U32("p_cs_newspaper_02x"),
        },
    })
end

function TestDocumentsNewspaper:test_shows_edition_screen_on_prop()
    self:Open(NEWSPAPER)

    lu.assertEquals(Documents.GetEdition(self.game).screen, self:U32("newspapers/newspaper_nh_01"))
end

function TestDocumentsNewspaper:test_alternate_sets_second_printing()
    self:Open({ kind = "newspaper", alternate = true })

    lu.assertEquals(Documents.GetEdition(self.game).screen, self:U32("newspapers/newspaper_nh_01_b"))
end

function TestDocumentsNewspaper:test_alternate_past_first_edition_warns_and_sets_first_printing()
    self:Open({ kind = "newspaper", edition = 3, alternate = true })

    lu.assertEquals(Documents.GetEdition(self.game).screen, self:U32("newspapers/newspaper_nh_03"))
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "Only edition 1 has a second printing"), 1)
end

function TestDocumentsNewspaper:test_paper_sets_screen_and_prefix()
    self:Open({ kind = "newspaper", paper = "sd", edition = 12, articles = { "D_UTP2" } })

    lu.assertEquals(Documents.GetEdition(self.game).screen, self:U32("newspapers/newspaper_sd_12"))
    lu.assertEquals(self.mock.get("Newspaper.DynamicArticle_01.Texture"), "SD_D_UTP2")
end

function TestDocumentsNewspaper:test_bad_paper_does_not_open()
    local opened, reason = self:Open({ kind = "newspaper", paper = "ny" })

    lu.assertEquals({ opened, reason }, { false, "bad document" })
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "paper must be"), 1)
end

function TestDocumentsNewspaper:test_edition_past_fourteen_does_not_open()
    local opened, reason = self:Open({ kind = "newspaper", edition = 15 })

    lu.assertEquals({ opened, reason }, { false, "bad document" })
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "edition must be"), 1)
end

function TestDocumentsNewspaper:test_bad_article_warns_and_is_hidden()
    self:Open({ kind = "newspaper", articles = { 5 } })

    lu.assertFalse(self.mock.get("Newspaper.DynamicArticle_01.Visible"))
    lu.assertEquals(Fixture.TakeLogLines(self.mock, 'such as "D_RBRAN"'), 1)
end

function TestDocumentsNewspaper:test_third_article_warns()
    self:Open({ kind = "newspaper", articles = { "D_RBRAN", "D_CACR01", "D_UTP2" } })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "2 dynamic articles at most"), 1)
end

function TestDocumentsNewspaper:test_SetEdition_sets_new_screen()
    local opened = self:Open(NEWSPAPER)

    self:On(opened, function(document)
        return document:SetEdition(9)
    end)
    self.mock.ticks(2)

    lu.assertEquals(Documents.GetEdition(self.game).screen, self:U32("newspapers/newspaper_nh_09"))
end

function TestDocumentsNewspaper:test_SetEdition_refuses_bad_edition()
    local opened = self:Open(NEWSPAPER)

    local ok = self:On(opened, function(document)
        return document:SetEdition(0)
    end)

    lu.assertFalse(ok)
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "edition must be"), 1)
end

function TestDocumentsNewspaper:test_GetKind_returns_newspaper()
    local opened = self:Open(NEWSPAPER)

    local kind = self:On(opened, function(document)
        return document:GetKind()
    end)

    lu.assertEquals(kind, "newspaper")
end

function TestDocumentsNewspaper:test_player_holds_given_entity()
    self.game.objects[555] = { model = 0 }

    self:Open(NEWSPAPER, { entity = 555 })

    lu.assertEquals(self.game.interaction.held, {
        item = self:U32("document_newspaper_ed_01_nh"),
        entity = 555,
        slot = self:U32("PrimaryItem"),
        state = self:U32("document_inspect@newspaper_base"),
    })
    lu.assertEquals(Documents.GetEdition(self.game).screen, self:U32("newspapers/newspaper_nh_01"))
    lu.assertNil(self.game.interaction.started)
end

function TestDocumentsNewspaper:test_draws_on_given_entity_without_read_or_holding()
    self.game.objects[555] = { model = 0 }

    self:Open(NEWSPAPER, { entity = 555, read = false })

    lu.assertEquals(Documents.GetEdition(self.game).screen, self:U32("newspapers/newspaper_nh_01"))
    lu.assertEquals({ self.game.interaction.held, self.game.interaction.started }, { nil, nil })
end

function TestDocumentsNewspaper:test_given_entity_stays_after_close()
    self.game.objects[555] = { model = 0 }
    local opened = self:Open(NEWSPAPER, { entity = 555 })

    self:On(opened, function(document)
        return document:Close()
    end)
    self.mock.ticks(2)

    lu.assertNotNil(self.game.objects[555])
end

function TestDocumentsNewspaper:test_GetObject_returns_prop()
    local opened = self:Open(NEWSPAPER)

    local object = self:On(opened, function(document)
        return document:GetObject()
    end)

    lu.assertEquals(object, 701)
end

function TestDocumentsNewspaper:test_close_removes_articles()
    local opened = self:Open(NEWSPAPER)

    self:On(opened, function(document)
        return document:Close()
    end)
    self.mock.ticks(2)

    lu.assertNil(self.mock.get("Newspaper.DynamicArticle_01"))
end

-- ===================================================================
-- Reading, Closing and Refusals
-- ===================================================================

TestDocumentsReading = newClass()

function TestDocumentsReading:test_shows_once_held()
    local opened = self:Open(NEWSPAPER)

    self:On(opened, function(document)
        return document:Close()
    end)
    self.mock.ticks(2)

    lu.assertEquals(self.closes, { { reason = "script", shown = true } })
end

function TestDocumentsReading:test_blocks_moving_while_reading()
    self:Open(NEWSPAPER)

    lu.assertTrue(self.game.disabled[self:U32("INPUT_MOVE_UD")])
end

--- Gets the live prompts on Back.
---@param mock table The mock.
---@return table prompts
local function getBackPrompts(mock)
    local control = mock.u32(mock.joaat("INPUT_GAME_MENU_CANCEL"))
    local prompts = {}
    for _, prompt in pairs(mock.prompts) do
        if prompt.control == control and not prompt.deleted then
            prompts[#prompts + 1] = prompt
        end
    end

    return prompts
end

function TestDocumentsReading:test_back_prompt_joins_item_interaction_group()
    self:Open(NEWSPAPER)

    local prompts = getBackPrompts(self.mock)
    lu.assertEquals({ #prompts, prompts[1].group }, { 1, self:U32("item_interaction_prompts") })
    lu.assertStrContains(tostring(self.mock.varText[prompts[1].text]), "BUTCH_DONE")
end

function TestDocumentsReading:test_back_prompt_waits_for_interaction()
    self.game.interaction.startsRunning = false

    self:Open(NEWSPAPER)

    lu.assertEquals(#getBackPrompts(self.mock), 0)
end

function TestDocumentsReading:test_without_read_makes_no_back_prompt()
    self:Open(NEWSPAPER, { read = false })

    lu.assertEquals(#getBackPrompts(self.mock), 0)
end

function TestDocumentsReading:test_put_away_deletes_back_prompt()
    self.game.interaction.keepsRunning = true
    self:Open(NEWSPAPER)

    Documents.PressBack(self.mock)

    lu.assertEquals(#getBackPrompts(self.mock), 0)
end

function TestDocumentsReading:test_back_closes_as_player()
    self:Open(NEWSPAPER)

    Documents.PressBack(self.mock)

    lu.assertEquals(self.closes, { { reason = "player", shown = true } })
end

function TestDocumentsReading:test_stays_open_while_put_away_plays()
    self.game.interaction.keepsRunning = true
    self:Open(NEWSPAPER)

    Documents.PressBack(self.mock)

    lu.assertEquals({
        #self.closes,
        self.mock.get("Newspaper.DynamicArticle_01.Visible"),
    }, {
        0,
        true,
    })
end

function TestDocumentsReading:test_closes_once_put_away_ends()
    self.game.interaction.keepsRunning = true
    self:Open(NEWSPAPER)
    Documents.PressBack(self.mock)

    self.game.interaction.running = false
    self.mock.ticks(1)

    lu.assertEquals(self.closes, { { reason = "player", shown = true } })
end

function TestDocumentsReading:test_clears_tasks_when_put_away_runs_too_long()
    self.game.interaction.keepsRunning = true
    self:Open(NEWSPAPER)
    Documents.PressBack(self.mock)

    self.mock.clockMs = self.mock.clockMs + 3001
    self.mock.ticks(2)

    lu.assertEquals({ self.game.interaction.cleared, self.closes[1].reason }, { true, "player" })
end

function TestDocumentsReading:test_player_putting_it_away_closes_as_player()
    self:Open(NEWSPAPER, { read = false })

    self.game.interaction.running = false
    self.mock.ticks(1)

    lu.assertEquals(self.closes, { { reason = "player", shown = true } })
end

function TestDocumentsReading:test_never_taken_out_closes_as_error()
    self.game.interaction.startsRunning = false
    self:Open(NEWSPAPER)

    self.mock.clockMs = self.mock.clockMs + 5001
    self.mock.ticks(1)

    lu.assertEquals(self.closes, { { reason = "error", shown = false } })
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "didn't take the document out in time"), 1)
end

function TestDocumentsReading:test_close_takes_journal_down()
    local opened = self:Open(JOURNAL)

    self:On(opened, function(document)
        return document:Close()
    end)
    self.mock.ticks(2)

    lu.assertEquals({
        self.mock.get("Journal.RtPagesTop") == nil,
        self.mock.renderTargets.journal01x_ct == nil,
        self.mock.machines[JOURNAL_MACHINE] == nil,
        self.mock.flows[self:U32(JOURNAL_FLOW)].released,
    }, { true, true, true, true })
end

function TestDocumentsReading:test_close_releases_picture_dictionaries()
    local opened = self:Open(JOURNAL)

    self:On(opened, function(document)
        return document:Close()
    end)
    self.mock.ticks(2)

    lu.assertTrue(self.mock.releasedDicts.journal_animal_badger_jn)
end

function TestDocumentsReading:test_Close_closes_as_script()
    self:Open(NEWSPAPER)

    self:Call(function(api)
        return api.Close()
    end)
    self.mock.ticks(2)

    lu.assertEquals(self.closes, { { reason = "script", shown = true } })
end

function TestDocumentsReading:test_close_while_loading_closes_unshown()
    self.mock.flowLoadFrames = 100
    local opened = self:Open(JOURNAL)

    self:On(opened, function(document)
        return document:Close()
    end)
    self.mock.ticks(2)

    lu.assertEquals(self.closes, { { reason = "script", shown = false } })
end

function TestDocumentsReading:test_without_read_player_still_holds_it()
    self:Open(NEWSPAPER, { read = false })

    lu.assertEquals({
        self.game.interaction.running,
        self.game.disabled[self:U32("INPUT_MOVE_UD")],
    }, { true, nil })
end

function TestDocumentsReading:test_without_read_back_leaves_it_open()
    self:Open(NEWSPAPER, { read = false })

    Documents.PressBack(self.mock)

    local open = self:Call(function(api)
        return api.IsOpen()
    end)
    lu.assertTrue(open)
end

function TestDocumentsReading:test_second_open_is_busy()
    self:Open(NEWSPAPER)

    local opened, reason = self:Open(JOURNAL, nil, "second")

    lu.assertEquals({ opened, reason }, { false, "busy" })
end

function TestDocumentsReading:test_other_resource_Close_leaves_it_open()
    self:Open(NEWSPAPER)

    local closing = self:Call(function(api)
        return api.Close()
    end, "second")

    lu.assertFalse(closing)
end

function TestDocumentsReading:test_entity_that_does_not_exist_is_refused()
    local opened, reason = self:Open(NEWSPAPER, { entity = 999 })

    lu.assertEquals({ opened, reason }, { false, "bad place" })
end

function TestDocumentsReading:test_unknown_kind_is_refused()
    local opened, reason = self:Open({ kind = "letter" })

    lu.assertEquals({ opened, reason }, { false, "bad document" })
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "kind must be"), 1)
end

function TestDocumentsReading:test_document_that_is_no_table_is_refused()
    local opened, reason = self:Call(function(api)
        return api.Open("journal", {})
    end)

    lu.assertEquals({ opened, reason }, { false, "bad document" })
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "must be a table"), 1)
end

function TestDocumentsReading:test_stopping_owner_closes_it_without_onClose()
    self:Open(NEWSPAPER)

    self.mock.stop("first")

    lu.assertEquals({ #self.closes, self.game.objects[701] }, { 0, nil })
end

function TestDocumentsReading:test_IsOpen_is_false_after_close()
    local opened = self:Open(NEWSPAPER)
    Documents.PressBack(self.mock)

    local open = self:On(opened, function(document)
        return document:IsOpen()
    end)

    lu.assertFalse(open)
end

function TestDocumentsReading:test_Set_on_closed_document_returns_false()
    local opened = self:Open(NEWSPAPER)
    Documents.PressBack(self.mock)

    local ok = self:On(opened, function(document)
        return document:SetEdition(2)
    end)

    lu.assertFalse(ok)
end

function TestDocumentsReading:test_turning_uis_off_closes_it_as_disabled()
    self:Open(NEWSPAPER)

    self.mock.run("second", function()
        self.mock.resources.second.env.exports["native-lib"]:DisableInterrupts(nil, "second")
    end)
    self.mock.ticks(3)

    lu.assertEquals(self.closes[1].reason, "disabled")
end

function TestDocumentsReading:test_state_command_prints_document()
    self:Open(NEWSPAPER)

    Fixture.RunCommand(self.mock, "native_documents", { "state" }, 1)

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "newspaper")
end

-- ===================================================================
-- Flipping and Reading a Newspaper
-- ===================================================================

-- The blackboard flag that lets the interaction flip the newspaper
local FLIP_FLAG <const> = "GENERIC_DOCUMENT_FLIP_AVAILABLE"

-- A newspaper the player can flip
local FLIPPABLE <const> = {
    kind = "newspaper",
    articles = { "D_RBRAN" },
    flip = true,
}

TestDocumentsFlip = newClass()

--- Opens the flippable newspaper with a Read prompt, keeping its read events in
--- self.reads.
---@param options table? Options over the test's.
---@return table|false document
function TestDocumentsFlip:OpenToRead(options)
    self.reads = {}
    local merged = {
        onRead = function(event)
            self.reads[#self.reads + 1] = event
        end,
    }
    for key, value in pairs(options or {}) do
        merged[key] = value
    end

    return self:Open(FLIPPABLE, merged)
end

--- Gets the live Read prompts.
---@return table prompts
function TestDocumentsFlip:GetReadPrompts()
    local control = self:U32("INPUT_CONTEXT_X")
    local prompts = {}
    for _, prompt in pairs(self.mock.prompts) do
        if prompt.control == control and not prompt.deleted then
            prompts[#prompts + 1] = prompt
        end
    end

    return prompts
end

--- Gets the side the document is on, as "first" sees it.
---@param opened table The document's handle.
---@return string? side
function TestDocumentsFlip:GetSide(opened)
    return self:On(opened, function(document)
        return document:GetSide()
    end)
end

--- Rests the interaction in a state, then runs a frame.
---@param state string The state's name.
function TestDocumentsFlip:SetState(state)
    self.game.interaction.state = self:U32(state)
    self.mock.ticks(1)
end

function TestDocumentsFlip:test_flip_lets_interaction_flip()
    self:Open(FLIPPABLE)

    lu.assertNotNil(self.game.blackboard[FLIP_FLAG])
end

function TestDocumentsFlip:test_without_flip_interaction_does_not_flip()
    self:Open(NEWSPAPER)

    lu.assertNil(self.game.blackboard[FLIP_FLAG])
end

function TestDocumentsFlip:test_flip_waits_for_interaction()
    self.game.interaction.startsRunning = false

    self:Open(FLIPPABLE)

    lu.assertNil(self.game.blackboard[FLIP_FLAG])
end

function TestDocumentsFlip:test_close_stops_flipping()
    local opened = self:Open(FLIPPABLE)

    self:On(opened, function(document)
        return document:Close()
    end)
    self.mock.ticks(2)

    lu.assertNil(self.game.blackboard[FLIP_FLAG])
end

function TestDocumentsFlip:test_SetFlip_false_stops_flipping()
    local opened = self:Open(FLIPPABLE)

    self:On(opened, function(document)
        return document:SetFlip(false)
    end)
    self.mock.ticks(1)

    lu.assertNil(self.game.blackboard[FLIP_FLAG])
end

function TestDocumentsFlip:test_journal_flip_warns()
    self:Open({ kind = "journal", flip = true })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "doesn't show 'flip'"), 1)
end

function TestDocumentsFlip:test_GetSide_is_front_in_base()
    local opened = self:Open(FLIPPABLE)

    lu.assertEquals(self:GetSide(opened), "front")
end

function TestDocumentsFlip:test_GetSide_is_back_once_flipped()
    local opened = self:Open(FLIPPABLE)

    self:SetState("document_inspect@newspaper_flipped_base")

    lu.assertEquals(self:GetSide(opened), "back")
end

function TestDocumentsFlip:test_GetSide_is_nil_while_turning()
    local opened = self:Open(FLIPPABLE)

    self:SetState("document_inspect@newspaper_flip_to_back")

    lu.assertNil(self:GetSide(opened))
end

function TestDocumentsFlip:test_read_prompt_joins_item_interaction_group()
    self:OpenToRead()

    local prompts = self:GetReadPrompts()
    lu.assertEquals({ #prompts, prompts[1].group }, { 1, self:U32("item_interaction_prompts") })
    lu.assertStrContains(tostring(self.mock.varText[prompts[1].text]), "VI_READ")
end

function TestDocumentsFlip:test_without_onRead_shows_no_read_prompt()
    self:Open(FLIPPABLE)

    lu.assertEquals(#self:GetReadPrompts(), 0)
end

function TestDocumentsFlip:test_without_read_shows_no_read_prompt()
    self:OpenToRead({ read = false })

    lu.assertEquals(#self:GetReadPrompts(), 0)
end

function TestDocumentsFlip:test_journal_shows_no_read_prompt()
    self.reads = {}
    self:Open(JOURNAL, {
        onRead = function() end,
    })

    lu.assertEquals(#self:GetReadPrompts(), 0)
end

function TestDocumentsFlip:test_read_prompt_hides_while_turning()
    self:OpenToRead()

    self:SetState("document_inspect@newspaper_flip_to_back")

    lu.assertEquals(#self:GetReadPrompts(), 0)
end

function TestDocumentsFlip:test_read_tells_owner_the_side()
    self:OpenToRead()
    self:SetState("document_inspect@newspaper_flipped_base")

    Documents.Press(self.mock, "INPUT_CONTEXT_X")

    lu.assertEquals(self.reads, { { side = "back" } })
end

function TestDocumentsFlip:test_read_plays_read_sound()
    self:OpenToRead()

    Documents.Press(self.mock, "INPUT_CONTEXT_X")

    lu.assertEquals(self.mock.sounds, { "READ@HUD_SHOP_SOUNDSET" })
end

function TestDocumentsFlip:test_read_prompt_hides_while_overlay_runs()
    self:OpenToRead()

    self.mock.GetApp("TRANSLATION_OVERLAY").running = true
    self.mock.ticks(1)

    lu.assertEquals(#self:GetReadPrompts(), 0)
end

function TestDocumentsFlip:test_read_prompt_returns_after_overlay_closes()
    self:OpenToRead()
    local app = self.mock.GetApp("TRANSLATION_OVERLAY")
    app.running = true
    self.mock.ticks(1)

    app.running = false
    self.mock.ticks(2)

    lu.assertEquals(#self:GetReadPrompts(), 1)
end

function TestDocumentsFlip:test_overlay_closing_after_read_plays_read_sound()
    self:OpenToRead()
    Documents.Press(self.mock, "INPUT_CONTEXT_X")
    local app = self.mock.GetApp("TRANSLATION_OVERLAY")
    app.running = true
    self.mock.ticks(1)

    app.running = false
    self.mock.ticks(1)

    lu.assertEquals(self.mock.sounds, { "READ@HUD_SHOP_SOUNDSET", "READ@HUD_SHOP_SOUNDSET" })
end

function TestDocumentsFlip:test_back_while_overlay_runs_keeps_document()
    self:OpenToRead()
    self.mock.GetApp("TRANSLATION_OVERLAY").running = true
    self.mock.ticks(1)

    Documents.PressBack(self.mock)

    lu.assertEquals(#self.closes, 0)
end

function TestDocumentsFlip:test_back_closing_overlay_keeps_document()
    self:OpenToRead()
    local app = self.mock.GetApp("TRANSLATION_OVERLAY")
    app.running = true
    self.mock.ticks(1)

    -- The overlay closes on Back in the frame the document reads it
    app.running = false
    Documents.PressBack(self.mock)

    lu.assertEquals(#self.closes, 0)
end

function TestDocumentsFlip:test_back_after_overlay_closed_puts_newspaper_away()
    self:OpenToRead()
    local app = self.mock.GetApp("TRANSLATION_OVERLAY")
    app.running = true
    self.mock.ticks(1)
    app.running = false
    self.mock.ticks(1)

    Documents.PressBack(self.mock)

    lu.assertEquals(self.closes, { { reason = "player", shown = true } })
end

function TestDocumentsFlip:test_put_away_deletes_read_prompt()
    self.game.interaction.keepsRunning = true
    self:OpenToRead()

    Documents.PressBack(self.mock)

    lu.assertEquals(#self:GetReadPrompts(), 0)
end

-- ===================================================================
-- The Wanted Poster
-- ===================================================================

local POSTER_MODEL <const> = "p_cs_wantedalive01x"

-- The chain gang poster with every text it has and the suspect's sketch
local CHAIN_GANG <const> = {
    kind = "poster",
    poster = "chaingang",
    header = "WANTED",
    headline = { "ARTHUR MORGAN", "FOR ESCAPING" },
    footer = { "REWARD $500", "Near Valentine", "Armed", "See the sheriff" },
    suspect = "wanted_arthur_morgan",
}

TestDocumentsPoster = newClass()

--- Makes a poster prop, as a consumer would.
---@param model string? The prop's model; the poster prop when nil.
---@return integer prop
function TestDocumentsPoster:MakeProp(model)
    self.game.objects[555] = { model = self:U32(model or POSTER_MODEL) }
    return 555
end

--- Opens a poster on a poster prop.
---@param document table? The poster; the chain gang's when nil.
---@param options table? Options over the entity.
---@return table|false document
---@return string? reason
function TestDocumentsPoster:OpenPoster(document, options)
    local merged = { entity = self:MakeProp() }
    for key, value in pairs(options or {}) do
        merged[key] = value
    end

    return self:Open(document or CHAIN_GANG, merged)
end

--- Gets the text a label field of a poster shows.
---@param path string The field's path.
---@return string? text
function TestDocumentsPoster:GetText(path)
    return self.mock.text(self.mock.get(path))
end

--- Closes the open document as its owner and runs frames.
function TestDocumentsPoster:CloseOpen()
    self:Call(function(api)
        api.Close()
    end)
    self.mock.ticks(3)
end

function TestDocumentsPoster:test_text_fields_show_as_labels()
    self:OpenPoster()

    lu.assertEquals({
        self:GetText("WantedPosterChainGang.Header0"),
        self:GetText("WantedPosterChainGang.Headline0"),
        self:GetText("WantedPosterChainGang.Headline1"),
        self:GetText("WantedPosterChainGang.Footer1"),
        self:GetText("WantedPosterChainGang.Footer2"),
        self:GetText("WantedPosterChainGang.Footer3"),
    }, { "WANTED", "ARTHUR MORGAN", "FOR ESCAPING", "Near Valentine", "Armed", "See the sheriff" })
end

function TestDocumentsPoster:test_raw_text_field_is_a_string()
    self:OpenPoster()

    lu.assertEquals(self.mock.get("WantedPosterChainGang.Footer0"), "REWARD $500")
end

function TestDocumentsPoster:test_game_text_shows_as_string_in_raw_field()
    self:OpenPoster({
        kind = "poster",
        poster = "chaingang",
        footer = { { __nativeGameText = "IB_PRICE" } },
    })

    lu.assertEquals(self.mock.get("WantedPosterChainGang.Footer0"), "Price")
end

function TestDocumentsPoster:test_game_text_shows_by_its_key_in_text_field()
    self:OpenPoster({
        kind = "poster",
        poster = "chaingang",
        header = { { __nativeGameText = "IB_PRICE" } },
    })

    lu.assertEquals(self.mock.get("WantedPosterChainGang.Header0"), self:Hash("IB_PRICE"))
end

function TestDocumentsPoster:test_suspect_texture_is_written()
    self:OpenPoster()

    lu.assertEquals(self.mock.get("WantedPosterChainGang.SuspectTextureName"), "wanted_arthur_morgan")
end

function TestDocumentsPoster:test_text_left_out_is_empty()
    self:OpenPoster({ kind = "poster", poster = "chaingang", footer = { false, "Near Valentine" } })

    lu.assertEquals({
        self.mock.get("WantedPosterChainGang.Footer0"),
        self:GetText("WantedPosterChainGang.Footer1"),
        self.mock.get("WantedPosterChainGang.Footer2"),
        self.mock.get("WantedPosterChainGang.SuspectTextureName"),
    }, { "", "Near Valentine", 0, "" })
end

function TestDocumentsPoster:test_requests_scene_by_screen_name()
    self:OpenPoster()

    lu.assertEquals(Documents.GetEdition(self.game).screen, self:U32("wantedposters/wantedchaingang"))
end

function TestDocumentsPoster:test_points_scene_view_at_prop_model_at_once()
    self:OpenPoster()

    lu.assertEquals({
        Documents.GetEdition(self.game).target,
        self.game.scenes[41].pointed,
    }, { self:U32(POSTER_MODEL), 1 })
end

function TestDocumentsPoster:test_is_not_held_or_read()
    self:OpenPoster(nil, { read = true })

    lu.assertEquals({
        self.game.interaction.started,
        self.game.interaction.held,
        self.game.objects[555] ~= nil,
    }, { nil, nil, true })
end

function TestDocumentsPoster:test_object_is_the_given_prop()
    local opened = self:OpenPoster()

    lu.assertEquals(
        self:On(opened, function(document)
            return document:GetObject()
        end),
        555
    )
end

function TestDocumentsPoster:test_hash_screens_are_requested_by_their_hash()
    local screens = {
        deadoralive = 0xAB51A0F8,
        capture = 0xE0318133,
        general = 0xF9AF4A6E,
    }
    for poster, hash in pairs(screens) do
        self:OpenPoster({ kind = "poster", poster = poster })
        lu.assertEquals(Documents.GetEdition(self.game).screen, hash, poster)
        self:CloseOpen()
    end
end

function TestDocumentsPoster:test_named_screens_are_requested_by_their_name()
    local screens = {
        lightning = "wantedposters/wantedridethelightning",
        blueprints = "wantedposters/poster_marstonblueprints",
    }
    for poster, screen in pairs(screens) do
        self:OpenPoster({ kind = "poster", poster = poster })
        lu.assertEquals(Documents.GetEdition(self.game).screen, self:U32(screen), poster)
        self:CloseOpen()
    end
end

function TestDocumentsPoster:test_dead_or_alive_has_two_headers_and_raw_last_footer()
    self:OpenPoster({
        kind = "poster",
        poster = "deadoralive",
        header = { "WANTED", "DEAD OR ALIVE" },
        footer = { "A", "B", "C" },
    })

    lu.assertEquals({
        self.mock.get("WantedPosterDeadOrAlive.Header0"),
        self:GetText("WantedPosterDeadOrAlive.Header1"),
        self:GetText("WantedPosterDeadOrAlive.Footer1"),
        self.mock.get("WantedPosterDeadOrAlive.Footer2"),
    }, { "WANTED", "DEAD OR ALIVE", "B", "C" })
end

function TestDocumentsPoster:test_capture_poster_has_four_footers()
    self:OpenPoster({ kind = "poster", poster = "capture", footer = { "A", "B", "C", "D" } })

    lu.assertEquals({
        self.mock.get("WantedPosterDeadOrAlive.Footer0"),
        self:GetText("WantedPosterDeadOrAlive.Footer3"),
    }, { "A", "D" })
end

function TestDocumentsPoster:test_general_poster_has_two_footers()
    self:OpenPoster({
        kind = "poster",
        poster = "general",
        header = "NOTICE",
        footer = { "A", "B" },
    })

    lu.assertEquals({
        self:GetText("WantedPosterGeneral.Header0"),
        self:GetText("WantedPosterGeneral.Footer0"),
        self:GetText("WantedPosterGeneral.Footer1"),
    }, { "NOTICE", "A", "B" })
end

function TestDocumentsPoster:test_blueprints_uses_the_rtl_root()
    self:OpenPoster({
        kind = "poster",
        poster = "blueprints",
        headline = { "PLAN" },
        footer = { "Raw" },
    })

    lu.assertEquals({
        self:GetText("WantedPosterRTL.Headline0"),
        self.mock.get("WantedPosterRTL.Footer0"),
    }, { "PLAN", "Raw" })
end

function TestDocumentsPoster:test_lightning_uses_the_rtl_root()
    self:OpenPoster({ kind = "poster", poster = "lightning", header = "WANTED" })

    lu.assertEquals(self:GetText("WantedPosterRTL.Header0"), "WANTED")
end

function TestDocumentsPoster:test_extra_texts_warn()
    self:OpenPoster({ kind = "poster", poster = "general", footer = { "A", "B", "C" } })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "has 2 footer texts"), 1)
end

function TestDocumentsPoster:test_bad_text_warns_and_is_empty()
    self:OpenPoster({ kind = "poster", poster = "chaingang", header = { {} } })

    lu.assertEquals({
        self.mock.get("WantedPosterChainGang.Header0"),
        Fixture.TakeLogLines(self.mock, "must be a string, number or text value"),
    }, { 0, 1 })
end

function TestDocumentsPoster:test_bad_section_warns()
    self:OpenPoster({ kind = "poster", poster = "chaingang", footer = true })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "must be a text or a list of texts"), 1)
end

function TestDocumentsPoster:test_bad_suspect_warns_and_clears()
    self:OpenPoster({ kind = "poster", poster = "chaingang", suspect = 5 })

    lu.assertEquals({
        self.mock.get("WantedPosterChainGang.SuspectTextureName"),
        Fixture.TakeLogLines(self.mock, "suspect must be a texture's name"),
    }, { "", 1 })
end

function TestDocumentsPoster:test_unknown_poster_does_not_open()
    local opened, reason = self:OpenPoster({ kind = "poster", poster = "nope" })

    lu.assertEquals({
        opened,
        reason,
        Fixture.TakeLogLines(self.mock, "must be one of chaingang"),
    }, { false, "bad document", 1 })
end

function TestDocumentsPoster:test_missing_poster_does_not_open()
    local opened, reason = self:OpenPoster({ kind = "poster" })

    lu.assertEquals({
        opened,
        reason,
        Fixture.TakeLogLines(self.mock, "must be one of chaingang"),
    }, { false, "bad document", 1 })
end

function TestDocumentsPoster:test_other_keys_warn()
    self:OpenPoster({ kind = "poster", poster = "general", paper = "nh" })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "doesn't show 'paper'"), 1)
end

function TestDocumentsPoster:test_needs_an_entity()
    local opened, reason = self:Open(CHAIN_GANG)

    lu.assertEquals({ opened, reason }, { false, "bad place" })
end

function TestDocumentsPoster:test_entity_must_be_a_poster_prop()
    local opened, reason = self:Open(CHAIN_GANG, { entity = self:MakeProp("p_cs_newspaper_02x") })

    lu.assertEquals({
        opened,
        reason,
        Fixture.TakeLogLines(self.mock, "must be drawn on a poster prop"),
    }, { false, "bad place", 1 })
end

function TestDocumentsPoster:test_other_poster_props_are_taken()
    local opened = self:Open(CHAIN_GANG, { entity = self:MakeProp("p_cs_poster2horfold") })

    lu.assertEquals({
        opened ~= false,
        Documents.GetEdition(self.game).target,
    }, {
        true,
        self:U32("p_cs_poster2horfold"),
    })
end

function TestDocumentsPoster:test_second_document_is_busy()
    self:OpenPoster()

    local _, reason = self:Open(CHAIN_GANG, { entity = 555 }, "second")

    lu.assertEquals(reason, "busy")
end

function TestDocumentsPoster:test_set_changes_texts_and_keeps_the_scene()
    local opened = self:OpenPoster()

    self:On(opened, function(document)
        return document:Set("headline", { "JOHN MARSTON" })
    end)
    self.mock.ticks(3)

    lu.assertEquals({
        self:GetText("WantedPosterChainGang.Headline0"),
        self.mock.get("WantedPosterChainGang.Headline1"),
        self.game.scenes[42],
    }, { "JOHN MARSTON", 0, nil })
end

function TestDocumentsPoster:test_set_poster_requests_the_new_screen_and_clears_the_old_root()
    local opened = self:OpenPoster()

    self:On(opened, function(document)
        return document:Update({ poster = "general", header = "NOTICE" })
    end)
    self.mock.ticks(3)

    lu.assertEquals({
        Documents.GetEdition(self.game).screen,
        self.mock.get("WantedPosterChainGang.Header0"),
        self:GetText("WantedPosterGeneral.Header0"),
    }, { 0xF9AF4A6E, nil, "NOTICE" })
end

function TestDocumentsPoster:test_set_poster_with_the_same_root_recreates_the_datastore()
    local opened = self:OpenPoster({
        kind = "poster",
        poster = "deadoralive",
        header = { "WANTED", "DEAD OR ALIVE" },
        footer = { "A", "B", "C" },
    })
    local before = self.mock.get("WantedPosterDeadOrAlive").id

    self:On(opened, function(document)
        return document:Update({
            poster = "capture",
            header = "NOTICE",
            footer = { "ONE", "TWO", "THREE", "FOUR" },
        })
    end)
    self.mock.ticks(3)

    lu.assertNotEquals(self.mock.get("WantedPosterDeadOrAlive").id, before)
    lu.assertEquals({
        self:GetText("WantedPosterDeadOrAlive.Header0"),
        self.mock.get("WantedPosterDeadOrAlive.Footer0"),
        self:GetText("WantedPosterDeadOrAlive.Footer1"),
    }, { "NOTICE", "ONE", "TWO" })
end

function TestDocumentsPoster:test_get_returns_the_keys_as_set()
    local opened = self:OpenPoster()

    lu.assertEquals(
        self:On(opened, function(document)
            return { document:Get("poster"), document:Get("suspect"), document:Get("kind") }
        end),
        { "chaingang", "wanted_arthur_morgan", "poster" }
    )
end

function TestDocumentsPoster:test_close_releases_scene_and_removes_root_but_keeps_prop()
    local opened = self:OpenPoster()

    self:On(opened, function(document)
        return document:Close()
    end)
    self.mock.ticks(3)

    lu.assertEquals({
        Documents.GetEdition(self.game),
        self.mock.get("WantedPosterChainGang.Header0"),
        self.closes,
        self.game.objects[555] ~= nil,
    }, { nil, nil, { { reason = "script", shown = true } }, true })
end

function TestDocumentsPoster:test_owner_stopping_closes_poster()
    self:OpenPoster()

    self.mock.stop("first")
    self.mock.ticks(3)

    lu.assertEquals({
        Documents.GetEdition(self.game),
        self.mock.get("WantedPosterChainGang.Header0"),
    }, { nil, nil })
end

os.exit(lu.LuaUnit.run())
