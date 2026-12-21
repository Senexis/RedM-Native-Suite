-- Integration tests for native-emotes' wheel, run against the mock with two
-- consumer resources: loading, adding emotes, opening on the game's prompt,
-- focus, cycling, favorites, every field's key, using on release, reopening on
-- favorites, slot buttons, the inventory helpers, interrupts, a busy state
-- machine, before handlers, Manage, updates, removal, stopping and restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")
local EmoteWheel = require("support.emotes")

local CORE <const> = "resources/native-emotes"
local API <const> = "resources/native-emotes/client/api.lua"

-- The events the consumer records
local EVENTS <const> = { "use", "favorite", "cycle", "manage", "open", "close" }

-- The kit emotes the sample uses
local HAT_TIP <const> = "KIT_EMOTE_GREET_HAT_TIP_1"

-- The emote types the game equips kit emotes for
local GREETS <const> = 3

--- Starts native-lib, native-emotes and the consumers "consumer" and "other",
--- with "consumer" recording its events. The wheel's block hasn't loaded yet.
---@return table Mock
---@return table game The game table of tests/mocks/emotes.lua.
---@return table events The consumer's events, as lists by name.
local function startEmotes()
    local Mock = Fixture.NewMock()
    local game = require("mocks.emotes").Install(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("consumer", { API })
    Mock.start("other", { API })

    local events = {}
    Fixture.CallApi(Mock, "consumer", "NativeEmotes", function(api)
        for _, name in ipairs(EVENTS) do
            events[name] = {}
            api.AddEventHandler(name, function(event)
                events[name][#events[name] + 1] = event
            end)
        end
    end)
    return Mock, game, events
end

--- Calls body as a consumer, with its NativeEmotes.
---@param Mock table The mock.
---@param resource string "consumer" or "other".
---@param body function Gets NativeEmotes.
---@return any ... What body returns.
local function callEmotes(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeEmotes", body)
end

--- Adds the sample emotes: the consumer's hat tip (a greet), Sit Down (an
--- action with a handler) and point (an action, first by its order), and the
--- other resource's own sit.
---@param Mock table The mock.
---@return table[] used The events Sit Down's handler got.
local function addSample(Mock)
    local used = {}
    callEmotes(Mock, "consumer", function(api)
        api.AddEmote({
            id = "hat_tip",
            category = "greets",
            emote = HAT_TIP,
            image = { "multiwheel_emotes", "EMOTE_GREET_TIP_HAT" },
        })
        api.AddEmote({
            id = "sit",
            category = "actions",
            label = "Sit Down",
            description = "Sit on the ground.",
            image = { "my_textures", "sit" },
            onUse = function(event)
                used[#used + 1] = event
            end,
        })
        api.AddEmote({
            id = "point",
            category = "actions",
            emote = "KIT_EMOTE_ACTION_POINT_1",
            order = 1,
        })
    end)
    callEmotes(Mock, "other", function(api)
        api.AddEmote({
            id = "sit",
            category = "actions",
            label = "Other Sit",
            onUse = function() end,
        })
    end)
    return used
end

--- Makes a test class with a loaded wheel and the sample emotes.
---@return table class
local function newSampleClass()
    local class = {}

    function class:setUp()
        self.mock, self.game, self.events = startEmotes()
        self.mock.ticks(3)
        self.used = addSample(self.mock)
    end

    function class:tearDown()
        Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
    end

    --- Calls body as "consumer", with its NativeEmotes.
    ---@param body function Gets NativeEmotes.
    ---@return any ... What body returns.
    function class:CallConsumer(body)
        return callEmotes(self.mock, "consumer", body)
    end

    --- Calls body as "consumer" with one of its emotes' handles.
    ---@param id string The emote's id.
    ---@param body function Gets the handle and NativeEmotes.
    ---@return any ... What body returns.
    function class:OnEmote(id, body)
        return callEmotes(self.mock, "consumer", function(api)
            return body(api.GetEmote(id), api)
        end)
    end

    --- Checks whether the wheel is open.
    ---@return boolean
    function class:IsOpen()
        return self:CallConsumer(function(api)
            return api.IsOpen()
        end)
    end

    --- Opens the wheel from code, then runs a frame.
    ---@return boolean ok
    ---@return string? reason
    function class:Open()
        local ok, reason = self:CallConsumer(function(api)
            return api.Open()
        end)
        self.mock.tick()
        return ok, reason
    end

    --- Reads a field of the wheel.
    ---@param path string
    ---@return any
    function class:Read(path)
        return EmoteWheel.Read(self.mock, path)
    end

    --- Focuses a slot.
    ---@param slot integer 0 actions, 1 taunts, 2 reactions, 3 greets.
    function class:Focus(slot)
        EmoteWheel.Send(self.mock, "ITEM_FOCUSED", "EMOTES_MENU_SLOT", slot)
    end

    --- Uses one of the wheel's prompts.
    ---@param hash string The prompt's hash name.
    function class:Select(hash)
        EmoteWheel.Send(self.mock, "ITEM_SELECTED", hash)
    end

    return class
end

TestEmotesLoading = {}

function TestEmotesLoading:setUp()
    self.mock = startEmotes()
end

function TestEmotesLoading:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestEmotesLoading:test_Open_refuses_before_block_loads()
    local ok, reason = callEmotes(self.mock, "consumer", function(api)
        return api.Open()
    end)

    lu.assertFalse(ok)
    lu.assertEquals(reason, "loading")
end

function TestEmotesLoading:test_enters_flow_block_at_zero_once_loaded()
    self.mock.ticks(3)

    local flow = self.mock.flows[EmoteWheel.FLOW_BLOCK]
    lu.assertEquals(flow and flow.entered, 0)
end

function TestEmotesLoading:test_creates_state_machine_once_loaded()
    self.mock.ticks(3)

    lu.assertNotNil(self.mock.machines[EmoteWheel.STATE_MACHINE])
end

function TestEmotesLoading:test_says_no_emotes_in_any_slot()
    self.mock.ticks(3)

    lu.assertEquals(EmoteWheel.Read(self.mock, "bottom_info_text"), "No Emotes in any slot")
end

function TestEmotesLoading:test_turns_Manage_on()
    self.mock.ticks(3)

    lu.assertTrue(EmoteWheel.Read(self.mock, "canOpenManageEmotes"))
end

function TestEmotesLoading:test_equips_nothing_by_default()
    self.mock.ticks(3)

    lu.assertEquals(EmoteWheel.CountNative(self.mock, 0xBB6EA5D59E926095), 0) -- _SET_EQUIPPED_EMOTE
end

function TestEmotesLoading:test_config_names_only_settings_library_has()
    self.mock.ticks(3)

    lu.assertNotStrContains(Fixture.GetLogSince(self.mock), "NativeLib.Set")
end

TestEmotesAdding = {}

function TestEmotesAdding:setUp()
    self.mock = startEmotes()
    self.mock.ticks(3)
end

function TestEmotesAdding:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Adds an emote as "consumer".
---@param definition table
---@return table? emote
function TestEmotesAdding:Add(definition)
    return callEmotes(self.mock, "consumer", function(api)
        return api.AddEmote(definition)
    end)
end

function TestEmotesAdding:test_adds_kit_emote_with_game_texts()
    lu.assertNotNil(self:Add({ id = "hat_tip", category = "greets", emote = HAT_TIP }))
end

function TestEmotesAdding:test_adds_emote_with_handler()
    lu.assertNotNil(self:Add({
        id = "sit",
        category = "actions",
        label = "Sit Down",
        onUse = function() end,
    }))
end

function TestEmotesAdding:test_adds_emote_without_kit_emote_or_handler()
    lu.assertNotNil(self:Add({ id = "none", category = "actions", label = "None" }))
end

function TestEmotesAdding:test_refuses_wrong_category()
    lu.assertNil(self:Add({ id = "bad", category = "dances", label = "Bad", emote = "X" }))
end

function TestEmotesAdding:test_refuses_key_emotes_do_not_have()
    lu.assertNil(self:Add({
        id = "reacts",
        category = "actions",
        label = "Reacts",
        reaction = "greet",
    }))
end

function TestEmotesAdding:test_refuses_favorite_that_is_not_boolean()
    lu.assertNil(self:Add({
        id = "starred",
        category = "actions",
        label = "Starred",
        favorite = "yes",
    }))
end

function TestEmotesAdding:test_refuses_repeated_id()
    self:Add({ id = "sit", category = "actions", label = "Sit Down" })

    lu.assertNil(self:Add({ id = "sit", category = "actions", label = "Again" }))
end

function TestEmotesAdding:test_refuses_kit_emote_without_game_name_or_label()
    lu.assertNil(self:Add({ id = "nolabel", category = "actions", emote = "KIT_EMOTE_UNKNOWN" }))
end

function TestEmotesAdding:test_GetEmotes_lists_only_this_resource_emotes()
    addSample(self.mock)

    local count = callEmotes(self.mock, "consumer", function(api)
        return #api.GetEmotes("actions")
    end)

    lu.assertEquals(count, 2)
end

TestEmotesWheel = newSampleClass()

function TestEmotesWheel:setUp()
    self.mock, self.game, self.events = startEmotes()
    self.mock.ticks(3)
    self.used = addSample(self.mock)
    EmoteWheel.PressPrompt(self.mock)
end

function TestEmotesWheel:test_opens_on_game_prompt()
    lu.assertTrue(self:IsOpen())
    lu.assertEquals(EmoteWheel.GetLastTransition(self.mock), self.mock.u32(self.mock.joaat("enter_flow")))
end

function TestEmotesWheel:test_slot_shows_first_by_order_with_empty_picture()
    lu.assertEquals(self:Read("slot0.main_image"), 0)
    lu.assertEquals(self:Read("slot0.main_dictionary"), "multiwheel_emotes")
end

function TestEmotesWheel:test_slot_shows_emote_picture()
    lu.assertEquals(self.mock.u32(self:Read("slot3.main_image")), self.mock.u32(self.mock.joaat("EMOTE_GREET_TIP_HAT")))
end

function TestEmotesWheel:test_empty_slot_has_no_button()
    lu.assertFalse(self:Read("slot1.sampleButtonVisible"))
end

function TestEmotesWheel:test_shows_focus_hint()
    lu.assertEquals(self:Read("bottom_info_text"), "Focus an Emote")
end

function TestEmotesWheel:test_opening_equips_nothing()
    lu.assertEquals(EmoteWheel.CountNative(self.mock, 0xBB6EA5D59E926095), 0) -- _SET_EQUIPPED_EMOTE
end

function TestEmotesWheel:test_open_event_says_held()
    self.mock.tick()

    lu.assertEquals(#self.events.open, 1)
    lu.assertTrue(self.events.open[1].held)
end

function TestEmotesWheel:test_focus_shows_slot_name_and_game_name()
    self:Focus(0)

    lu.assertEquals(self:Read("center_display_slot.focusedSlotName"), "EMOTE_CATEGORY_NAME_ACTIONS")
    lu.assertEquals(EmoteWheel.ReadText(self.mock, "center_display_slot.focusedPrimaryItemName"), "Point")
end

function TestEmotesWheel:test_focus_shows_counter_cycler_and_favor()
    self:Focus(0)

    lu.assertEquals(self:Read("center_display_slot.focusedEntryCount"), "1 of 3")
    lu.assertTrue(self:Read("slot0.slotCyclerVisible"))
    lu.assertTrue(self:Read("canFavorite"))
end

function TestEmotesWheel:test_focus_shows_kit_description_from_DESCRIPTION_label()
    self:Focus(0)

    lu.assertEquals(self:Read("bottom_info_text"), "Point at something.")
end

function TestEmotesWheel:test_focus_shows_kit_description_from_DESC_label()
    self:Focus(3)

    lu.assertEquals(self:Read("bottom_info_text"), "Tip your hat.")
end

function TestEmotesWheel:test_cycle_shows_next_by_order_added()
    self:Focus(0)

    self:Select("EMOTE_SLOT_CYCLE_NEXT_REQUEST")

    local shown = self:OnEmote("sit", function(sit, api)
        return api.GetShown("actions") == sit
    end)
    lu.assertTrue(shown)
end

function TestEmotesWheel:test_cycle_reaches_another_resource_emote_with_same_id()
    self:Focus(0)
    self:Select("EMOTE_SLOT_CYCLE_NEXT_REQUEST")

    self:Select("EMOTE_SLOT_CYCLE_NEXT_REQUEST")

    lu.assertEquals(EmoteWheel.ReadText(self.mock, "center_display_slot.focusedPrimaryItemName"), "Other Sit")
end

function TestEmotesWheel:test_cycling_equips_nothing()
    self:Focus(0)

    self:Select("EMOTE_SLOT_CYCLE_NEXT_REQUEST")

    lu.assertEquals(EmoteWheel.CountNative(self.mock, 0xBB6EA5D59E926095), 0) -- _SET_EQUIPPED_EMOTE
end

function TestEmotesWheel:test_cycle_shows_label_counter_description_and_picture()
    self:Focus(0)

    self:Select("EMOTE_SLOT_CYCLE_NEXT_REQUEST")

    lu.assertEquals(EmoteWheel.ReadText(self.mock, "center_display_slot.focusedPrimaryItemName"), "Sit Down")
    lu.assertEquals(self:Read("center_display_slot.focusedEntryCount"), "2 of 3")
    lu.assertEquals(self:Read("bottom_info_text"), "Sit on the ground.")
    lu.assertEquals(self.mock.u32(self:Read("slot0.main_image")), self.mock.u32(self.mock.joaat("sit")))
end

function TestEmotesWheel:test_cycle_event_carries_handle_and_index()
    self:Focus(0)

    self:Select("EMOTE_SLOT_CYCLE_NEXT_REQUEST")
    self.mock.tick()

    local cycled = self.events.cycle[#self.events.cycle]
    local same = self:OnEmote("sit", function(sit)
        return cycled.emote == sit
    end)
    lu.assertTrue(same)
    lu.assertEquals(cycled.index, 2)
    lu.assertNil(cycled.kit)
end

TestEmotesFavorites = newSampleClass()

function TestEmotesFavorites:setUp()
    self.mock, self.game, self.events = startEmotes()
    self.mock.ticks(3)
    self.used = addSample(self.mock)
    EmoteWheel.PressPrompt(self.mock)
    self:Focus(0)
    self:Select("EMOTE_SLOT_CYCLE_NEXT_REQUEST")
end

function TestEmotesFavorites:test_Favor_asks_to_favor_emote()
    self:Select("EMOTE_SLOT_FAVORITED")
    self.mock.tick()

    local favored = self.events.favorite[#self.events.favorite]
    local same = self:OnEmote("sit", function(sit)
        return favored.emote == sit
    end)
    lu.assertTrue(same)
    lu.assertTrue(favored.favorite)
end

function TestEmotesFavorites:test_Favor_changes_nothing_until_handler_sets_it()
    self:Select("EMOTE_SLOT_FAVORITED")
    self.mock.tick()

    lu.assertFalse(self:Read("slot0.favoredIcon_Visible"))
    lu.assertNil(self.mock.kvp["native-emotes"])
end

function TestEmotesFavorites:test_SetFavorite_marks_slot_and_reads_back()
    local favorite = self:OnEmote("sit", function(sit)
        lu.assertTrue(sit:SetFavorite(true))
        return sit:GetFavorite()
    end)

    lu.assertTrue(favorite)
    lu.assertTrue(self:Read("slot0.favoredIcon_Visible"))
    lu.assertEquals(self.mock.u32(self:Read("selectBehaviorFavorite_Text")), self.mock.u32(self.mock.joaat("IB_EMOTE_UNFAVOR")))
end

function TestEmotesFavorites:test_Favor_on_favorite_asks_to_unfavor()
    self:OnEmote("sit", function(sit)
        return sit:SetFavorite(true)
    end)

    self:Select("EMOTE_SLOT_FAVORITED")
    self.mock.tick()

    lu.assertFalse(self.events.favorite[#self.events.favorite].favorite)
end

TestEmotesFields = newSampleClass()

function TestEmotesFields:setUp()
    self.mock, self.game, self.events = startEmotes()
    self.mock.ticks(3)
    self.used = addSample(self.mock)
    EmoteWheel.PressPrompt(self.mock)
    self:Focus(0)
    self:Select("EMOTE_SLOT_CYCLE_NEXT_REQUEST")
    self:OnEmote("sit", function(sit)
        return sit:SetFavorite(true)
    end)
end

--- Calls body as "consumer" with the wheel, the actions and taunts slots and Sit
--- Down's handles.
---@param body function Gets wheel, actions, taunts, sit and NativeEmotes.
---@return any ... What body returns.
function TestEmotesFields:OnHandles(body)
    return self:CallConsumer(function(api)
        return body(api.GetWheel(), api.GetSlot("actions"), api.GetSlot("taunts"), api.GetEmote("sit"), api)
    end)
end

function TestEmotesFields:test_GetSlot_gives_nil_for_unknown_category()
    local slot = self:CallConsumer(function(api)
        return api.GetSlot("dances")
    end)

    lu.assertNil(slot)
end

function TestEmotesFields:test_wheel_SetManage_writes_canOpenManageEmotes()
    local ok = self:OnHandles(function(wheel)
        return wheel:SetManage(false)
    end)

    lu.assertTrue(ok)
    lu.assertFalse(self:Read("canOpenManageEmotes"))
end

function TestEmotesFields:test_slot_keys_write_center_fields()
    self:OnHandles(function(_, actions)
        actions:SetName("Moves")
        actions:Set("counter", "A")
        actions:Set({ counterVisible = false, labelVisible = false })
        return actions:Update({ cycler = false })
    end)

    lu.assertEquals(self:Read("center_display_slot.focusedSlotName"), "Moves")
    lu.assertEquals(self:Read("center_display_slot.focusedEntryCount"), "A")
    lu.assertFalse(self:Read("center_display_slot.focusedEntryCountVisible"))
    lu.assertFalse(self:Read("center_display_slot.focusedPrimaryItemVisible"))
    lu.assertFalse(self:Read("slot0.slotCyclerVisible"))
end

function TestEmotesFields:test_emote_sample_hides_sample_button()
    self:OnHandles(function(_, _, _, sit)
        return sit:SetSample(false)
    end)

    lu.assertFalse(self:Read("slot0.sampleButtonVisible"))
end

function TestEmotesFields:test_emote_favoriteText_writes_Favor_text()
    self:OnHandles(function(_, _, _, sit)
        return sit:SetFavoriteText("Star It")
    end)

    lu.assertNotEquals(self.mock.u32(self:Read("selectBehaviorFavorite_Text")), self.mock.u32(self.mock.joaat("IB_EMOTE_FAVOR")))
end

function TestEmotesFields:test_handles_read_keys_back()
    local name, counter, manage, sample = self:OnHandles(function(wheel, actions, _, sit)
        actions:SetName("Moves")
        actions:Set("counter", "A")
        wheel:SetManage(false)
        sit:SetSample(false)
        return actions:GetName(), actions:Get("counter"), wheel:GetManage(), sit:GetSample()
    end)

    lu.assertEquals(name, "Moves")
    lu.assertEquals(counter, "A")
    lu.assertFalse(manage)
    lu.assertFalse(sample)
end

function TestEmotesFields:test_favoritable_false_turns_Favor_off()
    self:OnHandles(function(_, _, _, sit)
        return sit:SetFavoritable(false)
    end)

    lu.assertFalse(self:Read("canFavorite"))
    lu.assertFalse(self:Read("selectBehaviorFavorite_Visible"))
end

function TestEmotesFields:test_favoriteVisible_shows_Favor_apart_from_canFavorite()
    self:OnHandles(function(_, _, _, sit)
        sit:SetFavoritable(false)
        return sit:SetFavoriteVisible(true)
    end)

    lu.assertTrue(self:Read("selectBehaviorFavorite_Visible"))
    lu.assertFalse(self:Read("canFavorite"))
end

function TestEmotesFields:test_empty_slot_keys_write_its_picture()
    self:OnHandles(function(_, _, taunts)
        return taunts:SetEmptyImage({ "my_dict", "empty" })
    end)

    lu.assertEquals(self:Read("slot1.main_dictionary"), "my_dict")
    lu.assertEquals(self.mock.u32(self:Read("slot1.main_image")), self.mock.u32(self.mock.joaat("empty")))
end

function TestEmotesFields:test_empty_slot_keys_write_its_label_and_text()
    self:OnHandles(function(_, _, taunts)
        taunts:SetEmptyLabel("Nothing Here")
        return taunts:SetEmptyText("Buy a taunt.")
    end)

    self:Focus(1)

    lu.assertEquals(EmoteWheel.ReadText(self.mock, "center_display_slot.focusedPrimaryItemName"), "Nothing Here")
    lu.assertEquals(self:Read("bottom_info_text"), "Buy a taunt.")
end

function TestEmotesFields:test_hint_shows_while_nothing_is_focused()
    EmoteWheel.Send(self.mock, "ITEM_UNFOCUSED")

    self:OnHandles(function(wheel)
        return wheel:SetHint("Pick an emote.")
    end)

    lu.assertEquals(self:Read("bottom_info_text"), "Pick an emote.")
end

function TestEmotesFields:test_refuses_wrong_value_unknown_key_and_id()
    local cycler, color, id = self:OnHandles(function(wheel, actions, _, sit)
        return actions:SetCycler("yes"), wheel:Set("color", 1), sit:Set("id", "other")
    end)

    lu.assertFalse(cycler)
    lu.assertFalse(color)
    lu.assertFalse(id)
end

function TestEmotesFields:test_another_resource_sets_slot_key()
    callEmotes(self.mock, "other", function(api)
        return api.GetSlot("greets"):SetName("Hellos")
    end)

    self:Focus(3)

    lu.assertEquals(self:Read("center_display_slot.focusedSlotName"), "Hellos")
end

--- Sets every key, then unsets them all.
function TestEmotesFields:SetAndUnsetAll()
    self:OnHandles(function(wheel, actions, taunts, sit, api)
        wheel:Update({ manage = false, hint = "Pick an emote." })
        actions:Update({
            name = "Moves",
            counter = "A",
            counterVisible = false,
            labelVisible = false,
            cycler = false,
        })
        taunts:Update({
            emptyImage = { "my_dict", "empty" },
            emptyLabel = "Nothing Here",
            emptyText = "Buy a taunt.",
        })
        sit:Update({
            sample = false,
            favoriteText = "Star It",
            favoritable = false,
            favoriteVisible = true,
        })

        wheel:Update({ manage = api.unset, hint = api.unset })
        for _, key in ipairs({ "name", "counter", "counterVisible", "labelVisible", "cycler" }) do
            actions:Set(key, nil)
        end

        taunts:Update({ emptyImage = api.unset, emptyLabel = api.unset, emptyText = api.unset })
        return sit:Update({
            sample = api.unset,
            favoriteText = api.unset,
            favoritable = api.unset,
            favoriteVisible = api.unset,
        })
    end)
end

function TestEmotesFields:test_unset_clears_emote_key()
    self:SetAndUnsetAll()

    local favoritable = self:OnHandles(function(_, _, _, sit)
        return sit:GetFavoritable()
    end)

    lu.assertNil(favoritable)
end

function TestEmotesFields:test_unset_gives_wheel_fields_back()
    self:SetAndUnsetAll()
    EmoteWheel.Send(self.mock, "ITEM_UNFOCUSED")

    lu.assertTrue(self:Read("canOpenManageEmotes"))
    lu.assertEquals(self:Read("bottom_info_text"), "Focus an Emote")
    lu.assertEquals(self:Read("slot1.main_dictionary"), "multiwheel_emotes")
end

function TestEmotesFields:test_unset_gives_slot_and_emote_fields_back()
    self:SetAndUnsetAll()

    self:Focus(0)

    lu.assertEquals(self:Read("center_display_slot.focusedSlotName"), "EMOTE_CATEGORY_NAME_ACTIONS")
    lu.assertEquals(self:Read("center_display_slot.focusedEntryCount"), "2 of 3")
    lu.assertTrue(self:Read("slot0.slotCyclerVisible"))
    lu.assertTrue(self:Read("canFavorite"))
    lu.assertTrue(self:Read("selectBehaviorFavorite_Visible"))
    lu.assertEquals(self.mock.u32(self:Read("selectBehaviorFavorite_Text")), self.mock.u32(self.mock.joaat("IB_EMOTE_UNFAVOR")))
end

TestEmotesRelease = newSampleClass()

function TestEmotesRelease:setUp()
    self.mock, self.game, self.events = startEmotes()
    self.mock.ticks(3)
    self.used = addSample(self.mock)
    EmoteWheel.PressPrompt(self.mock)
    self:Focus(0)
    self:Select("EMOTE_SLOT_CYCLE_NEXT_REQUEST")
    EmoteWheel.ReleaseControls(self.mock)
    self.mock.tick()
end

function TestEmotesRelease:test_closes_on_release()
    lu.assertFalse(self:IsOpen())
end

function TestEmotesRelease:test_runs_focused_emote_handler_with_its_handle()
    self.mock.tick()

    local same = self:OnEmote("sit", function(sit)
        return self.used[1] and self.used[1].emote == sit
    end)
    lu.assertEquals(#self.used, 1)
    lu.assertTrue(same)
    lu.assertEquals(self.used[1].by, "release")
end

function TestEmotesRelease:test_use_event_says_open_and_not_equipped()
    self.mock.tick()

    local event = self.events.use[#self.events.use]
    lu.assertTrue(event.open)
    lu.assertFalse(event.equipped)
end

function TestEmotesRelease:test_plays_nothing_itself()
    self.mock.tick()

    lu.assertEquals(#self.game.plays, 0)
end

function TestEmotesRelease:test_asks_for_idle()
    self.mock.tick()

    lu.assertEquals(EmoteWheel.GetLastTransition(self.mock), self.mock.u32(self.mock.joaat("idle")))
end

TestEmotesReopen = newSampleClass()

function TestEmotesReopen:setUp()
    self.mock, self.game, self.events = startEmotes()
    self.mock.ticks(3)
    self.used = addSample(self.mock)
    self:OnEmote("sit", function(sit)
        return sit:SetFavorite(true)
    end)
    self.mock.missingDicts.my_textures = true
    EmoteWheel.PressPrompt(self.mock)
    self.mock.ticks(2)
end

function TestEmotesReopen:test_waits_for_favorite_picture_dictionary()
    lu.assertFalse(self:IsOpen())
    lu.assertTrue(self.mock.requestedDicts.my_textures)
end

function TestEmotesReopen:test_opens_once_dictionary_loaded()
    self.mock.missingDicts.my_textures = nil
    self.mock.ticks(2)

    lu.assertTrue(self:IsOpen())
end

function TestEmotesReopen:test_starts_on_favorite_unfocused()
    self.mock.missingDicts.my_textures = nil
    self.mock.ticks(2)

    lu.assertEquals(self:Read("bottom_info_text"), "Focus an Emote")
    lu.assertTrue(self:OnEmote("sit", function(sit, api)
        return api.GetShown("actions") == sit
    end))
end

function TestEmotesReopen:test_GetShown_gives_handle_kit_and_usable()
    local same, kit, usable, greetKit = self:CallConsumer(function(api)
        local shown, shownKit, shownUsable = api.GetShown("actions")
        local greet, hatKit = api.GetShown("greets")
        return shown == api.GetEmote("sit") and greet == api.GetEmote("hat_tip"), shownKit, shownUsable, hatKit
    end)

    lu.assertTrue(same)
    lu.assertNil(kit)
    lu.assertTrue(usable)
    lu.assertEquals(greetKit, self.mock.u32(self.mock.joaat(HAT_TIP)))
end

TestEmotesButtons = newSampleClass()

--- Presses a slot button, then runs two frames.
---@param control string
function TestEmotesButtons:PressButton(control)
    EmoteWheel.Press(self.mock, control)
    self.mock.ticks(2)
end

--- Gets the consumer's last use event.
---@return table event
function TestEmotesButtons:GetLastUse()
    return self.events.use[#self.events.use]
end

function TestEmotesButtons:test_slot_button_closes_wheel_and_uses_slot_emote()
    EmoteWheel.PressPrompt(self.mock)

    self:PressButton("INPUT_EMOTE_GREET")

    local same = self:OnEmote("hat_tip", function(hatTip)
        return self:GetLastUse().emote == hatTip
    end)
    lu.assertFalse(self:IsOpen())
    lu.assertTrue(same)
end

function TestEmotesButtons:test_use_by_button_carries_kit_emote_not_equipped()
    self:PressButton("INPUT_EMOTE_GREET")

    lu.assertEquals(self:GetLastUse().by, "button")
    lu.assertEquals(self:GetLastUse().kit, self.mock.u32(self.mock.joaat(HAT_TIP)))
    lu.assertFalse(self:GetLastUse().equipped)
    lu.assertEquals(#self.game.plays, 0)
end

function TestEmotesButtons:test_button_uses_shown_emote_with_wheel_shut()
    self:PressButton("INPUT_EMOTE_DANCE")

    lu.assertEquals(#self.used, 0)
    lu.assertFalse(self:GetLastUse().open)
end

function TestEmotesButtons:test_button_runs_favorite_handler_with_wheel_shut()
    self:OnEmote("sit", function(sit)
        return sit:SetFavorite(true)
    end)

    self:PressButton("INPUT_EMOTE_DANCE")

    lu.assertEquals(#self.used, 1)
end

function TestEmotesButtons:test_Equip_hands_kit_emote_to_game()
    local added, equipped, dances = self:CallConsumer(function(api)
        return api.AddToInventory(HAT_TIP, "greets"), api.Equip("greets", HAT_TIP), api.Equip("dances", HAT_TIP)
    end)

    lu.assertTrue(added)
    lu.assertTrue(equipped)
    lu.assertFalse(dances)
    lu.assertEquals(EmoteWheel.GetEquipped(self.mock, GREETS), self.mock.u32(self.mock.joaat(HAT_TIP)))
end

function TestEmotesButtons:test_use_says_game_plays_equipped_emote()
    self:CallConsumer(function(api)
        api.AddToInventory(HAT_TIP, "greets")
        return api.Equip("greets", HAT_TIP)
    end)

    self:PressButton("INPUT_EMOTE_GREET")

    lu.assertTrue(self:GetLastUse().equipped)
end

function TestEmotesButtons:test_Equip_refuses_kit_emote_game_will_not_equip()
    local hatTip = self.mock.u32(self.mock.joaat(HAT_TIP))
    self.game.unequippable[hatTip] = true

    local ok = self:CallConsumer(function(api)
        return api.Equip("greets", hatTip)
    end)
    self:PressButton("INPUT_EMOTE_GREET")

    lu.assertFalse(ok)
    lu.assertEquals(EmoteWheel.GetEquipped(self.mock, GREETS), 0)
    lu.assertFalse(self:GetLastUse().equipped)
end

function TestEmotesButtons:test_new_ped_has_nothing_equipped()
    self:CallConsumer(function(api)
        return api.Equip("greets", HAT_TIP)
    end)
    self.mock.globals.PlayerPedId = function()
        return 2
    end

    self:PressButton("INPUT_EMOTE_GREET")

    lu.assertFalse(self:GetLastUse().equipped)
end

function TestEmotesButtons:test_Equip_nil_equips_none()
    self:CallConsumer(function(api)
        return api.Equip("greets", HAT_TIP)
    end)

    self:CallConsumer(function(api)
        return api.Equip("greets", nil)
    end)

    lu.assertEquals(EmoteWheel.GetEquipped(self.mock, GREETS), 0)
end

TestEmotesInventory = newSampleClass()

--- Gets the inventory adds of an item.
---@param item string|integer The item's name or hash.
---@return table[] calls
function TestEmotesInventory:GetAdds(item)
    local hash = self.mock.u32(type(item) == "string" and self.mock.joaat(item) or item)
    local calls = {}
    for _, call in ipairs(self.mock.natives or {}) do
        if call.hash == 0xCB5D11F9508A928D and self.mock.u32(call.args[4]) == hash then -- _INVENTORY_ADD_ITEM_WITH_GUID
            calls[#calls + 1] = call
        end
    end

    return calls
end

--- Adds a kit emote to the inventory as "consumer".
---@param emote string|integer
---@param slot string
function TestEmotesInventory:Add(emote, slot)
    self:CallConsumer(function(api)
        return api.AddToInventory(emote, slot)
    end)
end

function TestEmotesInventory:test_AddToInventory_adds_kit_emote_under_emote_item_in_its_slot()
    self:Add(HAT_TIP, "greets")

    local adds = self:GetAdds(HAT_TIP)
    lu.assertEquals(#adds, 1)
    lu.assertTrue(#self:GetAdds("EMOTE_ITEM") >= 1)
    lu.assertEquals(adds[1].args[5], self.mock.joaat("SLOTID_EMOTE_GREET"))
end

function TestEmotesInventory:test_AddToInventory_equips_item_in_its_slot()
    self:Add(HAT_TIP, "greets")

    lu.assertTrue(EmoteWheel.CountNative(self.mock, 0x734311E2852760D0) > 0) -- _INVENTORY_EQUIP_ITEM_WITH_GUID
end

function TestEmotesInventory:test_AddToInventory_adds_once_per_ped()
    self:Add(HAT_TIP, "greets")

    self:Add(self.mock.joaat(HAT_TIP), "greets")

    lu.assertEquals(#self:GetAdds(HAT_TIP), 1)
end

function TestEmotesInventory:test_AddToInventory_takes_any_inventory_slot_id()
    self:Add("KIT_EMOTE_TWIRL_GUN", "SLOTID_EMOTE_TWIRL_GUN")

    local adds = self:GetAdds("KIT_EMOTE_TWIRL_GUN")
    lu.assertEquals(adds[#adds].args[5], self.mock.joaat("SLOTID_EMOTE_TWIRL_GUN"))
end

TestEmotesInterrupts = newSampleClass()

function TestEmotesInterrupts:setUp()
    self.mock, self.game, self.events = startEmotes()
    self.mock.ticks(3)
    self.used = addSample(self.mock)
    EmoteWheel.PressPrompt(self.mock)
    self.mock.tick()
end

function TestEmotesInterrupts:test_closes_when_swimming_with_interrupt_reason()
    self.mock.ped.swimming = true
    self.mock.ticks(8)

    local closed = self.events.close[#self.events.close]
    lu.assertFalse(self:IsOpen())
    lu.assertEquals(closed.reason, "interrupted")
    lu.assertEquals(closed.interrupt, "water")
end

function TestEmotesInterrupts:test_does_not_open_while_swimming()
    self.mock.ped.swimming = true
    self.mock.ticks(8)

    EmoteWheel.PressPrompt(self.mock)
    self.mock.ticks(2)

    lu.assertFalse(self:IsOpen())
end

function TestEmotesInterrupts:test_check_turned_off_in_config_does_not_count()
    self.mock.ped.swimming = true
    self.mock.ticks(8)
    -- The library setting config.lua would call
    local NativeLib = self.mock.resources["native-emotes"].env.NativeLib
    self.mock.run("native-emotes", NativeLib.SetInterrupt, "water", false)

    EmoteWheel.PressPrompt(self.mock)
    self.mock.ticks(2)

    lu.assertTrue(self:IsOpen())
end

function TestEmotesInterrupts:test_opens_on_horseback()
    self:CallConsumer(function(api)
        return api.Close()
    end)
    self.mock.ped.mounted = true

    local ok = self:Open()

    lu.assertTrue(ok)
end

function TestEmotesInterrupts:test_Close_closes()
    self:CallConsumer(function(api)
        return api.Close()
    end)
    self.mock.tick()

    lu.assertFalse(self:IsOpen())
end

function TestEmotesInterrupts:test_does_not_open_over_another_app()
    self:CallConsumer(function(api)
        return api.Close()
    end)
    self.mock.tick()
    self.mock.GetApp("shop_menu").running = true

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "app")
end

--- Turns the suite's UIs off or on again from a resource on native-lib, then
--- runs a frame.
---@param method string "Disable" or "Enable".
function TestEmotesInterrupts:SetUis(method)
    if not self.mock.resources.busy then
        self.mock.start("busy", { "resources/native-lib/client/init.lua" })
    end

    local Interrupts = self.mock.resources.busy.env.NativeLib.Interrupts
    self.mock.run("busy", Interrupts[method], method == "Disable" and "Busy" or nil)
    self.mock.tick()
end

function TestEmotesInterrupts:test_closes_when_suite_UIs_are_turned_off()
    self:SetUis("Disable")

    lu.assertFalse(self:IsOpen())
    lu.assertEquals(self.events.close[#self.events.close].interrupt, "disabled")
end

function TestEmotesInterrupts:test_does_not_open_while_suite_UIs_are_off()
    self:SetUis("Disable")

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "disabled")
end

function TestEmotesInterrupts:test_opens_once_suite_UIs_are_on_again()
    self:SetUis("Disable")

    self:SetUis("Enable")

    lu.assertTrue(self:Open())
end

TestEmotesBusy = newSampleClass()

function TestEmotesBusy:test_does_not_open_while_scene_still_moves()
    self.mock.machines[EmoteWheel.STATE_MACHINE].busyFrames = 2

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "busy")
end

function TestEmotesBusy:test_opens_once_scene_stopped()
    self.mock.machines[EmoteWheel.STATE_MACHINE].busyFrames = 2
    self:Open()
    self.mock.ticks(3)

    local ok = self:Open()

    lu.assertTrue(ok)
end

function TestEmotesBusy:test_closes_at_once_and_asks_idle_again_once_it_can()
    self:Open()
    local machine = self.mock.machines[EmoteWheel.STATE_MACHINE]
    machine.busyFrames = 3
    local transitions = #machine.transitions

    self:CallConsumer(function(api)
        return api.Close()
    end)

    lu.assertFalse(self:IsOpen())
    lu.assertEquals(#machine.transitions, transitions)
    self.mock.ticks(5)
    lu.assertEquals(EmoteWheel.GetLastTransition(self.mock), self.mock.u32(self.mock.joaat("idle")))
end

TestEmotesOpenFromCode = newSampleClass()

function TestEmotesOpenFromCode:test_before_handler_cancels_opening()
    self:CallConsumer(function(api)
        return api.AddEventHandler("open", function()
            return false
        end, { phase = "before" })
    end)

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "canceled")
end

function TestEmotesOpenFromCode:test_opens_once_before_handler_is_gone()
    self:CallConsumer(function(api)
        local off = api.AddEventHandler("open", function()
            return false
        end, { phase = "before" })
        return off()
    end)

    local ok = self:Open()

    lu.assertTrue(ok)
end

function TestEmotesOpenFromCode:test_SetEnabled_false_refuses_opening()
    self:CallConsumer(function(api)
        return api.SetEnabled(false)
    end)

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "disabled")
end

function TestEmotesOpenFromCode:test_opens_from_code_not_held()
    self:CallConsumer(function(api)
        api.SetEnabled(false)
        return api.SetEnabled(true)
    end)

    local ok = self:Open()
    self.mock.tick()

    lu.assertTrue(ok)
    lu.assertTrue(self:IsOpen())
    lu.assertFalse(self.events.open[#self.events.open].held)
end

function TestEmotesOpenFromCode:test_cancel_closes_wheel_opened_from_code()
    self:Open()
    self.mock.tick()

    EmoteWheel.Press(self.mock, "INPUT_FRONTEND_CANCEL")
    self.mock.ticks(2)

    lu.assertFalse(self:IsOpen())
    lu.assertEquals(self.events.close[#self.events.close].reason, "canceled")
end

function TestEmotesOpenFromCode:test_Manage_off_does_nothing()
    self:CallConsumer(function(api)
        return api.GetWheel():SetManage(false)
    end)
    self:Open()

    self:Select("EMOTE_MANAGE_REQUEST")
    self.mock.tick()

    lu.assertTrue(self:IsOpen())
    lu.assertEquals(#self.events.manage, 0)
end

function TestEmotesOpenFromCode:test_Manage_closes_wheel_and_sends_manage()
    self:Open()

    self:Select("EMOTE_MANAGE_REQUEST")
    self.mock.tick()

    lu.assertFalse(self:IsOpen())
    lu.assertEquals(#self.events.manage, 1)
    lu.assertEquals(self.events.close[#self.events.close].reason, "manage")
end

TestEmotesUpdates = newSampleClass()

--- Opens the wheel, focuses the actions slot and moves to Sit Down.
function TestEmotesUpdates:FocusSit()
    self:Open()
    self:Focus(0)
    self:Select("EMOTE_SLOT_CYCLE_NEXT_REQUEST")
end

function TestEmotesUpdates:test_Set_key_changes_label()
    local ok, label = self:OnEmote("sit", function(sit)
        return sit:SetLabel("Sit"), sit:GetLabel()
    end)

    self:FocusSit()

    lu.assertTrue(ok)
    lu.assertEquals(label, "Sit")
    lu.assertEquals(EmoteWheel.ReadText(self.mock, "center_display_slot.focusedPrimaryItemName"), "Sit")
end

function TestEmotesUpdates:test_unset_clears_description()
    self:OnEmote("sit", function(sit, api)
        return sit:Update({ description = api.unset })
    end)

    self:FocusSit()

    lu.assertNotEquals(self:Read("bottom_info_text"), "Sit on the ground.")
end

function TestEmotesUpdates:test_Set_category_moves_emote_to_another_slot()
    self:OnEmote("sit", function(sit)
        return sit:Set({ category = "reactions" })
    end)

    self:Open()
    self:Focus(0)

    lu.assertEquals(self:Read("center_display_slot.focusedEntryCount"), "1 of 2")
    lu.assertTrue(self:OnEmote("sit", function(sit, api)
        return api.GetShown("reactions") == sit
    end))
end

function TestEmotesUpdates:test_Set_key_nil_clears_key()
    local description = self:OnEmote("sit", function(sit)
        sit:Set("description", "Back.")
        sit:Set("description", nil)
        return sit:GetDescription()
    end)

    lu.assertNil(description)
end

function TestEmotesUpdates:test_category_cannot_be_cleared()
    local ok = self:OnEmote("sit", function(sit)
        return sit:Set("category", nil)
    end)

    lu.assertFalse(ok)
end

function TestEmotesUpdates:test_removed_emote_takes_nothing_and_leaves_wheel()
    local ok = self:OnEmote("sit", function(sit)
        sit:Remove()
        return sit:SetLabel("Gone")
    end)

    self:Open()
    self:Focus(0)

    lu.assertFalse(ok)
    lu.assertEquals(self:Read("center_display_slot.focusedEntryCount"), "1 of 2")
end

function TestEmotesUpdates:test_stopped_resource_emotes_and_keys_go()
    callEmotes(self.mock, "other", function(api)
        return api.GetSlot("greets"):SetName("Hellos")
    end)

    self.mock.stop("other")
    self.mock.trigger("onClientResourceStop", "other")
    self:Open()
    self:Focus(0)

    lu.assertEquals(self:Read("center_display_slot.focusedEntryCount"), "1 of 2")
    self:Focus(3)
    lu.assertEquals(self:Read("center_display_slot.focusedSlotName"), "EMOTE_CATEGORY_NAME_GREET")
end

TestEmotesStop = newSampleClass()

function TestEmotesStop:setUp()
    self.mock, self.game, self.events = startEmotes()
    self.mock.ticks(3)
    self.used = addSample(self.mock)
    self:CallConsumer(function(api)
        api.GetWheel():SetManage(false)
        api.AddToInventory(HAT_TIP, "greets")
        return api.Equip("greets", HAT_TIP)
    end)
    self:Open()
    self.mock.tick()
    self.mock.stop("native-emotes")
end

function TestEmotesStop:test_stopping_closes_wheel_and_destroys_state_machine()
    lu.assertFalse(self:IsOpen())
    lu.assertNil(self.mock.machines[EmoteWheel.STATE_MACHINE])
end

function TestEmotesStop:test_stopping_lets_flow_block_go_and_removes_databinding()
    lu.assertTrue(self.mock.flows[EmoteWheel.FLOW_BLOCK].released)
    lu.assertNil(self:Read("canFavorite"))
end

function TestEmotesStop:test_stopping_takes_off_what_it_equipped()
    lu.assertEquals(EmoteWheel.GetEquipped(self.mock, GREETS), 0)
end

function TestEmotesStop:test_restart_gets_emotes_again()
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(3)

    self:Open()
    self:Focus(0)

    lu.assertEquals(EmoteWheel.ReadText(self.mock, "center_display_slot.focusedPrimaryItemName"), "Point")
    self:Focus(3)
    lu.assertEquals(EmoteWheel.ReadText(self.mock, "center_display_slot.focusedPrimaryItemName"), "Tip Hat")
end

function TestEmotesStop:test_restart_gets_keys_consumer_set_again()
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(3)

    lu.assertFalse(self:Read("canOpenManageEmotes"))
end

function TestEmotesStop:test_late_start_event_sends_nothing_twice()
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(3)
    local from = #self.mock.log

    self.mock.trigger("onClientResourceStart", "native-emotes")
    self.mock.ticks(2)
    self:Open()
    self:Focus(0)

    Fixture.AssertNoWarnings(self.mock, from)
    lu.assertEquals(self:Read("center_display_slot.focusedEntryCount"), "1 of 3")
end

os.exit(lu.LuaUnit.run())
