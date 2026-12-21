-- Integration tests for example-location's /location command and the rules it
-- runs, against the mock with native-location: the region volumes, the names
-- (forced, landmark, town, region, water, district, state), the line under
-- them (time and temperature in every unit, the kind of water, the law
-- warnings) and the reveal, arrival and district triggers

local lu = require("luaunit")
local Fixture = require("support.fixture")

local EXAMPLE <const> = "resources/[examples]/example-location"

-- The state the feed gives a message it no longer shows, and the location
-- bar's HUD visibility slot
local MESSAGE_ENDED <const> = 6
local LOCATION_SLOT <const> = 6

-- Places the tests stand in
local VALENTINE <const> = { -277.84, 774.103, 125.054 }
local HEARTLANDS_OUT_OF_TOWN <const> = { -304.6968, 544.2748, 127.02 }
local MOUNT_HAGEN <const> = { -1616.769, 1260.714, 205.33 }
local PRONGHORN_RANCH <const> = { -2561.0, 427.0, 148.0 }
local NOWHERE <const> = { 5000.0, 5000.0, 0.0 }

--- Fakes the game's location feed for a mock: each message it posts and the
--- messages taken off.
---@param Mock table The mock.
---@param game table The fake game's state.
local function fakeFeed(Mock, game)
    local globals = Mock.globals
    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash == 0xD05590C1AB38F068 then -- _UI_FEED_POST_LOCATION_SHARD
            local data, display = ...
            local displayView = Mock.DataView.Wrap(display)
            local id = #game.posts + 1
            game.posts[id] = {
                id = id,
                durationMs = Mock.DataView.Wrap(data):GetInt64(0),
                location = Mock.varText[displayView:GetInt64(8)],
                text = Mock.varText[displayView:GetInt64(16)],
            }
            game.states[id] = 0
            return id
        elseif nativeHash == 0x5BA7A68A346A5A91 then -- _GET_WATER_MAP_ZONE_AT_COORDS
            return game.water
        elseif nativeHash == 0x7EC0D68233E391AC then -- _GET_HUD_VISIBILITY_SLOT_STATE
            return select(1, ...) == LOCATION_SLOT and game.slotState or 0
        end

        return invoke(nativeHash, ...)
    end

    globals.UiFeedGetMessageState = function(id)
        return game.states[id] or MESSAGE_ENDED
    end

    globals.UiFeedClearHelpTextFeed = function(id)
        game.states[id] = MESSAGE_ENDED
    end
end

--- Checks whether a point lies in a fake volume's shapes, as 1 or 0. Shapes are
--- tested flat, without their rotation, enough for points well inside them.
---@param volume table The volume's shapes.
---@return integer
local function isPointIn(volume, x, y, z)
    for _, shape in ipairs(volume.shapes) do
        local dx = (x - shape.x) / (shape.scaleX / 2)
        local dy = (y - shape.y) / (shape.scaleY / 2)
        local inHeight = math.abs(z - shape.z) <= shape.scaleZ / 2
        if shape.shape == "cylinder" and inHeight and dx * dx + dy * dy <= 1 then return 1 end
        if shape.shape == "box" and inHeight and math.abs(dx) <= 1 and math.abs(dy) <= 1 then
            return 1
        end
    end

    return 0
end

