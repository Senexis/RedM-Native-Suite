-- Integration tests for example-gamertags' /gamertags command, run against the
-- mock of the gamer tag natives: which peds get a tag, the talking icon, the
-- distance rule and the subcommands that change the look

local lu = require("luaunit")
local Fixture = require("support.fixture")

-- The local player's ped, another player and their player index
local OWN_PED <const> = 1
local OTHER_PLAYER <const> = 8
local OTHER_PED <const> = 108

-- The frames that pass the example's 250 ms check
local CHECK_FRAMES <const> = 20

TestGamerTagsCommand = {}

function TestGamerTagsCommand:setUp()
    self.mock = Fixture.NewMock()
    require("mocks.gamer_tag").Install(self.mock)
    self:InstallWorld()
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/[examples]/example-gamertags")
end

function TestGamerTagsCommand:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Installs the world the example reads: the player at the origin, one other
--- player 10 m away, the peds in self.peds and the players who talk.
function TestGamerTagsCommand:InstallWorld()
    local globals = self.mock.globals
    local vector3 = globals.vector3
    self.peds = {}
    self.positions = { [OWN_PED] = 0.0, [OTHER_PED] = 10.0 }
    self.talking = {}
    self.players = { 0, OTHER_PLAYER }

    globals.PlayerId = function()
        return 0
    end

    globals.PlayerPedId = function()
        return OWN_PED
    end

    globals.GetActivePlayers = function()
        return self.players
    end

    globals.GetPlayerPed = function(player)
        return player == 0 and OWN_PED or OTHER_PED
    end

    globals.GetPlayerServerId = function(player)
        return player + 4
    end

    globals.GetPlayerName = function(player)
        return player == 0 and "Arthur" or "Dutch"
    end

    globals.GetEntityCoords = function(ped)
        return vector3(self.positions[ped] or 0.0, 0.0, 0.0)
    end

    globals.GetGamePool = function()
        return self.peds
    end

    globals.IsPedAPlayer = function(ped)
        return ped == OWN_PED or ped == OTHER_PED
    end

    globals.MumbleIsPlayerTalking = function(player)
        return self.talking[player] == true
    end
end

