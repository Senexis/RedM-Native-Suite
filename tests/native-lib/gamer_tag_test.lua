-- Integration tests for native-lib's GamerTag in a resource, run against the
-- mock of the gamer tag natives: showing, updating, hiding and removing tags,
-- and re-creating a tag the game dropped under a stable id

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

-- The ped the tests show tags over
local PED <const> = 100

-- The frames that pass the helper's 250 ms check
local CHECK_FRAMES <const> = 20

TestLibraryGamerTag = {}

function TestLibraryGamerTag:setUp()
    self.mock = Lib.Start()
    require("mocks.gamer_tag").Install(self.mock)
end

function TestLibraryGamerTag:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes, with its GamerTag.
---@param body function Gets GamerTag and NativeLib.
---@return any ... What body returns.
function TestLibraryGamerTag:Call(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.GamerTag, lib)
    end)
end

--- Shows a tag over the test ped.
---@param options table? The options; a name when nil.
---@return integer? id
function TestLibraryGamerTag:Show(options)
    return self:Call(function(GamerTag)
        return GamerTag.Show(PED, options or { name = "Dutch" })
    end)
end

--- Gets the game's one tag, which fails when there is none or several.
---@return table tag
function TestLibraryGamerTag:OnlyTag()
    local found
    for _, tag in pairs(self.mock.gamerTags) do
        lu.assertNil(found, "one tag exists")
        found = tag
    end

    lu.assertNotNil(found, "a tag exists")
    return found
end

function TestLibraryGamerTag:test_Show_creates_a_tag_over_the_ped_with_the_name()
    self:Show({ name = "Dutch", clanTag = "VDL" })

    local tag = self:OnlyTag()
    lu.assertEquals(tag.kind, "ped")
    lu.assertEquals(tag.target, PED)
    lu.assertEquals(tag.name, "Dutch")
    lu.assertEquals(tag.clanTag, "VDL")
end

function TestLibraryGamerTag:test_Show_sets_the_complex_level_when_none_is_given()
    self:Show()

    lu.assertEquals(self:OnlyTag().level, 3)
end

function TestLibraryGamerTag:test_Show_applies_the_options()
    self:Show({
        name = "Dutch",
        level = 2,
        colour = "COLOR_WHITE",
        type = "GENERIC_PLAYER",
        topIcon = "POSSE_LEADER",
        secondaryIcon = "SPEAKER",
        posseName = "Van der Linde",
        bigText = "Boss",
        revive = true,
    })

    local tag = self:OnlyTag()
    lu.assertEquals(tag.level, 2)
    lu.assertEquals(tag.colour, self.mock.joaat("COLOR_WHITE"))
    lu.assertEquals(tag.type, self.mock.joaat("GENERIC_PLAYER"))
    lu.assertEquals(tag.topIcon, self.mock.joaat("POSSE_LEADER"))
    lu.assertEquals(tag.secondaryIcon, self.mock.joaat("SPEAKER"))
    lu.assertEquals(tag.posseName, "Van der Linde")
    lu.assertEquals(tag.bigText, "Boss")
    lu.assertTrue(tag.revive)
end

function TestLibraryGamerTag:test_Show_disables_the_revive_icon_when_it_is_false()
    self:Show({ name = "Dutch", revive = false })

    lu.assertFalse(self:OnlyTag().revive)
end

function TestLibraryGamerTag:test_Show_keeps_the_secondary_icon_after_the_level()
    self:Show({ name = "Dutch", secondaryIcon = "SPEAKER", level = 2 })

    lu.assertEquals(self:OnlyTag().secondaryIcon, self.mock.joaat("SPEAKER"))
end

function TestLibraryGamerTag:test_Show_keeps_the_secondary_icon_after_the_revive_icon()
    self:Show({ name = "Dutch", secondaryIcon = "SPEAKER", revive = true })

    lu.assertEquals(self:OnlyTag().secondaryIcon, self.mock.joaat("SPEAKER"))
