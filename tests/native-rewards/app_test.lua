-- Integration tests for native-rewards' app, run against the mock with a
-- consumer resource: the season page's fields, focus, the actions that arrive
-- as events and change nothing until a handler sets them, the VIP pages, the
-- tabs, the toasts, opening and closing, interrupts, the game launching the
-- app itself, the server's OpenFor and CloseFor and the core restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-rewards"
local CONSUMER <const> = "consumer"
local PROGRESS <const> = "season_rewards_data.progressPage"
local CHANNEL <const> = "ui_event_channel_rewards"

-- The events the consumer listens to
local EVENTS <const> = {
    "open",
    "close",
    "focus",
    "page",
    "info",
    "claim",
    "skip",
    "buyVip",
    "start",
}

-- A pass of seven ranks: rank 1 has a free reward with pictures and two VIP
-- rewards, rank 3 its own ruler text
local SAMPLE <const> = {
    name = "Frontier Pass",
    vipName = "Frontier VIP",
    rankCount = 7,
    ranks = {
        [1] = {
            free = {
                label = "Hat",
                description = "A fine hat.",
                icon = { "inventory_items_mp", "clothing_hat" },
                image = { "rewards_large", "hat" },
            },
            vip = { { label = "Fire Arrows" }, { label = "Moonshine" } },
        },
        [3] = { rulerText = "III" },
    },
}

--- Sets the sample pass as the consumer, with the keys the season page shows:
--- rank 1's progress, the claim, buyVip and skip prompts and an owned reward.
---@param api table The consumer's NativeRewards.
---@return table pass
local function setSamplePass(api)
    local pass = api.SetPass(SAMPLE)
    local rankOne = pass:GetRank(1)
    rankOne:Update({
        progressMin = 0,
        progressMax = 1000,
        progress = 400,
        progressText = "Rank 1 Progress - 400/1000 XP",
        progressEnabled = true,
    })
    pass:Update({
        title = "Frontier Pass - Rank 0",
        tooltip = "Earn XP.",
        totalText = "Frontier Pass Progress - 400/10000 XP",
    })
    rankOne:GetReward("free"):Update({
        prompt = "claim",
        tooltip = "Ready to claim.",
        priceText = "Retail Price $5.00",
    })
    rankOne:GetReward("vip"):Update({
        locked = true,
        enabled = false,
        prompt = "buyVip",
        promptText = "Buy ~COLOR_VIP~Frontier VIP~s~",
        priceText = "Frontier VIP Reward",
        priceColor = "COLOR_VIP",
        priceLock = true,
    })
    pass:GetRank(2):GetReward("free"):Update({
        prompt = "skip",
        promptText = "Unlock Rank ($5.00)",
    })
    rankOne:GetReward("vip", 2):SetOwned(true)
    return pass
end

--- Gives a test class a fresh mock with native-rewards and the consumer for
--- each test, and the helpers its tests use.
---@param class table The test class.
---@param options table? withPass: set the sample pass; open: open the app.
local function useRewards(class, options)
    options = options or {}

    function class:setUp()
        local Mock = Fixture.NewMock()
        self.mock = Mock
        self.effects = {}
        Mock.globals.AnimpostfxPlay = function(name)
            self.effects[name] = true
        end
        Mock.globals.AnimpostfxStop = function(name)
            self.effects[name] = nil
        end
        Mock.globals.GetFrameTime = function()
            return 0.05
        end

        Fixture.StartLibrary(Mock)
        -- The game makes the app's state machine when the app launches
        Mock.globals.UiStateMachineCreate("rewards", 0)
        self.app = Mock.GetApp("rewards")
        Fixture.StartResource(Mock, CORE)
        Mock.start(CONSUMER, { "resources/native-rewards/client/api.lua" })
        self.server = Mock.startServer(CONSUMER, { "resources/native-rewards/server/api.lua" })

        self.heard = {}
        self.answers = {}
        self:Call(function(api)
            for _, name in ipairs(EVENTS) do
                api.AddEventHandler(name, function(event)
                    self.heard[name] = self.heard[name] or {}
                    table.insert(self.heard[name], event)
                    if self.answers[name] then
                        self.answers[name](event)
                    end
                end)
            end
        end)

        if options.withPass then
            self.pass = self:Call(setSamplePass)
        end

        if options.open then
            self.opened = self:Open()
        end
    end

    function class:tearDown()
        self.mock.convars.native_rewards_trace = nil
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Calls body as the consumer, with its NativeRewards.
    ---@param body function Gets NativeRewards.
    ---@return any ... What body returns.
    function class:Call(body)
        return Fixture.CallApi(self.mock, CONSUMER, "NativeRewards", body)
    end

    --- Gets the sample pass's reward, as the consumer's handle.
    ---@param rank integer
    ---@param track string "free" or "vip".
    ---@param slot integer?
    ---@return table reward
    function class:GetReward(rank, track, slot)
        return self:Call(function()
            return self.pass:GetRank(rank):GetReward(track, slot)
        end)
    end

    --- Calls a handle's method as the consumer, then runs a frame.
    ---@param handle table
    ---@param method string
    ---@param ... any Its arguments.
    ---@return any result
    function class:CallOn(handle, method, ...)
        local arguments = table.pack(...)
        local result = self:Call(function()
            return handle[method](handle, table.unpack(arguments, 1, arguments.n))
        end)
        self.mock.ticks(1)
        return result
    end

    --- Opens the app as the consumer, in a thread, and runs frames until it
    --- returns.
    ---@param openOptions table?
    ---@return boolean ok
    ---@return string? reason
    function class:Open(openOptions)
        local results
        self.mock.spawn(CONSUMER, function()
            results = table.pack(self.mock.resources[CONSUMER].env.NativeRewards.Open(openOptions))
        end)
        for _ = 1, 100 do
            self.mock.tick()
            if results then
                break
            end
        end

        lu.assertNotNil(results, "Open returns")
        self.mock.ticks(1)
        return table.unpack(results, 1, results.n)
    end

    --- Closes the app as the consumer, then runs frames.
    function class:Close()
        self:Call(function(api)
            api.Close()
        end)
        self.mock.ticks(2)
    end

    --- Reads a field under season_rewards_data.
    ---@param name string
    ---@return any
    function class:Root(name)
        return self.mock.get("season_rewards_data." .. name)
    end

    --- Reads a field under the progress page.
    ---@param name string
    ---@return any
    function class:Page(name)
        return self.mock.get(PROGRESS .. "." .. name)
    end

    --- Reads a label field's text.
    ---@param name string The field under the progress page.
    ---@return string
    function class:PageLabel(name)
        return self.mock.globals.GetStringFromHashKey(self:Page(name))
    end

    --- Gets a list's entries.
    ---@param name string "rank_list" or "vip_list".
    ---@return table[] items
    function class:GetList(name)
        local list = self:Page(name)
        return type(list) == "table" and list.items or {}
    end

    --- Posts a UI event to the app's channel and lets the app handle it.
    ---@param event string The event type.
    ---@param parameter string? The hash parameter.
    ---@param container string? The container's path under the progress page.
    ---@param intParam integer?
    function class:Send(event, parameter, container, intParam)
        local record = container and self:Page(container)
        self.mock.PostUiEvent(CHANNEL, {
            event = event,
            hash = parameter or 0,
            datastore = type(record) == "table" and record.id or 0,
            intParam = intParam,
        })
        self.mock.ticks(4)
    end

    --- Gets the last event the consumer heard by a name.
    ---@param name string
    ---@return table? event
    function class:Last(name)
        local list = self.heard[name]
        return list and list[#list]
    end

    --- Counts the events the consumer heard by a name.
    ---@param name string
    ---@return integer
    function class:Count(name)
        return self.heard[name] and #self.heard[name] or 0
    end

    --- Gets the unsigned hash of a name.
    ---@param name string
    ---@return integer
    function class:Hash(name)
        return self.mock.u32(self.mock.joaat(name))
    end

    --- Checks whether the app is open, as the consumer asks.
    ---@return boolean
    function class:IsOpen()
        return self:Call(function(api)
            return api.IsOpen()
        end)
    end
end

TestRewardsStart = {}
useRewards(TestRewardsStart)

function TestRewardsStart:test_config_names_only_library_settings()
    lu.assertNotStrContains(Fixture.GetLogSince(self.mock), "NativeLib.Set")
end

function TestRewardsStart:test_Open_refuses_when_no_pass_is_set()
    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "noPass")
