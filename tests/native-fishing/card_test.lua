-- Integration tests for native-fishing's card, run against the mock with two
-- consumer resources: every setter form, refusals, the fields each key writes,
-- the flow block it shows with, last-wins, owners stopping, a core restart, and
-- stepping back while another resource or UI holds the card

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-fishing"
local API <const> = "resources/native-fishing/client/api.lua"

-- The fishing state machine the card's flow block runs
local MACHINE <const> = -1295789154

-- native-shop's card state machine, which native-catalog's item panel runs too
local SHOP_CARD_MACHINE <const> = 0xA872702B

--- Starts native-lib, native-fishing and the consumers "first" and "second".
---@return table Mock
local function startFishing()
    local Mock = Fixture.NewMock()
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its card and NativeFishing.
---@param Mock table The mock.
---@param resource string The consumer's name.
---@param body function Gets the card and NativeFishing.
---@return any ... What body returns.
local function callCard(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeFishing", function(api)
        return body(api.GetCard(), api)
    end)
end

--- Sets a perch's keys as a consumer and shows the card, then runs frames.
---@param Mock table The mock.
---@param resource string The consumer's name.
local function showPerch(Mock, resource)
    callCard(Mock, resource, function(card)
        card:Update({ title = "Perch", text = "A perch." })
        card:Show()
    end)
    Mock.ticks(3)
end

--- Reads one of the card's fields.
---@param Mock table The mock.
---@param name string The field, under InfoBox.
---@return any
local function readField(Mock, name)
    return Mock.get("InfoBox." .. name)
end

--- Reads the card's text, a text key, as text.
---@param Mock table The mock.
---@return string?
local function readText(Mock)
    return Mock.text(readField(Mock, "itemDescription"))
end

--- Checks whether the card's flow block is entered at the info card with its
--- state machine.
---@param Mock table The mock.
---@return boolean
local function isUp(Mock)
    local flow = Mock.flows[Mock.u32(Mock.joaat("SHOP_BROWSING_MAIN_FLOW"))]
    if not flow or not flow.requested or Mock.machines[Mock.u32(MACHINE)] == nil then
        return false
    end
    return flow.entered ~= nil and Mock.u32(flow.entered) == Mock.u32(Mock.joaat("INFO_CARD_ENTRY_POINT"))
end

--- Runs the frames of a time.
---@param Mock table The mock.
---@param durationMs integer
local function runFor(Mock, durationMs)
    Mock.ticks(math.ceil(durationMs / 16))
end

TestFishingStart = {}

function TestFishingStart:setUp()
    self.mock = startFishing()
end

function TestFishingStart:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestFishingStart:test_runs_no_thread_when_started()
    local threads = self.mock.liveThreads("native-fishing")

    lu.assertEquals(threads, 0)
end

function TestFishingStart:test_writes_no_container_when_started()
    local container = self.mock.get("InfoBox")

    lu.assertNil(container)
end

function TestFishingStart:test_requests_no_flow_block_when_started()
    local up = isUp(self.mock)

    lu.assertFalse(up)
end

TestFishingKeys = {}

function TestFishingKeys:setUp()
    self.mock = startFishing()
end

function TestFishingKeys:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestFishingKeys:test_GetCard_returns_one_handle()
    local same = Fixture.CallApi(self.mock, "first", "NativeFishing", function(api)
        return api.GetCard() == api.GetCard()
    end)

    lu.assertTrue(same)
end

function TestFishingKeys:test_Set_returns_true_before_card_shows()
    local ok = callCard(self.mock, "first", function(card)
        return card:Set({ title = "2.3 lb Bluegill", text = "A small sunfish." })
    end)

    lu.assertTrue(ok)
end

function TestFishingKeys:test_GetTitle_returns_key_another_resource_set()
    callCard(self.mock, "first", function(card)
        card:Set({ title = "2.3 lb Bluegill" })
    end)

    local title = callCard(self.mock, "second", function(card)
        return card:GetTitle()
    end)

    lu.assertEquals(title, "2.3 lb Bluegill")
end

function TestFishingKeys:test_GetVisible_returns_true_by_default()
    local visible = callCard(self.mock, "second", function(card)
        return card:GetVisible()
    end)

    lu.assertTrue(visible)
end

TestFishingShow = {}