end

function TestLibraryGamerTag:test_Update_keeps_the_secondary_icon_when_the_level_changes()
    local id = self:Show({ name = "Dutch", secondaryIcon = "SPEAKER" })

    self:Call(function(GamerTag)
        GamerTag.Update(id, { level = 2 })
    end)

    local tag = self:OnlyTag()
    lu.assertEquals(tag.level, 2)
    lu.assertEquals(tag.secondaryIcon, self.mock.joaat("SPEAKER"))
end

function TestLibraryGamerTag:test_Update_keeps_the_secondary_icon_when_the_revive_icon_changes()
    local id = self:Show({ name = "Dutch", secondaryIcon = "SPEAKER" })

    self:Call(function(GamerTag)
        GamerTag.Update(id, { revive = false })
    end)

    lu.assertEquals(self:OnlyTag().secondaryIcon, self.mock.joaat("SPEAKER"))
end

function TestLibraryGamerTag:test_re_created_tag_keeps_the_secondary_icon()
    local id = self:Show({ name = "Dutch", secondaryIcon = "SPEAKER" })
    self.mock.dropGamerTag(next(self.mock.gamerTags))

    self.mock.ticks(CHECK_FRAMES)

    lu.assertEquals(self:OnlyTag().secondaryIcon, self.mock.joaat("SPEAKER"))
    lu.assertNotNil(id)
end

function TestLibraryGamerTag:test_Show_resets_the_look_a_reused_slot_kept()
    self.mock.gamerTagStale = {
        colour = 111,
        topIcon = 222,
        secondaryIcon = 333,
        posseName = "POSSE",
        bigText = "BIG",
        type = 444,
        revive = true,
    }

    self:Show({ name = "Dutch" })

    local tag = self:OnlyTag()
    lu.assertEquals(tag.colour, 0)
    lu.assertEquals(tag.topIcon, 0)
    lu.assertTrue(not tag.secondaryIcon or tag.secondaryIcon == 0, "no secondary icon")
    lu.assertEquals(tag.posseName, "")
    lu.assertEquals(tag.bigText, "")
    lu.assertEquals(tag.type, 0)
    lu.assertFalse(tag.revive)
end

function TestLibraryGamerTag:test_Show_gives_the_options_over_the_reset()
    self.mock.gamerTagStale = { colour = 111, bigText = "BIG" }

    self:Show({ name = "Dutch", colour = "COLOR_WHITE" })

    local tag = self:OnlyTag()
    lu.assertEquals(tag.colour, self.mock.joaat("COLOR_WHITE"))
    lu.assertEquals(tag.bigText, "")
end

function TestLibraryGamerTag:test_Show_gives_nil_when_the_game_refuses()
    self.mock.gamerTagRefusals = 1

    local id = self:Show()

    lu.assertNil(id)
    lu.assertEquals(self.mock.gamerTagCreates, 0)
end

function TestLibraryGamerTag:test_Show_gives_each_tag_its_own_id()
    local first = self:Show()
    local second = self:Show()

    lu.assertNotEquals(first, second)
end

function TestLibraryGamerTag:test_ShowOnEntity_creates_a_tag_over_the_entity()
    local id = self:Call(function(GamerTag)
        return GamerTag.ShowOnEntity(555, { name = "Crate", level = 1 })
    end)

    local tag = self:OnlyTag()
    lu.assertNotNil(id)
    lu.assertEquals(tag.kind, "entity")
    lu.assertEquals(tag.target, 555)
    lu.assertEquals(tag.name, "Crate")
    lu.assertEquals(tag.level, 1)
end

function TestLibraryGamerTag:test_Update_sets_only_the_fields_given()
    local id = self:Show({ name = "Dutch", colour = "COLOR_WHITE" })

    local updated = self:Call(function(GamerTag)
        return GamerTag.Update(id, { secondaryIcon = "SPEAKER" })
    end)

    local tag = self:OnlyTag()
    lu.assertTrue(updated)
    lu.assertEquals(tag.secondaryIcon, self.mock.joaat("SPEAKER"))
    lu.assertEquals(tag.colour, self.mock.joaat("COLOR_WHITE"))