end

function TestRewardsStart:test_Open_refuses_once_pass_is_cleared()
    self:Call(function(api)
        api.SetPass({ name = "Frontier Pass" }):Remove()
    end)

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "noPass")
end

TestRewardsSeasonPage = {}
useRewards(TestRewardsSeasonPage, { withPass = true, open = true })

function TestRewardsSeasonPage:test_Open_opens_on_season_page()
    lu.assertTrue(self.opened)
    lu.assertTrue(self.app.running)
    lu.assertEquals(self.app.entry or 0, 0)
end

function TestRewardsSeasonPage:test_open_is_heard()
    lu.assertEquals(self:Count("open"), 1)
end

function TestRewardsSeasonPage:test_plays_screen_effect_while_open()
    lu.assertTrue(self.effects.MP_RewardsExposureLoop)
end

function TestRewardsSeasonPage:test_vip_sets_vip_pass_owned()
    lu.assertFalse(self:Root("season_vip_pass_owned"))
end

function TestRewardsSeasonPage:test_title_sets_title()
    lu.assertEquals(self:Page("titleName"), "Frontier Pass - Rank 0")
end

function TestRewardsSeasonPage:test_seven_ranks_make_two_pages_with_tabs()
    lu.assertEquals(self:Page("tabCount"), 2)
    lu.assertEquals(self:Page("tabName"), "Ranks 1-5")
end

function TestRewardsSeasonPage:test_info_link_names_pass()
    lu.assertEquals(self:PageLabel("pass_more_info_label"), "Frontier Pass Info")
end

