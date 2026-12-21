-- Integration tests for native-fasttravel's menu, run against the mock with a
-- consumer resource: the fields it writes, focus and the footers, the region
-- filter, updates and every setter form, refusing, picking, closing, refusals
-- to open, the interrupts, the state command and stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-fasttravel"
local CHANNEL <const> = "FAST_TRAVEL_MENU"

-- The events a consumer can listen to
local EVENT_NAMES <const> = { "open", "close", "focus", "region", "select" }

--- Starts native-lib, native-fasttravel and the consumer "other", which hears
--- every resource's menu events in Mock.heard by event name. Moves of the
--- player go to Mock.moves as { entity, x, y, z, heading }.
---@return table Mock
local function startFastTravel()
    local Mock = Fixture.NewMock()
    local globals = Mock.globals

    -- The game's footer, with its placeholder as the game writes it
    globals.AddTextEntry("NFT_FOOTER", "Travel to ~1p~.")
    globals.AddTextEntry("NFT_CANT_AFFORD_SHORT", "You can't afford this route")
    globals.AddTextEntry("NFT_BLIP", "Fast Travel")
    globals.AddTextEntry("STATION_VALENTINE", "Valentine")

    -- The player's mount and vehicle, and where entities are moved
    Mock.moves = {}
    globals.GetMount = function()
        return 0
    end
    globals.GetVehiclePedIsIn = function()
        return 0
    end
    globals.DoesEntityExist = function(entity)
        return entity ~= 0
    end
    globals.RequestCollisionAtCoord = function() end
    globals.SetEntityCoords = function(entity, x, y, z)
        Mock.moves[#Mock.moves + 1] = { entity = entity, x = x, y = y, z = z }
    end
    globals.SetEntityHeading = function(entity, heading)
        local move = Mock.moves[#Mock.moves]
        if move and move.entity == entity then
            move.heading = heading
        end
    end
    globals.HasCollisionLoadedAroundEntity = function()
        return true
    end

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("other", {
        "resources/native-lib/client/init.lua",
        "resources/native-fasttravel/client/api.lua",
    })
    Mock.ticks(2)

    Mock.heard = {}
    for _, name in ipairs(EVENT_NAMES) do
        Mock.heard[name] = {}
        Fixture.CallApi(Mock, "other", "NativeFastTravel", function(api)
            api.AddEventHandler(name, function(event)
                table.insert(Mock.heard[name], event)
            end, { allResources = true })
        end)
    end

    return Mock
end

--- Calls body as "other", with its NativeFastTravel.
---@param Mock table The mock.
---@param body function Gets NativeFastTravel.
---@return any ... What body returns.
local function callMenu(Mock, body)
    return Fixture.CallApi(Mock, "other", "NativeFastTravel", body)
end

--- Gets the last event heard of a name.
---@param Mock table The mock.
---@param name string
---@return table? event
local function getLast(Mock, name)
    local list = Mock.heard[name]
    return list[#list]
end

--- Reads one of the menu's fields.
---@param Mock table The mock.
---@param path string The field, under FastTravel.
---@return any
local function readField(Mock, path)
    return Mock.get("FastTravel." .. path)
end

--- Gets the rows the menu's list shows, as databinding entries.
---@param Mock table The mock.
---@return table[] rows
local function getRows(Mock)
    local list = readField(Mock, "locationList")
    local rows = {}
    for index, item in ipairs(type(list) == "table" and list.items or {}) do
        lu.assertEquals(item.template, "ft_dynamic_text_and_price")
        rows[index] = Mock.databinding.entries[item.entry]
    end

    return rows
end

--- Reads one of a row's fields.
---@param row table? A databinding entry.
---@param name string
---@return any
local function readRowField(row, name)
    local entry = row and row.fields[name]
    return entry and entry.value
end

--- Finds the row with a label.
---@param Mock table The mock.
---@param label string
---@return table? row
local function findRow(Mock, label)
    for _, row in ipairs(getRows(Mock)) do
        if readRowField(row, "dynamic_list_item_raw_text_entry") == label then return row end
    end
end

--- Posts a UI event to the menu's channel, then runs frames.
---@param Mock table The mock.
---@param event string
---@param hash string
---@param row table? The row it is for.
local function post(Mock, event, hash, row)
    Mock.PostUiEvent(CHANNEL, { event = event, hash = hash, datastore = row and row.id or 0 })
    Mock.ticks(3)
end

--- Opens the menu as "other" and waits for Open to return.
---@param Mock table The mock.
---@param options table
---@return boolean ok
---@return string? reason
local function open(Mock, options)
    local results = nil
    Mock.spawn("other", function()
        results = { Mock.resources.other.env.NativeFastTravel.Open(options) }
    end)
    for _ = 1, 400 do
        if results then
            break
        end
        Mock.ticks(1)
    end

    lu.assertNotNil(results, "Open returns")
    Mock.ticks(2)
    return table.unpack(results)
end

--- Checks whether the menu is open, as "other" sees it.
---@param Mock table The mock.
---@return boolean
local function isOpen(Mock)
    return callMenu(Mock, function(api)
        return api.IsOpen()
    end)
end

-- Where Valentine is
local VALENTINE <const> = { x = -175.0, y = 640.5, z = 114.1 }

--- Gets the destinations the tests open the menu with: Valentine, Rhodes
--- disabled with a game text and Camp disabled with its own color and prompt.
---@param Mock table The mock.
---@return table[]
local function getDestinations(Mock)
    local api = Mock.resources.other.env.NativeFastTravel
    return {
        {
            id = "valentine",
            label = api.GetGameText("STATION_VALENTINE"),
            description = "A muddy town",
            price = 6.5,
            region = "new_hanover",
            position = Mock.globals.vector3(VALENTINE.x, VALENTINE.y, VALENTINE.z),
            heading = 90,
            data = { note = "kept" },
        },
        {
            id = "rhodes",
            label = "Rhodes",
            price = 12.25,
            region = "lemoyne",
            disabled = api.GetGameText("NFT_CANT_AFFORD_SHORT"),
        },
        {
            id = "camp",
            label = "Camp",
            disabled = "You do not have a Camp placed.",
            color = "COLOR_YELLOW",
            prompt = api.GetGameText("IB_SELECT"),
        },
    }
end

--- Opens the menu as "other" with the test destinations and a bounty line.
---@param Mock table The mock.
---@return boolean ok
---@return string? reason
local function openSample(Mock)
    return open(Mock, { destinations = getDestinations(Mock), bounty = "Bounty: $25.00" })
end

TestFastTravelOpen = {}

function TestFastTravelOpen:setUp()
    self.mock = startFastTravel()
    self.ok, self.reason = openSample(self.mock)
end

function TestFastTravelOpen:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads a hash field of a row, unsigned.
---@param label string The row's label.
---@param name string The field.
---@return integer
function TestFastTravelOpen:ReadRowHash(label, name)
    return self.mock.u32(readRowField(findRow(self.mock, label), name))
end

--- Gets a name's hash, unsigned.
---@param name string
---@return integer
function TestFastTravelOpen:Hash(name)
    return self.mock.u32(self.mock.joaat(name))
end

function TestFastTravelOpen:test_Open_returns_true_and_launches_app()
    local ok = self.ok

    lu.assertTrue(ok, self.reason)
    lu.assertTrue(self.mock.GetApp(CHANNEL).running)
end

function TestFastTravelOpen:test_Open_fires_open()
    local opens = #self.mock.heard.open

    lu.assertEquals(opens, 1)
end

function TestFastTravelOpen:test_Open_writes_game_header()
    local header = readField(self.mock, "header")

    lu.assertEquals(header, "Fast Travel")
end

function TestFastTravelOpen:test_Open_starts_filter_on_all()
    local subHeader = readField(self.mock, "subHeader")

    lu.assertEquals(subHeader, "CAMP_LOCATION_CATEGORY_ALL")
end

function TestFastTravelOpen:test_Open_writes_bounty_line()
    local bounty = readField(self.mock, "bounty")

    lu.assertEquals(bounty, "Bounty: $25.00")
end

function TestFastTravelOpen:test_Open_shows_every_destination_under_all()
    local rows = getRows(self.mock)

    lu.assertEquals(#rows, 3)
end

function TestFastTravelOpen:test_Open_reads_game_text_label()
    local valentine = findRow(self.mock, "Valentine")

    lu.assertNotNil(valentine)
end

function TestFastTravelOpen:test_Open_writes_price_in_cents_to_both_fields()
    local valentine = findRow(self.mock, "Valentine")

    lu.assertEquals(readRowField(valentine, "dynamic_list_item_extra_int_field_one_value"), 650)
    lu.assertEquals(readRowField(valentine, "dynamic_list_item_extra_int_field_two_value"), 650)
end

function TestFastTravelOpen:test_Open_writes_menu_channel_to_rows()
    local channel = self:ReadRowHash("Valentine", "dynamic_list_item_event_channel_hash")

    lu.assertEquals(channel, self:Hash(CHANNEL))
end

function TestFastTravelOpen:test_Open_writes_travel_prompt_in_white_by_default()
    lu.assertEquals(self:ReadRowHash("Valentine", "dynamic_list_item_prompt_text"), self:Hash("IB_TRAVEL"))
    lu.assertEquals(self:ReadRowHash("Valentine", "dynamic_list_item_main_color"), self:Hash("COLOR_WHITE"))
end

function TestFastTravelOpen:test_Open_writes_destination_own_color_and_prompt()
    lu.assertEquals(self:ReadRowHash("Camp", "dynamic_list_item_main_color"), self:Hash("COLOR_YELLOW"))
    lu.assertEquals(self:ReadRowHash("Camp", "dynamic_list_item_prompt_text"), self:Hash("IB_SELECT"))
end

function TestFastTravelOpen:test_Open_enables_only_destinations_not_disabled()
    local enabled = {}

    for _, label in ipairs({ "Valentine", "Rhodes", "Camp" }) do
        enabled[label] = readRowField(findRow(self.mock, label), "dynamic_list_item_enabled")
    end

    lu.assertEquals(enabled, { Valentine = true, Rhodes = false, Camp = false })
end

function TestFastTravelOpen:test_Open_fills_footer_placeholder_with_first_destination()
    local footer = readField(self.mock, "footer")

    lu.assertEquals(footer, "Travel to Valentine.")
end

function TestFastTravelOpen:test_Open_writes_first_destination_description()
    local description = readField(self.mock, "description")

    lu.assertEquals(description, "A muddy town")
end

TestFastTravelFocus = {}

function TestFastTravelFocus:setUp()
    self.mock = startFastTravel()
    openSample(self.mock)
end

function TestFastTravelFocus:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Focuses the row with a label.
---@param label string
function TestFastTravelFocus:Focus(label)
    post(self.mock, "ITEM_FOCUSED", "FAST_TRAVEL_UI_EVENT_LOCATION", findRow(self.mock, label))
end

--- Moves the region filter right or left.
---@param step integer 1 for right, -1 for left.
---@param hash string? The event's hash; the filter's when nil.
function TestFastTravelFocus:Tab(step, hash)
    post(self.mock, step > 0 and "TAB_PAGE_INCREMENT" or "TAB_PAGE_DECREMENT", hash or "FAST_TRAVEL_UI_EVENT_FILTER")
end

function TestFastTravelFocus:test_focus_fires_focus_with_destination_and_price()
    self:Focus("Rhodes")

    local focus = getLast(self.mock, "focus")
    lu.assertEquals(focus.destination, "rhodes")
    lu.assertEquals(focus.price, 12.25)
end

function TestFastTravelFocus:test_focus_shows_disabled_reason_from_game_text()
    self:Focus("Rhodes")

    lu.assertEquals(readField(self.mock, "footer"), "You can't afford this route")
end

function TestFastTravelFocus:test_focus_clears_description_when_destination_has_none()
    self:Focus("Rhodes")

    lu.assertEquals(readField(self.mock, "description"), "")
end

function TestFastTravelFocus:test_focus_shows_disabled_reason()
    self:Focus("Camp")

    lu.assertEquals(readField(self.mock, "footer"), "You do not have a Camp placed.")
end

function TestFastTravelFocus:test_filter_skips_regions_without_destination()
    -- Ambarino has none, Lemoyne has Rhodes
    self:Tab(1)

    lu.assertEquals(readField(self.mock, "subHeader"), "TITHE_LEMOYNE")
end

function TestFastTravelFocus:test_filter_fires_region()
    self:Tab(1)

    lu.assertEquals(getLast(self.mock, "region").region, "lemoyne")
end

function TestFastTravelFocus:test_filter_shows_only_region_destinations()
    self:Tab(1)

    lu.assertEquals(#getRows(self.mock), 1)
end

function TestFastTravelFocus:test_filter_goes_around_to_all()
    local subHeaders = {}

    for _ = 1, 3 do
        self:Tab(1)
        subHeaders[#subHeaders + 1] = readField(self.mock, "subHeader")
    end

    lu.assertEquals(subHeaders, {
        "TITHE_LEMOYNE",
        "TITHE_NEW_HANOVER",
        "CAMP_LOCATION_CATEGORY_ALL",
    })
end

function TestFastTravelFocus:test_filter_goes_back_when_left()
    self:Tab(-1)

    lu.assertEquals(readField(self.mock, "subHeader"), "TITHE_NEW_HANOVER")
end

function TestFastTravelFocus:test_tab_without_filter_hash_does_nothing()
    self:Tab(-1)

    self:Tab(-1, "FAST_TRAVEL_UI_EVENT_LOCATION")

    lu.assertEquals(readField(self.mock, "subHeader"), "TITHE_NEW_HANOVER")
end

function TestFastTravelFocus:test_filter_shows_other_all_when_camp_all_has_no_text()
    self:Tab(-1)
    self.mock.globals.AddTextEntry("CAMP_LOCATION_CATEGORY_ALL", "")
    self.mock.globals.AddTextEntry("FILTER_ALL", "All")

    self:Tab(1)

    lu.assertEquals(readField(self.mock, "subHeader"), "All")
end

TestFastTravelUpdate = {}

function TestFastTravelUpdate:setUp()
    self.mock = startFastTravel()
    openSample(self.mock)
    local destinations = getDestinations(self.mock)
    destinations[2].disabled = false
    callMenu(self.mock, function(api)
        api.Update({ destinations = destinations, bounty = false })
    end)
    self.mock.ticks(1)
end

function TestFastTravelUpdate:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as "other", with Rhodes's handle, then runs a frame.
---@param body function Gets the handle.
---@return any ... What body returns.
function TestFastTravelUpdate:CallRhodes(body)
    local results = table.pack(callMenu(self.mock, function(api)
        return body(api.GetDestination("rhodes"))
    end))
    self.mock.ticks(1)
    return table.unpack(results, 1, results.n)
end

--- Reads one of Rhodes's row fields.
---@param name string
---@return any
function TestFastTravelUpdate:ReadRhodes(name)
    return readRowField(findRow(self.mock, "Rhodes"), name)
end

function TestFastTravelUpdate:test_Update_clears_bounty_when_false()
    local bounty = readField(self.mock, "bounty")

    lu.assertEquals(bounty, "")
end

function TestFastTravelUpdate:test_Update_enables_destination_in_new_list()
    local enabled = self:ReadRhodes("dynamic_list_item_enabled")

    lu.assertTrue(enabled)
end

function TestFastTravelUpdate:test_SetHeader_sets_header_GetHeader_reads()
    callMenu(self.mock, function(api)
        api.SetHeader("Stagecoach")
    end)
    self.mock.ticks(1)

    local header = callMenu(self.mock, function(api)
        return api.GetHeader()
    end)

    lu.assertEquals(header, "Stagecoach")
end

function TestFastTravelUpdate:test_GetDestination_returns_handle()
    local rhodes = self:CallRhodes(function(handle)
        return handle ~= nil
    end)

    lu.assertTrue(rhodes)
end

function TestFastTravelUpdate:test_SetLabel_rewrites_destination_row()
    self:CallRhodes(function(handle)
        handle:SetLabel("Rhodes Station")
    end)

    lu.assertNotNil(findRow(self.mock, "Rhodes Station"))
end

function TestFastTravelUpdate:test_Set_and_GetLabel_round_trip()
    self:CallRhodes(function(handle)
        handle:SetLabel("Rhodes Station")
    end)

    local label = self:CallRhodes(function(handle)
        handle:Set({ label = "Rhodes" })
        return handle:GetLabel()
    end)

    lu.assertEquals(label, "Rhodes")
end

function TestFastTravelUpdate:test_Set_writes_dollars_and_cents_to_price_fields()
    self:CallRhodes(function(handle)
        handle:Set({ dollars = 7, cents = 25 })
    end)

    lu.assertEquals(self:ReadRhodes("dynamic_list_item_extra_int_field_one_value"), 700)
    lu.assertEquals(self:ReadRhodes("dynamic_list_item_extra_int_field_two_value"), 25)
end

function TestFastTravelUpdate:test_Set_hides_row_contents_when_visible_is_false()
    self:CallRhodes(function(handle)
        handle:Set({ visible = false })
    end)

    lu.assertFalse(self:ReadRhodes("dynamic_list_item_visible"))
end

function TestFastTravelUpdate:test_Set_gives_both_fields_back_to_price_when_nil()
    self:CallRhodes(function(handle)
        handle:Set({ dollars = 7, cents = 25, visible = false })
    end)

    self:CallRhodes(function(handle)
        handle:Set("visible", true)
        handle:Set("dollars", nil)
        handle:Set("cents", nil)
    end)

    lu.assertEquals(self:ReadRhodes("dynamic_list_item_extra_int_field_one_value"), self:ReadRhodes("dynamic_list_item_extra_int_field_two_value"))
end

TestFastTravelSelect = {}

function TestFastTravelSelect:setUp()
    self.mock = startFastTravel()
    openSample(self.mock)
end

function TestFastTravelSelect:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Picks the row with a label.
---@param label string
function TestFastTravelSelect:Pick(label)
    post(self.mock, "ITEM_SELECTED", "FAST_TRAVEL_UI_EVENT_LOCATION", findRow(self.mock, label))
end

--- Adds a before handler as "other" that refuses Rhodes with a reason.
---@return function off Removes the handler.
function TestFastTravelSelect:RefuseRhodes()
    return callMenu(self.mock, function(api)
        return api.AddEventHandler("select", function(event)
            if event.destination == "rhodes" then
                event:Cancel("The line is closed.")
            end
        end, { phase = "before" })
    end)
end

function TestFastTravelSelect:test_keeps_menu_open_when_pick_is_refused()
    self:RefuseRhodes()
    -- Rhodes enabled, so only the handler refuses it
    callMenu(self.mock, function(api)
        api.GetDestination("rhodes"):SetDisabled(false)
    end)

    self:Pick("Rhodes")

    lu.assertTrue(isOpen(self.mock))
end

function TestFastTravelSelect:test_shows_refusal_reason_in_footer_without_color_code()
    self:RefuseRhodes()
    callMenu(self.mock, function(api)
        api.GetDestination("rhodes"):SetDisabled(false)
    end)

    self:Pick("Rhodes")

    lu.assertEquals(readField(self.mock, "footer"), "The line is closed.")
    lu.assertEquals(#self.mock.heard.select, 0)
end

function TestFastTravelSelect:test_pick_closes_menu_when_refusing_handler_is_removed()
    local off = self:RefuseRhodes()
    callMenu(self.mock, function(api)
        api.GetDestination("rhodes"):SetDisabled(false)
    end)

    self.mock.run("other", off)
    self:Pick("Rhodes")

    lu.assertFalse(isOpen(self.mock))
end

function TestFastTravelSelect:test_keeps_menu_open_when_destination_is_disabled()
    self:Pick("Camp")

    lu.assertTrue(isOpen(self.mock))
end

function TestFastTravelSelect:test_pick_closes_menu_and_app()
    self:Pick("Valentine")

    lu.assertFalse(isOpen(self.mock))
    lu.assertFalse(self.mock.GetApp(CHANNEL).running)
end

function TestFastTravelSelect:test_pick_fires_select_with_destination_data()
    self:Pick("Valentine")

    local select = getLast(self.mock, "select")
    lu.assertEquals(select.destination, "valentine")
    lu.assertEquals(select.data.note, "kept")
end

function TestFastTravelSelect:test_pick_fires_close_as_select()
    self:Pick("Valentine")

    lu.assertEquals(getLast(self.mock, "close").reason, "select")
end

function TestFastTravelSelect:test_pick_moves_nobody()
    self:Pick("Valentine")

    self.mock.ticks(40)

    lu.assertEquals(#self.mock.moves, 0)
end

TestFastTravelClose = {}

function TestFastTravelClose:setUp()
    self.mock = startFastTravel()
end

function TestFastTravelClose:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestFastTravelClose:test_Open_refuses_when_no_destination()
    local ok, reason = open(self.mock, { destinations = {} })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "empty")
end

function TestFastTravelClose:test_Open_leaves_out_destination_without_id()
    local ok, reason = open(self.mock, { destinations = { { label = "No id" } } })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "empty")
end

function TestFastTravelClose:test_Open_writes_no_sub_header_without_filter()
    local ok = open(self.mock, { destinations = getDestinations(self.mock), regions = false })

    lu.assertTrue(ok)
    lu.assertEquals(readField(self.mock, "subHeader"), "")
end

function TestFastTravelClose:test_Open_refuses_when_menu_is_open()
    openSample(self.mock)

    local ok, reason = openSample(self.mock)

    lu.assertFalse(ok)
    lu.assertEquals(reason, "open")
end

function TestFastTravelClose:test_back_closes_menu_as_back()
    openSample(self.mock)

    post(self.mock, "ITEM_SELECTED", "FAST_TRAVEL_UI_EVENT_EXIT")

    lu.assertFalse(isOpen(self.mock))
    lu.assertEquals(getLast(self.mock, "close").reason, "back")
end

function TestFastTravelClose:test_dying_closes_menu_as_interrupt()
    openSample(self.mock)

    self.mock.ped.dead = true
    self.mock.ticks(50)

    lu.assertFalse(isOpen(self.mock))
    lu.assertEquals(getLast(self.mock, "close").reason, "interrupt")
end

function TestFastTravelClose:test_Open_refuses_when_dead()
    self.mock.ped.dead = true

    local ok, reason = openSample(self.mock)

    lu.assertFalse(ok)
    lu.assertEquals(reason, "dead")
end

function TestFastTravelClose:test_Close_closes_menu()
    openSample(self.mock)

    callMenu(self.mock, function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    lu.assertFalse(isOpen(self.mock))
end

function TestFastTravelClose:test_native_fasttravel_state_runs()
    openSample(self.mock)

    Fixture.RunCommand(self.mock, "native_fasttravel", { "state" })

    lu.assertTrue(isOpen(self.mock))
end

function TestFastTravelClose:test_closes_menu_when_owner_stops()
    openSample(self.mock)
    -- A watcher that outlives "other"
    self.mock.start("watcher", {
        "resources/native-lib/client/init.lua",
        "resources/native-fasttravel/client/api.lua",
    })

    self.mock.stop("other")
    self.mock.ticks(3)

    lu.assertFalse(Fixture.CallApi(self.mock, "watcher", "NativeFastTravel", function(api)
        return api.IsOpen()
    end))
end

function TestFastTravelClose:test_Open_does_not_act_on_travel_event_queued_before()
    self.mock.PostUiEvent(CHANNEL, {
        event = "ITEM_SELECTED",
        hash = "FAST_TRAVEL_UI_EVENT_LOCATION",
        datastore = 1,
    })

    openSample(self.mock)
    self.mock.ticks(3)

    lu.assertTrue(isOpen(self.mock))
    lu.assertEquals(#self.mock.heard.select, 0)
end

function TestFastTravelClose:test_Open_does_not_act_on_travel_event_of_app_closed_from_outside()
    openSample(self.mock)
    local row = findRow(self.mock, "Valentine")
    -- Another app takes the screen; the menu app posts a pick and is closed from
    -- outside
    self.mock.GetApp(CHANNEL).running = false
    self.mock.ticks(3)
    self.mock.PostUiEvent(CHANNEL, {
        event = "ITEM_SELECTED",
        hash = "FAST_TRAVEL_UI_EVENT_LOCATION",
        datastore = row.id,
    })

    openSample(self.mock)
    self.mock.ticks(3)

    lu.assertTrue(isOpen(self.mock))
    lu.assertEquals(#self.mock.heard.select, 0)
end

function TestFastTravelClose:test_stays_open_under_another_app_and_runs_again()
    openSample(self.mock)
    local state = self.mock.GetApp(CHANNEL)
    state.running = false
    state.takenOver = true
    self.mock.ticks(200)

    lu.assertTrue(isOpen(self.mock))

    state.takenOver = nil
    state.running = true
    self.mock.ticks(10)

    lu.assertTrue(state.running)
    lu.assertTrue(isOpen(self.mock))
end

function TestFastTravelClose:test_removes_datastore_when_core_stops()
    openSample(self.mock)

    self.mock.stop("native-fasttravel")

    lu.assertNil(self.mock.get("FastTravel"))
end

os.exit(lu.LuaUnit.run())
