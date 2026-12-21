-- Integration tests for native-map, run against the mock with example-map
-- placing its cards and zones and a second consumer, "other": every card type
-- written as the cursor moves over blips, the panel, pictures, the card and
-- zone handles, zone tags and footers, refusals, owners stopping, opening and
-- closing, a map that runs late, the player's own map and the core restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Map = require("support.map")

local CORE <const> = "resources/native-map"
local EXAMPLE <const> = "resources/[examples]/example-map"
local API <const> = "resources/native-map/client/api.lua"

-- native-map's config.lua: the blips' map card info, and how long a card
-- waits for its picture
local CARD_INFO_TYPE <const> = 200
local IMAGE_WAIT_MS <const> = 2000

-- native-lib's default wait for a launched app to run
local LAUNCH_WAIT_MS <const> = 3000

local Test = {}
Test.__index = Test

--- Starts native-lib, native-map, example-map and "other", which listens to
--- every resource's cards and to the map opening and closing, then runs
--- example-map's command, which places its cards and opens the map.
---@return table test
local function startMap()
    local Mock = Fixture.NewMock()
    local self = setmetatable({ mock = Mock, heard = {} }, Test)
    self.game = Map.InstallGame(Mock)
    self.app = self.game.app

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Fixture.StartResource(Mock, EXAMPLE)
    self:StartOther()
    Mock.ticks(2)
    self:RunExample()
    return self
end

