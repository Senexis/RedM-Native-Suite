-- Unit tests for native-lib's gamer tag natives layer
-- (client/natives/gamer_tag.lua): each function calls its native with the
-- converted arguments, and results come back as Lua values

local lu = require("luaunit")
local Natives = require("support.natives")

TestNativesGamerTag = {}

function TestNativesGamerTag:setUp()
    self.env = Natives.NewEnvironment()
    self.GamerTag = Natives.Load(self.env, "gamer_tag").GamerTag
end

--- Gets the last native call's hash and arguments.
---@return integer hash
---@return table arguments
function TestNativesGamerTag:LastCall()
    local call = Natives.GetLastCall(self.env)
    return call.name, call.arguments
end

-- ===================================================================
-- Create and remove
-- ===================================================================

function TestNativesGamerTag:test_CreateForPed_passes_the_script_defaults()
    self.env.results[0x53CB4B502E1C57EA] = 7

    local id = self.GamerTag.CreateForPed(100, "Name")

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x53CB4B502E1C57EA)
    lu.assertEquals(arguments, { 100, "Name", false, false, "", 0, { result = "integer" } })
    lu.assertEquals(id, 7)
end

function TestNativesGamerTag:test_CreateForPed_passes_the_clan_options()
    self.GamerTag.CreateForPed(100, "Name", {
        pointedClanTag = true,
        isRockstarClan = true,
        clanTag = "ABC",
        clanFlag = 2,
    })

    local _, arguments = self:LastCall()
    lu.assertEquals(arguments, { 100, "Name", true, true, "ABC", 2, { result = "integer" } })
end

function TestNativesGamerTag:test_CreateForPlayer_passes_player_name_and_clan_options()
    self.env.results[0xD877AF112AD2B41B] = 3

    local id = self.GamerTag.CreateForPlayer(0, "Me", { clanTag = "XYZ" })

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0xD877AF112AD2B41B)
    lu.assertEquals(arguments, { 0, "Me", false, false, "XYZ", 0, { result = "integer" } })
    lu.assertEquals(id, 3)
end

function TestNativesGamerTag:test_CreateOnEntity_passes_entity_and_text()
    self.env.results[0xE961BF23EAB76B12] = 9

    local id = self.GamerTag.CreateOnEntity(55, "Crate")

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0xE961BF23EAB76B12)
    lu.assertEquals(arguments, { 55, "Crate", { result = "integer" } })
    lu.assertEquals(id, 9)
end

function TestNativesGamerTag:test_Remove_passes_the_id_by_pointer()
    self.GamerTag.Remove(7)

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x839BFD7D7E49FE09)
    lu.assertEquals(arguments, { { pointer = "int", value = 7 } })
end

-- ===================================================================
-- State
-- ===================================================================

function TestNativesGamerTag:test_IsActive_returns_true_when_native_gives_one()
    self.env.results[0x6E1C31E14C7A5F97] = 1

    lu.assertTrue(self.GamerTag.IsActive(7))

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x6E1C31E14C7A5F97)
    lu.assertEquals(arguments, { 7, { result = "integer" } })
end

function TestNativesGamerTag:test_IsActive_returns_false_when_native_gives_zero()
    self.env.results[0x6E1C31E14C7A5F97] = 0

    lu.assertFalse(self.GamerTag.IsActive(7))
end

function TestNativesGamerTag:test_IsActiveOnEntity_passes_id_and_entity()
    self.env.results[0x502E1591A504F843] = 1

    lu.assertTrue(self.GamerTag.IsActiveOnEntity(7, 100))

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x502E1591A504F843)
    lu.assertEquals(arguments, { 7, 100, { result = "integer" } })
end

function TestNativesGamerTag:test_IsActiveOnEntity_returns_false_when_native_gives_zero()
    self.env.results[0x502E1591A504F843] = 0

    lu.assertFalse(self.GamerTag.IsActiveOnEntity(7, 100))
end

-- ===================================================================
-- Look
-- ===================================================================