end

function TestLibraryGamerTag:test_Update_clears_the_secondary_icon_with_false()
    local id = self:Show({ name = "Dutch", secondaryIcon = "SPEAKER" })

    self:Call(function(GamerTag)
        GamerTag.Update(id, { secondaryIcon = false })
    end)

    lu.assertEquals(self:OnlyTag().secondaryIcon, 0)
end

function TestLibraryGamerTag:test_Update_renames_the_tag()
    local id = self:Show()

    self:Call(function(GamerTag)
        GamerTag.Update(id, { name = "Hosea" })
    end)

    lu.assertEquals(self:OnlyTag().name, "Hosea")
end

function TestLibraryGamerTag:test_Update_gives_false_for_an_unknown_id()
    local updated = self:Call(function(GamerTag)
        return GamerTag.Update(999, { level = 1 })
    end)

    lu.assertFalse(updated)
end

function TestLibraryGamerTag:test_Update_re_creates_a_dropped_tag_with_the_new_options()
    local id = self:Show({ name = "Dutch", colour = "COLOR_WHITE" })
    self.mock.dropGamerTag(next(self.mock.gamerTags))

    local updated = self:Call(function(GamerTag)
        return GamerTag.Update(id, { bigText = "Boss" })
    end)

    local tag = self:OnlyTag()
    lu.assertTrue(updated)
    lu.assertEquals(tag.bigText, "Boss")
    lu.assertEquals(tag.colour, self.mock.joaat("COLOR_WHITE"))
end

function TestLibraryGamerTag:test_Hide_sets_level_zero_and_keeps_the_tag()
    local id = self:Show()

    local hidden = self:Call(function(GamerTag)
        return GamerTag.Hide(id)
    end)

    lu.assertTrue(hidden)
    lu.assertEquals(self:OnlyTag().level, 0)
end

function TestLibraryGamerTag:test_Hide_gives_false_for_an_unknown_id()
    lu.assertFalse(self:Call(function(GamerTag)
        return GamerTag.Hide(999)
    end))
end

function TestLibraryGamerTag:test_IsShown_is_true_for_a_visible_tag()
    local id = self:Show()

    lu.assertTrue(self:Call(function(GamerTag)
        return GamerTag.IsShown(id)
    end))
end

function TestLibraryGamerTag:test_IsShown_is_false_for_a_hidden_tag()
    local id = self:Show()

    lu.assertFalse(self:Call(function(GamerTag)
        GamerTag.Hide(id)
        return GamerTag.IsShown(id)
    end))
end

function TestLibraryGamerTag:test_IsShown_is_false_while_the_game_has_dropped_the_tag()
    local id = self:Show()
    self.mock.dropGamerTag(next(self.mock.gamerTags))

    lu.assertFalse(self:Call(function(GamerTag)
        return GamerTag.IsShown(id)
    end))
end

function TestLibraryGamerTag:test_IsShown_is_false_for_an_unknown_id()
    lu.assertFalse(self:Call(function(GamerTag)
        return GamerTag.IsShown(999)
    end))
end

function TestLibraryGamerTag:test_Remove_removes_the_game_tag()
    local id = self:Show()

    local removed = self:Call(function(GamerTag)
        return GamerTag.Remove(id)
    end)

    lu.assertTrue(removed)
    lu.assertNil(next(self.mock.gamerTags))
end

function TestLibraryGamerTag:test_Remove_gives_false_for_a_removed_tag()
    local id = self:Show()
    self:Call(function(GamerTag)
        GamerTag.Remove(id)
    end)

    lu.assertFalse(self:Call(function(GamerTag)
        return GamerTag.Remove(id)
    end))