--- Starts "other" and listens.
function Test:StartOther()
    self.mock.start("other", { API })
    for _, name in ipairs({ "open", "close", "hover", "select", "prompt", "zone" }) do
        self:Api(function(api)
            api.AddEventHandler(name, function(event)
                self.heard[#self.heard + 1] = { name = name, event = event }
            end, { allResources = true })
        end)
    end
end

--- Calls body as "other", with its NativeMap.
---@param body function Gets NativeMap.
---@return any ...
function Test:Api(body)
    return Fixture.CallApi(self.mock, "other", "NativeMap", body)
end

--- Calls a NativeMap function as "other".
---@param name string
---@param ... any
---@return any ...
function Test:Call(name, ...)
    local arguments = table.pack(...)
    return self:Api(function(api)
        return api[name](table.unpack(arguments, 1, arguments.n))
    end)
end

--- Runs example-map's command, then four frames.
---@param ... string Its arguments.
function Test:RunExample(...)
    Fixture.RunCommand(self.mock, "map_example", { ... }, 4)
end

--- Gets the events "other" heard by name.
---@param name string
---@return table[] events
function Test:Heard(name)
    local events = {}
    for _, entry in ipairs(self.heard) do
        if entry.name == name then
            events[#events + 1] = entry.event
        end
    end

    return events
end

--- Posts one of the map's events.
---@param event string
---@param about string
---@param int integer?
function Test:Send(event, about, int)
    Map.Send(self.mock, event, about, int)
end

--- Reads a field under MapFocus.
---@param path string
---@return any
function Test:Field(path)
    return Map.ReadField(self.mock, path)
end

--- Gets the text a label field of the card shows.
---@param name string
---@return string?
function Test:CardText(name)
    return Map.ReadCardText(self.mock, name)
end

--- Gets the cards in the map's list.
---@return table[]
function Test:Items()
    return Map.GetListItems(self.mock)
end

--- Gets the template of the card in the map's list.
---@return string?
function Test:Template()
    local item = self:Items()[1]
    return item and item.template
end

--- Checks whether the map asked for a transition.
---@param name string
---@return boolean
function Test:HasTransition(name)
    return Map.HasTransition(self.mock, self.game, name)
end

--- Finds one of example-map's blips by its card's type, not a town.
---@param kind string
---@return integer? blip
function Test:BlipOfType(kind)
    return Map.FindBlipOfType(self.mock, self.game, "example-map", kind)
end

--- Finds example-map's Valentine town blip.
---@return integer? blip
function Test:Valentine()
    return Map.FindBlip(self.mock, self.game, "example-map", function(card)
        return card.town == "VALENTINE"
    end)
end

--- Adds a blip of the game's.
---@return integer blip
function Test:AddBlip()
    return self.mock.globals.BlipAddForCoords(0, 1.0, 2.0, 3.0)
end

--- Opens the map as "other", in a thread, and runs frames until Open returns.
---@param options table?
---@return boolean ok
---@return string? reason
function Test:Open(options)
    local results = nil
    self.mock.spawn("other", function()
        results = { self.mock.resources.other.env.NativeMap.Open(options) }
    end)
    for _ = 1, 400 do
        if results then
            break
        end
        self.mock.ticks(1)
    end

    lu.assertNotNil(results, "Open returns")
    return table.unpack(results)
end

--- Closes the map as "other" and runs four frames.
function Test:Close()
    self:Call("Close")
    self.mock.ticks(4)
end

--- Closes the map as the player does, with Back.
function Test:CloseByPlayer()
    self.app.running = false
    self.app.active = false
    self.mock.ticks(4)
end

--- Runs /native_map state and gets what it printed.
---@return string
function Test:State()
    local before = #self.mock.log
    Fixture.RunCommand(self.mock, "native_map", { "state" }, 0)
    return Fixture.GetLogSince(self.mock, before)
end

--- Makes a test class whose tests start a fresh map, with setup run on it.
---@param setup function? Gets the test fixture.
---@return table class
local function newClass(setup)
    local class = {}
    function class:setUp()
        self.test = startMap()
        if setup then
            setup(self.test)
        end
    end
    function class:tearDown()
        local mock = self.test.mock
        -- The class outlives its tests: let the mock go
        self.test = nil
        Fixture.AssertNoErrors(mock)
    end
    return class
end

-- ===================================================================
-- Opening with the example's cards
-- ===================================================================

TestMapOpen = newClass()

function TestMapOpen:test_example_places_five_cards_and_its_zones()
    lu.assertStrContains(self.test:State(), "5 cards, 3 zones")
end

function TestMapOpen:test_command_opens_map()
    lu.assertTrue(self.test.app.running)
    lu.assertTrue(self.test:Call("IsOpen"))
end

function TestMapOpen:test_centers_on_player_with_example_radius()
    lu.assertEquals(self.test.game.center.radius, 120.0)
end

function TestMapOpen:test_open_is_heard()
    lu.assertEquals(#self.test:Heard("open"), 1)
end

function TestMapOpen:test_MapFocus_is_root_list()
    local mock = self.test.mock
    local list = mock.databinding.entries[mock.databinding.roots.MapFocus or 0]

    lu.assertNotNil(list)
    lu.assertEquals(list.kind, "list")
end

function TestMapOpen:test_no_card_before_blip_is_hovered()
    lu.assertEquals(#self.test:Items(), 0)
end

function TestMapOpen:test_Open_refuses_when_map_is_open()
    local ok, reason = self.test:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "open")
end

function TestMapOpen:test_turning_suite_uis_off_closes_map_Open_opened()
    local test = self.test

    test.mock.run("native-map", test.mock.resources["native-map"].env.NativeLib.Interrupts.Disable, "Cutscene")
    test.mock.ticks(4)

    lu.assertEquals(test:Heard("close")[1].reason, "disabled")
end

-- ===================================================================
-- The mission card
-- ===================================================================

TestMapMission = newClass(function(test)
    test.mine = test:BlipOfType("mission")
    test.app.transitions = {}
    test.heard = {}
end)

function TestMapMission:test_hovering_gives_blip_map_card_info()
    self.test:Send("ITEM_FOCUSED", "BLIP", self.test.mine)

    lu.assertEquals(self.test.game.blips[self.test.mine].cardInfo, CARD_INFO_TYPE)
end

function TestMapMission:test_hovering_writes_one_mission_card()
    self.test:Send("ITEM_FOCUSED", "BLIP", self.test.mine)

    lu.assertEquals(#self.test:Items(), 1)
    lu.assertEquals(self.test:Template(), "map_card_mission")
end

function TestMapMission:test_card_shows_title_subtitle_and_description()
    local test = self.test

    test:Send("ITEM_FOCUSED", "BLIP", test.mine)

    lu.assertEquals(test:CardText("name"), "Lost Mine")
    lu.assertEquals(test:CardText("description_title"), "Old Prospect")
    lu.assertStrContains(test:CardText("description") or "", "silver mine")
end

function TestMapMission:test_card_shows_picture()
    local test = self.test
    local mock = test.mock

    test:Send("ITEM_FOCUSED", "BLIP", test.mine)

    lu.assertEquals(mock.u32(test:Field("BLIP.imageTXD")), mock.u32(mock.joaat("ZONE_ANNESBURG")))
    lu.assertEquals(mock.u32(test:Field("BLIP.imageTX")), mock.u32(mock.joaat("ZONE_ANNESBURG")))
end

function TestMapMission:test_hovering_opens_panel()
    self.test:Send("ITEM_FOCUSED", "BLIP", self.test.mine)

    lu.assertTrue(self.test:HasTransition("SHOW_INFO"))
end

function TestMapMission:test_hovering_is_no_select()
    self.test:Send("ITEM_FOCUSED", "BLIP", self.test.mine)

    lu.assertEquals(#self.test:Heard("select"), 0)
end

function TestMapMission:test_hover_is_heard_for_every_resource_cards()
    self.test:Send("ITEM_FOCUSED", "BLIP", self.test.mine)

    local hovers = self.test:Heard("hover")
    lu.assertEquals(#hovers, 1)
    lu.assertTrue(hovers[1].hovered)
    lu.assertEquals(hovers[1].resource, "example-map")
end

function TestMapMission:test_select_is_heard()
    local test = self.test
    test:Send("ITEM_FOCUSED", "BLIP", test.mine)

    test:Send("ITEM_SELECTED", "BLIP", test.mine)

    lu.assertEquals(#test:Heard("select"), 1)
end

function TestMapMission:test_refused_panel_open_still_selects()
    local test = self.test
    test:Send("ITEM_FOCUSED", "BLIP", test.mine)
    test:Send("ITEM_SELECTED", "BLIP", test.mine)

    test.app.refuse = 1
    test:Send("ITEM_SELECTED", "BLIP", test.mine)

    lu.assertEquals(#test:Heard("select"), 2)
end

function TestMapMission:test_moving_off_clears_list_and_container()
    local test = self.test
    test:Send("ITEM_FOCUSED", "BLIP", test.mine)

    test:Send("ITEM_UNFOCUSED", "BLIP", test.mine)

    lu.assertEquals(#test:Items(), 0)
    lu.assertNil(test:Field("BLIP"))
end

function TestMapMission:test_moving_off_closes_panel()
    local test = self.test
    test:Send("ITEM_FOCUSED", "BLIP", test.mine)

    test:Send("ITEM_UNFOCUSED", "BLIP", test.mine)

    lu.assertTrue(test:HasTransition("HIDE_INFO"))
end

function TestMapMission:test_unhover_is_heard()
    local test = self.test
    test:Send("ITEM_FOCUSED", "BLIP", test.mine)

    test:Send("ITEM_UNFOCUSED", "BLIP", test.mine)

    local hovers = test:Heard("hover")
    lu.assertEquals(#hovers, 2)
    lu.assertFalse(hovers[2].hovered)
end

-- ===================================================================
-- From blip to blip
-- ===================================================================

TestMapBlipToBlip = newClass(function(test)
    test.mine = test:BlipOfType("mission")
    test.friend = test:BlipOfType("player")
    test.camp = test:BlipOfType("job")
    test.app.transitions = {}
    test.heard = {}
    test:Send("ITEM_FOCUSED", "BLIP", test.mine)
end)

--- Posts two of the map's events in one frame, then runs four frames.
---@param first table { event, blip }
---@param second table { event, blip }
function TestMapBlipToBlip:PostBoth(first, second)
    local mock = self.test.mock
    mock.PostUiEvent("MAP_MENU", { event = first[1], hash = "BLIP", intParam = first[2] })
    mock.PostUiEvent("MAP_MENU", { event = second[1], hash = "BLIP", intParam = second[2] })
    mock.ticks(4)
end

--- Moves to the friend's blip as the map does: the focus comes first.
function TestMapBlipToBlip:MoveToFriend()
    local test = self.test
    self:PostBoth({ "ITEM_FOCUSED", test.friend }, { "ITEM_UNFOCUSED", test.mine })
end

function TestMapBlipToBlip:test_focus_before_unfocus_shows_new_card()
    self:MoveToFriend()

    lu.assertEquals(self.test:Template(), "map_card_player")
end

function TestMapBlipToBlip:test_panel_stays_open_from_blip_to_blip()
    self:MoveToFriend()

    lu.assertFalse(self.test:HasTransition("HIDE_INFO"))
end

function TestMapBlipToBlip:test_old_blip_unhover_is_heard()
    self:MoveToFriend()

    local hovers = self.test:Heard("hover")
    lu.assertEquals(#hovers, 3)
    lu.assertFalse(hovers[2].hovered)
    lu.assertEquals(hovers[2].blip, self.test.mine)
end

function TestMapBlipToBlip:test_unfocus_before_focus_in_one_frame_shows_next_card()
    local test = self.test
    self:MoveToFriend()

    self:PostBoth({ "ITEM_UNFOCUSED", test.friend }, { "ITEM_FOCUSED", test.camp })

    lu.assertEquals(test:Template(), "map_card_mp_mission")
    lu.assertFalse(test:HasTransition("HIDE_INFO"))
end

function TestMapBlipToBlip:test_leaving_every_blip_clears_list_and_closes_panel()
    self.test:Send("ITEM_UNFOCUSED", "BLIP", 0)

    lu.assertEquals(#self.test:Items(), 0)
    lu.assertTrue(self.test:HasTransition("HIDE_INFO"))
end

-- ===================================================================
-- The other card types
-- ===================================================================

TestMapCardTypes = newClass()

function TestMapCardTypes:test_player_card_writes_raw_subtitle()
    local test = self.test

    test:Send("ITEM_FOCUSED", "BLIP", test:BlipOfType("player"))

    lu.assertEquals(test:Template(), "map_card_player")
    lu.assertEquals(test:Field("BLIP.description_title"), "The Night Riders")
end

function TestMapCardTypes:test_player_card_writes_body_as_label()
    local test = self.test

    test:Send("ITEM_FOCUSED", "BLIP", test:BlipOfType("player"))

    lu.assertStrContains(test:CardText("description") or "", "Rides with you")
end

function TestMapCardTypes:test_player_card_shows_picture()
    local test = self.test
    local mock = test.mock

    test:Send("ITEM_FOCUSED", "BLIP", test:BlipOfType("player"))

    lu.assertEquals(mock.u32(test:Field("BLIP.imageTXD")), mock.u32(mock.joaat("map_card_story_clay2_rhodes")))
    lu.assertEquals(mock.u32(test:Field("BLIP.imageTX")), mock.u32(mock.joaat("image")))
end

function TestMapCardTypes:test_job_card_has_no_prompt_and_raw_texts()
    local test = self.test

    test:Send("ITEM_FOCUSED", "BLIP", test:BlipOfType("job"))

    lu.assertEquals(test:Template(), "map_card_mp_mission")
    lu.assertNil(test:Field("BLIP.startPrompt"))
    lu.assertEquals(test:Field("BLIP.description_title"), "Hunting Job")
    lu.assertIsString(test:Field("BLIP.description"))
    lu.assertNotEquals(test:Field("BLIP.description"), "")
end

function TestMapCardTypes:test_town_card_shows_game_town_texts_and_picture()
    local test = self.test
    local mock = test.mock

    test:Send("ITEM_FOCUSED", "BLIP", test:Valentine())

    lu.assertEquals(test:Template(), "map_card_town")
    lu.assertEquals(mock.u32(test:Field("BLIP.name")), mock.u32(mock.joaat("VAL")))
    lu.assertEquals(mock.u32(test:Field("BLIP.description_title")), mock.u32(mock.joaat("HRT")))
    lu.assertEquals(mock.u32(test:Field("BLIP.description")), mock.u32(mock.joaat("MAP_CARD_VAL_DESC")))
    lu.assertEquals(mock.u32(test:Field("BLIP.imageTXD")), mock.u32(mock.joaat("ZONE_VALENTINE")))
end

-- ===================================================================
-- The playlist card and its prompt
-- ===================================================================

TestMapPlaylist = newClass(function(test)
    test.race = test:BlipOfType("playlist")
    test.heard = {}
    test:Send("ITEM_FOCUSED", "BLIP", test.race)
end)

--- Uses the card's prompt from the pause menu's map.
function TestMapPlaylist:UsePrompt()
    local test = self.test
    test.game.pause.running = true
    test:Send("ITEM_SELECTED", "CARD", 0)
    test.mock.ticks(4)
end

function TestMapPlaylist:test_card_is_startable_with_prompt()
    local test = self.test

    lu.assertEquals(test:Template(), "map_card_mp_playlist")
    lu.assertTrue(test:Field("BLIP.startable"))
    lu.assertEquals(test:CardText("startPrompt"), "Join Race")
end

function TestMapPlaylist:test_card_shows_stickers()
    local mock = self.test.mock

    lu.assertTrue(mock.get("StickerA.Visible"))
    lu.assertEquals(mock.u32(mock.get("StickerA.Texture")), mock.u32(mock.joaat("STAMP_X2_XP")))
    lu.assertEquals(mock.u32(mock.get("StickerB.Texture")), mock.u32(mock.joaat("STAMP_NEW")))
end

function TestMapPlaylist:test_prompt_is_heard()
    self:UsePrompt()

    lu.assertEquals(#self.test:Heard("prompt"), 1)
end

function TestMapPlaylist:test_prompt_closes_map_and_pause_menu()
    self:UsePrompt()

    lu.assertFalse(self.test.app.running)
    lu.assertFalse(self.test.game.pause.running)
end

function TestMapPlaylist:test_prompt_close_is_heard_with_prompt_reason()
    self:UsePrompt()

    local closes = self.test:Heard("close")
    lu.assertEquals(#closes, 1)
    lu.assertEquals(closes[1].reason, "prompt")
end

function TestMapPlaylist:test_closing_ends_session_and_clears_center()
    local test = self.test

    self:UsePrompt()

    lu.assertFalse(test:Call("IsOpen"))
    lu.assertNil(test.game.center)
    lu.assertTrue(test.game.centerCleared >= 1)
end

function TestMapPlaylist:test_closing_hides_stickers()
    self:UsePrompt()

    lu.assertFalse(self.test.mock.get("StickerA.Visible"))
end

-- ===================================================================
-- Pictures
-- ===================================================================

TestMapPictures = newClass(function(test)
    test.camp = test:BlipOfType("job")
    test.mock.missingDicts.MAP_CARD_CAMP_FOOD = true
    test:Send("ITEM_FOCUSED", "BLIP", test.camp)
end)

function TestMapPictures:test_card_waits_for_its_picture()
    lu.assertEquals(#self.test:Items(), 0)
end

function TestMapPictures:test_late_picture_card_is_written_without_it_after_wait()
    local test = self.test

    test.mock.ticks(math.ceil(IMAGE_WAIT_MS / 16) + 2)

    lu.assertEquals(#test:Items(), 1)
    lu.assertEquals(test:Field("BLIP.imageTXD"), 0)
end

function TestMapPictures:test_select_made_while_waiting_opens_panel_once_written()
    local test = self.test
    test:Send("ITEM_SELECTED", "BLIP", test.camp)
    test.app.transitions = {}

    test.mock.ticks(math.ceil(IMAGE_WAIT_MS / 16) + 2)

    lu.assertTrue(test:HasTransition("SHOW_INFO"))
end

function TestMapPictures:test_card_is_written_with_picture_once_it_loads()
    local test = self.test
    local mock = test.mock

    mock.missingDicts.MAP_CARD_CAMP_FOOD = nil
    mock.ticks(2)

    lu.assertEquals(mock.u32(test:Field("BLIP.imageTXD")), mock.u32(mock.joaat("MAP_CARD_CAMP_FOOD")))
end

function TestMapPictures:test_missing_dictionary_writes_card_at_once_with_debug_warning()
    local test = self.test
    local mock = test.mock
    test:Send("ITEM_UNFOCUSED", "BLIP", test.camp)
    test:Call("SetDebug", true)
    local blip = test:AddBlip()
    test:Call("SetCard", blip, { title = "Nowhere", image = { "NO_SUCH_DICT", "X" } })
    mock.unknownDicts.NO_SUCH_DICT = true
    local before = #mock.log

    test:Send("ITEM_FOCUSED", "BLIP", blip)

    lu.assertEquals(#test:Items(), 1)
    lu.assertEquals(test:Field("BLIP.imageTXD"), 0)
    lu.assertStrContains(Fixture.GetLogSince(mock, before), "doesn't exist")
end

-- ===================================================================
-- Changing the hovered card
-- ===================================================================

TestMapHoveredCard = newClass(function(test)
    test.blip = test:AddBlip()
    test:Call("SetCard", test.blip, { title = "First" })
    test:Send("ITEM_FOCUSED", "BLIP", test.blip)
end)

function TestMapHoveredCard:test_card_is_written()
    lu.assertEquals(self.test:CardText("name"), "First")
end

function TestMapHoveredCard:test_update_rewrites_hovered_card()
    local test = self.test

    test:Call("UpdateCard", test.blip, { title = "Second", subtitle = "Sub" })
    test.mock.ticks(1)

    lu.assertEquals(test:CardText("name"), "Second")
    lu.assertEquals(test:CardText("description_title"), "Sub")
end

function TestMapHoveredCard:test_unset_clears_key()
    local test = self.test
    test:Call("UpdateCard", test.blip, { subtitle = "Sub" })

    test:Api(function(api)
        api.UpdateCard(test.blip, { subtitle = api.unset })
    end)
    test.mock.ticks(1)

    lu.assertNil(test:CardText("description_title"))
end

function TestMapHoveredCard:test_removing_card_takes_map_card_info_off()
    local test = self.test

    test:Call("RemoveCard", test.blip)

    lu.assertEquals(test.game.blips[test.blip].cardInfo, 0)
end

function TestMapHoveredCard:test_removing_hovered_card_clears_it_and_closes_panel()
    local test = self.test
    test.app.transitions = {}

    test:Call("RemoveCard", test.blip)
    test.mock.ticks(1)

    lu.assertEquals(#test:Items(), 0)
    lu.assertTrue(test:HasTransition("HIDE_INFO"))
end

function TestMapHoveredCard:test_removed_blip_takes_its_card_along()
    local test = self.test
    test:Send("ITEM_UNFOCUSED", "BLIP", test.blip)
    test:Call("SetCard", test.blip, { title = "Gone" })
    test.mock.globals.RemoveBlip(test.blip)

    test:Send("ITEM_FOCUSED", "BLIP", test.blip)

    lu.assertEquals(#test:Items(), 0)
    lu.assertNotStrContains(test:State(), "other")
end

function TestMapHoveredCard:test_game_own_blips_are_left_to_game()
    local test = self.test
    test:Send("ITEM_UNFOCUSED", "BLIP", test.blip)
    test.app.transitions = {}

    test:Send("ITEM_FOCUSED", "BLIP", 99)
    test:Send("ITEM_SELECTED", "BLIP", 99)
    test:Send("ITEM_UNFOCUSED", "BLIP", 99)

    lu.assertEquals(#test.app.transitions, 0)
end

-- ===================================================================
-- The card and zone handles
-- ===================================================================

TestMapHandles = newClass(function(test)
    test.blip = test:AddBlip()
    test.card = test:Call("SetCard", test.blip, { title = "First" })
    test:Send("ITEM_FOCUSED", "BLIP", test.blip)
end)

--- Calls a method of the card's handle as "other", then runs a frame.
---@param method string
---@param ... any
---@return any ...
function TestMapHandles:CallCard(method, ...)
    local test = self.test
    local arguments = table.pack(...)
    local results = table.pack(test.mock.run("other", function()
        return test.card[method](test.card, table.unpack(arguments, 1, arguments.n))
    end))
    test.mock.ticks(1)
    return table.unpack(results, 1, results.n)
end

function TestMapHandles:test_SetCard_returns_card_handle()
    lu.assertIsTable(self.test.card)
    lu.assertEquals(self.test.card.blip, self.test.blip)
end

function TestMapHandles:test_setter_sets_key()
    self:CallCard("SetTitle", "Second")

    lu.assertEquals(self.test:CardText("name"), "Second")
end

function TestMapHandles:test_Set_with_table_sets_every_key()
    self:CallCard("Set", { title = "Third", subtitle = "Sub" })

    lu.assertEquals(self.test:CardText("name"), "Third")
    lu.assertEquals(self.test:CardText("description_title"), "Sub")
end

function TestMapHandles:test_Set_key_nil_clears_key()
    self:CallCard("Set", { subtitle = "Sub" })

    self:CallCard("Set", "subtitle", nil)

    lu.assertNil(self.test:CardText("description_title"))
end

function TestMapHandles:test_getter_reads_key_back()
    self:CallCard("Set", { title = "Third" })

    lu.assertEquals(self:CallCard("GetTitle"), "Third")
end

function TestMapHandles:test_GetCardHandle_gives_handle_again()
    local again = self.test:Call("GetCardHandle", self.test.blip)

    lu.assertEquals(again.blip, self.test.blip)
end

function TestMapHandles:test_GetCard_export_gives_copy_of_caller_card()
    local test = self.test

    local card = test.mock.run("other", function()
        return test.mock.resources.other.env.exports["native-map"]:GetCard(test.blip)
    end)

    lu.assertEquals(card.title, "First")
end

function TestMapHandles:test_Remove_removes_card()
    lu.assertTrue(self:CallCard("Remove"))
    lu.assertNil(self.test:Call("GetCardHandle", self.test.blip))
end

--- Sets Valentine's entry through a handle, then hovers Valentine.
---@return table zone The handle.
function TestMapHandles:SetZoneByHandle()
    local test = self.test
    local mock = test.mock
    test:Send("ITEM_UNFOCUSED", "BLIP", test.blip)
    local zone = test:Call("SetZone", "VALENTINE", { tag = "Handle Tag" })
    mock.run("other", function()
        zone:SetFooter("Handle Footer")
    end)
    test:Send("ITEM_FOCUSED", "ZONE", mock.joaat("HEARTLANDS"))
    test:Send("ITEM_FOCUSED", "TOWN", mock.joaat("VALENTINE"))
    return zone
end

function TestMapHandles:test_SetZone_returns_entry_handle()
    local zone = self:SetZoneByHandle()

    lu.assertEquals(zone.zone, "VALENTINE")
end

function TestMapHandles:test_zone_setter_sets_key_and_keeps_others()
    self:SetZoneByHandle()

    lu.assertEquals(self.test:Field("Region"), "Handle Footer")
    lu.assertEquals(self.test:Field("HoveredName"), "Handle Tag")
end

function TestMapHandles:test_zone_getter_reads_key_back()
    local zone = self:SetZoneByHandle()

    local tag = self.test.mock.run("other", function()
        return zone:GetTag()
    end)

    lu.assertEquals(tag, "Handle Tag")
end

function TestMapHandles:test_zone_Remove_gives_example_entry_back()
    local test = self.test
    local zone = self:SetZoneByHandle()

    test.mock.run("other", function()
        zone:Remove()
    end)
    test.mock.ticks(1)

    lu.assertEquals(test:Field("HoveredName"), "~COLOR_RED~No Guns in Town")
end

-- ===================================================================
-- Zones
-- ===================================================================

TestMapZones = newClass(function(test)
    local joaat = test.mock.joaat
    test:Send("ITEM_FOCUSED", "ZONE", joaat("HEARTLANDS"))
    test:Send("ITEM_FOCUSED", "DISTRICT", joaat("HEARTLANDS"))
    test:Send("ITEM_FOCUSED", "TOWN", joaat("VALENTINE"))
end)

function TestMapZones:test_town_tag_shows()
    lu.assertTrue(self.test:Field("ItemHovered"))
    lu.assertEquals(self.test:Field("HoveredName"), "~COLOR_RED~No Guns in Town")
end

function TestMapZones:test_district_footer_shows()
    lu.assertEquals(self.test:Field("Region"), "The Heartlands, Cattle Country")
end

function TestMapZones:test_leaving_hides_tag_and_empties_footer()
    self.test:Send("ITEM_UNFOCUSED", "ZONE", self.test.mock.joaat("HEARTLANDS"))

    lu.assertFalse(self.test:Field("ItemHovered"))
    lu.assertEquals(self.test:Field("Region"), "")
end

function TestMapZones:test_district_without_entry_gets_game_footer()
    local test = self.test
    test:Send("ITEM_UNFOCUSED", "ZONE", test.mock.joaat("HEARTLANDS"))

    test:Send("ITEM_FOCUSED", "ZONE", test.mock.joaat("BIGVALLEY"))

    lu.assertStrContains(test:Field("Region"), ", ")
end

function TestMapZones:test_town_entry_wins_over_district()
    local test = self.test
    local joaat = test.mock.joaat
    test:Call("SetZone", "VALENTINE", { footer = "Valentine Footer" })

    test:Send("ITEM_FOCUSED", "ZONE", joaat("HEARTLANDS"))
    test:Send("ITEM_FOCUSED", "TOWN", joaat("VALENTINE"))

    lu.assertEquals(test:Field("Region"), "Valentine Footer")
end

function TestMapZones:test_newest_entry_wins()
    local test = self.test

    test:Call("SetZone", "VALENTINE", { tag = "Other Tag" })
    test.mock.ticks(1)

    lu.assertEquals(test:Field("HoveredName"), "Other Tag")
end

function TestMapZones:test_removing_newest_entry_gives_older_back()
    local test = self.test
    test:Call("SetZone", "VALENTINE", { tag = "Other Tag" })

    test:Call("RemoveZone", "VALENTINE")
    test.mock.ticks(1)

    lu.assertEquals(test:Field("HoveredName"), "~COLOR_RED~No Guns in Town")
end

function TestMapZones:test_zone_event_names_town_and_district()
    -- Arrange
    local joaat = self.test.mock.joaat

    -- Act
    local zones = self.test:Heard("zone")

    -- Assert
    local last = zones[#zones]
    lu.assertEquals(last.zone, joaat("HEARTLANDS"))
    lu.assertEquals(last.town, joaat("VALENTINE"))
    lu.assertEquals(last.district, joaat("HEARTLANDS"))
    lu.assertEquals(last.townName, "VALENTINE")
    lu.assertEquals(last.districtName, "HEARTLANDS")
end

function TestMapZones:test_zone_event_only_when_zone_changes()
    -- Arrange
    local test = self.test
    local before = #test:Heard("zone")

    -- Act
    test:Send("ITEM_FOCUSED", "TOWN", test.mock.joaat("VALENTINE"))

    -- Assert
    lu.assertEquals(#test:Heard("zone"), before)
end

function TestMapZones:test_leaving_sends_empty_zone_event()
    -- Arrange
    local test = self.test

    -- Act
    test:Send("ITEM_UNFOCUSED", "ZONE", test.mock.joaat("HEARTLANDS"))

    -- Assert
    local zones = test:Heard("zone")
    local last = zones[#zones]
    lu.assertNil(last.zone)
    lu.assertNil(last.town)
    lu.assertNil(last.townName)
end

function TestMapZones:test_zone_needs_table()
    lu.assertFalse(self.test:Call("SetZone", "VALENTINE", "nope"))
end

-- ===================================================================
-- Refusals
-- ===================================================================

TestMapChecks = newClass(function(test)
    test.blip = test:AddBlip()
end)

--- Counts the warnings logged.
---@return integer
function TestMapChecks:CountWarnings()
    local count = 0
    for _, line in ipairs(self.test.mock.log) do
        if line:find("Warning", 1, true) then
            count = count + 1
        end
    end

    return count
end

function TestMapChecks:test_wrong_type_is_kept_as_mission_with_warning()
    local test = self.test
    local warnings = self:CountWarnings()

    lu.assertNotEquals(test:Call("SetCard", test.blip, { type = "nope", title = "T" }), false)
    test:Send("ITEM_FOCUSED", "BLIP", test.blip)

    lu.assertEquals(test:Template(), "map_card_mission")
    lu.assertTrue(self:CountWarnings() > warnings)
end

function TestMapChecks:test_unknown_town_warns()
    local warnings = self:CountWarnings()

    self.test:Call("SetCard", self.test.blip, { town = "NOWHERE" })

    lu.assertTrue(self:CountWarnings() > warnings)
end

function TestMapChecks:test_wrong_and_too_many_stickers_warn()
    local warnings = self:CountWarnings()

    self.test:Call("SetCard", self.test.blip, {
        type = "playlist",
        stickers = { "STAMP_NEW", "NO_STAMP", "STAMP_GOLD", "STAMP_LOCK" },
    })

    lu.assertTrue(self:CountWarnings() >= warnings + 2)
end

function TestMapChecks:test_key_of_wrong_type_warns()
    local warnings = self:CountWarnings()

    self.test:Call("SetCard", self.test.blip, { title = 5, subtitle = {} })

    lu.assertTrue(self:CountWarnings() > warnings)
end

function TestMapChecks:test_card_needs_table()
    lu.assertFalse(self.test:Call("SetCard", self.test.blip, "nope"))
end

function TestMapChecks:test_card_needs_blip()
    lu.assertFalse(self.test:Call("SetCard", "nope", {}))
end

function TestMapChecks:test_UpdateCard_refuses_card_resource_lacks()
    lu.assertFalse(self.test:Call("UpdateCard", 12345, { title = "X" }))
end

function TestMapChecks:test_RemoveCard_refuses_card_resource_lacks()
    lu.assertFalse(self.test:Call("RemoveCard", 12345))
end

function TestMapChecks:test_newest_card_on_blip_wins()
    local test = self.test
    local mine = test:BlipOfType("mission")

    test:Call("SetCard", mine, { title = "Taken" })
    test:Send("ITEM_FOCUSED", "BLIP", mine)

    lu.assertEquals(test:CardText("name"), "Taken")
end

function TestMapChecks:test_removing_newest_card_leaves_none()
    local test = self.test
    local mine = test:BlipOfType("mission")
    test:Call("SetCard", mine, { title = "Taken" })

    test:Call("RemoveCard", mine)
    test:Send("ITEM_FOCUSED", "BLIP", mine)

    lu.assertEquals(#test:Items(), 0)
end

function TestMapChecks:test_unknown_event_warns_and_listens_to_nothing()
    local test = self.test
    local before = #test.mock.log

    local _, handle = test:Call("AddEventHandler", "nope", function() end)

    lu.assertNil(handle)
    lu.assertStrContains(Fixture.GetLogSince(test.mock, before), "no event by this name")
end

-- ===================================================================
-- An owner stopping
-- ===================================================================

TestMapOwnerStops = newClass(function(test)
    test.blip = test:AddBlip()
    test:Call("SetCard", test.blip, { title = "Other" })
    test:Call("SetZone", "RHODES", { tag = "Other" })
    test:Send("ITEM_FOCUSED", "BLIP", test.blip)
    test.mock.stop("other")
    test.mock.ticks(2)
end)

function TestMapOwnerStops:test_stopped_resource_takes_its_cards_and_zones()
    lu.assertNotStrContains(self.test:State(), "other")
end

function TestMapOwnerStops:test_shown_card_is_cleared()
    lu.assertEquals(#self.test:Items(), 0)
end

-- ===================================================================
-- Opening and closing
-- ===================================================================

TestMapOpening = newClass(function(test)
    test.heard = {}
    test:Close()
end)

function TestMapOpening:test_Close_closes_map_with_script_reason()
    local closes = self.test:Heard("close")

    lu.assertFalse(self.test.app.running)
    lu.assertEquals(#closes, 1)
    lu.assertEquals(closes[1].reason, "script")
end

function TestMapOpening:test_Open_refuses_wrong_coords()
    local ok, reason = self.test:Open({ coords = "here" })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "coords")
end

function TestMapOpening:test_blocked_launch_is_busy_and_clears_center()
    local test = self.test
    test.app.launchResult = 1
    local cleared = test.game.centerCleared

    local ok, reason = test:Open({ coords = test.mock.globals.vector3(1.0, 2.0, 3.0) })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "busy")
    lu.assertEquals(test.game.centerCleared, cleared + 1)
end

function TestMapOpening:test_interrupt_asked_for_refuses()
    self.test.mock.ped.dead = true

    local ok, reason = self.test:Open({ interrupts = { dead = true } })

    lu.assertFalse(ok)
    lu.assertNotNil(reason)
end

function TestMapOpening:test_checks_are_off_by_default()
    local test = self.test
    test.mock.ped.dead = true

    local ok = test:Open()
    test.mock.ticks(4)

    lu.assertTrue(ok)
    lu.assertNil(test.game.center)
    lu.assertTrue(test.app.running)
end

function TestMapOpening:test_interrupt_asked_for_closes_map_once_it_happens()
    local test = self.test
    lu.assertTrue(test:Open({ interrupts = { dead = true } }))
    test.heard = {}

    test.mock.ped.dead = true
    test.mock.ticks(6)

    lu.assertFalse(test.app.running)
    local closes = test:Heard("close")
    lu.assertEquals(#closes, 1)
    lu.assertEquals(closes[1].reason, "interrupt")
end

-- ===================================================================
-- A map that runs frames after Open
-- ===================================================================

TestMapLaunchLag = newClass(function(test)
    test:Close()
    test.heard = {}
    test.game.launchLag = true
    lu.assertTrue(test:Open())
end)

function TestMapLaunchLag:test_session_waits_for_map_to_run()
    self.test.mock.ticks(10)

    lu.assertTrue(self.test:Call("IsOpen"))
    lu.assertEquals(#self.test:Heard("close"), 0)
end

function TestMapLaunchLag:test_closing_after_it_ran_ends_session()
    local test = self.test
    test.mock.ticks(10)
    test.app.running = true
    test.app.active = true
    test.mock.ticks(4)

    test:CloseByPlayer()

    lu.assertEquals(#test:Heard("close"), 1)
    lu.assertFalse(test:Call("IsOpen"))
end

function TestMapLaunchLag:test_map_that_never_runs_ends_session_after_launch_wait()
    local test = self.test

    test.mock.ticks(math.ceil(LAUNCH_WAIT_MS / 16) + 4)

    lu.assertFalse(test:Call("IsOpen"))
    lu.assertEquals(#test:Heard("close"), 1)
    lu.assertNil(test.game.center)
end

function TestMapLaunchLag:test_next_Open_opens_after_map_never_ran()
    local test = self.test
    test.mock.ticks(math.ceil(LAUNCH_WAIT_MS / 16) + 4)
    test.game.launchLag = false

    lu.assertTrue(test:Open())
end

-- ===================================================================
-- The player opening the map
-- ===================================================================

TestMapPlayerOpens = newClass(function(test)
    test:CloseByPlayer()
    test.heard = {}
    test.app.running = true
    test.app.active = true
    test.mock.ticks(10)
end)

function TestMapPlayerOpens:test_map_is_noticed_with_open_event()
    lu.assertTrue(self.test:Call("IsOpen"))
    lu.assertEquals(#self.test:Heard("open"), 1)
end

function TestMapPlayerOpens:test_turning_suite_uis_off_leaves_player_map_open()
    local test = self.test

    test.mock.run("native-map", test.mock.resources["native-map"].env.NativeLib.Interrupts.Disable, "Cutscene")
    test.mock.ticks(4)

    lu.assertEquals(#test:Heard("close"), 0)
end

function TestMapPlayerOpens:test_cards_show_on_player_map()
    local test = self.test

    test:Send("ITEM_FOCUSED", "BLIP", test:BlipOfType("mission"))

    lu.assertEquals(test:CardText("name"), "Lost Mine")
end

function TestMapPlayerOpens:test_closing_with_back_clears_card()
    local test = self.test
    test:Send("ITEM_FOCUSED", "BLIP", test:BlipOfType("mission"))

    test:CloseByPlayer()

    local closes = test:Heard("close")
    lu.assertEquals(#closes, 1)
    lu.assertEquals(closes[1].reason, "back")
    lu.assertEquals(#test:Items(), 0)
end

function TestMapPlayerOpens:test_state_prints_cards_zones_and_open_map()
    local test = self.test
    test:Send("ITEM_FOCUSED", "ZONE", test.mock.joaat("HEARTLANDS"))

    local state = test:State()

    lu.assertStrContains(state, "example-map")
    lu.assertStrContains(state, "Map open")
    lu.assertStrContains(state, "Blip hovered")
end

-- ===================================================================
-- The core restarting
-- ===================================================================

TestMapRestart = newClass(function(test)
    test.mine = test:BlipOfType("mission")
    test.mock.stop("native-map")
end)

--- Starts native-map again and runs ten frames.
function TestMapRestart:Restart()
    Fixture.StartResource(self.test.mock, CORE)
    self.test.mock.ticks(10)
end

function TestMapRestart:test_stopping_takes_map_card_info_off()
    lu.assertEquals(self.test.game.blips[self.test.mine].cardInfo, 0)
end

function TestMapRestart:test_example_gives_cards_and_zones_again()
    self:Restart()

    lu.assertStrContains(self.test:State(), "5 cards, 3 zones")
end

function TestMapRestart:test_blips_get_map_card_info_again()
    self:Restart()

    lu.assertEquals(self.test.game.blips[self.test.mine].cardInfo, CARD_INFO_TYPE)
end

function TestMapRestart:test_open_map_is_noticed_again()
    self:Restart()

    lu.assertTrue(self.test:Call("IsOpen"))
end

function TestMapRestart:test_other_still_listens_after_restart()
    local test = self.test
    self:Restart()
    test.heard = {}

    test:CloseByPlayer()

    lu.assertEquals(#test:Heard("close"), 1)
end

os.exit(lu.LuaUnit.run())
