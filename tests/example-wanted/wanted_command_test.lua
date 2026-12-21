-- Integration tests for example-wanted's /wanted command, run against the mock
-- with native-wanted: the witness, the report, the law spotting and searching,
-- the cooldown, the bounty hunter warning, custom text and the whole show

local lu = require("luaunit")
local Fixture = require("support.fixture")

-- The containers of messages 1 to 3, under wanted
local MESSAGES <const> = { "firstMessage", "secondMessage", "thirdMessage" }

TestWantedCommand = {}

function TestWantedCommand:setUp()
    self.mock = Fixture.NewMock()
    local Mock = self.mock
    Mock.globals.AddTextEntry("LAW_UI_WANTED_M", "WANTED")
    Mock.globals.AddTextEntry("LAW_UI_WANTED_F", "WANTED")
    Mock.globals.AddTextEntry("LAW_UI_HUNTED", "HUNTED")
    Mock.globals.AddTextEntry("LAW_UI_BOUNTY_HUNTERS", "Bounty Hunters")

    -- The frontend sounds played, as "soundset/name"
    self.sounds = {}
    local sounds = self.sounds
    Mock.globals.PlaySoundFrontend = function(name, soundset)
        sounds[#sounds + 1] = soundset .. "/" .. name
    end

    -- How often the third message's flash turned on, which plays the HUD's
    -- Wanted_Spotted sound
    self.flashes = 0
    self.flashing = false

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, "resources/native-wanted")
    Fixture.StartResource(Mock, "resources/[examples]/example-wanted")
    Mock.ticks(2)
end

function TestWantedCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Counts the third message's flash when it has just turned on.
function TestWantedCommand:WatchFlash()
    local flashing = self:ReadField(3, "showWarningAnimation") == true
    if flashing and not self.flashing then
        self.flashes = self.flashes + 1
    end

    self.flashing = flashing
end

--- Runs /wanted with arguments, then a frame, watching the flash.
---@param ... string Its arguments.
function TestWantedCommand:RunWanted(...)
    Fixture.RunCommand(self.mock, "wanted", { ... }, 0)
    self:WatchFlash()
    self:RunFor(16)
end

--- Runs the frames of a time, watching the flash.
---@param durationMs integer
function TestWantedCommand:RunFor(durationMs)
    for _ = 1, math.ceil(durationMs / 16) do
        self.mock.ticks(1)
        self:WatchFlash()
    end
end

--- Reads one of a message's fields.
---@param index integer 1 to 3.
---@param name string The field.
---@return any
function TestWantedCommand:ReadField(index, name)
    return self.mock.get(("wanted.%s.%s"):format(MESSAGES[index], name))
end

--- Counts the Wanted_Spotted sounds: the example's own and the flashes'.
---@return integer
function TestWantedCommand:CountSpotted()
    local count = self.flashes
    for _, sound in ipairs(self.sounds) do
        if sound:find("/Wanted_Spotted$") then
            count = count + 1
        end
    end

    return count
end

function TestWantedCommand:test_witness_shows_first_message_titled_witness()
    self:RunWanted("witness", "theft")

    lu.assertTrue(self:ReadField(1, "showMessage"))
    lu.assertEquals(self:ReadField(1, "upperText"), "WITNESS")
end

function TestWantedCommand:test_witness_colors_title_dark_red()
    self:RunWanted("witness", "theft")

    lu.assertEquals(self:ReadField(1, "upperTextStyle"), 2)
end

function TestWantedCommand:test_witness_shows_investigating_over_crime_on_first_line()
    self:RunWanted("witness", "theft")

    lu.assertEquals(self:ReadField(1, "lowerRawText0"), "Investigating")
    lu.assertEquals(self:ReadField(1, "lowerRawText1"), "Theft")
    lu.assertEquals(self:ReadField(1, "switchLowerTextToIndex"), 0)
end

