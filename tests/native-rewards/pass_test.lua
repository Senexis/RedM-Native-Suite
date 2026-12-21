-- Integration tests for native-rewards' handles, run against the mock with two
-- consumer resources: the pass, its ranks and rewards, the values they refuse,
-- the pause menu's tile and what goes when a consumer stops

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-rewards"
local API <const> = "resources/native-rewards/client/api.lua"

-- A pass of seven ranks with a free and two VIP rewards on the first
local SAMPLE <const> = {
    name = "Frontier Pass",
    vipName = "Frontier VIP",
    rankCount = 7,
    ranks = {
        [1] = {
            free = { label = "Hat" },
            vip = { { label = "Fire Arrows" }, { label = "Moonshine" } },
        },
    },
}

-- The pause menu tile's keys, and the fields they set
local TILE <const> = {
    image = { "pm_tiles_progress_mp", "prog_season_2" },
    overlay = { "pm_tiles_progress_mp", "prog_season_2_vip" },
    overlayVisible = true,
    vip = true,
    enabled = true,
    text = "Rank 5",
    color = "COLOR_VIP",
    tooltip = "The Frontier VIP is active.",
}

--- Starts native-lib, native-rewards and the consumers "consumer" and "other".
---@return table Mock
local function startRewards()
    local Mock = Fixture.NewMock()
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("consumer", { API })
    Mock.start("other", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its NativeRewards.
---@param Mock table The mock.
---@param resource string "consumer" or "other".
---@param body function Gets NativeRewards.
---@return any ... What body returns.
local function callRewards(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeRewards", body)
end

--- Reads a field of the pause menu's tile.
---@param Mock table The mock.
---@param name string
---@return any
local function readTile(Mock, name)
    return Mock.get("mpProgress." .. name)
end

TestRewardsSetPass = {}

function TestRewardsSetPass:setUp()
    self.mock = startRewards()
end

function TestRewardsSetPass:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Sets a pass as the consumer.
---@param definition table
---@return table? pass
function TestRewardsSetPass:SetPass(definition)
    return callRewards(self.mock, "consumer", function(api)
        return api.SetPass(definition)
    end)
end

function TestRewardsSetPass:test_GetPass_returns_nil_before_pass_is_set()
    local pass = callRewards(self.mock, "consumer", function(api)
        return api.GetPass()
    end)

    lu.assertNil(pass)
end

function TestRewardsSetPass:test_SetPass_refuses_unknown_key()
    local pass = self:SetPass({ colour = 1 })

    lu.assertNil(pass)
end

function TestRewardsSetPass:test_SetPass_refuses_more_than_200_ranks()
    local pass = self:SetPass({ rankCount = 201 })

    lu.assertNil(pass)
end

function TestRewardsSetPass:test_SetPass_refuses_rank_past_last()
    local pass = self:SetPass({ ranks = { [6] = {} } })

    lu.assertNil(pass)
end

function TestRewardsSetPass:test_SetPass_refuses_third_vip_reward()
    local pass = self:SetPass({ ranks = { [1] = { vip = { [3] = {} } } } })

    lu.assertNil(pass)
end

function TestRewardsSetPass:test_SetPass_refuses_unknown_prompt()
    local pass = self:SetPass({ ranks = { [1] = { free = { prompt = "buy" } } } })

    lu.assertNil(pass)
end

function TestRewardsSetPass:test_SetPass_refuses_color_that_is_not_game_color()
    local pass = self:SetPass({ color = "red" })

    lu.assertNil(pass)
end

function TestRewardsSetPass:test_SetPass_warns_when_definition_is_refused()
    local from = #self.mock.log

    self:SetPass({ colour = 1 })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "A value was refused")
end

function TestRewardsSetPass:test_SetPass_returns_handle_GetPass_returns()
    local pass = self:SetPass(SAMPLE)

    local got = callRewards(self.mock, "consumer", function(api)
        return api.GetPass()
    end)

    lu.assertNotNil(pass)
    lu.assertIs(got, pass)
end

TestRewardsHandles = {}

function TestRewardsHandles:setUp()
    self.mock = startRewards()
    self.pass = callRewards(self.mock, "consumer", function(api)
        return api.SetPass(SAMPLE)
    end)
end

function TestRewardsHandles:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as the consumer with the pass and its first rank.
---@param body function Gets the pass, rank 1 and NativeRewards.
---@return any ... What body returns.
function TestRewardsHandles:CallOnPass(body)
    return callRewards(self.mock, "consumer", function(api)
        return body(self.pass, self.pass:GetRank(1), api)
    end)
end

function TestRewardsHandles:test_pass_keeps_keys_given()
    local name, rankCount = self:CallOnPass(function(pass)
        return pass:GetName(), pass:GetRankCount()
    end)

    lu.assertEquals(name, "Frontier Pass")
    lu.assertEquals(rankCount, 7)
end

function TestRewardsHandles:test_pass_starts_without_vip_track()
    local vip = self:CallOnPass(function(pass)
        return pass:GetVip()
    end)

    lu.assertFalse(vip)
end

function TestRewardsHandles:test_GetRank_rounds_ranks_up_to_full_page_of_five()
    local tenth, eleventh = self:CallOnPass(function(pass)
        return pass:GetRank(10), pass:GetRank(11)
    end)

    lu.assertNotNil(tenth)
    lu.assertNil(eleventh)
end

function TestRewardsHandles:test_GetReward_returns_one_free_and_two_vip_rewards()
    local free, vip, second, third, gold = self:CallOnPass(function(_, rank)
        return rank:GetReward("free"), rank:GetReward("vip"), rank:GetReward("vip", 2), rank:GetReward("vip", 3), rank:GetReward("gold")
    end)

    lu.assertNotNil(free)
    lu.assertNotNil(vip)
    lu.assertNotNil(second)
    lu.assertNil(third)
    lu.assertNil(gold)
end

function TestRewardsHandles:test_reward_starts_unlocked_not_owned_without_prompt()
    local label, locked, owned, prompt = self:CallOnPass(function(_, rank)
        local hat = rank:GetReward("free")
        return hat:GetLabel(), hat:GetLocked(), hat:GetOwned(), hat:GetPrompt()
    end)

    lu.assertEquals(label, "Hat")
    lu.assertFalse(locked)
    lu.assertFalse(owned)
    lu.assertFalse(prompt)
end

function TestRewardsHandles:test_empty_slot_has_no_label()
    local label = self:CallOnPass(function(pass)
        return pass:GetRank(2):GetReward("free"):GetLabel()
    end)

    lu.assertFalse(label)
end

function TestRewardsHandles:test_Set_refuses_value_of_wrong_type()
    local ok = self:CallOnPass(function(pass)
        return pass:SetVip("yes")
    end)

    lu.assertFalse(ok)
end

function TestRewardsHandles:test_refuses_unknown_key()
    local ok = self:CallOnPass(function(pass)
        return pass:Set("nope", 1)
    end)

    lu.assertFalse(ok)
end

function TestRewardsHandles:test_SetPrompt_refuses_unknown_prompt()
    local ok = self:CallOnPass(function(_, rank)
        return rank:GetReward("free"):SetPrompt("buy")
    end)

    lu.assertFalse(ok)
end

function TestRewardsHandles:test_SetPriceColor_refuses_color_that_is_not_game_color()
    local ok = self:CallOnPass(function(_, rank)
        return rank:GetReward("free"):SetPriceColor("white")
    end)

    lu.assertFalse(ok)
end

function TestRewardsHandles:test_SetProgress_refuses_value_that_is_not_number()
    local ok = self:CallOnPass(function(_, rank)
        return rank:SetProgress("half")
    end)

    lu.assertFalse(ok)
end

function TestRewardsHandles:test_every_setter_form_sets_keys()
    local max, progress, enabled = self:CallOnPass(function(_, rank)
        rank:Set("progressMax", 1000)
        rank:SetProgressMin(0)
        rank:Set({ progress = 400, progressText = "Rank 1 Progress - 400/1000 XP" })
        rank:Update({ progressEnabled = true })
        return rank:GetProgressMax(), rank:Get("progress"), rank:GetProgressEnabled()
    end)

    lu.assertEquals(max, 1000)
    lu.assertEquals(progress, 400)
    lu.assertTrue(enabled)
end

function TestRewardsHandles:test_Remove_clears_pass()
    local removed, pass = self:CallOnPass(function(pass, _, api)
        return pass:Remove(), api.GetPass()
    end)

    lu.assertTrue(removed)
    lu.assertNil(pass)
end

function TestRewardsHandles:test_SetPass_sets_pass_again_once_cleared()
    self:CallOnPass(function(pass)
        pass:Remove()
    end)

    local pass = callRewards(self.mock, "consumer", function(api)
        return api.SetPass({ name = "Frontier Pass" })
    end)

    lu.assertNotNil(pass)
end

function TestRewardsHandles:test_clears_pass_when_its_resource_stops()
    self.mock.stop("consumer")
    self.mock.ticks(2)

    local pass = callRewards(self.mock, "other", function(api)
        return api.GetPass()
    end)

    lu.assertNil(pass)
end

TestRewardsTile = {}

function TestRewardsTile:setUp()
    self.mock = startRewards()
end

function TestRewardsTile:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Updates the tile as the consumer, then runs frames.
---@param patch table The tile's keys.
---@return boolean ok
function TestRewardsTile:UpdateTile(patch)
    local ok = callRewards(self.mock, "consumer", function(api)
        return api.GetTile():Update(patch)
    end)
    self.mock.ticks(2)
    return ok
end

function TestRewardsTile:test_writes_nothing_before_resource_sets_it()
    local enabled = readTile(self.mock, "progressRewardsTilePromptEnabled")

    lu.assertNil(enabled)
end

function TestRewardsTile:test_image_and_overlay_set_pictures()
    self:UpdateTile(TILE)

    lu.assertEquals(readTile(self.mock, "progressRewardsTileTexture"), "prog_season_2")
    lu.assertEquals(readTile(self.mock, "progressRewardsTileOverlayTexture"), "prog_season_2_vip")
end

function TestRewardsTile:test_overlayVisible_vip_and_enabled_set_tile()
    self:UpdateTile(TILE)

    lu.assertTrue(readTile(self.mock, "progressRewardsTileOverlayVisible"))
    lu.assertTrue(readTile(self.mock, "progressRewardsTileHasVip"))
    lu.assertTrue(readTile(self.mock, "progressRewardsTilePromptEnabled"))
end

function TestRewardsTile:test_text_color_and_tooltip_set_tile()
    self:UpdateTile(TILE)

    lu.assertEquals(readTile(self.mock, "progressRewardsRankText"), "Rank 5")
    lu.assertEquals(readTile(self.mock, "progressRewardsRankTextColor"), "COLOR_VIP")
    lu.assertEquals(readTile(self.mock, "toolTip"), "The Frontier VIP is active.")
end

function TestRewardsTile:test_SetColor_refuses_color_that_is_not_game_color()
    local ok = callRewards(self.mock, "consumer", function(api)
        return api.GetTile():SetColor("vip")
    end)

    lu.assertFalse(ok)
end

function TestRewardsTile:test_writes_tile_again_while_app_is_closed()
    self:UpdateTile(TILE)

    self:UpdateTile({ text = "Closed" })

    lu.assertEquals(readTile(self.mock, "progressRewardsRankText"), "Closed")
end

function TestRewardsTile:test_resets_tile_when_its_resource_stops()
    self:UpdateTile(TILE)

    self.mock.stop("consumer")
    self.mock.ticks(2)

    lu.assertFalse(readTile(self.mock, "progressRewardsTilePromptEnabled"))
    lu.assertEquals(readTile(self.mock, "progressRewardsRankText"), "")
end

function TestRewardsTile:test_says_no_active_passes_when_no_resource_sets_it()
    self:UpdateTile(TILE)

    self.mock.stop("consumer")
    self.mock.ticks(2)

    lu.assertEquals(readTile(self.mock, "toolTip"), "There are no active passes.")
end

os.exit(lu.LuaUnit.run())
