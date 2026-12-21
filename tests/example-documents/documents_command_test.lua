-- Integration tests for example-documents' /documents_example command, run
-- against the mock with native-documents and native-translate: each sample
-- document, the changes it makes through the handle, the newspaper it holds
-- without reading and the newspaper it flips and reads

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Documents = require("support.documents")
local Translate = require("support.translate")

-- The frames between two changes of /documents_example takes and editions
local CHANGE_FRAMES <const> = 130

TestDocumentsCommand = {}

function TestDocumentsCommand:setUp()
    self.mock = Fixture.NewMock()
    self.game = Documents.InstallGame(self.mock)
    self.translate = Translate.InstallGame(self.mock)
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-documents")
    Fixture.StartResource(self.mock, "resources/native-translate")
    Fixture.StartResource(self.mock, "resources/[examples]/example-documents")
    self.app = Translate.GetApp(self.mock)
end

function TestDocumentsCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /documents_example with arguments, then three frames.
---@param ... string Its arguments.
function TestDocumentsCommand:RunExample(...)
    Fixture.RunCommand(self.mock, "documents_example", { ... }, 3)
end

function TestDocumentsCommand:test_journal_shows_sketch()
    self:RunExample()

    lu.assertEquals(self.mock.get("Journal.RtPagesTop.Image0.Txd"), self.mock.joaat("journal_animal_badger_jn"))
end

function TestDocumentsCommand:test_journal_is_in_players_hands()
    self:RunExample("journal")

    lu.assertEquals(self.game.interaction.started.item, self.mock.u32(self.mock.joaat("document_player_journal")))
end

function TestDocumentsCommand:test_newspaper_shows_first_edition_with_articles()
    self:RunExample("newspaper")

    lu.assertEquals({
        Documents.GetEdition(self.game).screen,
        self.mock.get("Newspaper.DynamicArticle_02.Texture"),
        self.mock.get("Newspaper.FishingArticle.Texture"),
    }, {
        self.mock.u32(self.mock.joaat("newspapers/newspaper_nh_01")),
        "NH_D_CACR01",
        "NH_FISHING_PERCH",
    })
end

function TestDocumentsCommand:test_newspaper_is_in_players_hands_without_its_item()
    self:RunExample("newspaper")

    lu.assertEquals({
        self.game.objects[701].model,
        self.game.interaction.held.entity,
    }, { self.mock.u32(self.mock.joaat("p_cs_newspaper_02x")), 701 })
end

function TestDocumentsCommand:test_newspaper_takes_paper_and_edition()
    self:RunExample("newspaper", "bl", "7")

    lu.assertEquals(Documents.GetEdition(self.game).screen, self.mock.u32(self.mock.joaat("newspapers/newspaper_bl_07")))
end

function TestDocumentsCommand:test_takes_adds_to_totals()
    self:RunExample("takes")

    self.mock.ticks(CHANGE_FRAMES)

    -- The second row rises from 150 to 275
    lu.assertEquals({
        self.mock.get("Journal.RtPagesTop.GangTakeTotal1.Image0.Txd"),
        self.mock.get("Journal.RtPagesTop.GangTakeTotal1.Image2.Txd"),
    }, { self.mock.joaat("journal_gt_numbers_2a"), self.mock.joaat("journal_gt_numbers_5a") })
end

function TestDocumentsCommand:test_journal_take_rows_have_labels()
    self:RunExample()

    lu.assertEquals({
        self.mock.get("Journal.RtPagesTop.Image3.Txd"),
        self.mock.get("Journal.RtPagesTop.Image4.Txd"),
        self.mock.get("Journal.RtPagesTop.Image4.Top"),
    }, { self.mock.joaat("journal_gt_winter_4"), self.mock.joaat("journal_gt_home_rob"), 123 })
end

function TestDocumentsCommand:test_journal_take_page_has_key_icon()
    self:RunExample()

    lu.assertEquals(self.mock.get("Journal.RtPagesTop.Image2.Txd"), self.mock.joaat("gang_takes_icon"))
