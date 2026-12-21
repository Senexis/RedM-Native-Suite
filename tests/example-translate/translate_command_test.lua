-- Integration tests for example-translate's /translate_example command, run
-- against the mock with native-translate: each sample page and the card sets

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Translate = require("support.translate")

-- The field the minigame page's cards are drawn from
local DECK_FIELD <const> = "MinigamesDataStore.gameSettings.gameTokenSetTextureDictionary"

-- The frames each card set of the decks demo shows
local DECK_FRAMES <const> = 130

TestTranslateCommand = {}

function TestTranslateCommand:setUp()
    self.mock = Fixture.NewMock()
    self.game = Translate.InstallGame(self.mock)
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-translate")
    Fixture.StartResource(self.mock, "resources/[examples]/example-translate")
    self.app = Translate.GetApp(self.mock)
end

function TestTranslateCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /translate_example with arguments, then two frames.
---@param ... string Its arguments.
function TestTranslateCommand:RunExample(...)
    Fixture.RunCommand(self.mock, "translate_example", { ... }, 2)
end

function TestTranslateCommand:test_opens_overlay_for_each_sample_page()
    local opened = {}

    for _, name in ipairs({ "letter", "catalog", "journal", "newspaper", "minigame" }) do
        self:RunExample(name)
        opened[#opened + 1] = name .. "=" .. tostring(self.app.running)
        Translate.PressBack(self.mock, self.game)
    end

    lu.assertEquals(opened, {
        "letter=true",
        "catalog=true",
        "journal=true",
        "newspaper=true",
        "minigame=true",
    })
end

function TestTranslateCommand:test_decks_starts_on_card_set_one()
    self:RunExample("decks")

    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_1")
end

function TestTranslateCommand:test_decks_moves_on_to_next_card_set()
    self:RunExample("decks")

    self.mock.ticks(DECK_FRAMES)

    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_2")
end

function TestTranslateCommand:test_decks_ends_on_card_set_nine()
    self:RunExample("decks")

    self.mock.ticks(DECK_FRAMES * 8)

    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_9")
end

function TestTranslateCommand:test_minigame_draws_from_card_set_given()
    self:RunExample("minigame", "6")

    lu.assertEquals(self.mock.get(DECK_FIELD), "card_set_6")
end

os.exit(lu.LuaUnit.run())