function TestNativesGamerTag:test_SetVisibility_passes_the_level()
    self.GamerTag.SetVisibility(7, 2)

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x93171DDDAB274EB8)
    lu.assertEquals(arguments, { 7, 2 })
end

function TestNativesGamerTag:test_SetVisibility_clamps_the_level()
    self.GamerTag.SetVisibility(7, 9)
    lu.assertEquals(select(2, self:LastCall()), { 7, 3 })

    self.GamerTag.SetVisibility(7, -4)
    lu.assertEquals(select(2, self:LastCall()), { 7, 0 })
end

function TestNativesGamerTag:test_VISIBILITY_names_the_four_levels()
    lu.assertEquals(self.GamerTag.VISIBILITY, { NONE = 0, ICON = 1, SIMPLE = 2, COMPLEX = 3 })
end

function TestNativesGamerTag:test_SetType_hashes_the_name()
    self.GamerTag.SetType(7, "DEADDROP")

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x25B9C78A25105C35)
    lu.assertEquals(arguments, { 7, self.env.joaat("DEADDROP") })
end

function TestNativesGamerTag:test_SetColour_hashes_the_name()
    self.GamerTag.SetColour(7, "COLOR_WHITE")

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x84BD27DDF9575816)
    lu.assertEquals(arguments, { 7, self.env.joaat("COLOR_WHITE") })
end

function TestNativesGamerTag:test_SetColour_passes_zero_for_nil()
    self.GamerTag.SetColour(7, nil)

    lu.assertEquals(select(2, self:LastCall()), { 7, 0 })
end

function TestNativesGamerTag:test_SetName_passes_the_name()
    self.GamerTag.SetName(7, "New")

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0xEA6F4B8D4B4B5B3E)
    lu.assertEquals(arguments, { 7, "New" })
end

function TestNativesGamerTag:test_SetPosseName_passes_the_name()
    self.GamerTag.SetPosseName(7, "Posse")

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x1EA716E0628A6F44)
    lu.assertEquals(arguments, { 7, "Posse" })
end

function TestNativesGamerTag:test_SetBigText_passes_the_text()
    self.GamerTag.SetBigText(7, "Big")

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0xA0D7CE5F83259663)
    lu.assertEquals(arguments, { 7, "Big" })
end

function TestNativesGamerTag:test_SetTopIcon_hashes_the_name()
    self.GamerTag.SetTopIcon(7, "POSSE_LEADER")

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x5F57522BC1EB9D9D)
    lu.assertEquals(arguments, { 7, self.env.joaat("POSSE_LEADER") })
end

function TestNativesGamerTag:test_SetSecondaryIcon_hashes_the_name()
    self.GamerTag.SetSecondaryIcon(7, "SPEAKER")

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x95384C6CE1526EFF)
    lu.assertEquals(arguments, { 7, self.env.joaat("SPEAKER") })
end

function TestNativesGamerTag:test_SetSecondaryIcon_passes_zero_for_nil()
    self.GamerTag.SetSecondaryIcon(7, nil)

    lu.assertEquals(select(2, self:LastCall()), { 7, 0 })
end

function TestNativesGamerTag:test_EnableReviveIcon_passes_the_id()
    self.GamerTag.EnableReviveIcon(7)

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0xFFF6579CF0139FCE)
    lu.assertEquals(arguments, { 7 })
end

function TestNativesGamerTag:test_DisableReviveIcon_passes_the_id()
    self.GamerTag.DisableReviveIcon(7)

    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0x1F9A64C2804B3471)
    lu.assertEquals(arguments, { 7 })
end

function TestNativesGamerTag:test_SetAllowLocalized_passes_a_boolean()
    self.GamerTag.SetAllowLocalized(7, true)
    local hash, arguments = self:LastCall()
    lu.assertEquals(hash, 0xEF7AB1A0E8C86170)
    lu.assertEquals(arguments, { 7, true })

    self.GamerTag.SetAllowLocalized(7)
    lu.assertEquals(select(2, self:LastCall()), { 7, false })
end

os.exit(lu.LuaUnit.run())