end

function TestDocumentsCommand:test_journal_opening_row_has_no_total()
    self:RunExample()

    lu.assertEquals({
        self.mock.get("Journal.RtPagesTop.GangTakeTotal0.Image0.Visible"),
        self.mock.get("Journal.RtPagesTop.GangTakeTotal11.Image3.Txd"),
    }, { false, self.mock.joaat("journal_gt_numbers_5a") })
end

function TestDocumentsCommand:test_journal_toggle_shows_bank_debt()
    self:RunExample()

    Documents.Press(self.mock, "INPUT_GAME_MENU_EXTRA_OPTION")

    lu.assertEquals(self.mock.get("Journal.RtPagesTop.Image3.Txd"), self.mock.joaat("journal_beechers_debt_a_4"))
end

function TestDocumentsCommand:test_pages_turns_to_debt_page()
    self:RunExample("pages")

    Documents.FireEvent(self.mock, self.game, 0xA3FD6E28)
    Documents.FireEvent(self.mock, self.game, 0xC95271F6)

    lu.assertEquals(self.mock.get("Journal.RtPagesTop.Image2.Txd"), self.mock.joaat("journal_beechers_debt_a"))
end

function TestDocumentsCommand:test_editions_turns_to_next_edition()
    self:RunExample("editions")

    self.mock.ticks(CHANGE_FRAMES)

    lu.assertEquals(Documents.GetEdition(self.game).screen, self.mock.u32(self.mock.joaat("newspapers/newspaper_nh_02")))
end

function TestDocumentsCommand:test_prop_holds_newspaper_without_back()
    self:RunExample("prop")

    Documents.PressBack(self.mock)

    lu.assertEquals(self.game.objects[701] ~= nil, true)
end

function TestDocumentsCommand:test_prop_takes_newspaper_away_after_ten_seconds()
    self:RunExample("prop")

    self.mock.ticks(640)

    lu.assertNil(self.game.objects[701])
end

function TestDocumentsCommand:test_back_closes_journal()
    self:RunExample("journal")

    Documents.PressBack(self.mock)

    lu.assertNil(self.mock.get("Journal.RtPagesTop"))
end

--- Gets a text field's text as the game shows it.
---@param path string The field's path.
---@return string?
function TestDocumentsCommand:GetText(path)
    return self.mock.text(self.mock.get(path))
end

function TestDocumentsCommand:test_read_lets_newspaper_flip()
    self:RunExample("read")

    lu.assertNotNil(self.game.blackboard.GENERIC_DOCUMENT_FLIP_AVAILABLE)
end

function TestDocumentsCommand:test_read_opens_front_articles()
    self:RunExample("read")

    Documents.Press(self.mock, "INPUT_CONTEXT_X")

    lu.assertEquals({
        self.app.entry,
        self:GetText("Newspaper.ArticleHeading.text"),
        self.mock.get("Newspaper.DynamicArticle_01.Texture"),
    }, {
        self.mock.u32(self.mock.joaat("newspaper")),
        "BANK ROBBED IN BROAD DAYLIGHT",
        "NH_D_RBRAN",
    })
end

function TestDocumentsCommand:test_read_pages_to_next_article()
    self:RunExample("read")
    Documents.Press(self.mock, "INPUT_CONTEXT_X")

    Documents.Press(self.mock, "INPUT_DOCUMENT_PAGE_NEXT")

    lu.assertEquals(self:GetText("Newspaper.ArticleHeading.text"), "COACH ROBBED ON THE ROAD NORTH")
end

function TestDocumentsCommand:test_read_on_back_opens_notices()
    self:RunExample("read")
    self.game.interaction.state = self.mock.u32(self.mock.joaat("document_inspect@newspaper_flipped_base"))
    self.mock.ticks(1)

    Documents.Press(self.mock, "INPUT_CONTEXT_X")

    lu.assertEquals(self:GetText("Newspaper.ArticleHeading.text"), "NOTICES")
end

