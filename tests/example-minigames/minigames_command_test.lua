-- Integration tests for example-minigames' /poker, /dominoes and /fillet, run
-- against the mock with native-minigames: the poker hands it ranks, the deal,
-- bets, pot, turns and showdown, the dominoes and five finger fillet tables,
-- the rules menus, leaving and the example stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")

local EXAMPLE <const> = "resources/[examples]/example-minigames"

-- The datastore's root
local ROOT <const> = "MinigamesDataStore"

-- The flow block of the table HUD and of its rules menu
local FLOW <const> = "minigames/minigames_preloader_flow"
local MENU_FLOW <const> = "minigames/minigames_menu_flow"

--- Creates a test class with native-minigames and the example started.
---@return table class
local function newClass()
    local class = {}

    function class:setUp()
        self.mock = Fixture.NewMock()
        Fixture.StartLibrary(self.mock)
        Fixture.StartResource(self.mock, "resources/native-minigames")
        self.example = Fixture.StartResource(self.mock, EXAMPLE)
        self:Advance(2)
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
        Fixture.AssertNoWarnings(Mock)
    end

    --- Runs frames, moving the system clock with them.
    ---@param count integer
    function class:Advance(count)
        for _ = 1, count do
            self.mock.ticks(1)
            self.mock.clockMs = self.mock.time
        end
    end

    --- Runs a command with arguments, then three frames.
    ---@param name string The command.
    ---@param ... string Its arguments.
    function class:RunCommand(name, ...)
        Fixture.RunCommand(self.mock, name, { ... }, 0)
        self:Advance(3)
    end

    --- Runs frames until a condition holds, at most for a time.
    ---@param condition fun(): boolean
    ---@param durationMs integer
    ---@return boolean held
    function class:RunUntil(condition, durationMs)
        for _ = 1, math.ceil(durationMs / 16) do
            if condition() then return true end
            self:Advance(1)
        end

        return condition()
    end

    --- Reads a field under the datastore's root.
    ---@param path string
    ---@return any
    function class:GetField(path)
        return self.mock.get(ROOT .. "." .. path)
    end

    --- Reads one of the seats' fields.
    ---@param seat integer From 1.
    ---@param name string The field.
    ---@return any
    function class:GetSeatField(seat, name)
        return self:GetField(("playerStack.playerData.%d.%s"):format(seat - 1, name))
    end

    --- Gets a flow block's state by its name.
    ---@param name string
    ---@return table?
    function class:GetFlow(name)
        return self.mock.flows[self.mock.joaat(name) & 0xFFFFFFFF]
    end

    --- Gets a flow block's entry point hash by its name.
    ---@param name string
    ---@return integer
    function class:GetHash(name)
        return self.mock.joaat(name) & 0xFFFFFFFF
    end

    return class
end

TestExampleCards = newClass()