end

function TestLibraryGamerTag:test_Remove_skips_the_game_when_the_tag_is_gone()
    local id = self:Show()
    self.mock.dropGamerTag(next(self.mock.gamerTags))

    lu.assertTrue(self:Call(function(GamerTag)
        return GamerTag.Remove(id)
    end))
end

function TestLibraryGamerTag:test_RemoveAll_removes_every_tag_and_counts_them()
    self:Show()
    self:Show()

    local count = self:Call(function(GamerTag)
        return GamerTag.RemoveAll()
    end)

    lu.assertEquals(count, 2)
    lu.assertNil(next(self.mock.gamerTags))
end

function TestLibraryGamerTag:test_RemoveAll_gives_zero_with_no_tags()
    lu.assertEquals(
        self:Call(function(GamerTag)
            return GamerTag.RemoveAll()
        end),
        0
    )
end

function TestLibraryGamerTag:test_re_creates_a_dropped_tag_under_the_same_id()
    local id = self:Show({ name = "Dutch", colour = "COLOR_WHITE", level = 2 })
    self.mock.dropGamerTag(next(self.mock.gamerTags))

    self.mock.ticks(CHECK_FRAMES)

    local tag = self:OnlyTag()
    lu.assertEquals(self.mock.gamerTagCreates, 2)
    lu.assertEquals(tag.name, "Dutch")
    lu.assertEquals(tag.colour, self.mock.joaat("COLOR_WHITE"))
    lu.assertEquals(tag.level, 2)
    lu.assertTrue(self:Call(function(GamerTag)
        return GamerTag.IsShown(id)
    end))
end

function TestLibraryGamerTag:test_re_creates_a_tag_whose_slot_moved_to_another_entity()
    self:Show()
    local handle = next(self.mock.gamerTags)
    self.mock.gamerTags[handle].target = 7

    self.mock.ticks(CHECK_FRAMES)

    lu.assertEquals(self.mock.gamerTags[handle].target, 7)
    lu.assertEquals(self.mock.gamerTagCreates, 2)
    for other, tag in pairs(self.mock.gamerTags) do
        if other ~= handle then
            lu.assertEquals(tag.target, PED)
        end
    end
end

function TestLibraryGamerTag:test_does_not_re_create_a_live_tag()
    self:Show()

    self.mock.ticks(CHECK_FRAMES * 3)

    lu.assertEquals(self.mock.gamerTagCreates, 1)
end

function TestLibraryGamerTag:test_forgets_a_tag_whose_entity_is_gone()
    local id = self:Show()
    self.mock.gamerTagGone[PED] = true

    self.mock.ticks(CHECK_FRAMES)

    lu.assertNil(next(self.mock.gamerTags))
    lu.assertFalse(self:Call(function(GamerTag)
        return GamerTag.Update(id, { level = 1 })
    end))
end

function TestLibraryGamerTag:test_does_not_re_create_the_tag_of_a_dead_ped()
    self:Show()
    self.mock.gamerTagDead[PED] = true
    self.mock.dropGamerTag(next(self.mock.gamerTags))

    self.mock.ticks(CHECK_FRAMES * 4)

    lu.assertEquals(self.mock.gamerTagCreates, 1)
    lu.assertNil(next(self.mock.gamerTags))
end

function TestLibraryGamerTag:test_removes_a_tag_still_active_when_its_ped_dies()
    self:Show()
    self.mock.gamerTagDead[PED] = true

    self.mock.ticks(CHECK_FRAMES)

    lu.assertNil(next(self.mock.gamerTags))
end

