-- Integration tests for native-bounties' board, run against the mock with two
-- consumer resources: the board at start, the posters' handles and the fields
-- each key writes, images waiting for their dictionary, refusals, showing the
-- board, owners stopping and the core restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")
local BountyBoard = require("support.bounties")

local CORE <const> = "resources/native-bounties"
local API <const> = "resources/native-bounties/client/api.lua"

--- Starts native-lib, native-bounties and the consumers "first" and "second".
---@return table Mock
local function startBounties()
    local Mock = Fixture.NewMock()
    require("mocks.bounties").Install(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its NativeBounties.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeBounties.
---@return any ... What body returns.
local function callBounties(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeBounties", body)
end

--- Reads one of the board's fields.
---@param Mock table The mock.
---@param container string Such as "Poster0".
---@param name string The field.
---@return any
local function read(Mock, container, name)
    return BountyBoard.Read(Mock, container, name)
end

TestBountiesStart = {}

function TestBountiesStart:setUp()
    self.mock = startBounties()
end

function TestBountiesStart:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestBountiesStart:test_runs_no_thread_at_start()
    lu.assertEquals(self.mock.liveThreads("native-bounties"), 0)
end

function TestBountiesStart:test_makes_board_container_at_start()
    lu.assertNotNil(self.mock.get("bounty_board_data"))
end

function TestBountiesStart:test_posters_are_hidden_with_first_style_at_start()
    for slot = 0, 2 do
        lu.assertFalse(read(self.mock, "Poster" .. slot, "isVisible"), "poster " .. slot)
        lu.assertEquals(read(self.mock, "Poster" .. slot, "type"), 1, "poster " .. slot)
    end
end

function TestBountiesStart:test_legendary_posters_are_hidden_without_stars_at_start()
    for slot = 0, 2 do
        lu.assertFalse(read(self.mock, "legendaryPoster" .. slot, "isVisible"), "legendary " .. slot)
        lu.assertEquals(read(self.mock, "legendaryPoster" .. slot, "setDifficulty"), 0, "legendary " .. slot)
    end
end

function TestBountiesStart:test_advert_is_hidden_at_start()
    lu.assertFalse(read(self.mock, "advertPoster2", "isVisible"))
end

function TestBountiesStart:test_board_is_not_drawn_at_start()
    lu.assertFalse(BountyBoard.IsDrawn(self.mock))
end

TestBountiesHandles = {}

function TestBountiesHandles:setUp()
    self.mock = startBounties()
end

function TestBountiesHandles:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Calls body as "first", with its NativeBounties.
---@param body function Gets NativeBounties.
---@return any ... What body returns.
function TestBountiesHandles:CallFirst(body)
    return callBounties(self.mock, "first", body)
end

function TestBountiesHandles:test_GetPoster_gives_one_handle_per_slot()
    local same, other = self:CallFirst(function(api)
        return api.GetPoster(1) == api.GetPoster(1), api.GetPoster(1) == api.GetPoster(2)
    end)

    lu.assertTrue(same)
    lu.assertFalse(other)
end

function TestBountiesHandles:test_GetPoster_gives_nil_past_third_slot()
    local poster = self:CallFirst(function(api)
        return api.GetPoster(4)
    end)

    lu.assertNil(poster)
end

function TestBountiesHandles:test_handles_know_their_kind_and_slot()
    local description = self:CallFirst(function(api)
        local legendary = api.GetLegendaryPoster(2)
        local advert = api.GetAdvert()
        return ("%s %d %s %d"):format(legendary.kind, legendary.slot, advert.kind, advert.slot)
    end)

    lu.assertEquals(description, "legendary 2 advert 3")
end

function TestBountiesHandles:test_SetVisible_returns_true()
    local ok = self:CallFirst(function(api)
        return api.GetPoster(1):SetVisible(true)
    end)

    lu.assertTrue(ok)
end

function TestBountiesHandles:test_SetVisible_writes_isVisible()
    self:CallFirst(function(api)
        return api.GetPoster(1):SetVisible(true)
    end)

    lu.assertTrue(read(self.mock, "Poster0", "isVisible"))
end

function TestBountiesHandles:test_Set_with_key_and_value_writes_header()
    self:CallFirst(function(api)
        return api.GetPoster(1):Set("header", "WANTED")
    end)

    lu.assertEquals(read(self.mock, "Poster0", "header"), "WANTED")
end

function TestBountiesHandles:test_Set_with_table_writes_price_name_and_body()
    self:CallFirst(function(api)
        return api.GetPoster(1):Set({
            reward = "REWARD $$",
            name = "Cyrus Bell",
            body = "For theft.",
        })
    end)

    lu.assertEquals(read(self.mock, "Poster0", "price"), "REWARD $$")
    lu.assertEquals(read(self.mock, "Poster0", "name"), "Cyrus Bell")
    lu.assertEquals(read(self.mock, "Poster0", "body"), "For theft.")
end

function TestBountiesHandles:test_Update_writes_type_difficulty_and_isDiffVisible()
    self:CallFirst(function(api)
        return api.GetPoster(1):Update({ style = 4, difficulty = 2, difficultyVisible = true })
    end)

    lu.assertEquals(read(self.mock, "Poster0", "type"), 4)
    lu.assertEquals(read(self.mock, "Poster0", "difficulty"), 2)
    lu.assertTrue(read(self.mock, "Poster0", "isDiffVisible"))
end

function TestBountiesHandles:test_SetImage_writes_txd_and_tex()
    self:CallFirst(function(api)
        return api.GetPoster(1):SetImage({ "inventory_items", "consumable_lock_breaker" })
    end)

    lu.assertEquals(read(self.mock, "Poster0", "txd"), self.mock.joaat("inventory_items"))
    lu.assertEquals(read(self.mock, "Poster0", "tex"), self.mock.joaat("consumable_lock_breaker"))
end

function TestBountiesHandles:test_legendary_Update_writes_its_fields()
    self:CallFirst(function(api)
        return api.GetLegendaryPoster(3):Update({
            visible = true,
            header = "Etta Doyle",
            image = { "legendary", "etta" },
            stars = 4,
        })
    end)

    lu.assertTrue(read(self.mock, "legendaryPoster2", "isVisible"))
    lu.assertEquals(read(self.mock, "legendaryPoster2", "header"), "Etta Doyle")
    lu.assertEquals(read(self.mock, "legendaryPoster2", "setDifficulty"), 4)
    lu.assertEquals(read(self.mock, "legendaryPoster2", "txd"), self.mock.joaat("legendary"))
end

function TestBountiesHandles:test_advert_SetVisible_writes_isVisible()
    self:CallFirst(function(api)
        return api.GetAdvert():SetVisible(true)
    end)

    lu.assertTrue(read(self.mock, "advertPoster2", "isVisible"))
end

function TestBountiesHandles:test_SetImage_shows_nothing_while_dictionary_loads()
    self.mock.missingDicts.mugshots = true

    self:CallFirst(function(api)
        return api.GetPoster(2):SetImage({ "mugshots", "cyrus" })
    end)
    self.mock.ticks(2)

    lu.assertEquals(read(self.mock, "Poster1", "txd"), 0)
    lu.assertTrue(self.mock.requestedDicts.mugshots)
end

function TestBountiesHandles:test_SetImage_shows_image_once_dictionary_loaded()
    self.mock.missingDicts.mugshots = true
    self:CallFirst(function(api)
        return api.GetPoster(2):SetImage({ "mugshots", "cyrus" })
    end)
    self.mock.ticks(2)

    self.mock.missingDicts.mugshots = nil
    self.mock.ticks(3)

    lu.assertEquals(read(self.mock, "Poster1", "tex"), self.mock.joaat("cyrus"))
end

function TestBountiesHandles:test_SetImage_false_takes_image_away()
    self:CallFirst(function(api)
        return api.GetPoster(2):SetImage({ "inventory_items", "consumable_lock_breaker" })
    end)

    self:CallFirst(function(api)
        return api.GetPoster(2):SetImage(false)
    end)

    lu.assertEquals(read(self.mock, "Poster1", "txd"), 0)
end

function TestBountiesHandles:test_every_resource_reads_keys()
    self:CallFirst(function(api)
        return api.GetPoster(1):SetName("Cyrus Bell")
    end)

    local name = callBounties(self.mock, "second", function(api)
        return api.GetPoster(1):GetName()
    end)

    lu.assertEquals(name, "Cyrus Bell")
end

function TestBountiesHandles:test_key_nobody_set_reads_its_default()
    local style = callBounties(self.mock, "second", function(api)
        return api.GetPoster(3):GetStyle()
    end)

    lu.assertEquals(style, 1)
end

function TestBountiesHandles:test_text_value_reads_as_string()
    self:CallFirst(function(api)
        return api.GetPoster(1):SetHeader(api.GetGameText("GFH_READ"))
    end)

    lu.assertEquals(read(self.mock, "Poster0", "header"), "Read")
end

function TestBountiesHandles:test_unset_gives_header_back_to_its_default()
    self:CallFirst(function(api)
        return api.GetPoster(1):SetHeader("WANTED")
    end)

    self:CallFirst(function(api)
        return api.GetPoster(1):Update({ header = api.unset })
    end)

    lu.assertEquals(read(self.mock, "Poster0", "header"), "")
end

function TestBountiesHandles:test_last_resource_to_set_key_wins()
    self:CallFirst(function(api)
        return api.GetPoster(1):SetName("Cyrus Bell")
    end)

    callBounties(self.mock, "second", function(api)
        return api.GetPoster(1):SetName("Hattie Moss")
    end)

    lu.assertEquals(read(self.mock, "Poster0", "name"), "Hattie Moss")
end

TestBountiesRefusals = {}

function TestBountiesRefusals:setUp()
    self.mock = startBounties()
    callBounties(self.mock, "first", function(api)
        return api.GetPoster(1):SetStyle(4)
    end)
end

function TestBountiesRefusals:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Calls body as "first", with its NativeBounties.
---@param body function Gets NativeBounties.
---@return any ... What body returns.
function TestBountiesRefusals:CallFirst(body)
    return callBounties(self.mock, "first", body)
end

function TestBountiesRefusals:test_style_above_five_is_refused()
    local ok = self:CallFirst(function(api)
        return api.GetPoster(1):SetStyle(6)
    end)

    lu.assertFalse(ok)
end

function TestBountiesRefusals:test_refused_value_warns()
    local from = #self.mock.log

    self:CallFirst(function(api)
        return api.GetPoster(1):SetStyle(6)
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "A value was refused")
end

function TestBountiesRefusals:test_style_that_is_not_whole_is_refused()
    local ok = self:CallFirst(function(api)
        return api.GetPoster(1):SetStyle(1.5)
    end)

    lu.assertFalse(ok)
end

function TestBountiesRefusals:test_more_than_five_stars_are_refused()
    local ok = self:CallFirst(function(api)
        return api.GetLegendaryPoster(1):SetStars(6)
    end)

    lu.assertFalse(ok)
end

function TestBountiesRefusals:test_image_that_is_not_dict_and_texture_is_refused()
    local ok = self:CallFirst(function(api)
        return api.GetPoster(1):SetImage("mugshot")
    end)

    lu.assertFalse(ok)
end

function TestBountiesRefusals:test_visible_that_is_not_boolean_is_refused()
    local ok = self:CallFirst(function(api)
        return api.GetPoster(1):SetVisible("yes")
    end)

    lu.assertFalse(ok)
end

function TestBountiesRefusals:test_advert_has_no_header()
    local ok = self:CallFirst(function(api)
        return api.GetAdvert():SetHeader("AD")
    end)

    lu.assertFalse(ok)
end

function TestBountiesRefusals:test_legendary_poster_has_no_reward()
    local ok = self:CallFirst(function(api)
        return api.GetLegendaryPoster(1):SetReward("$")
    end)

    lu.assertFalse(ok)
end

function TestBountiesRefusals:test_Update_returns_false_when_any_key_is_refused()
    local ok = self:CallFirst(function(api)
        return api.GetPoster(1):Update({ style = 0, header = "WANTED" })
    end)

    lu.assertFalse(ok)
end

function TestBountiesRefusals:test_refused_value_changes_nothing()
    self:CallFirst(function(api)
        return api.GetPoster(1):Update({ style = 0, header = "WANTED" })
    end)

    lu.assertEquals(read(self.mock, "Poster0", "type"), 4)
end

TestBountiesShow = {}

function TestBountiesShow:setUp()
    self.mock = startBounties()
end

function TestBountiesShow:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Shows or hides the board as a consumer.
---@param resource string "first" or "second".
---@param method string "Show" or "Hide".
function TestBountiesShow:Call(resource, method)
    callBounties(self.mock, resource, function(api)
        return api[method]()
    end)
end

function TestBountiesShow:test_Show_enters_flow_at_bounty_board()
    self:Call("first", "Show")
    self.mock.ticks(3)

    local flow = BountyBoard.GetFlow(self.mock)
    lu.assertEquals(flow and flow.entered, BountyBoard.GetEntry(self.mock))
end

function TestBountiesShow:test_Show_creates_state_machine()
    self:Call("first", "Show")
    self.mock.ticks(3)

    lu.assertTrue(BountyBoard.IsDrawn(self.mock))
end

function TestBountiesShow:test_IsShown_returns_true_for_every_resource()
    self:Call("first", "Show")
    self.mock.ticks(3)

    local shown = callBounties(self.mock, "second", function(api)
        return api.IsShown()
    end)

    lu.assertTrue(shown)
end

function TestBountiesShow:test_board_stays_while_another_resource_shows_it()
    self:Call("first", "Show")
    self.mock.ticks(3)
    self:Call("second", "Show")

    self:Call("first", "Hide")

    lu.assertTrue(BountyBoard.IsDrawn(self.mock))
end

function TestBountiesShow:test_last_Hide_destroys_state_machine_and_releases_flow()
    self:Call("first", "Show")
    self.mock.ticks(3)
    self:Call("second", "Show")
    self:Call("first", "Hide")

    self:Call("second", "Hide")

    lu.assertFalse(BountyBoard.IsDrawn(self.mock))
    lu.assertTrue(BountyBoard.GetFlow(self.mock).released)
end

function TestBountiesShow:test_Show_draws_nothing_when_flow_never_loads()
    self.mock.flowLoadFrames = 100000

    self:Call("first", "Show")
    self.mock.ticks(700)

    lu.assertFalse(BountyBoard.IsDrawn(self.mock))
end

function TestBountiesShow:test_Show_warns_when_flow_never_loads()
    self.mock.flowLoadFrames = 100000
    local from = #self.mock.log

    self:Call("first", "Show")
    self.mock.ticks(700)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "flow block did not load")
end

function TestBountiesShow:test_Show_works_again_after_failed_load()
    self.mock.flowLoadFrames = 100000
    self:Call("first", "Show")
    self.mock.ticks(700)
    self:Call("first", "Hide")
    BountyBoard.ForgetFlow(self.mock)
    self.mock.flowLoadFrames = 0

    self:Call("first", "Show")
    self.mock.ticks(3)

    lu.assertTrue(BountyBoard.IsDrawn(self.mock))
end

TestBountiesOwners = {}

function TestBountiesOwners:setUp()
    self.mock = startBounties()
    callBounties(self.mock, "first", function(api)
        api.GetPoster(1):Update({ visible = true, reward = "REWARD $$", name = "Cyrus Bell" })
        return api.Show()
    end)
    self.mock.ticks(3)
end

function TestBountiesOwners:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestBountiesOwners:test_stopped_resource_gives_its_keys_back()
    callBounties(self.mock, "second", function(api)
        return api.GetPoster(1):SetName("Hattie Moss")
    end)

    self.mock.stop("second")
    self.mock.ticks(2)

    lu.assertEquals(read(self.mock, "Poster0", "name"), "")
end

function TestBountiesOwners:test_keys_of_others_stay_when_resource_stops()
    callBounties(self.mock, "second", function(api)
        return api.GetPoster(1):SetName("Hattie Moss")
    end)

    self.mock.stop("second")
    self.mock.ticks(2)

    lu.assertEquals(read(self.mock, "Poster0", "price"), "REWARD $$")
end

function TestBountiesOwners:test_posters_hide_and_board_goes_when_core_stops()
    self.mock.stop("native-bounties")

    lu.assertFalse(read(self.mock, "Poster0", "isVisible"))
    lu.assertFalse(BountyBoard.IsDrawn(self.mock))
end

function TestBountiesOwners:test_API_gives_keys_and_board_again_after_core_restart()
    self.mock.stop("native-bounties")

    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(4)

    lu.assertTrue(read(self.mock, "Poster0", "isVisible"))
    lu.assertEquals(read(self.mock, "Poster0", "price"), "REWARD $$")
    lu.assertTrue(BountyBoard.IsDrawn(self.mock))
end

function TestBountiesOwners:test_API_listens_again_after_core_restart()
    local heard = {}
    callBounties(self.mock, "first", function(api)
        return api.AddEventHandler("focus", function(event)
            heard[#heard + 1] = event
        end)
    end)
    self.mock.stop("native-bounties")
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(4)

    callBounties(self.mock, "first", function(api)
        return api.Open()
    end)
    self.mock.ticks(2)

    lu.assertEquals(heard[#heard] and heard[#heard].slot, 1)
end

function TestBountiesOwners:test_last_owner_stopping_hides_poster_and_board()
    self.mock.stop("first")

    lu.assertFalse(read(self.mock, "Poster0", "isVisible"))
    lu.assertFalse(BountyBoard.IsDrawn(self.mock))
end

os.exit(lu.LuaUnit.run())