function TestWantedCommand:test_witness_plays_game_witness_sound()
    self:RunWanted("witness", "theft")

    lu.assertEquals(self.sounds[#self.sounds], "HUD_Wanted_Sounds/Witness")
end

function TestWantedCommand:test_witness_scrolls_to_crime()
    self:RunWanted("witness", "theft")

    self:RunFor(2100)

    lu.assertEquals(self:ReadField(1, "switchLowerTextToIndex"), 1)
end

function TestWantedCommand:test_reported_swaps_first_message_for_second()
    self:RunWanted("witness", "theft")

    self:RunWanted("reported")

    lu.assertFalse(self:ReadField(1, "showMessage"))
    lu.assertTrue(self:ReadField(2, "showMessage"))
end

function TestWantedCommand:test_reported_pulses_over_crime_reported()
    self:RunWanted("reported")

    lu.assertEquals(self:ReadField(2, "lowerRawText0"), "Crime Reported")
    lu.assertTrue(self:ReadField(2, "showUnknownPulse"))
end

function TestWantedCommand:test_reported_shows_investigating_then()
    self:RunWanted("reported")

    self:RunFor(4100)

    lu.assertEquals(self:ReadField(2, "lowerRawText0"), "Investigating")
end

function TestWantedCommand:test_reported_scrolls_to_unknown_suspect()
    self:RunWanted("reported")
    self:RunFor(4100)

    self:RunFor(2100)

    lu.assertEquals(self:ReadField(2, "switchLowerTextToIndex"), 1)
    lu.assertEquals(self:ReadField(2, "lowerRawText1"), "Unknown Suspect")
end

function TestWantedCommand:test_spotted_plays_spotted_sound_once_as_it_starts()
    self:RunWanted("spotted", "0")

    lu.assertEquals(self:CountSpotted(), 1)
end

function TestWantedCommand:test_spotted_swaps_second_message_for_third()
    self:RunWanted("reported")

    self:RunWanted("spotted", "0")

    lu.assertTrue(self:ReadField(3, "showMessage"))
    lu.assertFalse(self:ReadField(2, "showMessage"))
end

function TestWantedCommand:test_spotted_shows_law_name_over_config_crime_in_red()
    self:RunWanted("spotted", "0")

    lu.assertEquals(self:ReadField(3, "upperTextStyle"), 1)
    lu.assertEquals(self:ReadField(3, "lowerRawText0"), "Outlaw")
    lu.assertEquals(self:ReadField(3, "lowerRawText1"), "Murder")
    lu.assertEquals(self:ReadField(3, "switchLowerTextToIndex"), 0)
end

function TestWantedCommand:test_spotted_scrolls_to_crime_keeping_name()
    self:RunWanted("spotted", "0")

    self:RunFor(4100)

    lu.assertEquals(self:ReadField(3, "switchLowerTextToIndex"), 1)
    lu.assertEquals(self:ReadField(3, "lowerRawText0"), "Outlaw")
end

function TestWantedCommand:test_spotted_shows_no_bounty_on_first_line_when_zero()
    self:RunWanted("spotted", "0")
    self:RunFor(4100)

    self:RunFor(4100)

    lu.assertEquals(self:ReadField(3, "lowerRawText0"), "No Bounty")
    lu.assertEquals(self:ReadField(3, "switchLowerTextToIndex"), 0)
end

function TestWantedCommand:test_spotted_plays_no_spotted_sound_for_scroll()
    self:RunWanted("spotted", "0")

    self:RunFor(8200)

    lu.assertEquals(self:CountSpotted(), 1)
end

function TestWantedCommand:test_spotted_plays_spotted_sound_again_while_one_shows()
    self:RunWanted("spotted", "0")
    self:RunFor(8200)

    self:RunWanted("spotted", "dead")
    self:RunFor(3000)
    self:RunWanted("spotted", "dead")

    lu.assertEquals(self:CountSpotted(), 3)
end

function TestWantedCommand:test_spotted_shows_dead_or_alive_when_dead()
    self:RunWanted("spotted", "dead")

    self:RunFor(8100)

    lu.assertEquals(self:ReadField(3, "lowerRawText0"), "Dead or Alive")
end

function TestWantedCommand:test_spotted_shows_bounty_amount()
    self:RunWanted("spotted", "25")

    self:RunFor(8100)

    lu.assertStrContains(tostring(self:ReadField(3, "lowerRawText0")), "25")
end

function TestWantedCommand:test_searching_pulses_over_law_searching()
    self:RunWanted("searching")

    lu.assertEquals(self:ReadField(3, "lowerRawText1"), "Law Searching")
    lu.assertTrue(self:ReadField(3, "showKnownPulse"))
end

function TestWantedCommand:test_cooldown_long_drains_every_message()
    self:RunWanted("searching")

    self:RunWanted("cooldown", "long")

    local drains = {}
    for index = 1, 3 do
        drains[index] = self:ReadField(index, "showLongWantedCooldown")
    end
    lu.assertEquals(drains, { true, true, true })
end

function TestWantedCommand:test_cooldown_long_still_shows_after_thirty_seconds()
    self:RunWanted("searching")
    self:RunWanted("cooldown", "long")

    self:RunFor(30000)

    lu.assertTrue(self:ReadField(3, "showMessage"))
end

function TestWantedCommand:test_cooldown_long_hides_drained_message_after_35_seconds()
    self:RunWanted("searching")
    self:RunWanted("cooldown", "long")

    self:RunFor(35100)

    lu.assertFalse(self:ReadField(3, "showMessage"))
    lu.assertFalse(self:ReadField(3, "showLongWantedCooldown"))
end

function TestWantedCommand:test_hunters_shows_warning()
    self:RunWanted("hunters")

    lu.assertTrue(self.mock.get("wanted.showBountyHunterMessage"))
end

function TestWantedCommand:test_hunters_hides_warning_after_four_seconds()
    self:RunWanted("hunters")

    self:RunFor(4100)

    lu.assertFalse(self.mock.get("wanted.showBountyHunterMessage"))
end

function TestWantedCommand:test_bountyline_shows_bounty_line_with_amount()
    self:RunWanted("bountyline", "25")

    lu.assertEquals(self.mock.get("BountyCash.State"), 1)
    lu.assertEquals(self.mock.get("BountyCash.Text"), "$25.00")
end

function TestWantedCommand:test_bountyline_off_hides_bounty_line()
    self:RunWanted("bountyline")

    self:RunWanted("bountyline", "off")

    lu.assertEquals(self.mock.get("BountyCash.State"), 0)
end

function TestWantedCommand:test_custom_sets_title_and_line()
    self:RunWanted("custom", "HELLO", "A line of mine")

    lu.assertEquals(self:ReadField(1, "upperText"), "HELLO")
    lu.assertEquals(self:ReadField(1, "lowerRawText0"), "A line of mine")
end

function TestWantedCommand:test_clear_hides_every_message()
    self:RunWanted("custom", "HELLO", "A line of mine")

    self:RunWanted("clear")

    lu.assertFalse(self:ReadField(1, "showMessage"))
end

function TestWantedCommand:test_show_plays_each_step_in_turn()
    local steps = {}

    self:RunWanted()
    steps[#steps + 1] = self:ReadField(1, "showMessage")
    self:RunFor(6100)
    steps[#steps + 1] = self:ReadField(2, "showMessage")
    self:RunFor(10100)
    steps[#steps + 1] = self:ReadField(3, "showMessage")
    self:RunFor(12100)
    steps[#steps + 1] = self:ReadField(3, "lowerRawText1") == "Law Searching"
    self:RunFor(6100)
    steps[#steps + 1] = self:ReadField(3, "showShortWantedCooldown")
    self:RunFor(10100)
    steps[#steps + 1] = not self:ReadField(3, "showMessage")

    lu.assertEquals(steps, { true, true, true, true, true, true })
end

function TestWantedCommand:test_show_stays_stopped_when_another_command_stops_it()
    self:RunWanted("assault")
    self:RunFor(1000)

    self:RunWanted("clear")
    self:RunFor(20000)

    local shown = {}
    for index = 1, 3 do
        shown[index] = self:ReadField(index, "showMessage")
    end
    lu.assertEquals(shown, { false, false, false })
end

os.exit(lu.LuaUnit.run())