function TestLibraryGamerTag:test_re_creates_the_tag_with_all_fields_once_the_ped_lives()
    local id = self:Show({
        name = "Dutch",
        topIcon = "GENERIC_PLAYER",
        secondaryIcon = "SPEAKER",
        bigText = "BIG",
    })
    self.mock.gamerTagDead[PED] = true
    self.mock.dropGamerTag(next(self.mock.gamerTags))
    self.mock.ticks(CHECK_FRAMES * 2)

    self.mock.gamerTagDead[PED] = nil
    self.mock.ticks(CHECK_FRAMES)

    local tag = self:OnlyTag()
    lu.assertEquals(tag.name, "Dutch")
    lu.assertEquals(tag.topIcon, self.mock.joaat("GENERIC_PLAYER"))
    lu.assertEquals(tag.secondaryIcon, self.mock.joaat("SPEAKER"))
    lu.assertEquals(tag.bigText, "BIG")
    lu.assertEquals(self.mock.gamerTagCreates, 2)
    lu.assertTrue(self:Call(function(GamerTag)
        return GamerTag.Update(id, { level = 2 })
    end))
end

function TestLibraryGamerTag:test_forgets_the_tag_of_a_dead_ped_whose_entity_is_gone()
    local id = self:Show()
    self.mock.gamerTagDead[PED] = true
    self.mock.gamerTagGone[PED] = true

    self.mock.ticks(CHECK_FRAMES)

    lu.assertFalse(self:Call(function(GamerTag)
        return GamerTag.Update(id, { level = 1 })
    end))
end

function TestLibraryGamerTag:test_keeps_checking_after_the_game_refuses_a_re_create()
    self:Show()
    self.mock.dropGamerTag(next(self.mock.gamerTags))
    self.mock.gamerTagRefusals = 1

    self.mock.ticks(CHECK_FRAMES * 2)

    lu.assertNotNil(next(self.mock.gamerTags))
end

function TestLibraryGamerTag:test_stops_checking_when_no_tag_is_left()
    local id = self:Show()
    self:Call(function(GamerTag)
        GamerTag.Remove(id)
    end)

    self.mock.ticks(CHECK_FRAMES)
    self:Show()

    lu.assertEquals(self.mock.gamerTagCreates, 2)
    self.mock.ticks(CHECK_FRAMES)
    lu.assertEquals(self.mock.gamerTagCreates, 2)
end

function TestLibraryGamerTag:test_removes_its_tags_when_the_resource_stops()
    self:Show()

    self.mock.stop("native-emotes")

    lu.assertNil(next(self.mock.gamerTags))
end

function TestLibraryGamerTag:test_a_dropped_slot_another_tag_reuses_is_not_removed_by_the_first_tag()
    local mock = self.mock
    local first = self:Show()
    mock.dropGamerTag(next(mock.gamerTags))
    mock.gamerTagNextId = 5
    mock.gamerTagRemoves = {}
    self:Call(function(GamerTag)
        GamerTag.Show(PED + 1, { name = "Arthur" })
    end)
    mock.gamerTagNextId = nil

    for _ = 1, 3 do
        mock.ticks(CHECK_FRAMES)
    end

    lu.assertNotNil(first)
    lu.assertEquals(mock.gamerTagRemoves, {})
    lu.assertEquals(mock.gamerTags[5].target, PED + 1)
    local count = 0
    for _ in pairs(mock.gamerTags) do
        count = count + 1
    end

    lu.assertEquals(count, 2)
    lu.assertEquals(mock.gamerTags[5].name, "Arthur")
    for handle, tag in pairs(mock.gamerTags) do
        if handle ~= 5 then
            lu.assertEquals(tag.target, PED)
        end
    end
end

function TestLibraryGamerTag:test_does_not_remove_a_slot_that_draws_another_entity()
    local mock = self.mock
    self:Show()
    local handle = next(mock.gamerTags)
    mock.gamerTags[handle].target = PED + 7
    mock.gamerTagRemoves = {}

    self:Call(function(GamerTag)
        GamerTag.RemoveAll()
    end)

    lu.assertEquals(mock.gamerTagRemoves, {})
    lu.assertNotNil(mock.gamerTags[handle])
end

os.exit(lu.LuaUnit.run())