function TestRewardsSeasonPage:test_lists_hold_five_free_and_ten_vip_rewards()
    lu.assertEquals(#self:GetList("rank_list"), 5)
    lu.assertEquals(#self:GetList("vip_list"), 10)
end

function TestRewardsSeasonPage:test_each_list_uses_its_row_template()
    lu.assertEquals(self:GetList("rank_list")[1].template, "rank_entry")
    lu.assertEquals(self:GetList("vip_list")[1].template, "vip_entry")
end

function TestRewardsSeasonPage:test_icon_sets_slot_picture()
    lu.assertEquals(self:Page("free_item_1.textureTxd"), "inventory_items_mp")
    lu.assertEquals(self:Page("free_item_1.textureName"), "clothing_hat")
end

function TestRewardsSeasonPage:test_prompt_claim_shows_claim_prompt()
    lu.assertEquals(self:Page("free_item_1.dynamic_list_item_raw_text_entry"), "Claim")
    lu.assertEquals(self:Page("free_item_1.dynamic_list_item_select_hash"), self.mock.joaat("SR_UI_EVENT_RANK_ITEM"))
end

function TestRewardsSeasonPage:test_rank_progress_fills_its_rewards_bars()
    lu.assertEquals(self:Page("free_item_1.xpValue"), 400)
    lu.assertEquals(self:Page("free_item_1.xpMax"), 1000)
end

function TestRewardsSeasonPage:test_locked_and_enabled_set_slot()
    lu.assertTrue(self:Page("vip_item_1.locked"))
    lu.assertFalse(self:Page("vip_item_1.dynamic_list_item_enabled"))
end

function TestRewardsSeasonPage:test_prompt_buyVip_links_slot_to_purchase_page()
    lu.assertEquals(self:Page("vip_item_1.dynamic_list_item_link"), self.mock.joaat("to_vip_pass_purchase"))
    lu.assertEquals(self:Page("vip_item_1.dynamic_list_item_raw_text_entry"), "Buy ~COLOR_VIP~Frontier VIP~s~")
end

function TestRewardsSeasonPage:test_owned_sets_slot()
    lu.assertTrue(self:Page("vip_item_6.owned"))
end

function TestRewardsSeasonPage:test_prompt_skip_shows_skip_prompt_with_text()
    lu.assertEquals(self:Page("free_item_2.dynamic_list_item_select_hash"), self.mock.joaat("SR_UI_EVENT_RANK_ITEM_RANK_SKIP"))
    lu.assertEquals(self:Page("free_item_2.dynamic_list_item_raw_text_entry"), "Unlock Rank ($5.00)")
end

function TestRewardsSeasonPage:test_slot_without_prompt_shows_none_and_is_not_locked()
    lu.assertFalse(self:Page("free_item_3.dynamic_list_item_prompt_visible"))
    lu.assertFalse(self:Page("free_item_3.locked"))
end

function TestRewardsSeasonPage:test_ruler_starts_at_rulerStartText()
    lu.assertEquals(self:Page("rank_slot_0"), "0")
    lu.assertTrue(self:Page("rank_slot_0_enabled"))
end

function TestRewardsSeasonPage:test_rulerText_and_rulerEnabled_set_ruler()
    lu.assertEquals(self:Page("rank_slot_3"), "III")
    lu.assertFalse(self:Page("rank_slot_1_enabled"))
end

function TestRewardsSeasonPage:test_total_line_comes_from_its_three_keys()
    lu.assertEquals(self:Page("rank_total_xp_text"), "Frontier Pass Progress - 400/10000 XP")
    lu.assertTrue(self:Page("rank_total_xp_visible"))
    lu.assertFalse(self:Page("rank_total_xp_enabled"))
end

function TestRewardsSeasonPage:test_shows_pass_tooltip_with_nothing_focused()
    lu.assertEquals(self:Root("tooltipRawText"), "Earn XP.")
end

TestRewardsFocus = {}
useRewards(TestRewardsFocus, { withPass = true, open = true })

function TestRewardsFocus:test_focus_is_heard_with_rank_and_reward()
    self:Send("ITEM_FOCUSED", 0, "free_item_1")

    local event = self:Last("focus")
    lu.assertEquals(event.rank.number, 1)
    lu.assertEquals(event.reward.track, "free")
    lu.assertEquals(event.reward.slot, 1)
end

function TestRewardsFocus:test_shows_focused_reward_label_and_description()
    self:Send("ITEM_FOCUSED", 0, "free_item_1")

    lu.assertEquals(self:PageLabel("label"), "Hat")
    lu.assertEquals(self:PageLabel("description"), "A fine hat.")
end

function TestRewardsFocus:test_shows_focused_reward_tooltip_and_price_line()
    self:Send("ITEM_FOCUSED", 0, "free_item_1")

    lu.assertEquals(self:Root("tooltipRawText"), "Ready to claim.")
    lu.assertEquals(self:Page("retailPrice"), "Retail Price $5.00")
end

function TestRewardsFocus:test_shows_focused_reward_rank_line()
    self:Send("ITEM_FOCUSED", 0, "free_item_1")

    lu.assertEquals(self:Page("rank_xp_text"), "Rank 1 Progress - 400/1000 XP")
    lu.assertTrue(self:Page("rank_xp_visible"))
    lu.assertTrue(self:Page("rank_xp_enabled"))
end

function TestRewardsFocus:test_progressVisible_false_hides_focused_reward_rank_line()
    self:Send("ITEM_FOCUSED", 0, "free_item_1")

    self:Call(function()
        self.pass:GetRank(1):SetProgressVisible(false)
    end)
    self.mock.ticks(1)

    lu.assertFalse(self:Page("rank_xp_visible"))
end

function TestRewardsFocus:test_shows_focused_reward_image_behind_page()
    self:Send("ITEM_FOCUSED", 0, "free_item_1")

    self.mock.ticks(20)

    lu.assertEquals(self:Page("largeTextureTxd"), self.mock.joaat("rewards_large"))
    lu.assertEquals(self:Page("largeTextureName"), self.mock.joaat("hat"))
end

function TestRewardsFocus:test_priceColor_and_priceLock_set_price_line()
    self:Send("ITEM_FOCUSED", 0, "vip_item_1")

    lu.assertEquals(self:Page("retailPriceColor"), "COLOR_VIP")
    lu.assertTrue(self:Page("retailPriceLockVisible"))
end

function TestRewardsFocus:test_shows_pass_tooltip_when_reward_has_none()
    self:Send("ITEM_FOCUSED", 0, "vip_item_1")

    lu.assertEquals(self:Root("tooltipRawText"), "Earn XP.")
end

function TestRewardsFocus:test_unfocus_clears_details()
    self:Send("ITEM_FOCUSED", 0, "free_item_1")

    self:Send("ITEM_UNFOCUSED")

    lu.assertFalse(self:Page("rank_xp_visible"))
    lu.assertEquals(self:Page("label"), 0)
end

function TestRewardsFocus:test_focus_is_heard_without_reward_when_unfocused()
    self:Send("ITEM_FOCUSED", 0, "free_item_1")

    self:Send("ITEM_UNFOCUSED")

    lu.assertNil(self:Last("focus").reward)
end

TestRewardsClaim = {}
useRewards(TestRewardsClaim, { withPass = true, open = true })

--- Refuses every claim with a reason, then focuses and claims the hat.
function TestRewardsClaim:ClaimRefused()
    self.answers.claim = function(event)
        event:Refuse("You can't claim this.")
    end
    self:Send("ITEM_FOCUSED", 0, "free_item_1")
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_RANK_ITEM", "free_item_1")
end

--- Owns each reward claimed, then claims the hat.
function TestRewardsClaim:ClaimOwned()
    self.answers.claim = function(event)
        event.reward:Update({ owned = true, prompt = false })
    end
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_RANK_ITEM", "free_item_1")
    self.mock.ticks(2)
end

function TestRewardsClaim:test_claim_is_heard_with_pass_rank_and_reward()
    self:ClaimRefused()

    local event = self:Last("claim")
    lu.assertNotNil(event)
    lu.assertEquals(event.reward.rank, 1)
    lu.assertNotNil(event.pass)
end

function TestRewardsClaim:test_refused_claim_changes_nothing()
    self:ClaimRefused()

    lu.assertFalse(self:CallOn(self:GetReward(1, "free"), "GetOwned"))
end

function TestRewardsClaim:test_refused_claim_shows_why()
    self:ClaimRefused()

    lu.assertStrContains(self:Root("tooltipRawText"), "You can't claim this.")
end

function TestRewardsClaim:test_moving_focus_clears_refusal()
    self:ClaimRefused()

    self:Send("ITEM_FOCUSED", 0, "free_item_2")

    lu.assertNotStrContains(self:Root("tooltipRawText"), "claim this")
end

function TestRewardsClaim:test_handler_owning_reward_redraws_it()
    self:ClaimOwned()

    lu.assertTrue(self:Page("free_item_1.owned"))
    lu.assertFalse(self:Page("free_item_1.dynamic_list_item_prompt_visible"))
end

function TestRewardsClaim:test_claims_again_after_refusal()
    self:ClaimRefused()

    self:ClaimOwned()

    lu.assertEquals(self:Count("claim"), 2)
end

function TestRewardsClaim:test_plays_claim_sound_each_time_reward_is_owned()
    local sounds = #self.mock.sounds

    self:CallOn(self:GetReward(1, "free"), "SetOwned", true)
    self:CallOn(self:GetReward(3, "free"), "SetOwned", true)

    lu.assertEquals(#self.mock.sounds, sounds + 2)
    lu.assertEquals(self.mock.sounds[#self.mock.sounds], "season_reward_minor_update@Season_Rewards_Sounds")
end

function TestRewardsClaim:test_stale_prompt_sends_nothing()
    self:ClaimOwned()
    local claims = self:Count("claim")

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_RANK_ITEM", "free_item_1")

    lu.assertEquals(self:Count("claim"), claims)
end

function TestRewardsClaim:test_slot_without_claim_prompt_sends_nothing()
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_RANK_ITEM", "free_item_3")

    lu.assertEquals(self:Count("claim"), 0)
end

function TestRewardsClaim:test_promptEnabled_false_turns_prompt_off()
    self:CallOn(self:GetReward(1, "free"), "Update", { promptEnabled = false })

    lu.assertFalse(self:Page("free_item_1.dynamic_list_item_prompt_enabled"))
end

function TestRewardsClaim:test_turned_off_prompt_sends_nothing()
    self:CallOn(self:GetReward(1, "free"), "Update", { promptEnabled = false })

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_RANK_ITEM", "free_item_1")

    lu.assertEquals(self:Count("claim"), 0)
end

function TestRewardsClaim:test_skip_is_heard_and_handler_change_shows()
    self.answers.skip = function(event)
        event.rank:SetRulerEnabled(true)
    end

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_RANK_ITEM_RANK_SKIP", "free_item_2")
    self.mock.ticks(1)

    lu.assertEquals(self:Last("skip").rank.number, 2)
    lu.assertTrue(self:Page("rank_slot_2_enabled"))
end

TestRewardsPrompts = {}
useRewards(TestRewardsPrompts, { withPass = true, open = true })

--- Focuses a reward and reads its row's prompt as the game's prompt control
--- shows it.
---@param container string The reward's container under the progress page.
---@return table prompt text, visible, enabled, hash, link.
function TestRewardsPrompts:Focus(container)
    self:Send("ITEM_FOCUSED", 0, container)
    return {
        text = self:Page(container .. ".dynamic_list_item_raw_text_entry"),
        visible = self:Page(container .. ".dynamic_list_item_prompt_visible"),
        enabled = self:Page(container .. ".dynamic_list_item_prompt_enabled"),
        hash = self:Page(container .. ".dynamic_list_item_select_hash"),
        link = self:Page(container .. ".dynamic_list_item_link"),
    }
end

--- Gets a list's rows, the entries the game made its widgets from.
---@param name string "rank_list" or "vip_list".
---@return table rows The list's first row and the list's row count.
function TestRewardsPrompts:Rows(name)
    local list = self:GetList(name)
    return { first = list[1], count = #list }
end

function TestRewardsPrompts:test_claimable_free_reward_shows_claim()
    local prompt = self:Focus("free_item_1")

    lu.assertEquals(prompt.text, "Claim")
    lu.assertTrue(prompt.visible)
    lu.assertTrue(prompt.enabled)
    lu.assertEquals(prompt.hash, self.mock.joaat("SR_UI_EVENT_RANK_ITEM"))
end

function TestRewardsPrompts:test_claimed_reward_shows_no_prompt()
    local prompt = self:Focus("vip_item_6")

    lu.assertEquals(prompt.text, "")
    lu.assertFalse(prompt.visible)
    lu.assertFalse(prompt.enabled)
    lu.assertEquals(prompt.hash, 0)
    lu.assertEquals(prompt.link, 0)
end

function TestRewardsPrompts:test_locked_vip_reward_shows_buy_vip_with_link()
    local prompt = self:Focus("vip_item_1")

    lu.assertEquals(prompt.text, "Buy ~COLOR_VIP~Frontier VIP~s~")
    lu.assertTrue(prompt.visible)
    lu.assertTrue(prompt.enabled)
    lu.assertEquals(prompt.hash, self.mock.joaat("SR_UI_EVENT_SCREEN_VIP_PURCHASE"))
    lu.assertEquals(prompt.link, self.mock.joaat("to_vip_pass_purchase"))
end

function TestRewardsPrompts:test_empty_tile_shows_no_prompt()
    local prompt = self:Focus("free_item_3")

    lu.assertEquals(prompt.text, "")
    lu.assertFalse(prompt.visible)
    lu.assertEquals(prompt.hash, 0)
end

function TestRewardsPrompts:test_each_focus_shows_its_own_reward_prompt()
    local free = self:Focus("free_item_1")
    local vip = self:Focus("vip_item_1")
    local again = self:Focus("free_item_1")

    lu.assertEquals(free.text, "Claim")
    lu.assertEquals(vip.text, "Buy ~COLOR_VIP~Frontier VIP~s~")
    lu.assertEquals(again, free)
end

function TestRewardsPrompts:test_free_focus_hides_vip_prompt_of_its_column()
    self:Focus("free_item_1")

    lu.assertFalse(self:Page("vip_item_1.dynamic_list_item_prompt_visible"))
    lu.assertEquals(self:Page("vip_item_1.dynamic_list_item_raw_text_entry"), "")
    lu.assertEquals(self:Page("vip_item_1.dynamic_list_item_select_hash"), 0)
    lu.assertEquals(self:Page("vip_item_1.dynamic_list_item_link"), 0)
end

function TestRewardsPrompts:test_vip_focus_hides_free_prompt_of_its_column()
    self:Focus("vip_item_1")

    lu.assertFalse(self:Page("free_item_1.dynamic_list_item_prompt_visible"))
    lu.assertEquals(self:Page("free_item_1.dynamic_list_item_select_hash"), 0)
    lu.assertEquals(self:Page("free_item_2.dynamic_list_item_select_hash"), 0)
end

function TestRewardsPrompts:test_hidden_prompt_keeps_enabled_state()
    self:Focus("vip_item_1")

    lu.assertTrue(self:Page("free_item_1.dynamic_list_item_prompt_enabled"))
end

function TestRewardsPrompts:test_unfocus_shows_every_reward_prompt()
    self:Focus("free_item_1")

    self:Send("ITEM_UNFOCUSED")

    lu.assertEquals(self:Page("vip_item_1.dynamic_list_item_raw_text_entry"), "Buy ~COLOR_VIP~Frontier VIP~s~")
    lu.assertTrue(self:Page("free_item_1.dynamic_list_item_prompt_visible"))
end

function TestRewardsPrompts:test_hidden_prompt_sends_nothing()
    self:Focus("free_item_2")

    self:Send("ITEM_SELECTED", 0, "free_item_1")

    lu.assertEquals(self:Count("claim"), 0)
end

function TestRewardsPrompts:test_change_while_focused_keeps_others_hidden()
    self:Focus("free_item_2")

    self:CallOn(self:GetReward(1, "free"), "Update", { owned = true, prompt = false })
    self:CallOn(self:GetReward(1, "vip"), "SetPromptText", "Get the VIP")
    self.mock.ticks(1)

    lu.assertEquals(self:Page("vip_item_1.dynamic_list_item_raw_text_entry"), "")
    lu.assertEquals(self:Page("free_item_2.dynamic_list_item_raw_text_entry"), "Unlock Rank ($5.00)")
end

function TestRewardsPrompts:test_trace_prints_events_and_focused_prompt()
    self.mock.convars.native_rewards_trace = "1"

    self:Focus("free_item_1")

    local log = table.concat(self.mock.log, "\n")
    lu.assertStrContains(log, "ITEM_FOCUSED")
    lu.assertStrContains(log, "rank 1 free")
    lu.assertStrContains(log, "'Claim' SR_UI_EVENT_RANK_ITEM")
end

function TestRewardsPrompts:test_trace_prints_rows_as_they_go_in()
    self.mock.convars.native_rewards_trace = "1"

    self:CallOn(self:GetReward(1, "vip"), "SetPromptText", "Get the VIP")
    self.mock.ticks(1)

    local log = table.concat(self.mock.log, "\n")
    lu.assertStrContains(log, "The vip list's rows went in")
    lu.assertStrContains(log, "'Get the VIP' SR_UI_EVENT_SCREEN_VIP_PURCHASE")
end

function TestRewardsPrompts:test_focus_inserts_no_row_again()
    local free = self:Rows("rank_list").first
    local vip = self:Rows("vip_list").first

    self:Focus("vip_item_1")
    self:Focus("free_item_2")

    lu.assertIs(self:Rows("rank_list").first, free)
    lu.assertIs(self:Rows("vip_list").first, vip)
end

function TestRewardsPrompts:test_changed_prompt_inserts_its_list_again()
    local free = self:Rows("rank_list").first
    local vip = self:Rows("vip_list").first

    self:CallOn(self:GetReward(1, "free"), "Update", { owned = true, prompt = false })
    self.mock.ticks(1)

    lu.assertNotIs(self:Rows("rank_list").first, free)
    lu.assertEquals(self:Rows("rank_list").count, 5)
    lu.assertIs(self:Rows("vip_list").first, vip)
end

function TestRewardsPrompts:test_changed_prompt_text_inserts_its_list_again()
    local vip = self:Rows("vip_list").first

    self:CallOn(self:GetReward(1, "vip"), "SetPromptText", "Get the VIP")
    self.mock.ticks(1)

    lu.assertNotIs(self:Rows("vip_list").first, vip)
    lu.assertEquals(self:Rows("vip_list").count, 10)
    lu.assertEquals(self:Page("vip_item_1.dynamic_list_item_raw_text_entry"), "Get the VIP")
end

function TestRewardsPrompts:test_other_change_inserts_no_row_again()
    local free = self:Rows("rank_list").first

    self:CallOn(self:GetReward(1, "free"), "SetTooltip", "Still ready.")
    self.mock.ticks(1)

    lu.assertIs(self:Rows("rank_list").first, free)
end

function TestRewardsPrompts:test_inserting_again_keeps_focused_column()
    self:Focus("free_item_2")

    self:CallOn(self:GetReward(2, "free"), "SetPrompt", false)
    self.mock.ticks(1)

    lu.assertEquals(self:Page("startRank"), 1)
end

function TestRewardsPrompts:test_prompt_changed_while_closed_shows_on_open()
    self:Close()
    local free = self:Rows("rank_list").first
    self:CallOn(self:GetReward(1, "free"), "Update", { owned = true, prompt = false })

    self:Open()

    lu.assertNotIs(self:Rows("rank_list").first, free)
    lu.assertFalse(self:Page("free_item_1.dynamic_list_item_prompt_visible"))
end

TestRewardsVipPages = {}
useRewards(TestRewardsVipPages, { withPass = true, open = true })

--- Opens the purchase page and buys the VIP track, a handler setting it.
function TestRewardsVipPages:BuyVip()
    self.answers.buyVip = function(event)
        event.pass:Update({ vip = true, buyEnabled = false })
    end
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_BUY_VIP_PASS")
    self.mock.ticks(2)
end

function TestRewardsVipPages:test_writes_purchase_page()
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")

    lu.assertEquals(self:Root("infoScreenPage"), 0)
    lu.assertEquals(self.mock.globals.GetStringFromHashKey(self:Root("infoScreenTitle")), "Purchase Frontier VIP")
end

function TestRewardsVipPages:test_page_texts_fill_in_pass_names()
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")

    lu.assertEquals(self:Root("infoScreenBody1"), "Purchase the Frontier VIP to unlock exclusive rewards.")
    lu.assertStrContains(self:Root("infoScreenBody2"), "until the pass ends")
end

function TestRewardsVipPages:test_pages_show_game_pictures_by_default()
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")

    lu.assertEquals(self:Root("infoScreenBgTextureDict"), "vip_pass_pop_up_purchase_confirmation_bg")
    lu.assertEquals(self:Root("infoScreenLogoTexture"), "vip_pass_pop_up_header")
end

function TestRewardsVipPages:test_purchase_page_shows_buy_prompt()
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")

    lu.assertEquals(self:Root("infoScreenBuyPromptText"), "Buy ~COLOR_VIP~Frontier VIP~s~")
    lu.assertTrue(self:Root("infoScreenBuyPromptEnabled"))
end

function TestRewardsVipPages:test_info_is_heard_with_page()
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")

    lu.assertEquals(self:Last("info").page, "purchase")
end

function TestRewardsVipPages:test_refused_purchase_shows_why_under_page_text()
    self.answers.buyVip = function(event)
        event:Refuse("You can't afford this.")
    end
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_BUY_VIP_PASS")

    lu.assertNotNil(self:Last("buyVip"))
    lu.assertStrContains(self:Root("infoScreenBody2"), "You can't afford this.")
end

function TestRewardsVipPages:test_handler_setting_vip_moves_on_to_welcome_page()
    self:BuyVip()

    lu.assertEquals(self.app.transitions[#self.app.transitions], self:Hash("to_vip_pass_welcome"))
    lu.assertEquals(self:Root("infoScreenPage"), 1)
end

function TestRewardsVipPages:test_writes_welcome_page_and_vip_track()
    self:BuyVip()

    lu.assertEquals(self:Root("infoScreenBody1"), "Welcome to the Frontier VIP!")
    lu.assertTrue(self:Root("season_vip_pass_owned"))
end

function TestRewardsVipPages:test_welcome_page_has_no_buy_prompt()
    self:BuyVip()

    lu.assertFalse(self:Root("infoScreenBuyPromptEnabled"))
    lu.assertEquals(self:Root("infoScreenBuyPromptText"), "")
end

function TestRewardsVipPages:test_info_page_text_fills_in_ends()
    self:CallOn(self.pass, "Update", { ends = "Dec 1, 2026" })

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_MORE_INFO")

    lu.assertEquals(self:Root("infoScreenPage"), 2)
    lu.assertStrContains(self:Root("infoScreenBody2"), "available until Dec 1, 2026.")
end

function TestRewardsVipPages:test_page_texts_set_show_as_they_are()
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_MORE_INFO")

    self:CallOn(self.pass, "Update", {
        infoTitle = "About",
        infoBody = "Rewards for every rank.",
        infoText = "Until {date}.",
    })

    lu.assertEquals(self.mock.globals.GetStringFromHashKey(self:Root("infoScreenTitle")), "About")
    lu.assertEquals(self:Root("infoScreenBody1"), "Rewards for every rank.")
    lu.assertEquals(self:Root("infoScreenBody2"), "Until {date}.")
end

function TestRewardsVipPages:test_pages_pictures_and_buy_prompt_are_set()
    self:CallOn(self.pass, "Update", { purchaseImage = { "my_dict", "my_bg" }, buyText = "Join" })

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")

    lu.assertEquals(self:Root("infoScreenBgTextureDict"), "my_dict")
    lu.assertEquals(self:Root("infoScreenBuyPromptText"), "Join")
end

function TestRewardsVipPages:test_turned_off_buy_prompt_sends_nothing()
    self:Send("ITEM_SELECTED", "SR_UI_EVENT_SCREEN_VIP_PURCHASE")
    self:CallOn(self.pass, "SetBuyEnabled", false)

    self:Send("ITEM_SELECTED", "SR_UI_EVENT_BUY_VIP_PASS")

    lu.assertEquals(self:Count("buyVip"), 0)
end

TestRewardsPages = {}
useRewards(TestRewardsPages, { withPass = true, open = true })

--- Moves to the next page with the tab, as the UI does.
function TestRewardsPages:NextTab()
    self:Send("ITEM_FOCUSED", 0, "free_item_1")
    self.mock.set(PROGRESS .. ".tabIndex", 1)
    self:Send("TAB_PAGE_INCREMENT")
end

function TestRewardsPages:test_tab_moves_to_next_page_and_page_is_heard()
    self:NextTab()

    lu.assertEquals(self:Page("tabName"), "Ranks 6-10")
    lu.assertEquals(self:Last("page").page, 2)
end

function TestRewardsPages:test_next_page_ruler_starts_at_rank_before_it()
    self:NextTab()

    lu.assertEquals(self:Page("rank_slot_0"), "5")
    lu.assertEquals(#self:GetList("rank_list"), 5)
end

function TestRewardsPages:test_tabs_name_pages()
    self:NextTab()

    self:CallOn(self.pass, "SetTabs", { "Novice", "Expert" })

    lu.assertEquals(self:Page("tabName"), "Expert")
end

function TestRewardsPages:test_change_redraws_page_in_place()
    self:NextTab()

    self:CallOn(self:GetReward(6, "free"), "Update", {
        label = "Coat",
        icon = { "inventory_items_mp", "coat" },
    })

    lu.assertEquals(self:Page("free_item_1.textureName"), "coat")
end

function TestRewardsPages:test_more_ranks_add_page()
    self:CallOn(self.pass, "SetRankCount", 12)

    lu.assertEquals(self:Page("tabCount"), 3)
    lu.assertNotNil(self:CallOn(self.pass, "GetRank", 15))
end

TestRewardsToasts = {}
useRewards(TestRewardsToasts, { withPass = true, open = true })

--- Shows the rank-up toast for rank 6 in the VIP color.
---@return boolean ok
function TestRewardsToasts:ShowRankUp()
    self:CallOn(self.pass, "SetColor", "COLOR_VIP")
    return self:CallOn(self.pass, "ShowRankUp", 6)
end

function TestRewardsToasts:test_ShowRankUp_shows_toast_in_pass_color()
    local toasts = #self.mock.toasts

    lu.assertTrue(self:ShowRankUp())

    local toast = self.mock.toasts[#self.mock.toasts]
    lu.assertEquals(#self.mock.toasts, toasts + 1)
    lu.assertEquals(toast.text, "You reached Rank 6.")
    lu.assertEquals(toast.title, "~COLOR_VIP~Frontier Pass~s~")
end

function TestRewardsToasts:test_rank_up_toast_prompt_sends_rank_to_app()
    self:ShowRankUp()

    local toast = self.mock.toasts[#self.mock.toasts]
    lu.assertEquals(toast.hash, self:Hash("NATIVE_REWARDS_RANK_UP"))
    lu.assertEquals(toast.int, 6)
    lu.assertEquals(toast.app, self:Hash("rewards"))
end

function TestRewardsToasts:test_ShowNewPass_shows_toast_opening_its_page()
    local ok = self:CallOn(self.pass, "ShowNewPass", { page = "vip", text = "A new pass!" })

    local toast = self.mock.toasts[#self.mock.toasts]
    lu.assertTrue(ok)
    lu.assertEquals(toast.text, "A new pass!")
    lu.assertEquals(toast.entry, self:Hash("rewards_vip_startpoint"))
end

function TestRewardsToasts:test_ShowRankUp_takes_last_rank_up_toast_off()
    self:ShowRankUp()

    self:CallOn(self.pass, "ShowRankUp", 7)

    lu.assertEquals(#self.mock.removedToasts, 1)
end

function TestRewardsToasts:test_toast_prompt_moves_page_to_its_rank()
    self:Send("FEED_MESSAGE_INTERACTED", "NATIVE_REWARDS_RANK_UP", nil, 8)

    lu.assertEquals(self:Page("tabName"), "Ranks 6-10")
    lu.assertEquals(self:Page("startRank"), 2)
end

TestRewardsClosing = {}
useRewards(TestRewardsClosing, { withPass = true, open = true })

--- Closes the app as the player does.
function TestRewardsClosing:CloseAsPlayer()
    self.app.running = false
    self.mock.ticks(2)
end

function TestRewardsClosing:test_player_closing_app_ends_session()
    self:CloseAsPlayer()

    lu.assertEquals(self:Last("close").reason, "back")
    lu.assertFalse(self:IsOpen())
end

function TestRewardsClosing:test_screen_effect_stops_when_closed()
    self:CloseAsPlayer()

    lu.assertNil(self.effects.MP_RewardsExposureLoop)
end

function TestRewardsClosing:test_Open_opens_info_page_with_its_entry()
    self:CloseAsPlayer()

    local ok = self:Open({ page = "info" })

    lu.assertTrue(ok)
    lu.assertEquals(self.app.entry, self:Hash("rewards_vip_info"))
    lu.assertEquals(self:Root("infoScreenPage"), 2)
    lu.assertEquals(self:Last("info").page, "info")
end

function TestRewardsClosing:test_Open_refuses_when_open()
    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "open")
end

function TestRewardsClosing:test_Close_closes_app_and_says_why()
    self:Close()

    lu.assertEquals(self:Last("close").reason, "script")
    lu.assertFalse(self.app.running)
end

function TestRewardsClosing:test_Open_opens_vip_purchase_page_on_rank_given()
    self:Close()

    local ok = self:Open({ page = "vip", rank = 7 })

    lu.assertTrue(ok)
    lu.assertEquals(self.app.entry, self:Hash("rewards_vip_startpoint"))
    lu.assertEquals(self:Page("tabName"), "Ranks 6-10")
    lu.assertEquals(self:Page("startRank"), 1)
end

function TestRewardsClosing:test_Open_refuses_unknown_page()
    self:Close()

    local ok, reason = self:Open({ page = "nope" })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "unknownPage")
end

TestRewardsInterrupts = {}
useRewards(TestRewardsInterrupts, { withPass = true })

--- Calls body as native-rewards, with its copy of native-lib.
---@param body function Gets NativeLib.
function TestRewardsInterrupts:CallLibrary(body)
    Fixture.CallApi(self.mock, "native-rewards", "NativeLib", body)
end

function TestRewardsInterrupts:test_Open_refuses_while_interrupt_applies()
    self.mock.ped.dead = true

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "dead")
end

function TestRewardsInterrupts:test_Open_opens_once_interrupt_ends()
    self.mock.ped.dead = true
    self:Open()
    self.mock.ped.dead = nil

    local ok = self:Open()

    lu.assertTrue(ok)
end

function TestRewardsInterrupts:test_damage_closes_app()
    self:Open()

    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", { 1, 0, 0, 0, 0, 0, 0, 0, 0 })
    self.mock.ticks(3)

    lu.assertEquals(self:Last("close").reason, "interrupt")
    lu.assertFalse(self.app.running)
end

function TestRewardsInterrupts:test_turning_suite_uis_off_closes_app()
    self:Open()

    self:CallLibrary(function(lib)
        lib.Interrupts.Disable("Cutscene")
    end)
    self.mock.ticks(3)

    lu.assertEquals(self:Last("close").reason, "disabled")
    lu.assertFalse(self.app.running)
end

function TestRewardsInterrupts:test_Open_opens_once_suite_uis_are_on_again()
    self:CallLibrary(function(lib)
        lib.Interrupts.Disable("Cutscene")
    end)
    self.mock.ticks(3)

    self:CallLibrary(function(lib)
        lib.Interrupts.Enable()
    end)
    self.mock.ticks(10)

    lu.assertTrue(self:Open())
end

function TestRewardsInterrupts:test_game_launch_starts_session_without_launching_again()
    local launches = self.app.launches

    self.app.running = true
    self.mock.ticks(10)

    lu.assertTrue(self:IsOpen())
    lu.assertEquals(self.app.launches, launches)
end

function TestRewardsInterrupts:test_toast_launch_opens_on_toast_rank()
    self:CallOn(self.pass, "SetRankCount", 12)
    self.mock.PostUiEvent(CHANNEL, {
        event = "FEED_MESSAGE_INTERACTED",
        hash = "NATIVE_REWARDS_RANK_UP",
        intParam = 12,
    })

    self.app.running = true
    self.mock.ticks(10)

    lu.assertEquals(self:Page("tabName"), "Ranks 11-15")
    lu.assertEquals(self:Page("startRank"), 1)
end

function TestRewardsInterrupts:test_game_launch_closes_when_interrupt_applies()
    self.mock.ped.dead = true

    self.app.running = true
    self.mock.ticks(10)

    lu.assertFalse(self:IsOpen())
    lu.assertFalse(self.app.running)
end

function TestRewardsInterrupts:test_stopping_consumer_closes_app_with_its_pass()
    self:Open()

    self.mock.stop(CONSUMER)
    self.mock.ticks(3)

    lu.assertFalse(self.app.running)
end

TestRewardsServer = {}
useRewards(TestRewardsServer, { withPass = true })

function TestRewardsServer:test_OpenFor_opens_app_on_player_screen()
    self.mock.run("server:" .. CONSUMER, self.server.NativeRewards.OpenFor, self.mock.serverId, {
        page = "buy",
    })
    self.mock.ticks(10)

    lu.assertTrue(self:IsOpen())
    lu.assertEquals(self.app.entry, self:Hash("rewards_vip"))
end

function TestRewardsServer:test_CloseFor_closes_app()
    self.mock.run("server:" .. CONSUMER, self.server.NativeRewards.OpenFor, self.mock.serverId, {
        page = "buy",
    })
    self.mock.ticks(10)

    self.mock.run("server:" .. CONSUMER, self.server.NativeRewards.CloseFor, self.mock.serverId)
    self.mock.ticks(3)

    lu.assertFalse(self:IsOpen())
end

TestRewardsRestart = {}
useRewards(TestRewardsRestart, { withPass = true, open = true })

function TestRewardsRestart:test_closes_app_when_core_stops()
    self.mock.stop("native-rewards")

    lu.assertFalse(self.app.running)
end

function TestRewardsRestart:test_closes_app_left_running_when_core_starts()
    self.mock.stop("native-rewards")
    self.app.running = true

    Fixture.StartResource(self.mock, CORE)
    self.mock.trigger("onClientResourceStart", "native-rewards")
    self.mock.ticks(10)

    lu.assertFalse(self.app.running)
end

os.exit(lu.LuaUnit.run())
