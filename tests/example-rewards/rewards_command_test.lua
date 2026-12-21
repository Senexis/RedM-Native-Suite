-- Integration tests for example-rewards, run against the mock with
-- native-rewards: the pass its server sends, the /rewards_admin subcommands
-- (XP, rank, money, VIP, the pass's start and end), claiming and buying through
-- /rewards, its KVP and native-rewards restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")

local EXAMPLE <const> = "example-rewards"
local FOLDER <const> = "resources/[examples]/example-rewards/"
local PROGRESS <const> = "season_rewards_data.progressPage"

-- The example's files, as fxmanifest.lua lists its shared files with each side's
local SERVER_FILES <const> = {
    "resources/native-lib/server/init.lua",
    FOLDER .. "namespace.lua",
    FOLDER .. "config.lua",
    FOLDER .. "shared/rewards.lua",
    "resources/native-rewards/server/api.lua",
    FOLDER .. "server/main.lua",
}
local CLIENT_FILES <const> = {
    "resources/native-lib/client/init.lua",
    FOLDER .. "namespace.lua",
    FOLDER .. "config.lua",
    FOLDER .. "shared/rewards.lua",
    "resources/native-rewards/client/api.lua",
    FOLDER .. "client/main.lua",
}

TestRewardsExample = {}

function TestRewardsExample:setUp()
    local Mock = Fixture.NewMock()
    self.mock = Mock
    Mock.globals.GetFrameTime = function()
        return 0.05
    end
    Mock.globals.AnimpostfxPlay = function() end
    Mock.globals.AnimpostfxStop = function() end
    Mock.globals.GetPlayerIdentifierByType = function(player)
        return "license:" .. tostring(player)
    end

    Fixture.StartLibrary(Mock)
    -- The game makes the app's state machine when the app launches
    Mock.globals.UiStateMachineCreate("rewards", 0)
    self.app = Mock.GetApp("rewards")
    Fixture.StartResource(Mock, "resources/native-rewards")
    Mock.startServer(EXAMPLE, SERVER_FILES)
    Mock.start(EXAMPLE, CLIENT_FILES)
    Mock.ticks(10)
end

function TestRewardsExample:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Runs /rewards_admin from the server console, on the mock's player.
---@param ... string Its arguments.
function TestRewardsExample:RunAdmin(...)
    local arguments = { ... }
    arguments[#arguments + 1] = "@" .. self.mock.serverId
    Fixture.RunCommand(self.mock, "rewards_admin", arguments, 10)
end

--- Runs /rewards as the player.
---@param ... string Its arguments.
function TestRewardsExample:RunRewards(...)
    Fixture.RunCommand(self.mock, "rewards", { ... }, 10)
end

--- Calls body as the example, with its NativeRewards.
---@param body function Gets NativeRewards.
---@return any ... What body returns.
function TestRewardsExample:Call(body)
    return Fixture.CallApi(self.mock, EXAMPLE, "NativeRewards", body)
end

--- Calls body as the example with its pass.
---@param body function Gets the pass.
---@return any ... What body returns.
function TestRewardsExample:CallOnPass(body)
    return self:Call(function(api)
        return body(api.GetPass())
    end)
end

--- Reads a field under season_rewards_data.
---@param name string
---@return any
function TestRewardsExample:Root(name)
    return self.mock.get("season_rewards_data." .. name)
end

--- Gets the last toast shown.
---@return table toast
function TestRewardsExample:LastToast()
    return self.mock.toasts[#self.mock.toasts]
end

--- Posts a UI event to the app's channel and lets the app handle it.
---@param event string The event type.
---@param parameter string? The hash parameter.
---@param container string? The container's path under the progress page.
function TestRewardsExample:Send(event, parameter, container)
    local record = container and self.mock.get(PROGRESS .. "." .. container)
    self.mock.PostUiEvent("ui_event_channel_rewards", {
        event = event,
        hash = parameter or 0,
        datastore = type(record) == "table" and record.id or 0,
    })
    self.mock.ticks(4)
end

function TestRewardsExample:test_sets_pass_of_twenty_ranks()
    local rankCount = self:CallOnPass(function(pass)
        return pass:GetRankCount()
    end)

    lu.assertEquals(rankCount, 20)
end

function TestRewardsExample:test_shows_new_pass_toast_first_time()
    local toast = self:LastToast()

    lu.assertEquals(toast.text, "The Example Pass is now available.")
    lu.assertEquals(toast.entry, self.mock.u32(self.mock.joaat("rewards_vip_startpoint")))
end

function TestRewardsExample:test_sets_title_from_player_rank()
    local vip, title = self:CallOnPass(function(pass)
        return pass:GetVip(), pass:GetTitle()
    end)

    lu.assertFalse(vip)
    lu.assertEquals(title, "Example Pass - Rank 0")
end

function TestRewardsExample:test_locks_rank_not_reached_with_priced_skip_prompt()
    local locked, prompt, text = self:CallOnPass(function(pass)
        local arrows = pass:GetRank(1):GetReward("free")
        return arrows:GetLocked(), arrows:GetPrompt(), arrows:GetPromptText()
    end)

    lu.assertTrue(locked)
    lu.assertEquals(prompt, "skip")
    lu.assertEquals(text, "Unlock Rank ($5.00)")
end

function TestRewardsExample:test_links_vip_reward_to_purchase_page_without_vip_track()
    local prompt, color = self:CallOnPass(function(pass)
        local reward = pass:GetRank(1):GetReward("vip")
        return reward:GetPrompt(), reward:GetPriceColor()
    end)

    lu.assertEquals(prompt, "buyVip")
    lu.assertEquals(color, "COLOR_VIP")
end

function TestRewardsExample:test_sets_rank_bar_from_its_xp()
    local max, progress = self:CallOnPass(function(pass)
        return pass:GetRank(1):GetProgressMax(), pass:GetRank(1):GetProgress()
    end)

    lu.assertEquals(max, 500)
    lu.assertEquals(progress, 0)
end

function TestRewardsExample:test_sets_tile_while_pass_runs()
    lu.assertEquals(self.mock.get("mpProgress.progressRewardsRankText"), "Rank 0")
    lu.assertTrue(self.mock.get("mpProgress.progressRewardsTilePromptEnabled"))
end

function TestRewardsExample:test_xp_sets_rank_and_claim_prompt()
    self:RunAdmin("xp", "650")

    local title, prompt = self:CallOnPass(function(pass)
        return pass:GetTitle(), pass:GetRank(1):GetReward("free"):GetPrompt()
    end)
    lu.assertEquals(title, "Example Pass - Rank 1")
    lu.assertEquals(prompt, "claim")
end

function TestRewardsExample:test_xp_shows_rank_up_toast()
    self:RunAdmin("xp", "650")

    lu.assertEquals(self:LastToast().text, "You reached Rank 1.")
end

function TestRewardsExample:test_xp_sets_current_rank_line()
    self:RunAdmin("xp", "650")

    local text = self:CallOnPass(function(pass)
        return pass:GetRank(2):GetProgressText()
    end)
    lu.assertEquals(text, "Rank 2 Progress - 150/600 XP")
end

function TestRewardsExample:test_claiming_through_server_owns_reward()
    self:RunAdmin("xp", "650")
    self:RunRewards()

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_RANK_ITEM", "free_item_1")
    self.mock.ticks(10)

    local owned, prompt = self:CallOnPass(function(pass)
        local arrows = pass:GetRank(1):GetReward("free")
        return arrows:GetOwned(), arrows:GetPrompt()
    end)
    lu.assertTrue(owned)
    lu.assertFalse(prompt)
end

function TestRewardsExample:test_disables_prompts_wallet_cannot_pay_for()
    self:RunAdmin("money", "0", "0")

    local skip, buy, buyText = self:CallOnPass(function(pass)
        return pass:GetRank(3):GetReward("free"):GetPromptEnabled(), pass:GetBuyEnabled(), pass:GetBuyText()
    end)
    lu.assertFalse(skip)
    lu.assertFalse(buy)
    lu.assertStrContains(buyText, "℅25")
end

function TestRewardsExample:test_buying_vip_track_moves_on_to_welcome_page()
    self:RunAdmin("xp", "650")
    self:RunRewards()
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_BUY_VIP_PASS")
    self.mock.ticks(10)

    lu.assertTrue(self:CallOnPass(function(pass)
        return pass:GetVip()
    end))
    lu.assertEquals(self:Root("infoScreenPage"), 1)
end

function TestRewardsExample:test_vip_rewards_can_be_claimed_once_bought()
    self:RunAdmin("xp", "650")
    self:RunRewards()
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_BUY_VIP_PASS")
    self.mock.ticks(10)

    local prompt, title = self:CallOnPass(function(pass)
        return pass:GetRank(1):GetReward("vip"):GetPrompt(), pass:GetTitle()
    end)
    lu.assertEquals(prompt, "claim")
    lu.assertEquals(title, "Example VIP Pass - Rank 1")
end

--- Opens /rewards at rank 7 without the VIP track, focuses a reward and reads its
--- row's prompt.
---@param container string The reward's container under the progress page.
---@return string text
---@return boolean visible
---@return integer hash
function TestRewardsExample:FocusAtRankSeven(container)
    self:RunAdmin("rank", "7")
    self:RunRewards("1")
    self:Send("ITEM_FOCUSED", 0, container)
    local path = PROGRESS .. "." .. container .. ".dynamic_list_item_"
    return self.mock.get(path .. "raw_text_entry"), self.mock.get(path .. "prompt_visible"), self.mock.get(path .. "select_hash")
end

function TestRewardsExample:test_claimable_free_reward_shows_claim()
    local text, visible, hash = self:FocusAtRankSeven("free_item_3")

    lu.assertEquals(text, "Claim")
    lu.assertTrue(visible)
    lu.assertEquals(hash, self.mock.joaat("SR_UI_EVENT_RANK_ITEM"))
end

function TestRewardsExample:test_claimed_reward_shows_no_prompt()
    self:FocusAtRankSeven("free_item_3")

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_RANK_ITEM", "free_item_3")
    self.mock.ticks(10)

    lu.assertTrue(self.mock.get(PROGRESS .. ".free_item_3.owned"))
    lu.assertFalse(self.mock.get(PROGRESS .. ".free_item_3.dynamic_list_item_prompt_visible"))
end

function TestRewardsExample:test_locked_vip_reward_shows_buy_vip()
    local text, visible, hash = self:FocusAtRankSeven("vip_item_3")

    lu.assertEquals(text, "Buy ~COLOR_VIP~Example VIP Pass~s~")
    lu.assertTrue(visible)
    lu.assertEquals(hash, self.mock.joaat("SR_UI_EVENT_SCREEN_VIP_PURCHASE"))
end

function TestRewardsExample:test_empty_tiles_show_no_prompt()
    local _, freeVisible = self:FocusAtRankSeven("free_item_2")
    self:Send("ITEM_FOCUSED", 0, "vip_item_8")

    lu.assertFalse(freeVisible)
    lu.assertFalse(self.mock.get(PROGRESS .. ".vip_item_8.dynamic_list_item_prompt_visible"))
    lu.assertEquals(self.mock.get(PROGRESS .. ".vip_item_8.dynamic_list_item_link"), 0)
end

function TestRewardsExample:test_empty_tile_of_locked_rank_shows_skip()
    local prompt = self:CallOnPass(function(pass)
        return pass:GetRank(2):GetReward("vip", 2):GetPrompt()
    end)

    lu.assertEquals(prompt, "skip")
end

function TestRewardsExample:test_prompts_follow_vip_track_taken_back_while_open()
    self:RunAdmin("rank", "7")
    self:RunAdmin("vip")
    self:RunRewards("1")
    local row = self.mock.get(PROGRESS .. ".vip_list").items[1]

    self:RunAdmin("vip", "off")
    self:Send("ITEM_FOCUSED", 0, "vip_item_3")

    -- The game's prompt reads a row's fields when the row goes in
    lu.assertNotIs(self.mock.get(PROGRESS .. ".vip_list").items[1], row)
    lu.assertEquals(self.mock.get(PROGRESS .. ".vip_item_3.dynamic_list_item_raw_text_entry"), "Buy ~COLOR_VIP~Example VIP Pass~s~")
    lu.assertEquals(self.mock.get(PROGRESS .. ".free_item_3.dynamic_list_item_raw_text_entry"), "")
end

function TestRewardsExample:test_rank_completing_pass_sets_own_total_line()
    self:RunAdmin("vip")

    self:RunAdmin("rank", "20")

    lu.assertEquals(
        self:CallOnPass(function(pass)
            return pass:GetTotalText()
        end),
        "Example VIP Pass Completed"
    )
end

function TestRewardsExample:test_saves_state_in_kvp()
    self:RunAdmin("rank", "20")

    local kvp = self.mock.kvp["server:" .. EXAMPLE]
    lu.assertNotNil(kvp)
    lu.assertNotNil(kvp["example-rewards:license:" .. self.mock.serverId])
end

function TestRewardsExample:test_ends_warns_on_tile_before_pass_ends()
    self:RunAdmin("ends", "1")

    lu.assertStrContains(self.mock.get("mpProgress.toolTip"), "expires in")
end

function TestRewardsExample:test_ends_clears_pass_and_closes_tile_once_ended()
    self:RunAdmin("ends", "-1")

    lu.assertNil(self:Call(function(api)
        return api.GetPass()
    end))
    lu.assertEquals(self.mock.get("mpProgress.progressRewardsRankText"), "Closed")
end

function TestRewardsExample:test_pass_starting_while_player_plays_shows_new_pass_toast()
    self:RunAdmin("ends", "-1")
    local toasts = #self.mock.toasts

    self:RunAdmin("ends", "30")

    lu.assertNotNil(self:Call(function(api)
        return api.GetPass()
    end))
    lu.assertEquals(#self.mock.toasts, toasts + 1)
    lu.assertEquals(self:LastToast().text, "The Example Pass is now available.")
end

function TestRewardsExample:test_new_pass_starts_progress_over()
    self:RunAdmin("rank", "5")

    self:RunAdmin("starts", "3")
    self:RunAdmin("starts", "-1")

    lu.assertEquals(
        self:CallOnPass(function(pass)
            return pass:GetTitle()
        end),
        "Example Pass - Rank 0"
    )
end

TestRewardsExampleRestart = {}

function TestRewardsExampleRestart:setUp()
    TestRewardsExample.setUp(self)
    self:RunAdmin("rank", "20")
    self:RunAdmin("vip")
    self:RunRewards()
    self.toasts = #self.mock.toasts
    self.mock.stop("native-rewards")
    self.app.running = true
    Fixture.StartResource(self.mock, "resources/native-rewards")
    self.mock.trigger("onClientResourceStart", "native-rewards")
    self.mock.ticks(10)
end

TestRewardsExampleRestart.tearDown = TestRewardsExample.tearDown
TestRewardsExampleRestart.RunAdmin = TestRewardsExample.RunAdmin
TestRewardsExampleRestart.RunRewards = TestRewardsExample.RunRewards
TestRewardsExampleRestart.Call = TestRewardsExample.Call

function TestRewardsExampleRestart:test_closes_app_left_running()
    lu.assertFalse(self.app.running)
end

function TestRewardsExampleRestart:test_shows_no_new_pass_toast()
    lu.assertEquals(#self.mock.toasts, self.toasts)
end

function TestRewardsExampleRestart:test_example_sets_pass_again()
    local title = self:Call(function(api)
        return api.GetPass():GetTitle()
    end)

    lu.assertEquals(title, "Example VIP Pass - Rank 20")
end

os.exit(lu.LuaUnit.run())