function TestFishingShow:setUp()
    self.mock = startFishing()
    callCard(self.mock, "first", function(card)
        card:Set({ title = "2.3 lb Bluegill", text = "A small sunfish." })
    end)
end

function TestFishingShow:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Shows the card as "first", then runs frames.
---@return boolean ok What Show returns.
function TestFishingShow:Show()
    local ok = callCard(self.mock, "first", function(card)
        return card:Show()
    end)
    self.mock.ticks(3)
    return ok
end

function TestFishingShow:test_Show_returns_true()
    local ok = self:Show()

    lu.assertTrue(ok)
end

function TestFishingShow:test_Show_enters_info_card_with_fishing_state_machine()
    self:Show()

    lu.assertTrue(isUp(self.mock))
end

function TestFishingShow:test_Show_writes_visible()
    self:Show()

    lu.assertTrue(readField(self.mock, "isVisible"))
end

function TestFishingShow:test_Show_writes_title_as_string()
    self:Show()

    lu.assertEquals(readField(self.mock, "itemLabel"), "2.3 lb Bluegill")
end

function TestFishingShow:test_Show_writes_text_as_text_key()
    self:Show()

    lu.assertEquals(readText(self.mock), "A small sunfish.")
end

function TestFishingShow:test_IsShown_returns_true_to_every_resource()
    self:Show()

    local shown = callCard(self.mock, "second", function(card)
        return card:IsShown()
    end)

    lu.assertTrue(shown)
end

function TestFishingShow:test_SetText_writes_at_once_when_card_shows()
    self:Show()

    callCard(self.mock, "second", function(card)
        card:SetText("A perch.")
    end)

    lu.assertEquals(readText(self.mock), "A perch.")
end

function TestFishingShow:test_SetVisible_hides_panel_when_false()
    self:Show()

    callCard(self.mock, "first", function(card)
        card:SetVisible(false)
    end)

    lu.assertFalse(readField(self.mock, "isVisible"))
end

function TestFishingShow:test_Update_shows_panel_again_when_visible_is_unset()
    self:Show()
    callCard(self.mock, "first", function(card)
        card:SetVisible(false)
    end)

    callCard(self.mock, "first", function(card, api)
        card:Update({ visible = api.unset })
    end)

    lu.assertTrue(readField(self.mock, "isVisible"))
end

TestFishingValues = {}

function TestFishingValues:setUp()
    self.mock = startFishing()
    showPerch(self.mock, "first")
end

function TestFishingValues:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestFishingValues:test_SetTitle_refuses_value_that_is_not_text()
    local ok = callCard(self.mock, "first", function(card)
        return card:SetTitle(true)
    end)

    lu.assertFalse(ok)
end