--- Fakes the game's volumes for a mock: cylinders, boxes and aggregates of
--- them; the natives return 1 or 0, as they do in game.
---@param Mock table The mock.
---@param game table The fake game's state.
local function fakeVolumes(Mock, game)
    --- Adds a shape to a volume, made when volume is nil.
    ---@return integer volume
    local function addShape(volume, shape, x, y, z, scaleX, scaleY, scaleZ)
        if not volume then
            game.volumes[#game.volumes + 1] = { shapes = {}, alive = true }
            volume = #game.volumes
        end

        local shapes = game.volumes[volume].shapes
        shapes[#shapes + 1] = {
            shape = shape,
            x = x,
            y = y,
            z = z,
            scaleX = scaleX,
            scaleY = scaleY,
            scaleZ = scaleZ,
        }
        return volume
    end

    local natives = {
        [0x0522D4774B82E3E6] = function(x, y, z, _, _, _, scaleX, scaleY, scaleZ) -- CREATE_VOLUME_CYLINDER
            return addShape(nil, "cylinder", x, y, z, scaleX, scaleY, scaleZ)
        end,
        [0xDF85637F22706891] = function(x, y, z, _, _, _, scaleX, scaleY, scaleZ) -- CREATE_VOLUME_BOX
            return addShape(nil, "box", x, y, z, scaleX, scaleY, scaleZ)
        end,
        [0x59F6F5C1D129F106] = function() -- CREATE_VOLUME_AGGREGATE
            game.volumes[#game.volumes + 1] = { shapes = {}, alive = true }
            return #game.volumes
        end,
        [0x92A78D0BEDB332A3] = function(volume) -- DOES_VOLUME_EXIST
            return game.volumes[volume] and game.volumes[volume].alive and 1 or 0
        end,
        [0xF256A75210C5C0EB] = function(volume, x, y, z) -- IS_POINT_IN_VOLUME
            return isPointIn(game.volumes[volume], x, y, z)
        end,
    }

    local globals = Mock.globals
    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local native = natives[nativeHash]
        if native then return native(...) end
        return invoke(nativeHash, ...)
    end

    globals.AddCylinderVolumeToVolumeAggregate = function(volume, x, y, z, _, _, _, scaleX, scaleY, scaleZ)
        addShape(volume, "cylinder", x, y, z, scaleX, scaleY, scaleZ)
    end

    globals.AddBoxVolumeToVolumeAggregate = function(volume, x, y, z, _, _, _, scaleX, scaleY, scaleZ)
        addShape(volume, "box", x, y, z, scaleX, scaleY, scaleZ)
    end

    globals.DeleteVolume = function(volume)
        game.volumes[volume].alive = false
    end
end

--- Fakes where the player stands and what the game says of it: map zones, the
--- clock, the temperature, the weapon, the wanted threshold and the screen.
---@param Mock table The mock.
---@param game table The fake game's state.
local function fakeWorld(Mock, game)
    local globals = Mock.globals
    globals.GetEntityCoords = function()
        return globals.vector3(game.coords[1], game.coords[2], game.coords[3])
    end

    globals.GetMapZoneAtCoords = function(_, _, _, zoneType)
        return zoneType == 10 and game.district or 0
    end

    globals.GetClockHours = function()
        return game.hours
    end

    globals.GetClockMinutes = function()
        return 5
    end

    globals.GetTemperatureAtCoords = function()
        return 21.4
    end

    globals.GetCurrentPedWeapon = function()
        return true, game.weapon
    end

    globals.GetWantedLevelThreshold = function()
        return 5000
    end

    globals.IsPauseMenuActive = function()
        return false
    end

    globals.IsScreenFadingIn = function()
        return false
    end

    globals.IsScreenFadedOut = function()
        return game.fadedOut
    end
end

--- Starts native-lib, native-location and example-location on a fake game.
---@return table Mock
---@return table game The fake game's state; tests change it.
local function startExample()
    local Mock = Fixture.NewMock()
    local game = {
        posts = {},
        states = {},
        volumes = {},
        coords = NOWHERE,
        district = 0,
        water = 0,
        slotState = 0,
        hours = 8,
        weapon = 0,
        fadedOut = false,
    }
    fakeFeed(Mock, game)
    fakeVolumes(Mock, game)
    fakeWorld(Mock, game)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, "resources/native-location")
    Fixture.StartResource(Mock, EXAMPLE)
    Mock.ticks(2)
    return Mock, game
end

--- Counts the volumes that exist.
---@param game table The fake game's state.
---@return integer
local function countAlive(game)
    local alive = 0
    for _, volume in ipairs(game.volumes) do
        alive = alive + (volume.alive and 1 or 0)
    end

    return alive
end

--- Sets up a fresh example for each test of a class, with its helpers.
---@param class table The test class.
local function useExample(class)
    function class:setUp()
        self.mock, self.game = startExample()
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Runs /location with arguments, then a frame.
    ---@param ... string Its arguments.
    function class:RunLocation(...)
        Fixture.RunCommand(self.mock, "location", { ... }, 1)
    end

    --- Gets the last message posted.
    ---@return table post
    function class:LastPost()
        return self.game.posts[#self.game.posts]
    end

    --- Moves the player to a place, in a district.
    ---@param place table { x, y, z }.
    ---@param district string? The district's map zone; none when nil.
    function class:MoveTo(place, district)
        self.game.coords = place
        self.game.district = district and self.mock.joaat(district) or 0
    end

    --- Ends every message, as the feed does once it showed them.
    function class:EndMessages()
        for id in pairs(self.game.states) do
            self.game.states[id] = MESSAGE_ENDED
        end
    end

    --- Runs frames across the example's check interval.
    function class:RunCheck()
        self.mock.clockMs = self.mock.clockMs + 300
        self.mock.ticks(2)
    end
end

TestLocationVolumes = {}
useExample(TestLocationVolumes)

--- Gets the example's place data, the data tables its rules read.
---@return table ExampleLocation
function TestLocationVolumes:GetExample()
    return self.mock.resources["example-location"].env.ExampleLocation
end

function TestLocationVolumes:test_every_region_has_area()
    local count = 0
    for _, region in pairs(self:GetExample().Regions) do
        count = count + (region.area and 1 or 0)
    end

    lu.assertEquals(count, 140)
end

function TestLocationVolumes:test_makes_volume_for_each_area_and_town()
    local expected = 0
    for _, region in pairs(self:GetExample().Regions) do
        expected = expected + (region.area and 1 or 0) + (region.town and 1 or 0)
    end

    local alive = countAlive(self.game)

    lu.assertEquals(alive, expected)
end

function TestLocationVolumes:test_region_order_holds_every_region()
    local example = self:GetExample()

    local missing = {}
    for _, id in ipairs(example.Places.REGION_ORDER) do
        if not example.Regions[id] then
            missing[#missing + 1] = id
        end
    end

    lu.assertEquals(#example.Places.REGION_ORDER, 140)
    lu.assertEquals(missing, {})
end

function TestLocationVolumes:test_every_named_region_exists()
    local example = self:GetExample()

    local missing = {}
    for id in pairs(example.Places.REGION_NAMES) do
        if not example.Regions[id] then
            missing[#missing + 1] = id
        end
    end

    lu.assertEquals(missing, {})
end

function TestLocationVolumes:test_deletes_volumes_when_stopped()
    self.mock.stop("example-location")

    lu.assertEquals(countAlive(self.game), 0)
end

function TestLocationVolumes:test_stops_without_error_when_volumes_never_loaded()
    self:GetExample().Volumes = nil

    self.mock.stop("example-location")

    Fixture.AssertNoErrors(self.mock)
end

TestLocationNames = {}
useExample(TestLocationNames)

function TestLocationNames:test_names_town_in_its_built_up_part()
    self:MoveTo(VALENTINE, "HEARTLANDS")

    self:RunLocation()

    lu.assertEquals(self:LastPost().location, "TOWN_VALENTINE")
end

function TestLocationNames:test_shows_time_and_fahrenheit_by_default()
    self:MoveTo(VALENTINE, "HEARTLANDS")

    self:RunLocation()

    lu.assertEquals(self:LastPost().text, "8:05 AM | 71 °F")
end

function TestLocationNames:test_shows_bar_for_game_4_seconds()
    self:MoveTo(VALENTINE, "HEARTLANDS")

    self:RunLocation()

    lu.assertEquals(self:LastPost().durationMs, 4000)
end

function TestLocationNames:test_shows_24_hour_clock_and_celsius_when_units_are_metric()
    self:MoveTo(VALENTINE, "HEARTLANDS")
    self.mock.metric.temperature = true
    self.mock.metric.clock = true
    self.game.hours = 0

    self:RunLocation()

    lu.assertEquals(self:LastPost().text, "00:05 | 21 °C")
end

function TestLocationNames:test_shows_midnight_as_12_AM()
    self:MoveTo(VALENTINE, "HEARTLANDS")
    self.mock.metric.temperature = true
    self.game.hours = 0

    self:RunLocation()

    lu.assertEquals(self:LastPost().text, "12:05 AM | 21 °C")
end

function TestLocationNames:test_shows_afternoon_as_PM()
    self:MoveTo(VALENTINE, "HEARTLANDS")
    self.mock.metric.temperature = true
    self.game.hours = 15

    self:RunLocation()

    lu.assertEquals(self:LastPost().text, "3:05 PM | 21 °C")
end

function TestLocationNames:test_names_district_out_of_town_built_up_part()
    self:MoveTo(HEARTLANDS_OUT_OF_TOWN, "HEARTLANDS")

    self:RunLocation()

    lu.assertEquals(self:LastPost().location, "DISTRICT_HEARTLANDS")
end

function TestLocationNames:test_names_landmark_first()
    self:MoveTo(MOUNT_HAGEN)

    self:RunLocation()

    lu.assertEquals(self:LastPost().location, "LANDMARK_MOUNT_HAGEN")
end

function TestLocationNames:test_names_water_by_district_when_nothing_else_does()
    self:MoveTo(NOWHERE, "ROANOKE")
    self.game.water = self.mock.joaat("WATER_KAMASSA_RIVER")

    self:RunLocation()

    lu.assertEquals(self:LastPost().location, "WATER_KAMASSA_RIVER")
    lu.assertStrContains(self:LastPost().text, "°F")
end

function TestLocationNames:test_names_river_by_district_while_fishing()
    self:MoveTo(NOWHERE, "BLUEWATERMARSH")
    self.game.water = self.mock.joaat("WATER_KAMASSA_RIVER")
    self.game.weapon = self.mock.joaat("WEAPON_FISHINGROD")

    self:RunLocation()

    lu.assertEquals(self:LastPost().location, "WATER_KAMASSA_RIVER_BLUEWATER_MARSH")
end

function TestLocationNames:test_shows_kind_of_water_while_fishing()
    self:MoveTo(NOWHERE, "BLUEWATERMARSH")
    self.game.water = self.mock.joaat("WATER_KAMASSA_RIVER")
    self.game.weapon = self.mock.joaat("WEAPON_FISHINGROD")

    self:RunLocation()

    lu.assertEquals(self:LastPost().text, "River")
end

function TestLocationNames:test_names_district_while_fishing_away_from_water()
    self:MoveTo(NOWHERE, "BLUEWATERMARSH")
    self.game.weapon = self.mock.joaat("WEAPON_FISHINGROD")

    self:RunLocation()

    lu.assertEquals(self:LastPost().location, "DISTRICT_BLUEWATER_MARSH")
end

function TestLocationNames:test_shows_game_fallback_when_nothing_names_place()
    self:MoveTo(NOWHERE)

    self:RunLocation()

    lu.assertEquals(self:LastPost().location, "DISTRICT_GRIZZLIES")
end

function TestLocationNames:test_name_forces_name_first()
    self:MoveTo(NOWHERE, "HEARTLANDS")

    self:RunLocation("name", "TOWN_BLACKWATER")

    lu.assertEquals(self:LastPost().location, "TOWN_BLACKWATER")
end

function TestLocationNames:test_name_off_gives_place_its_own_name()
    self:MoveTo(NOWHERE, "HEARTLANDS")
    self:RunLocation("name", "TOWN_BLACKWATER")

    self:RunLocation("name", "off")

    lu.assertEquals(self:LastPost().location, "DISTRICT_HEARTLANDS")
end

function TestLocationNames:test_hides_epilogue_name_by_default()
    self:MoveTo(PRONGHORN_RANCH, "BIGVALLEY")

    self:RunLocation()

    lu.assertEquals(self:LastPost().location, "DISTRICT_BIG_VALLEY")
end

function TestLocationNames:test_shows_epilogue_name_when_config_says_so()
    self:MoveTo(PRONGHORN_RANCH, "BIGVALLEY")
    -- config.lua's setting, in the example's environment as config.lua sets it
    self.mock.resources["example-location"].env.ExampleLocation.Config.showEpilogueNames = true

    self:RunLocation()

    lu.assertEquals(self:LastPost().location, "SETTLEMENT_PRONGHORN_RANCH")
end

TestLocationLaw = {}
useExample(TestLocationLaw)

function TestLocationLaw:test_bounty_warns_under_name()
    self:MoveTo(VALENTINE, "HEARTLANDS")

    self:RunLocation("bounty", "12.5")

    lu.assertEquals(self:LastPost().text, "~COLOR_RED~BOUNTY: $12.50~s~")
end

function TestLocationLaw:test_shows_bar_again_with_time_after_warning()
    self:MoveTo(VALENTINE, "HEARTLANDS")
    self:RunLocation("bounty", "12.5")

    self:EndMessages()
    self.mock.ticks(2)

    lu.assertStrContains(self:LastPost().text, "°F")
end

function TestLocationLaw:test_wanted_on_warns_dead_or_alive()
    self:MoveTo(VALENTINE, "HEARTLANDS")

    self:RunLocation("wanted", "on")

    lu.assertEquals(self:LastPost().text, "~COLOR_RED~Wanted Dead or Alive~s~")
end

function TestLocationLaw:test_restricted_on_warns_restricted_area()
    self:MoveTo(VALENTINE, "HEARTLANDS")

    self:RunLocation("restricted", "on")

    lu.assertEquals(self:LastPost().text, "~COLOR_RED~Restricted Area~s~")
end

function TestLocationLaw:test_restricted_off_warns_no_more()
    self:MoveTo(VALENTINE, "HEARTLANDS")
    self:RunLocation("restricted", "on")
    self:EndMessages()
    self.mock.ticks(2)

    self:RunLocation("restricted", "off")

    lu.assertStrContains(self:LastPost().text, "°F")
end

TestLocationReveal = {}
useExample(TestLocationReveal)

function TestLocationReveal:test_shows_bar_once_when_hud_is_revealed()
    local posts = #self.game.posts

    self.game.slotState = 1
    self.mock.ticks(4)

    lu.assertEquals(#self.game.posts, posts + 1)
end

function TestLocationReveal:test_takes_bar_off_when_hud_hides_again()
    self.game.slotState = 1
    self.mock.ticks(1)

    self.game.slotState = 2
    self.mock.ticks(1)

    lu.assertEquals(self.game.states[self:LastPost().id], MESSAGE_ENDED)
end

TestLocationArrival = {}
useExample(TestLocationArrival)

function TestLocationArrival:setUp()
    self.mock, self.game = startExample()
    self:MoveTo(NOWHERE)
    self:RunCheck()
    self.posts = #self.game.posts
end

function TestLocationArrival:test_shows_bar_naming_town_when_player_arrives()
    self:MoveTo(VALENTINE)

    self:RunCheck()

    lu.assertEquals(#self.game.posts, self.posts + 1)
    lu.assertEquals(self:LastPost().location, "TOWN_VALENTINE")
end

function TestLocationArrival:test_shows_bar_once_per_visit()
    self:MoveTo(VALENTINE)
    self:RunCheck()
    self:EndMessages()

    self:RunCheck()

    lu.assertEquals(#self.game.posts, self.posts + 1)
end

function TestLocationArrival:test_shows_bar_again_when_player_comes_back()
    self:MoveTo(VALENTINE)
    self:RunCheck()
    self:EndMessages()
    self:MoveTo(NOWHERE)
    self:RunCheck()

    self:MoveTo(VALENTINE)
    self:RunCheck()

    lu.assertEquals(#self.game.posts, self.posts + 2)
end

function TestLocationArrival:test_shows_nothing_while_screen_is_faded_out()
    self.game.fadedOut = true

    self:MoveTo(VALENTINE)
    self:RunCheck()

    lu.assertEquals(#self.game.posts, self.posts)
end

function TestLocationArrival:test_shows_arrival_once_screen_is_back()
    self.game.fadedOut = true
    self:MoveTo(VALENTINE)
    self:RunCheck()

    self.game.fadedOut = false
    self:RunCheck()

    lu.assertEquals(#self.game.posts, self.posts + 1)
end

TestLocationDistricts = {}
useExample(TestLocationDistricts)

function TestLocationDistricts:setUp()
    self.mock, self.game = startExample()
    self:MoveTo(NOWHERE, "HEARTLANDS")
    self:RunCheck()
end

--- Runs a /location command, then lets the bar it showed end.
---@param ... string Its arguments.
function TestLocationDistricts:RunAndEnd(...)
    self:RunLocation(...)
    self:EndMessages()
    self.mock.ticks(2)
    self:EndMessages()
    self.mock.ticks(1)
end

function TestLocationDistricts:test_warns_naming_state_when_wanted_player_crosses_into_it()
    self:RunAndEnd("bounty", "80")
    local posts = #self.game.posts

    self.game.district = self.mock.joaat("BIGVALLEY")
    self:RunCheck()

    lu.assertEquals(#self.game.posts, posts + 1)
    lu.assertEquals(self:LastPost().location, "STATE_WEST_ELIZABETH")
    lu.assertEquals(self:LastPost().text, "~COLOR_RED~BOUNTY: $80.00~s~")
end

function TestLocationDistricts:test_shows_nothing_for_district_in_same_state()
    local posts = #self.game.posts

    self.game.district = self.mock.joaat("GREATPLAINS")
    self:RunCheck()

    lu.assertEquals(#self.game.posts, posts)
end

function TestLocationDistricts:test_names_restricted_district_when_player_crosses_into_it()
    self.game.district = self.mock.joaat("TALLTREES")
    self:RunAndEnd("restricted", "on")
    self.game.district = self.mock.joaat("GREATPLAINS")
    self:RunCheck()
    local posts = #self.game.posts

    self.game.district = self.mock.joaat("TALLTREES")
    self:RunCheck()

    lu.assertEquals(#self.game.posts, posts + 1)
    lu.assertEquals(self:LastPost().location, "DISTRICT_TALL_TREES")
end

os.exit(lu.LuaUnit.run())