--- Puts a ped that is not a player at a distance from the player.
---@param ped integer The ped.
---@param distance number The distance in metres.
function TestGamerTagsCommand:AddPed(ped, distance)
    self.peds[#self.peds + 1] = ped
    self.positions[ped] = distance
end

--- Runs /gamertags with arguments, then runs the frames of a check.
---@param ... string The subcommand and its arguments.
function TestGamerTagsCommand:Run(...)
    Fixture.RunCommand(self.mock, "gamertags", { ... }, CHECK_FRAMES)
end

--- Gets the game's tag over a ped.
---@param ped integer The ped.
---@return table? tag
function TestGamerTagsCommand:GetTag(ped)
    for _, tag in pairs(self.mock.gamerTags) do
        if tag.target == ped then return tag end
    end
end

--- Counts the game's tags.
---@return integer count
function TestGamerTagsCommand:CountTags()
    local count = 0
    for _ in pairs(self.mock.gamerTags) do
        count = count + 1
    end

    return count
end

function TestGamerTagsCommand:test_shows_a_tag_over_the_player_and_another_player()
    self:Run()

    lu.assertEquals(self:GetTag(OWN_PED).name, "Arthur")
    lu.assertEquals(self:GetTag(OTHER_PED).name, "[12] Dutch")
    lu.assertEquals(self:CountTags(), 2)
end

function TestGamerTagsCommand:test_shows_tags_at_the_complex_level()
    self:Run()

    lu.assertEquals(self:GetTag(OTHER_PED).level, 3)
end

function TestGamerTagsCommand:test_shows_a_tag_over_a_ped_in_range_only()
    self:AddPed(300, 12.0)
    self:AddPed(301, 80.0)

    self:Run()

    lu.assertEquals(self:GetTag(300).name, "Ped 300")
    lu.assertNil(self:GetTag(301))
end

function TestGamerTagsCommand:test_tags_at_most_eight_peds_that_are_not_players()
    for index = 1, 12 do
        self:AddPed(300 + index, index)
    end

    self:Run()

    lu.assertEquals(self:CountTags(), 2 + 8)
    lu.assertNotNil(self:GetTag(308))
    lu.assertNil(self:GetTag(309))
end

function TestGamerTagsCommand:test_hides_the_tag_of_a_player_out_of_range()
    self:Run()

    self.positions[OTHER_PED] = 90.0
    self.mock.ticks(CHECK_FRAMES)

    lu.assertEquals(self:GetTag(OTHER_PED).level, 0)
end

function TestGamerTagsCommand:test_shows_the_tag_again_when_the_player_comes_back()
    self:Run()
    self.positions[OTHER_PED] = 90.0
    self.mock.ticks(CHECK_FRAMES)

    self.positions[OTHER_PED] = 5.0
    self.mock.ticks(CHECK_FRAMES)

    lu.assertEquals(self:GetTag(OTHER_PED).level, 3)
end

function TestGamerTagsCommand:test_shows_the_speaker_in_yellow_while_a_player_talks()
    self:Run()

    self.talking[OTHER_PLAYER] = true
    self.mock.ticks(CHECK_FRAMES)

    local tag = self:GetTag(OTHER_PED)
    lu.assertEquals(tag.secondaryIcon, self.mock.joaat("SPEAKER"))
    lu.assertEquals(tag.colour, self.mock.joaat("COLOR_YELLOWSTRONG"))
end

function TestGamerTagsCommand:test_clears_the_speaker_when_the_player_stops_talking()
    self.talking[OTHER_PLAYER] = true
    self:Run()

    self.talking[OTHER_PLAYER] = false
    self.mock.ticks(CHECK_FRAMES)

    local tag = self:GetTag(OTHER_PED)
    lu.assertEquals(tag.secondaryIcon, 0)
    lu.assertEquals(tag.colour, 0)
end

function TestGamerTagsCommand:test_does_not_create_a_tag_again_while_it_lives()
    self:Run()

    self.mock.ticks(CHECK_FRAMES * 3)

    lu.assertEquals(self.mock.gamerTagCreates, 2)
end

function TestGamerTagsCommand:test_removes_the_tag_of_a_player_who_leaves()
    self:Run()

    self.players = { 0 }
    self.mock.ticks(CHECK_FRAMES)

    lu.assertNil(self:GetTag(OTHER_PED))
    lu.assertNotNil(self:GetTag(OWN_PED))
end

function TestGamerTagsCommand:test_second_call_takes_the_tags_off()
    self:Run()

    self:Run()

    lu.assertEquals(self:CountTags(), 0)
end

function TestGamerTagsCommand:test_off_takes_the_tags_off()
    self:Run()

    self:Run("off")

    lu.assertEquals(self:CountTags(), 0)
end

function TestGamerTagsCommand:test_on_shows_the_tags()
    self:Run("on")

    lu.assertEquals(self:CountTags(), 2)
end

function TestGamerTagsCommand:test_self_leaves_the_players_own_tag_out()
    self:Run("self")
    self:Run("on")

    lu.assertNil(self:GetTag(OWN_PED))
    lu.assertNotNil(self:GetTag(OTHER_PED))
end

function TestGamerTagsCommand:test_talk_shows_the_speaker_on_every_tag()
    self:Run("talk")
    self:Run("on")

    lu.assertEquals(self:GetTag(OWN_PED).secondaryIcon, self.mock.joaat("SPEAKER"))
    lu.assertEquals(self:GetTag(OTHER_PED).secondaryIcon, self.mock.joaat("SPEAKER"))
end

function TestGamerTagsCommand:test_talk_keeps_the_speaker_through_a_level_or_revive_change()
    self:Run("talk")
    self:Run("on")

    self:Run("level", "2")
    lu.assertEquals(self:GetTag(OWN_PED).secondaryIcon, self.mock.joaat("SPEAKER"))

    self:Run("revive")
    lu.assertEquals(self:GetTag(OWN_PED).secondaryIcon, self.mock.joaat("SPEAKER"))
end

function TestGamerTagsCommand:test_clear_removes_the_tags_and_they_come_back_while_on()
    self:Run()

    self:Run("clear")

    lu.assertEquals(self:CountTags(), 2)
    lu.assertEquals(self.mock.gamerTagCreates, 4)
end

function TestGamerTagsCommand:test_level_cycles_from_three_to_zero()
    self:Run()

    self:Run("level")

    lu.assertEquals(self:GetTag(OTHER_PED).level, 0)
end

function TestGamerTagsCommand:test_level_takes_a_number()
    self:Run()

    self:Run("level", "2")

    lu.assertEquals(self:GetTag(OTHER_PED).level, 2)
end

function TestGamerTagsCommand:test_level_refuses_a_number_out_of_range()
    self:Run()
    local lines = #self.mock.log

    self:Run("level", "7")

    lu.assertEquals(self:GetTag(OTHER_PED).level, 3)
    lu.assertStrContains(Fixture.GetLogSince(self.mock, lines), "level takes 0 to 3")
end

function TestGamerTagsCommand:test_icon_cycles_through_the_icons()
    self:Run()

    self:Run("icon")

    lu.assertEquals(self:GetTag(OTHER_PED).topIcon, self.mock.joaat("GENERIC_PLAYER"))
end

function TestGamerTagsCommand:test_icon_takes_a_name_and_none()
    self:Run()

    self:Run("icon", "REVIVE")
    lu.assertEquals(self:GetTag(OTHER_PED).topIcon, self.mock.joaat("REVIVE"))

    self:Run("icon", "none")
    lu.assertEquals(self:GetTag(OTHER_PED).topIcon, 0)
end

function TestGamerTagsCommand:test_colour_cycles_and_takes_a_name()
    self:Run()

    self:Run("colour")
    lu.assertEquals(self:GetTag(OTHER_PED).colour, self.mock.joaat("COLOR_WHITE"))

    self:Run("colour", "COLOR_FRIENDLY")
    lu.assertEquals(self:GetTag(OTHER_PED).colour, self.mock.joaat("COLOR_FRIENDLY"))
end

function TestGamerTagsCommand:test_type_cycles_and_takes_a_name()
    self:Run()

    self:Run("type")
    lu.assertEquals(self:GetTag(OTHER_PED).type, self.mock.joaat("GENERIC_PLAYER"))

    self:Run("type", "DEADDROP")
    lu.assertEquals(self:GetTag(OTHER_PED).type, self.mock.joaat("DEADDROP"))
end

function TestGamerTagsCommand:test_revive_toggles_the_revive_icon()
    self:Run()

    self:Run("revive")
    lu.assertTrue(self:GetTag(OTHER_PED).revive)

    self:Run("revive")
    lu.assertFalse(self:GetTag(OTHER_PED).revive)
end

function TestGamerTagsCommand:test_big_and_posse_set_a_text_and_none_clears_it()
    self:Run()

    self:Run("big", "Wanted", "dead")
    self:Run("posse")
    lu.assertEquals(self:GetTag(OTHER_PED).bigText, "Wanted dead")
    lu.assertEquals(self:GetTag(OTHER_PED).posseName, "Sample")

    self:Run("big", "none")
    lu.assertEquals(self:GetTag(OTHER_PED).bigText, "")
end

function TestGamerTagsCommand:test_the_look_keeps_the_talking_colour()
    self.talking[OTHER_PLAYER] = true
    self:Run()

    self:Run("colour", "COLOR_WHITE")

    lu.assertEquals(self:GetTag(OTHER_PED).colour, self.mock.joaat("COLOR_YELLOWSTRONG"))
end

function TestGamerTagsCommand:test_status_prints_the_settings()
    self:Run()
    local lines = #self.mock.log

    self:Run("status")

    local text = Fixture.GetLogSince(self.mock, lines)
    lu.assertStrContains(text, "tags on")
    lu.assertStrContains(text, "level: 3")
    lu.assertStrContains(text, "colour: none")
end

function TestGamerTagsCommand:test_an_unknown_subcommand_prints_the_help()
    local lines = #self.mock.log

    self:Run("help")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, lines), "cycle or set the look")
end

function TestGamerTagsCommand:test_stopping_the_example_takes_the_tags_off()
    self:Run()

    self.mock.stop("example-gamertags")

    lu.assertEquals(self:CountTags(), 0)
end

os.exit(lu.LuaUnit.run())