function TestFishingValues:test_SetTitle_warns_when_refused()
    local from = #self.mock.log

    callCard(self.mock, "first", function(card)
        card:SetTitle(true)
    end)

    lu.assertTrue(#self.mock.log > from)
end

function TestFishingValues:test_SetVisible_refuses_value_that_is_not_boolean()
    local ok = callCard(self.mock, "first", function(card)
        return card:SetVisible("yes")
    end)

    lu.assertFalse(ok)
end

function TestFishingValues:test_Set_refuses_unknown_key()
    local ok = callCard(self.mock, "first", function(card)
        return card:Set("weight", 2)
    end)

    lu.assertFalse(ok)
end

function TestFishingValues:test_SetTitle_writes_game_text_as_string()
    self.mock.globals.AddTextEntry("PROVISION_FISH_PERCH", "Perch")

    callCard(self.mock, "first", function(card)
        card:SetTitle({ __nativeGameText = "PROVISION_FISH_PERCH" })
    end)

    lu.assertEquals(readField(self.mock, "itemLabel"), "Perch")
end

function TestFishingValues:test_SetText_writes_no_text_key_when_empty()
    callCard(self.mock, "first", function(card)
        card:SetText("")
    end)

    lu.assertEquals(readField(self.mock, "itemDescription"), 0)
end

TestFishingHide = {}

function TestFishingHide:setUp()
    self.mock = startFishing()
    showPerch(self.mock, "first")
end

function TestFishingHide:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Hides the card as "second", then runs frames.
function TestFishingHide:Hide()
    callCard(self.mock, "second", function(card)
        card:Hide()
    end)
    self.mock.ticks(2)
end

function TestFishingHide:test_Hide_releases_flow_block_and_state_machine()
    self:Hide()

    lu.assertFalse(isUp(self.mock))
end

function TestFishingHide:test_Hide_removes_container()
    self:Hide()

    lu.assertNil(self.mock.get("InfoBox"))
end

TestFishingFlowLoad = {}

function TestFishingFlowLoad:setUp()
    self.mock = startFishing()
    -- A flow block that never loads
    self.mock.flowLoadFrames = 100000
end

function TestFishingFlowLoad:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Shows the card as "first", then runs the frames of 5.2 seconds.
function TestFishingFlowLoad:ShowAndWait()
    callCard(self.mock, "first", function(card)
        card:Show()
    end)
    runFor(self.mock, 5200)
end

function TestFishingFlowLoad:test_Show_warns_when_flow_block_does_not_load()
    local from = #self.mock.log

    self:ShowAndWait()

    lu.assertTrue(#self.mock.log > from)
end

function TestFishingFlowLoad:test_Show_gives_up_when_flow_block_does_not_load()
    self:ShowAndWait()

    local shown = callCard(self.mock, "first", function(card)
        return card:IsShown()
    end)

    lu.assertFalse(shown)
end

TestFishingOwners = {}

function TestFishingOwners:setUp()
    self.mock = startFishing()
    showPerch(self.mock, "first")
    callCard(self.mock, "second", function(card)
        card:SetTitle("Muskie")
    end)
end

function TestFishingOwners:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestFishingOwners:test_writes_value_of_last_resource_to_set_key()
    local title = readField(self.mock, "itemLabel")

    lu.assertEquals(title, "Muskie")
end

function TestFishingOwners:test_gives_keys_back_when_owner_stops()
    self.mock.stop("second")

    lu.assertEquals(readField(self.mock, "itemLabel"), "")
end

function TestFishingOwners:test_keeps_other_owners_keys_when_owner_stops()
    self.mock.stop("second")

    lu.assertEquals(readText(self.mock), "A perch.")
end

function TestFishingOwners:test_keeps_card_another_resource_showed_when_owner_stops()
    self.mock.stop("second")

    lu.assertTrue(isUp(self.mock))
end

function TestFishingOwners:test_hides_card_when_core_stops()
    self.mock.stop("native-fishing")

    lu.assertFalse(isUp(self.mock))
end

function TestFishingOwners:test_shows_card_with_keys_again_when_core_restarts()
    self.mock.stop("native-fishing")

    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(4)

    lu.assertTrue(isUp(self.mock))
    lu.assertEquals(readText(self.mock), "A perch.")
end

function TestFishingOwners:test_hides_card_when_resource_that_showed_it_stops()
    self.mock.stop("first")
    self.mock.ticks(2)

    lu.assertFalse(isUp(self.mock))
end

TestFishingHolds = {}

function TestFishingHolds:setUp()
    self.mock = startFishing()
    -- A resource that takes native-lib's InfoBox hold, as native-shop's cards do
    self.mock.start("taker", { "resources/native-lib/client/init.lua" })
    self.mock.ticks(2)
    showPerch(self.mock, "first")
end

function TestFishingHolds:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Takes or gives the InfoBox hold as "taker".
---@param take boolean True takes it, false gives it.
function TestFishingHolds:Hold(take)
    Fixture.CallApi(self.mock, "taker", "NativeLib", function(lib)
        if take then
            lib.Holds.Take("InfoBox", "card")
        else
            lib.Holds.Give("InfoBox", "card")
        end
    end)
end

--- Gets what holds the card, as "first" sees it.
---@return string?
function TestFishingHolds:GetHolder()
    return callCard(self.mock, "first", function(card)
        return card:GetHolder()
    end)
end

--- Sets whether the shop's UI app runs.
---@param running boolean
function TestFishingHolds:SetShopRunning(running)
    self.mock.GetApp("shop_menu").running = running
end

function TestFishingHolds:test_GetHolder_returns_nil_when_card_shows()
    local holder = self:GetHolder()

    lu.assertNil(holder)
end

function TestFishingHolds:test_takes_card_down_at_once_when_hold_is_taken()
    self:Hold(true)

    lu.assertFalse(isUp(self.mock))
end

function TestFishingHolds:test_IsShown_returns_false_while_hold_is_held()
    self:Hold(true)

    local shown = callCard(self.mock, "first", function(card)
        return card:IsShown()
    end)

    lu.assertFalse(shown)
end

function TestFishingHolds:test_GetHolder_names_resource_that_holds_card()
    self:Hold(true)

    lu.assertEquals(self:GetHolder(), "taker")
end

function TestFishingHolds:test_keeps_card_down_while_hold_is_held()
    self:Hold(true)

    runFor(self.mock, 3000)

    lu.assertFalse(isUp(self.mock))
end

function TestFishingHolds:test_waits_resume_delay_when_hold_is_given()
    self:Hold(true)
    runFor(self.mock, 3000)

    self:Hold(false)
    runFor(self.mock, 500)

    lu.assertFalse(isUp(self.mock))
end

function TestFishingHolds:test_shows_card_with_keys_again_after_resume_delay()
    self:Hold(true)
    runFor(self.mock, 3000)

    self:Hold(false)
    runFor(self.mock, 1500)

    lu.assertTrue(isUp(self.mock))
    lu.assertEquals(readText(self.mock), "A perch.")
end

function TestFishingHolds:test_IsShown_returns_true_when_card_comes_back()
    self:Hold(true)
    self:Hold(false)
    runFor(self.mock, 1500)

    local shown = callCard(self.mock, "first", function(card)
        return card:IsShown()
    end)

    lu.assertTrue(shown)
end

function TestFishingHolds:test_steps_back_while_shop_menu_runs()
    self:SetShopRunning(true)

    runFor(self.mock, 400)

    lu.assertFalse(isUp(self.mock))
end

function TestFishingHolds:test_GetHolder_names_shop_menu_app()
    self:SetShopRunning(true)

    runFor(self.mock, 400)

    lu.assertEquals(self:GetHolder(), "app shop_menu")
end

function TestFishingHolds:test_stays_away_when_shop_menu_comes_back_within_delay()
    self:SetShopRunning(true)
    runFor(self.mock, 400)

    self:SetShopRunning(false)
    runFor(self.mock, 500)
    self:SetShopRunning(true)
    runFor(self.mock, 1000)

    lu.assertFalse(isUp(self.mock))
end

function TestFishingHolds:test_comes_back_when_shop_menu_is_gone()
    self:SetShopRunning(true)
    runFor(self.mock, 400)

    self:SetShopRunning(false)
    runFor(self.mock, 1500)

    lu.assertTrue(isUp(self.mock))
end

function TestFishingHolds:test_steps_back_while_shop_card_state_machine_exists()
    self.mock.machines[SHOP_CARD_MACHINE] = { block = 0, transitions = {}, busyFrames = 0 }

    runFor(self.mock, 400)

    lu.assertFalse(isUp(self.mock))
end

function TestFishingHolds:test_comes_back_when_shop_card_state_machine_is_gone()
    self.mock.machines[SHOP_CARD_MACHINE] = { block = 0, transitions = {}, busyFrames = 0 }
    runFor(self.mock, 400)

    self.mock.machines[SHOP_CARD_MACHINE] = nil
    runFor(self.mock, 1500)

    lu.assertTrue(isUp(self.mock))
end

function TestFishingHolds:test_waits_when_shown_while_hold_is_held()
    callCard(self.mock, "first", function(card)
        card:Hide()
    end)
    self.mock.ticks(2)
    self:Hold(true)

    callCard(self.mock, "first", function(card)
        card:Show()
    end)
    runFor(self.mock, 500)

    lu.assertFalse(isUp(self.mock))
end

function TestFishingHolds:test_shows_card_when_holder_stops()
    callCard(self.mock, "first", function(card)
        card:Hide()
    end)
    self.mock.ticks(2)
    self:Hold(true)
    callCard(self.mock, "first", function(card)
        card:Show()
    end)
    runFor(self.mock, 500)

    self.mock.stop("taker")
    runFor(self.mock, 1500)

    lu.assertTrue(isUp(self.mock))
end

function TestFishingHolds:test_runs_no_thread_when_card_is_hidden()
    callCard(self.mock, "first", function(card)
        card:Hide()
    end)

    runFor(self.mock, 400)

    lu.assertEquals(self.mock.liveThreads("native-fishing"), 0)
end

os.exit(lu.LuaUnit.run())
