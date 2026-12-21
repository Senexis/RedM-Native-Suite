-- Integration tests for native-minigames' table HUD, run against the mock with
-- two consumer resources: opening each game (its flow block, entry point,
-- state machine and datastore), every handle's setter forms and fields,
-- refusals, the second hand, the totals rows, the rules menu, owners stopping,
-- a core restart and closing

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-minigames"
local API <const> = "resources/native-minigames/client/api.lua"

-- The datastore's root
local ROOT <const> = "MinigamesDataStore"

-- A seat's fields, under the root
local SEAT_ONE <const> = "playerStack.playerData.0."
local SEAT_TWO <const> = "playerStack.playerData.1."

--- Gets a name's hash as the mocks keep it: unsigned.
---@param Mock table The mock.
---@param value string|integer
---@return integer
local function toHash(Mock, value)
    if type(value) == "string" then
        value = Mock.joaat(value)
    end

    return value & 0xFFFFFFFF
end

--- Starts native-lib, native-minigames and the consumers "first" and "second".
---@return table Mock
local function startMinigames()
    local Mock = Fixture.NewMock()
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its NativeMinigames.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeMinigames.
---@return any ... What body returns.
local function callMinigames(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeMinigames", body)
end

--- Creates a test class with a fresh mock, and a game a consumer opens.
---@param game string? The game; none opened when nil.
---@param set integer? The game's set.
---@param owner string? The consumer that opens it; "first" when nil.
---@return table class
local function newClass(game, set, owner)
    local class = {}

    function class:setUp()
        self.mock = startMinigames()
        self.owner = owner or "first"
        if game then
            self.opened = callMinigames(self.mock, self.owner, function(api)
                return api.Open(game, set) ~= nil
            end)
            self.mock.ticks(2)
        end
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Reads a field under the datastore's root.
    ---@param path string The path under the root.
    ---@return any
    function class:GetField(path)
        return self.mock.get(ROOT .. "." .. path)
    end

    --- Reads the templates of a list's items, joined with commas.
    ---@param path string The list's path under the root.
    ---@return string templates "none" when there is no list.
    function class:GetTemplates(path)
        local list = self:GetField(path)
        if type(list) ~= "table" or not list.items then return "none" end

        local names = {}
        for _, item in ipairs(list.items) do
            names[#names + 1] = item.template
        end

        return table.concat(names, ",")
    end

    --- Calls body as the owner, with its open table and NativeMinigames.
    ---@param body function Gets the table and NativeMinigames.
    ---@return any ... What body returns.
    function class:CallOnTable(body)
        return callMinigames(self.mock, self.owner, function(api)
            return body(api.GetTable(), api)
        end)
    end

    --- Gets a flow block or state machine's state by its name or hash.
    ---@param kind string "flows" or "machines".
    ---@param name string|integer
    ---@return table?
    function class:GetMock(kind, name)
        return self.mock[kind][toHash(self.mock, name)]
    end

    --- Checks whether the minigame HUD context is enabled.
    ---@return boolean
    function class:IsContextOn()
        return self.mock.hudContexts[toHash(self.mock, "HUD_CTX_IN_MINIGAME")] == true
    end

    return class
end

-- The flow block of the table HUD and its rules menu, and the state machines of
-- the card games and of five finger fillet
local FLOW <const> = "minigames/minigames_preloader_flow"
local MENU_FLOW <const> = "minigames/minigames_menu_flow"
local CARD_MACHINE <const> = -1631983120
local FILLET_MACHINE <const> = -1399811580

TestMinigamesStart = newClass()

function TestMinigamesStart:test_runs_no_thread_when_started()
    lu.assertEquals(self.mock.liveThreads("native-minigames"), 0)
end

function TestMinigamesStart:test_creates_no_datastore_before_table_opens()
    lu.assertNil(self.mock.get(ROOT))
end

function TestMinigamesStart:test_GetTable_returns_nil_before_table_opens()
    local tableHandle = callMinigames(self.mock, "first", function(api)
        return api.GetTable()
    end)

    lu.assertNil(tableHandle)
end

TestMinigamesPokerOpen = newClass("poker", 3)

function TestMinigamesPokerOpen:test_Open_returns_table()
    lu.assertTrue(self.opened)
end

function TestMinigamesPokerOpen:test_Open_requests_flow_block_by_name_hash()
    lu.assertTrue(self:GetMock("flows", FLOW).requested)
end

function TestMinigamesPokerOpen:test_Open_enters_set_entry_point()
    lu.assertEquals(self:GetMock("flows", FLOW).entered, toHash(self.mock, "card_set_3"))
end

function TestMinigamesPokerOpen:test_Open_creates_game_state_machine()
    lu.assertNotNil(self:GetMock("machines", CARD_MACHINE))
end

function TestMinigamesPokerOpen:test_Open_enables_hud_context()
    lu.assertTrue(self:IsContextOn())
end

function TestMinigamesPokerOpen:test_Open_writes_token_dictionary_of_set()
    lu.assertEquals(self:GetField("gameSettings.gameTokenSetTextureDictionary"), "card_set_3")
end

function TestMinigamesPokerOpen:test_Open_shows_player_and_totals_stacks()
    lu.assertTrue(self:GetField("playerStack.isVisible"))
    lu.assertTrue(self:GetField("totalsStack.isVisible"))
end

function TestMinigamesPokerOpen:test_Open_adds_six_seats()
    local seats = ("player_stack_item,"):rep(6):sub(1, -2)

    lu.assertEquals(self:GetTemplates("playerStack.playerList"), seats)
end

function TestMinigamesPokerOpen:test_Open_adds_community_cards_then_six_rows()
    local rows = "community_cards" .. (",money_with_text"):rep(6)

    lu.assertEquals(self:GetTemplates("totalsStack.totalsItemArray"), rows)
end

function TestMinigamesPokerOpen:test_Open_adds_five_community_cards()
    local cards = ("single_game_token_big,"):rep(5):sub(1, -2)

    lu.assertEquals(self:GetTemplates("totalsStack.communityGameTokenItemArray"), cards)
end

function TestMinigamesPokerOpen:test_Open_adds_two_cards_a_seat()
    lu.assertEquals(self:GetTemplates(SEAT_ONE .. "playerHandList"), "single_game_token,single_game_token")
end

function TestMinigamesPokerOpen:test_Open_adds_no_second_hand()
    lu.assertNil(self:GetField(SEAT_ONE .. "secondPlayerHandList"))
end

function TestMinigamesPokerOpen:test_Open_hides_seats()
    lu.assertFalse(self:GetField(SEAT_ONE .. "isVisible"))
end

function TestMinigamesPokerOpen:test_Open_shows_money_on_poker_seats()
    lu.assertTrue(self:GetField(SEAT_ONE .. "isMoneyTextVisible"))
end

function TestMinigamesPokerOpen:test_Open_writes_game_avatar_by_default()
    lu.assertEquals(self:GetField(SEAT_ONE .. "playerIconTextureName"), "avatar_generic")
end

function TestMinigamesPokerOpen:test_Open_writes_no_turn_timer_by_default()
    lu.assertEquals(self:GetField(SEAT_ONE .. "turnTimerValue"), -1)
end

function TestMinigamesPokerOpen:test_Open_hides_score_timer()
    lu.assertFalse(self:GetField("centralScoretimer.isVisible"))
end

function TestMinigamesPokerOpen:test_Open_writes_left_score_color()
    lu.assertEquals(self:GetField("centralScoretimer.score.leftScoreColor"), self.mock.joaat("COLOR_MP_OBJECTIVE_FRIENDLY"))
end

function TestMinigamesPokerOpen:test_Open_leaves_text_colors_out_until_set()
    lu.assertNil(self:GetField("centralScoretimer.score.leftScoreTextColor"))
end

TestMinigamesHandles = newClass("poker", 3)

--- Calls body as the owner, with the table's second seat.
---@param body function Gets the seat.
function TestMinigamesHandles:CallOnSeat(body)
    self:CallOnTable(function(tableHandle)
        body(tableHandle:GetPlayer(2))
    end)
end

function TestMinigamesHandles:test_SetVisible_writes_isVisible()
    self:CallOnSeat(function(seat)
        seat:SetVisible(true)
    end)

    lu.assertTrue(self:GetField(SEAT_TWO .. "isVisible"))
end

function TestMinigamesHandles:test_Set_writes_money_when_given_key_and_value()
    self:CallOnSeat(function(seat)
        seat:Set("money", "$12.50")
    end)

    lu.assertEquals(self:GetField(SEAT_TWO .. "moneyText"), "$12.50")
end

function TestMinigamesHandles:test_Set_writes_state_and_dealer_when_given_table()
    self:CallOnSeat(function(seat)
        seat:Set({ state = "$1.00, Called", dealer = true })
    end)

    lu.assertEquals(self:GetField(SEAT_TWO .. "stateText"), "$1.00, Called")
    lu.assertTrue(self:GetField(SEAT_TWO .. "isDealer"))
end

function TestMinigamesHandles:test_Update_writes_turn_and_timer_fields()
    self:CallOnSeat(function(seat)
        seat:Update({ turnTimer = 40, turnTimerPulse = true, active = true, current = true })
    end)

    lu.assertEquals(self:GetField(SEAT_TWO .. "turnTimerValue"), 40)
    lu.assertTrue(self:GetField(SEAT_TWO .. "enableTurnTimerPulse"))
    lu.assertTrue(self:GetField(SEAT_TWO .. "isActivePlayer"))
    lu.assertTrue(self:GetField(SEAT_TWO .. "isCurrentPlayer"))
end

function TestMinigamesHandles:test_token_SetTexture_writes_card_texture()
    self:CallOnSeat(function(seat)
        seat:GetToken(1):SetTexture("HEARTS_A")
    end)

    lu.assertEquals(self:GetField(SEAT_TWO .. "playerHandData.0.textureName"), "HEARTS_A")
end

function TestMinigamesHandles:test_token_Set_writes_second_card_texture()
    self:CallOnSeat(function(seat)
        seat:GetToken(2):Set("texture", "SPADES_10")
    end)

    lu.assertEquals(self:GetField(SEAT_TWO .. "playerHandData.1.textureName"), "SPADES_10")
end

function TestMinigamesHandles:test_community_card_SetTexture_writes_texture()
    self:CallOnTable(function(tableHandle)
        tableHandle:GetCommunityCard(3):SetTexture("CLUBS_7")
    end)

    lu.assertEquals(self:GetField("totalsStack.communityGameTokenItemData.2.textureName"), "CLUBS_7")
end

function TestMinigamesHandles:test_token_SetFaceDown_writes_card_back()
    self:CallOnSeat(function(seat)
        seat:GetToken(1):Update({ texture = "HEARTS_A", faceDown = true })
    end)

    lu.assertEquals(self:GetField(SEAT_TWO .. "playerHandData.0.textureName"), "BACK")
end

function TestMinigamesHandles:test_token_SetFaceDown_keeps_texture_key()
    local texture = self:CallOnTable(function(tableHandle)
        local card = tableHandle:GetPlayer(2):GetToken(1)
        card:Update({ texture = "HEARTS_A", faceDown = true })
        return card:GetTexture()
    end)

    lu.assertEquals(texture, "HEARTS_A")
end

function TestMinigamesHandles:test_token_SetFaceDown_false_writes_face_again()
    self:CallOnSeat(function(seat)
        seat:GetToken(1):Update({ texture = "HEARTS_A", faceDown = true })
        seat:GetToken(1):SetFaceDown(false)
    end)

    lu.assertEquals(self:GetField(SEAT_TWO .. "playerHandData.0.textureName"), "HEARTS_A")
end

function TestMinigamesHandles:test_token_SetTexture_keeps_face_down_card_back()
    self:CallOnSeat(function(seat)
        seat:GetToken(2):SetFaceDown(true)
        seat:GetToken(2):SetTexture("CLUBS_9")
    end)

    lu.assertEquals(self:GetField(SEAT_TWO .. "playerHandData.1.textureName"), "BACK")
end

function TestMinigamesHandles:test_community_card_SetFaceDown_writes_card_back()
    self:CallOnTable(function(tableHandle)
        tableHandle:GetCommunityCard(5):SetFaceDown(true)
    end)

    lu.assertEquals(self:GetField("totalsStack.communityGameTokenItemData.4.textureName"), "BACK")
end

function TestMinigamesHandles:test_SetFaceDown_refuses_value_that_is_not_boolean()
    local ok = self:CallOnTable(function(tableHandle)
        return tableHandle:GetCommunityCard(1):SetFaceDown("yes")
    end)

    lu.assertFalse(ok)
end

function TestMinigamesHandles:test_total_Update_writes_text_and_money()
    self:CallOnTable(function(tableHandle)
        tableHandle:GetTotal(1):Update({ text = "Pot", money = "$5.00" })
    end)

    lu.assertEquals(self:GetField("totalsStack.totalsTextItemData.0.text"), "Pot")
    lu.assertEquals(self:GetField("totalsStack.totalsTextItemData.0.moneyText"), "$5.00")
end

function TestMinigamesHandles:test_timer_Update_writes_visible_text_and_color()
    self:CallOnTable(function(tableHandle)
        tableHandle:GetTimer():Update({
            visible = true,
            text = "0:30",
            leftScoreTextColor = "COLOR_RED",
        })
    end)

    lu.assertTrue(self:GetField("centralScoretimer.isVisible"))
    lu.assertEquals(self:GetField("centralScoretimer.timerString"), "0:30")
    lu.assertEquals(self:GetField("centralScoretimer.score.leftScoreTextColor"), self.mock.joaat("COLOR_RED"))
end

function TestMinigamesHandles:test_timer_Update_writes_right_score_text_color()
    self:CallOnTable(function(tableHandle)
        tableHandle:GetTimer():Update({ rightScoreTextColor = "COLOR_BLUE" })
    end)

    lu.assertEquals(self:GetField("centralScoretimer.score.rightScoreTextColor"), self.mock.joaat("COLOR_BLUE"))
end

function TestMinigamesHandles:test_GetOpen_names_owner_to_every_resource()
    local owner = callMinigames(self.mock, "second", function(api)
        return api.GetOpen().owner
    end)

    lu.assertEquals(owner, "first")
end

function TestMinigamesHandles:test_GetKey_reads_key()
    self:CallOnSeat(function(seat)
        seat:Set("money", "$12.50")
    end)

    local money = self:CallOnTable(function(tableHandle)
        return tableHandle:GetPlayer(2):GetMoney()
    end)

    lu.assertEquals(money, "$12.50")
end

function TestMinigamesHandles:test_GetPlayer_returns_nil_past_sixth_seat()
    local seat = self:CallOnTable(function(tableHandle)
        return tableHandle:GetPlayer(7)
    end)

    lu.assertNil(seat)
end

function TestMinigamesHandles:test_GetToken_returns_nil_past_second_card()
    local token = self:CallOnTable(function(tableHandle)
        return tableHandle:GetPlayer(1):GetToken(3)
    end)

    lu.assertNil(token)
end

function TestMinigamesHandles:test_SetTurnTimer_refuses_value_above_100()
    local ok = self:CallOnTable(function(tableHandle)
        return tableHandle:GetPlayer(1):SetTurnTimer(101)
    end)

    lu.assertFalse(ok)
end

function TestMinigamesHandles:test_SetTurnTimer_warns_when_value_is_refused()
    local from = #self.mock.log

    self:CallOnTable(function(tableHandle)
        tableHandle:GetPlayer(1):SetTurnTimer(101)
    end)

    lu.assertTrue(#self.mock.log > from)
end

function TestMinigamesHandles:test_SetVisible_refuses_value_that_is_not_boolean()
    local ok = self:CallOnTable(function(tableHandle)
        return tableHandle:GetPlayer(1):SetVisible("yes")
    end)

    lu.assertFalse(ok)
end

function TestMinigamesHandles:test_Set_refuses_unknown_key()
    local ok = self:CallOnTable(function(tableHandle)
        return tableHandle:GetPlayer(1):Set("chips", 5)
    end)

    lu.assertFalse(ok)
end

function TestMinigamesHandles:test_SetState_refuses_unknown_life_state()
    local ok = self:CallOnTable(function(tableHandle)
        return tableHandle:GetPlayer(1):GetToken(1):SetState("gone")
    end)

    lu.assertFalse(ok)
end

function TestMinigamesHandles:test_Open_refuses_when_another_resource_has_table()
    local tableHandle = callMinigames(self.mock, "second", function(api)
        return api.Open("dominoes")
    end)

    lu.assertNil(tableHandle)
end

function TestMinigamesHandles:test_Open_refuses_unknown_game()
    local tableHandle = callMinigames(self.mock, "first", function(api)
        return api.Open("blackjack")
    end)

    lu.assertNil(tableHandle)
end

function TestMinigamesHandles:test_second_hand_is_built_when_token_is_first_set()
    self:CallOnTable(function(tableHandle)
        tableHandle:GetPlayer(1):GetSecondToken(1):SetTexture("BACK")
    end)

    lu.assertEquals(self:GetTemplates(SEAT_ONE .. "secondPlayerHandList"), "single_game_token")
    lu.assertEquals(self:GetField(SEAT_ONE .. "secondPlayerHandData.0.textureName"), "BACK")
end

function TestMinigamesHandles:test_hidden_total_rows_leave_totals_stack()
    self:CallOnTable(function(tableHandle)
        for row = 2, 6 do
            tableHandle:GetTotal(row):SetVisible(false)
        end
    end)

    lu.assertEquals(self:GetTemplates("totalsStack.totalsItemArray"), "community_cards,money_with_text")
end

TestMinigamesMenu = newClass("poker", 3)

local openTable = TestMinigamesMenu.setUp

function TestMinigamesMenu:setUp()
    openTable(self)
    self:CallOnTable(function(tableHandle)
        tableHandle:GetMenu():Update({
            header = "Poker",
            subHeader = "Rules",
            description = "Texas hold'em.",
            visible = true,
        })
    end)
    self.mock.ticks(2)
end

function TestMinigamesMenu:test_Update_writes_menu_texts()
    lu.assertEquals(self:GetField("gameSettings.menu.rawTextHeader"), "Poker")
    lu.assertEquals(self:GetField("gameSettings.menu.rawTextSubHeader"), "Rules")
    lu.assertEquals(self:GetField("gameSettings.menu.rawTextDescription"), "Texas hold'em.")
end

function TestMinigamesMenu:test_visible_menu_enters_poker_page()
    lu.assertEquals(self:GetMock("flows", MENU_FLOW).entered, toHash(self.mock, "menu_poker"))
end

function TestMinigamesMenu:test_SetHeader_writes_label_field_when_given_game_text()
    self:CallOnTable(function(tableHandle)
        tableHandle:GetMenu():SetHeader({ __nativeGameText = "MGPKR_UI_POT" })
    end)

    lu.assertEquals(self:GetField("gameSettings.menu.textHeader"), self.mock.joaat("MGPKR_UI_POT"))
    lu.assertEquals(self:GetField("gameSettings.menu.rawTextHeader"), "")
end

function TestMinigamesMenu:test_visible_menu_hides_player_stack()
    lu.assertFalse(self:GetField("playerStack.isVisible"))
end

function TestMinigamesMenu:test_visible_menu_keeps_playersVisible_key()
    local visible = self:CallOnTable(function(tableHandle)
        return tableHandle:GetPlayersVisible()
    end)

    lu.assertTrue(visible)
end

function TestMinigamesMenu:test_hidden_menu_shows_player_stack_again()
    self:CallOnTable(function(tableHandle)
        tableHandle:GetMenu():SetVisible(false)
    end)

    lu.assertTrue(self:GetField("playerStack.isVisible"))
end

function TestMinigamesMenu:test_hidden_menu_keeps_player_stack_hidden_by_owner()
    self:CallOnTable(function(tableHandle)
        tableHandle:SetPlayersVisible(false)
        tableHandle:GetMenu():SetVisible(false)
    end)

    lu.assertFalse(self:GetField("playerStack.isVisible"))
end

function TestMinigamesMenu:test_SetVisible_false_releases_menu_flow_block()
    self:CallOnTable(function(tableHandle)
        tableHandle:GetMenu():SetVisible(false)
    end)
    self.mock.ticks(2)

    lu.assertTrue(self:GetMock("flows", MENU_FLOW).released)
end

TestMinigamesRestart = newClass("poker", 3)

local openPoker = TestMinigamesRestart.setUp

function TestMinigamesRestart:setUp()
    openPoker(self)
    self:CallOnTable(function(tableHandle)
        tableHandle:GetPlayer(2):Set("money", "$12.50")
        tableHandle:GetTotal(1):Update({ text = "Pot", money = "$5.00" })
    end)
end

--- Starts native-minigames again after it stopped.
function TestMinigamesRestart:StartCore()
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)
end

function TestMinigamesRestart:test_removes_datastore_when_core_stops()
    self.mock.stop("native-minigames")

    lu.assertNil(self.mock.get(ROOT))
end

function TestMinigamesRestart:test_removes_state_machine_when_core_stops()
    self.mock.stop("native-minigames")

    lu.assertNil(self:GetMock("machines", CARD_MACHINE))
end

function TestMinigamesRestart:test_writes_every_key_again_when_core_restarts()
    self.mock.stop("native-minigames")

    self:StartCore()

    lu.assertEquals(self:GetField(SEAT_TWO .. "moneyText"), "$12.50")
    lu.assertEquals(self:GetField("totalsStack.totalsTextItemData.0.text"), "Pot")
end

function TestMinigamesRestart:test_shows_hud_again_when_core_restarts()
    self.mock.stop("native-minigames")

    self:StartCore()

    lu.assertNotNil(self:GetMock("machines", CARD_MACHINE))
end

function TestMinigamesRestart:test_removes_datastore_when_owner_stops()
    self.mock.stop("first")

    lu.assertNil(self.mock.get(ROOT))
end

function TestMinigamesRestart:test_releases_flow_block_when_owner_stops()
    self.mock.stop("first")

    lu.assertTrue(self:GetMock("flows", FLOW).released)
end

TestMinigamesDominoes = newClass("dominoes", 2, "second")

function TestMinigamesDominoes:test_Open_returns_table()
    lu.assertTrue(self.opened)
end

function TestMinigamesDominoes:test_Open_enters_set_entry_point()
    lu.assertEquals(self:GetMock("flows", FLOW).entered, toHash(self.mock, "dominos_set_2"))
end

function TestMinigamesDominoes:test_Open_adds_two_rows_and_no_community_cards()
    lu.assertEquals(self:GetTemplates("totalsStack.totalsItemArray"), "money_with_text,money_with_text")
end

function TestMinigamesDominoes:test_Open_adds_four_seats_of_fifteen_tiles()
    lu.assertEquals(#self:GetField("playerStack.playerList").items, 4)
    lu.assertEquals(#self:GetField(SEAT_ONE .. "playerHandList").items, 15)
end

function TestMinigamesDominoes:test_SetFaceDown_refuses_tile_with_no_back_texture()
    local ok = self:CallOnTable(function(tableHandle)
        return tableHandle:GetPlayer(1):GetToken(1):SetFaceDown(true)
    end)

    lu.assertFalse(ok)
end

function TestMinigamesDominoes:test_Open_opens_after_table_of_another_owner_closed()
    self.mock.stop("second")

    local opened = callMinigames(self.mock, "first", function(api)
        return api.Open("dominoes", 2) ~= nil
    end)

    lu.assertTrue(opened)
end

TestMinigamesFillet = newClass("dominoes", 2, "second")

local openDominoes = TestMinigamesFillet.setUp

function TestMinigamesFillet:setUp()
    openDominoes(self)
    self.opened = callMinigames(self.mock, "second", function(api)
        return api.Open("fillet") ~= nil
    end)
    self.mock.ticks(2)
end

function TestMinigamesFillet:test_Open_replaces_owner_game_in_place()
    lu.assertTrue(self.opened)
end

function TestMinigamesFillet:test_Open_enters_fillet_entry_point()
    lu.assertEquals(self:GetMock("flows", FLOW).entered, toHash(self.mock, "fivefingerfillet"))
end

function TestMinigamesFillet:test_Open_swaps_card_state_machine_for_fillet_one()
    lu.assertNotNil(self:GetMock("machines", FILLET_MACHINE))
    lu.assertNil(self:GetMock("machines", CARD_MACHINE))
end

function TestMinigamesFillet:test_Open_takes_lives_from_minigames_hud()
    lu.assertEquals(self:GetField("gameSettings.gameTokenSetTextureDictionary"), "minigames_hud")
end

function TestMinigamesFillet:test_Open_adds_two_seats()
    lu.assertEquals(#self:GetField("playerStack.playerList").items, 2)
end

function TestMinigamesFillet:test_Open_shows_lives_on_hand_background()
    lu.assertFalse(self:GetField(SEAT_ONE .. "isMoneyTextVisible"))
    lu.assertTrue(self:GetField(SEAT_ONE .. "backgroundVisible"))
end

function TestMinigamesFillet:test_Open_writes_hand_and_cross_of_each_life()
    lu.assertEquals(self:GetField(SEAT_ONE .. "playerHandData.2.handTextureName"), "FIVE_FINGER_HAND_3")
    lu.assertEquals(self:GetField(SEAT_ONE .. "playerHandData.2.crossTextureName"), "FIVE_FINGER_STRIKE_3")
end

function TestMinigamesFillet:test_SetState_struck_writes_state_two()
    self:CallOnTable(function(tableHandle)
        tableHandle:GetPlayer(1):GetToken(5):SetState("struck")
    end)

    lu.assertEquals(self:GetField(SEAT_ONE .. "playerHandData.4.state"), 2)
end

function TestMinigamesFillet:test_Close_returns_true()
    local ok = self:CallOnTable(function(tableHandle)
        return tableHandle:Close()
    end)

    lu.assertTrue(ok)
end

function TestMinigamesFillet:test_Close_removes_datastore_and_hud_context()
    self:CallOnTable(function(tableHandle)
        tableHandle:Close()
    end)

    lu.assertNil(self.mock.get(ROOT))
    lu.assertFalse(self:IsContextOn())
end

os.exit(lu.LuaUnit.run())