--- Ranks cards written as "AS KS" (rank, then suit: H, D, S or C).
---@param text string
---@return table hand
function TestExampleCards:Rank(text)
    local suits = { H = 1, D = 2, S = 3, C = 4 }
    local ranks = { T = 10, J = 11, Q = 12, K = 13, A = 14 }
    local cards = {}
    for value, suit in text:gmatch("(%w)(%u)%s*") do
        cards[#cards + 1] = { rank = ranks[value] or tonumber(value), suit = suits[suit] }
    end

    return self.example.ExampleMinigames.Cards.Rank(cards)
end

--- Gets a ranked hand's name as it reads.
---@param text string The cards.
---@return string
function TestExampleCards:GetHandName(text)
    local hand = self:Rank(text)
    return self.mock.run("example-minigames", function()
        return self.example.NativeLib.Text.ToString(hand.name)
    end)
end

--- Compares two hands' cards.
---@param left string
---@param right string
---@return integer
function TestExampleCards:Compare(left, right)
    return self.example.ExampleMinigames.Cards.Compare(self:Rank(left), self:Rank(right))
end

function TestExampleCards:test_Rank_names_royal_flush()
    lu.assertEquals(self:GetHandName("AS KS QS JS TS 2H 3D"), "Royal flush")
end

function TestExampleCards:test_Rank_names_full_house()
    lu.assertEquals(self:GetHandName("9H 9D 9S 4C 4H 2D 7S"), "Full house 9s over 4s")
end

function TestExampleCards:test_Rank_names_two_pair()
    lu.assertEquals(self:GetHandName("KH KD 5S 5C 2H 8D 7S"), "Two pair Kings & 5s")
end

function TestExampleCards:test_Rank_counts_ace_low_in_straight()
    lu.assertEquals(self:GetHandName("AH 2D 3S 4C 5H 9D JS"), "5 high straight")
end

function TestExampleCards:test_Rank_names_suit_of_flush()
    lu.assertEquals(self:GetHandName("2H 7H 9H JH KH 3D 4S"), "King high heart flush")
end

function TestExampleCards:test_Compare_breaks_tie_by_kicker()
    lu.assertEquals(self:Compare("AH AD 5S 4C 9H 2D JS", "AS AC 5D 4H 9C 2S TS"), 1)
end

function TestExampleCards:test_Compare_returns_zero_when_hands_tie()
    lu.assertEquals(self:Compare("AH AD 5S 4C 9H 2D JS", "AS AC 5D 4H 9C 2S JD"), 0)
end

function TestExampleCards:test_GetTexture_names_card_texture()
    local Cards = self.example.ExampleMinigames.Cards

    lu.assertEquals(Cards.GetTexture({ rank = 14, suit = 3 }), "SPADES_A")
    lu.assertEquals(Cards.GetTexture({ rank = 10, suit = 1 }), "HEARTS_10")
end

TestPokerCommand = newClass()

local startPoker = TestPokerCommand.setUp

function TestPokerCommand:setUp()
    startPoker(self)
    self:RunCommand("poker", "2")
end

--- Runs frames until your two cards are dealt.
---@return boolean dealt
function TestPokerCommand:RunUntilDealt()
    return self:RunUntil(function()
        return self:GetSeatField(1, "playerHandData.1.textureName") ~= ""
    end, 5000)
end

--- Runs frames until your turn comes.
---@return boolean came
function TestPokerCommand:RunUntilYourTurn()
    return self:RunUntil(function()
        return self:GetSeatField(1, "isActivePlayer") == true
    end, 30000)
end

function TestPokerCommand:test_opens_second_card_set()
    lu.assertEquals(self:GetFlow(FLOW).entered, self:GetHash("card_set_2"))
end

function TestPokerCommand:test_shows_five_seats_and_hides_sixth()
    local visible = {}

    for seat = 1, 6 do
        visible[seat] = self:GetSeatField(seat, "isVisible")
    end

    lu.assertEquals(visible, { true, true, true, true, true, false })
end

function TestPokerCommand:test_writes_rules_menu_header()
    lu.assertEquals(self:GetField("gameSettings.menu.rawTextHeader"), "Poker")
end

function TestPokerCommand:test_writes_rules_menu_footer()
    lu.assertNotEquals(self:GetField("gameSettings.menu.rawTextFooter") or "", "")
end

function TestPokerCommand:test_deals_your_two_cards_face_up()
    local dealt = self:RunUntilDealt()

    lu.assertTrue(dealt)
    lu.assertStrMatches(tostring(self:GetSeatField(1, "playerHandData.0.textureName")), "%u+_%w+")
end

function TestPokerCommand:test_deals_bots_cards_face_down()
    self:RunUntilDealt()

    lu.assertEquals(self:GetSeatField(2, "playerHandData.0.textureName"), "BACK")
end

function TestPokerCommand:test_shows_every_seat_cards_in_place_of_money()
    self:RunUntilDealt()

    lu.assertFalse(self:GetSeatField(1, "isMoneyTextVisible"))
    lu.assertFalse(self:GetSeatField(2, "isMoneyTextVisible"))
end

function TestPokerCommand:test_deals_community_cards_face_down()
    self:RunUntilDealt()

    for card = 0, 4 do
        lu.assertEquals(self:GetField(("totalsStack.communityGameTokenItemData.%d.textureName"):format(card)), "BACK")
    end
end

function TestPokerCommand:test_flop_turns_three_community_cards_face_up()
    local flopped = self:RunUntil(function()
        if self:GetSeatField(1, "isActivePlayer") then
            self:RunCommand("poker", "call")
        end

        return self:GetField("totalsStack.communityGameTokenItemData.0.textureName") ~= "BACK"
    end, 60000)

    lu.assertTrue(flopped)
    lu.assertStrMatches(tostring(self:GetField("totalsStack.communityGameTokenItemData.2.textureName")), "%u+_%w+")
    lu.assertEquals(self:GetField("totalsStack.communityGameTokenItemData.3.textureName"), "BACK")
end

function TestPokerCommand:test_fold_shows_bot_money_again()
    local folded = self:RunUntil(function()
        if self:GetSeatField(1, "isActivePlayer") then
            self:RunCommand("poker", "call")
        end

        for seat = 2, 5 do
            if self:GetSeatField(seat, "isEnabled") == false and self:GetSeatField(seat, "isMoneyTextVisible") then
                return true
            end
        end

        return false
    end, 180000)

    lu.assertTrue(folded)
end

function TestPokerCommand:test_gives_one_seat_dealer_button_and_two_seats_blinds()
    self:RunUntilDealt()
    local dealers = 0
    local blinds = 0

    for seat = 1, 5 do
        if self:GetSeatField(seat, "isDealer") then
            dealers = dealers + 1
        end

        if tostring(self:GetSeatField(seat, "stateText")):find("blind", 1, true) then
            blinds = blinds + 1
        end
    end

    lu.assertEquals(dealers, 1)
    lu.assertEquals(blinds, 2)
end

function TestPokerCommand:test_pot_row_holds_blinds()
    self:RunUntilDealt()

    lu.assertEquals(self:GetField("totalsStack.totalsTextItemData.0.text"), "Pot")
    lu.assertEquals(self:GetField("totalsStack.totalsTextItemData.0.moneyText"), "75¢")
end

function TestPokerCommand:test_row_under_pot_holds_your_stack()
    self:RunUntilDealt()

    lu.assertEquals(self:GetField("totalsStack.totalsTextItemData.1.text"), "Your stack")
    lu.assertNotEquals(self:GetField("totalsStack.totalsTextItemData.1.moneyText"), "")
    lu.assertEquals(self:GetField("totalsStack.totalsTextItemData.2.text"), "")
end

function TestPokerCommand:test_rules_hides_seats_while_they_show()
    self:RunUntilDealt()

    self:RunCommand("poker", "rules")

    lu.assertFalse(self:GetField("playerStack.isVisible"))
end

function TestPokerCommand:test_your_turn_makes_your_seat_current()
    local came = self:RunUntilYourTurn()

    lu.assertTrue(came)
    lu.assertTrue(self:GetSeatField(1, "isCurrentPlayer"))
end

function TestPokerCommand:test_your_turn_timer_drains_and_pulses()
    self:RunUntilYourTurn()

    self:Advance(10)

    local timer = self:GetSeatField(1, "turnTimerValue")
    lu.assertTrue(timer > 0 and timer <= 100)
    lu.assertTrue(self:GetSeatField(1, "enableTurnTimerPulse"))
end

function TestPokerCommand:test_call_ends_your_turn_and_hides_timer()
    self:RunUntilYourTurn()

    self:RunCommand("poker", "call")

    local ended = self:RunUntil(function()
        return self:GetSeatField(1, "isActivePlayer") == false
    end, 1000)
    lu.assertTrue(ended)
    lu.assertEquals(self:GetSeatField(1, "turnTimerValue"), -1)
end

function TestPokerCommand:test_call_says_called_or_checked()
    self:RunUntilYourTurn()

    self:RunCommand("poker", "call")

    local state = tostring(self:GetSeatField(1, "stateText"))
    lu.assertTrue(state:find("Called", 1, true) ~= nil or state:find("Checked", 1, true) ~= nil, state)
end

function TestPokerCommand:test_hand_ends_with_winner_when_you_call_every_turn()
    local finished = self:RunUntil(function()
        if self:GetSeatField(1, "isActivePlayer") then
            self:RunCommand("poker", "call")
        end

        for seat = 1, 5 do
            if tostring(self:GetSeatField(seat, "stateText")):lower():find("wins", 1, true) then
                return true
            end
        end

        return false
    end, 180000)

    lu.assertTrue(finished)
    if self:GetField("totalsStack.communityGameTokenItemData.4.textureName") ~= "BACK" then
        local revealed = false
        for seat = 2, 5 do
            local texture = tostring(self:GetSeatField(seat, "playerHandData.0.textureName"))
            revealed = revealed or (self:GetSeatField(seat, "isMoneyTextVisible") == false and texture ~= "BACK")
        end

        lu.assertTrue(revealed, "a showdown turns the bots' cards face up")
    end
end

function TestPokerCommand:test_leave_closes_table()
    self:RunCommand("poker", "leave")

    lu.assertNil(self.mock.get(ROOT))
end

function TestPokerCommand:test_closes_table_when_example_stops()
    self.mock.stop("example-minigames")

    lu.assertNil(self.mock.get(ROOT))
end

TestDominoesCommand = newClass()

local startDominoes = TestDominoesCommand.setUp

function TestDominoesCommand:setUp()
    startDominoes(self)
    self:RunCommand("dominoes")
end

function TestDominoesCommand:test_opens_first_tile_set()
    lu.assertEquals(self:GetFlow(FLOW).entered, self:GetHash("dominos_set_1"))
end

function TestDominoesCommand:test_draws_seven_tiles_face_up()
    local drawn = self:RunUntil(function()
        return self:GetSeatField(1, "playerHandData.6.textureName") ~= ""
    end, 5000)

    lu.assertTrue(drawn)
    lu.assertStrMatches(tostring(self:GetSeatField(1, "playerHandData.0.textureName")), "DOMINO_%d_%d")
end

function TestDominoesCommand:test_shows_edge_score_once_tile_is_played()
    local shown = self:RunUntil(function()
        return self:GetField("totalsStack.totalsTextItemData.1.moneyText") ~= ""
    end, 10000)

    lu.assertTrue(shown)
end

function TestDominoesCommand:test_rules_shows_dominoes_rules_page()
    self:RunCommand("dominoes", "rules")

    local menu = self:GetFlow(MENU_FLOW)
    lu.assertEquals(menu.entered, self:GetHash("menu_poker"))
    lu.assertTrue(menu.requested and not menu.released)
    lu.assertEquals(self:GetField("gameSettings.menu.rawTextHeader"), "Dominoes")
    lu.assertEquals(self:GetField("gameSettings.menu.texture"), "domino_block_game")
end

function TestDominoesCommand:test_rules_page_has_footer()
    self:RunCommand("dominoes", "rules")

    lu.assertStrContains(tostring(self:GetField("gameSettings.menu.rawTextFooter")), "tiles each")
end

function TestDominoesCommand:test_rules_again_hides_rules_page()
    self:RunCommand("dominoes", "rules")

    self:RunCommand("dominoes", "rules")

    lu.assertTrue(self:GetFlow(MENU_FLOW).released)
end

function TestDominoesCommand:test_fillet_stops_dominoes_and_opens_in_its_place()
    self:Advance(10)

    self:RunCommand("fillet")
    self:Advance(60)

    lu.assertEquals(self:GetFlow(FLOW).entered, self:GetHash("fivefingerfillet"))
end

TestFilletCommand = newClass()

local startFillet = TestFilletCommand.setUp

function TestFilletCommand:setUp()
    startFillet(self)
    self:RunCommand("fillet")
end

function TestFilletCommand:test_opens_five_finger_fillet()
    lu.assertEquals(self:GetFlow(FLOW).entered, self:GetHash("fivefingerfillet"))
end

function TestFilletCommand:test_shows_score_timer_with_both_scores()
    lu.assertTrue(self:GetField("centralScoretimer.isVisible"))
    lu.assertTrue(self:GetField("centralScoretimer.score.leftScoreVisible"))
end

function TestFilletCommand:test_hides_totals_stack()
    lu.assertFalse(self:GetField("totalsStack.isVisible"))
end

function TestFilletCommand:test_lights_your_lives()
    lu.assertEquals(self:GetSeatField(1, "playerHandData.0.state"), 1)
end

function TestFilletCommand:test_counts_round_down()
    local counted = self:RunUntil(function()
        return self:GetField("centralScoretimer.timerString") == "0:05"
    end, 10000)

    lu.assertTrue(counted)
end

function TestFilletCommand:test_slip_strikes_life()
    local struck = self:RunUntil(function()
        return self:GetSeatField(1, "playerHandData.4.state") == 2 or self:GetSeatField(2, "playerHandData.4.state") == 2
    end, 120000)

    lu.assertTrue(struck)
end

function TestFilletCommand:test_rules_shows_fillet_rules_page()
    self:RunCommand("fillet", "rules")

    lu.assertEquals(self:GetFlow(MENU_FLOW).entered, self:GetHash("menu_poker"))
    lu.assertEquals(self:GetField("gameSettings.menu.texture"), "five_finger_classic")
end

function TestFilletCommand:test_rules_page_has_footer()
    self:RunCommand("fillet", "rules")

    lu.assertStrContains(tostring(self:GetField("gameSettings.menu.rawTextFooter")), "lives each")
end

function TestFilletCommand:test_leave_closes_table()
    self:RunCommand("fillet", "leave")

    lu.assertNil(self.mock.get(ROOT))
end

os.exit(lu.LuaUnit.run())