function TestDocumentsCommand:test_closing_articles_returns_to_newspaper()
    self:RunExample("read")
    Documents.Press(self.mock, "INPUT_CONTEXT_X")

    Translate.PressBack(self.mock, self.translate)

    lu.assertEquals({
        self.app.running,
        self.game.objects[701] ~= nil,
        self.mock.get("Newspaper.DynamicArticle_01.Visible"),
    }, { false, true, true })
end

function TestDocumentsCommand:test_read_puts_articles_away_with_the_newspaper()
    self:RunExample("read")
    Documents.Press(self.mock, "INPUT_CONTEXT_X")

    self.game.interaction.running = false
    self.mock.ticks(130)

    lu.assertFalse(self.app.running)
end

function TestDocumentsCommand:test_unknown_sample_prints_usage()
    self:RunExample("letter")

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "/documents_example [journal")
end

-- The frames one poster of /documents_example poster shows for
local POSTER_FRAMES <const> = 540

--- Gets the poster prop /documents_example poster made.
---@return table? prop { model, made } by the first object not held by the player.
function TestDocumentsCommand:GetPosterProp()
    for handle, object in pairs(self.game.objects) do
        if object.model == self.mock.u32(self.mock.joaat("p_cs_wantedalive01x")) then
            return handle, object
        end
    end
end

function TestDocumentsCommand:test_poster_draws_chain_gang_on_a_prop_in_front_of_player()
    self:RunExample("poster")

    local _, prop = self:GetPosterProp()
    lu.assertEquals({
        prop ~= nil,
        Documents.GetEdition(self.game).screen,
        self.mock.get("WantedPosterChainGang.Footer0"),
        self.mock.get("WantedPosterChainGang.SuspectTextureName"),
    }, {
        true,
        self.mock.u32(self.mock.joaat("wantedposters/wantedchaingang")),
        "REWARD $500",
        "wanted_arthur_morgan",
    })
end

function TestDocumentsCommand:test_poster_places_prop_facing_player_and_freezes_it()
    self:RunExample("poster")

    local handle = self:GetPosterProp()
    lu.assertEquals(self.game.placed[handle], { heading = 270.0, frozen = true })
end

function TestDocumentsCommand:test_poster_names_one_kind()
    self:RunExample("poster", "general")

    lu.assertEquals(Documents.GetEdition(self.game).screen, 0xF9AF4A6E)
end

function TestDocumentsCommand:test_poster_turns_to_the_next_kind()
    self:RunExample("poster")

    self.mock.ticks(POSTER_FRAMES)

    lu.assertEquals({
        Documents.GetEdition(self.game).screen,
        self.mock.get("WantedPosterChainGang.Header0"),
        self.mock.get("WantedPosterDeadOrAlive.Header0"),
    }, { 0xAB51A0F8, nil, "WANTED" })
end

function TestDocumentsCommand:test_poster_clears_suspect_of_a_kind_without_one()
    self:RunExample("poster")

    self.mock.ticks(POSTER_FRAMES)

    lu.assertEquals(self.mock.get("WantedPosterDeadOrAlive.SuspectTextureName"), "")
end

function TestDocumentsCommand:test_poster_deletes_prop_after_the_last_kind()
    self:RunExample("poster", "capture")

    self.mock.ticks(POSTER_FRAMES + 10)

    lu.assertEquals({ self:GetPosterProp(), Documents.GetEdition(self.game) }, { nil, nil })
end

function TestDocumentsCommand:test_poster_deletes_prop_when_the_resource_stops()
    self:RunExample("poster")

    self.mock.stop("example-documents")

    lu.assertNil(self:GetPosterProp())
end

function TestDocumentsCommand:test_poster_without_its_model_prints_why()
    self.game.models.loads = false

    self:RunExample("poster")
    self.mock.ticks(400)

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "The poster prop did not load")
end

function TestDocumentsCommand:test_unknown_poster_kind_prints_usage()
    self:RunExample("poster", "letter")

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "/documents_example poster [chaingang")
end

os.exit(lu.LuaUnit.run())
