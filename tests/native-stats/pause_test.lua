-- Integration tests for native-stats' pause menu flags, story Total Completion
-- page and benchmark overlay, run against the mock with a consumer: the flags at
-- the datastore's root and their rewrites over the pause menu, the completion
-- page's fields, lists and row focus, its app, and the overlay's flow block and
-- frame rate

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-stats"
local API <const> = "resources/native-stats/client/api.lua"

local CHANNEL <const> = "pause_menu"
local PROGRESS <const> = "progress"

-- How long the flags wait between rewrites while the pause menu runs, past the
-- core's own value
local REWRITE_WAIT_MS <const> = 600

local Pause = {}

--- Starts native-stats and the consumer "second".
function Pause:setUp()
    self.mock = Fixture.NewMock()
    self.mock.globals.GetFrameTime = function()
        return 0.02
    end
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, CORE)
    -- The player screens' filling has its own tests and reads natives not mocked here
    self.mock.resources["native-stats"].env.NativeStats.Config.fillPauseMenu = false
    self.mock.start("second", { API })
    self.mock.ticks(2)
end

function Pause:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as "second", with its NativeStats.
---@param body function Gets NativeStats.
---@return any ... What body returns.
function Pause:CallStats(body)
    return Fixture.CallApi(self.mock, "second", "NativeStats", body)
end

--- Sets flags as "second".
---@param flags table
---@return boolean ok
function Pause:SetFlags(flags)
    return self:CallStats(function(api)
        return api.SetPauseFlags(flags)
    end)
end

--- Sets the completion page as "second".
---@param page table?
---@return boolean ok
function Pause:SetCompletion(page)
    return self:CallStats(function(api)
        return api.SetCompletion(page)
    end)
end

--- Opens the story progress pages as "second", in a thread, and lets it finish.
---@return boolean? ok
---@return string? reason
function Pause:OpenCompletion()
    local ok, reason
    self.mock.spawn("second", function()
        ok, reason = self.mock.resources.second.env.NativeStats.OpenCompletion()
    end)
    self.mock.ticks(3)
    return ok, reason
end

--- Shows the benchmark overlay as "second" and lets its flow block load.
---@param options table?
---@return boolean ok
function Pause:ShowBenchmark(options)
    local ok = self:CallStats(function(api)
        return api.ShowBenchmark(options)
    end)
    self.mock.ticks(3)
    return ok
end

--- Lists a list's entries as { template, id }.
---@param path string
---@return table[]
function Pause:GetEntries(path)
    local list = self.mock.get(path)
    local result = {}
    for _, item in ipairs(list and list.items or {}) do
        result[#result + 1] = { template = item.template, id = item.entry }
    end

    return result
end

--- Gets a text field's text.
---@param path string
---@return string?
function Pause:GetText(path)
    return self.mock.text(self.mock.get(path))
end

-- A completion page with a checklist, a group and two rows, the second with its
-- own info box
local PAGE <const> = {
    percent = 42.7,
    title = "Session Goals",
    tooltip = "Goals this session",
    image = { "pausemenu_textures", "MISSION_IMAGE" },
    checklist = {
        { label = "Play for an hour", done = true },
        { label = "Jump ten times" },
    },
    rows = {
        { group = "Goals" },
        { label = "Session Time", value = "1h", accent = true },
        {
            label = "Jumps",
            value = "4",
            active = false,
            image = { "hud_textures", "check" },
            info = { description = "Every jump counts." },
        },
    },
}

-- ===================================================================
-- Pause Menu Flags
-- ===================================================================

TestStatsPauseFlags = setmetatable({}, { __index = Pause })

function TestStatsPauseFlags:test_SetPauseFlags_writes_photo_mode_at_root()
    self:SetFlags({ photoMode = true, photoModeVisible = true })

    lu.assertTrue(self.mock.get("@root.bEnablePauseMenuPhotoMode"))
    lu.assertTrue(self.mock.get("@root.bPauseMenuPhotoModeVisible"))
end

function TestStatsPauseFlags:test_SetPauseFlags_writes_save_and_mission_flags()
    self:SetFlags({ save = false, replay = true, abandon = true, storyReplay = true })

    lu.assertFalse(self.mock.get("@root.AllowedToSave"))
    lu.assertTrue(self.mock.get("@root.bAllowedToReplay"))
    lu.assertTrue(self.mock.get("@root.bAllowedtoAbandon"))
    lu.assertTrue(self.mock.get("@root.bPauseMenuAllowedToReplay"))
end

function TestStatsPauseFlags:test_SetPauseFlags_writes_checklist_flags()
    self:SetFlags({ checklist = true, checklistToggle = false })

    lu.assertTrue(self.mock.get("@root.bDisplayMissionChallengeChecklist"))
    lu.assertFalse(self.mock.get("@root.bAllowChecklistToggle"))
end

function TestStatsPauseFlags:test_SetPauseFlags_writes_new_content_stars_in_pause_menu_root()
    self:SetFlags({ hubStar = true, progressStar = true })

    lu.assertTrue(self.mock.get("pause_menu_root.hub_new_star_visible"))
    lu.assertTrue(self.mock.get("pause_menu_root.progress_new_star_visible"))
end

function TestStatsPauseFlags:test_unset_hides_new_content_star()
    self:SetFlags({ hubStar = true })

    self:CallStats(function(api)
        api.SetPauseFlags({ hubStar = api.unset })
    end)

    lu.assertFalse(self.mock.get("pause_menu_root.hub_new_star_visible"))
end

function TestStatsPauseFlags:test_consumer_stopping_hides_new_content_star()
    self:SetFlags({ progressStar = true })

    self.mock.stop("second")
    self.mock.ticks(2)

    lu.assertFalse(self.mock.get("pause_menu_root.progress_new_star_visible"))
end

function TestStatsPauseFlags:test_SetPauseFlags_returns_true_for_known_flags()
    lu.assertTrue(self:SetFlags({ photoMode = true }))
end

function TestStatsPauseFlags:test_SetPauseFlags_skips_unknown_flag()
    local ok = self:SetFlags({ photoMode = true, flying = true })

    Fixture.TakeLogLines(self.mock, "isn't one there is")
    lu.assertFalse(ok)
    lu.assertTrue(self.mock.get("@root.bEnablePauseMenuPhotoMode"))
end

function TestStatsPauseFlags:test_SetPauseFlags_skips_value_that_isnt_boolean()
    local ok = self:SetFlags({ save = "yes" })

    Fixture.TakeLogLines(self.mock, "isn't one there is")
    lu.assertFalse(ok)
    lu.assertNil(self.mock.get("@root.AllowedToSave"))
end

function TestStatsPauseFlags:test_SetPauseFlags_refuses_non_table()
    lu.assertFalse(self:SetFlags("photoMode"))
end

function TestStatsPauseFlags:test_GetPauseFlags_returns_flags_set()
    self:SetFlags({ photoMode = true, save = false })

    local flags = self:CallStats(function(api)
        return api.GetPauseFlags()
    end)

    lu.assertEquals(flags, { photoMode = true, save = false })
end

function TestStatsPauseFlags:test_unset_gives_flag_back_to_game()
    self:SetFlags({ photoMode = true, save = true })

    self:CallStats(function(api)
        api.SetPauseFlags({ photoMode = api.unset })
    end)

    local flags = self:CallStats(function(api)
        return api.GetPauseFlags()
    end)
    lu.assertEquals(flags, { save = true })
end

function TestStatsPauseFlags:test_rewrites_flags_over_pause_menu_script()
    self:SetFlags({ save = false })
    self.mock.GetApp("pause_menu").running = true
    self.mock.globals.DatabindingAddDataBoolFromPath("", "AllowedToSave", true)

    self.mock.time = self.mock.time + REWRITE_WAIT_MS
    self.mock.ticks(5)

    lu.assertFalse(self.mock.get("@root.AllowedToSave"))
end

function TestStatsPauseFlags:test_rewrites_flags_after_pause_menu_closed()
    self:SetFlags({ photoMode = true })
    local pause = self.mock.GetApp("pause_menu")
    pause.running = true
    self.mock.ticks(5)
    self.mock.globals.DatabindingAddDataBoolFromPath("", "bEnablePauseMenuPhotoMode", false)

    pause.running = false
    self.mock.ticks(5)

    lu.assertTrue(self.mock.get("@root.bEnablePauseMenuPhotoMode"))
end

function TestStatsPauseFlags:test_consumer_stopping_gives_flags_back()
    self:SetFlags({ photoMode = true })

    self.mock.stop("second")
    self.mock.ticks(2)

    local flags = self.mock.resources["native-stats"].env.NativeStats.Flags.Get()
    lu.assertEquals(flags, {})
end

-- ===================================================================
-- Total Completion Page
-- ===================================================================

TestStatsCompletion = setmetatable({}, { __index = Pause })

function TestStatsCompletion:test_SetCompletion_writes_percent_from_number()
    self:SetCompletion(PAGE)

    lu.assertEquals(self.mock.get(PROGRESS .. ".completionPercent"), "42%")
end

function TestStatsCompletion:test_SetCompletion_writes_percent_text_as_given()
    self:SetCompletion({ percent = "3 of 4" })

    lu.assertEquals(self.mock.get(PROGRESS .. ".completionPercent"), "3 of 4")
end

function TestStatsCompletion:test_SetCompletion_writes_title_as_label_and_raw_text()
    self:SetCompletion(PAGE)

    lu.assertEquals(self:GetText(PROGRESS .. ".label"), "Session Goals")
    lu.assertEquals(self.mock.get(PROGRESS .. ".nameText"), "Session Goals")
end

function TestStatsCompletion:test_SetCompletion_writes_tooltip()
    self:SetCompletion(PAGE)

    lu.assertEquals(self:GetText(PROGRESS .. ".tooltipText"), "Goals this session")
end

function TestStatsCompletion:test_SetCompletion_writes_picture()
    self:SetCompletion(PAGE)

    lu.assertEquals(self.mock.get(PROGRESS .. ".textureName"), "MISSION_IMAGE")
    lu.assertEquals(self.mock.get(PROGRESS .. ".textureTxd"), self.mock.joaat("pausemenu_textures"))
end

function TestStatsCompletion:test_SetCompletion_reads_texture_name_alone_in_game_dictionary()
    self:SetCompletion({ image = "COMPLETION_STORY" })

    lu.assertEquals(self.mock.get(PROGRESS .. ".textureName"), "COMPLETION_STORY")
    lu.assertEquals(self.mock.get(PROGRESS .. ".textureTxd"), self.mock.joaat("pausemenu_completion"))
end

function TestStatsCompletion:test_SetCompletion_fills_checklist_and_hides_description()
    self:SetCompletion(PAGE)

    local items = self:GetEntries(PROGRESS .. ".checklist")
    lu.assertEquals(#items, 3)
    lu.assertEquals(items[2].template, "itemEntry")
    lu.assertFalse(self.mock.get(PROGRESS .. ".descriptionVisible"))
end

function TestStatsCompletion:test_SetCompletion_puts_blank_spacer_first_in_checklist()
    self:SetCompletion(PAGE)

    local items = self:GetEntries(PROGRESS .. ".checklist")
    lu.assertEquals(items[1].template, "itemEntry")
    lu.assertEquals(items[1].id, self.mock.get(PROGRESS .. ".checklistSpacer").id)
    lu.assertEquals(self:GetText(PROGRESS .. ".checklistSpacer.labelText"), ("~n~"):rep(12) .. " ")
    lu.assertFalse(self.mock.get(PROGRESS .. ".checklistSpacer.isComplete"))
end

function TestStatsCompletion:test_SetCompletion_leaves_checklist_empty_without_items()
    self:SetCompletion({ description = "All done." })

    lu.assertEquals(#self:GetEntries(PROGRESS .. ".checklist"), 0)
end

function TestStatsCompletion:test_SetCompletion_writes_checklist_items()
    self:SetCompletion(PAGE)

    lu.assertEquals(self:GetText(PROGRESS .. ".checklistItem0.labelText"), "Play for an hour")
    lu.assertTrue(self.mock.get(PROGRESS .. ".checklistItem0.isComplete"))
    lu.assertFalse(self.mock.get(PROGRESS .. ".checklistItem1.isComplete"))
end

function TestStatsCompletion:test_SetCompletion_shows_description_without_checklist()
    self:SetCompletion({ description = "All done." })

    lu.assertTrue(self.mock.get(PROGRESS .. ".descriptionVisible"))
    lu.assertEquals(self:GetText(PROGRESS .. ".description"), "All done.")
    lu.assertEquals(self.mock.get(PROGRESS .. ".descriptionText"), "All done.")
end

function TestStatsCompletion:test_SetCompletion_fills_rows_with_group_and_entries()
    self:SetCompletion(PAGE)

    local rows = self:GetEntries(PROGRESS .. ".itemList")
    lu.assertEquals(#rows, 3)
    lu.assertEquals(rows[1].template, "itemEntryGroup")
    lu.assertEquals(rows[2].template, "itemEntry")
end

function TestStatsCompletion:test_SetCompletion_writes_row_fields()
    self:SetCompletion(PAGE)

    lu.assertEquals(self:GetText(PROGRESS .. ".row1.label"), "Session Time")
    lu.assertEquals(self.mock.get(PROGRESS .. ".row1.value"), "1h")
    lu.assertTrue(self.mock.get(PROGRESS .. ".row1.isAccentColorActive"))
    lu.assertTrue(self.mock.get(PROGRESS .. ".row1.isActive"))
    lu.assertFalse(self.mock.get(PROGRESS .. ".row1.textureVisible"))
end

function TestStatsCompletion:test_SetCompletion_writes_row_icon()
    self:SetCompletion(PAGE)

    lu.assertEquals(self.mock.get(PROGRESS .. ".row2.textureName"), "check")
    lu.assertEquals(self.mock.get(PROGRESS .. ".row2.textureTxd"), "hud_textures")
    lu.assertTrue(self.mock.get(PROGRESS .. ".row2.textureVisible"))
    lu.assertFalse(self.mock.get(PROGRESS .. ".row2.isActive"))
end

function TestStatsCompletion:test_SetCompletion_keeps_lists_when_shape_is_same()
    self:SetCompletion(PAGE)
    local before = self:GetEntries(PROGRESS .. ".itemList")[2].id

    self:SetCompletion(PAGE)

    lu.assertEquals(self:GetEntries(PROGRESS .. ".itemList")[2].id, before)
end

function TestStatsCompletion:test_SetCompletion_refuses_non_table()
    lu.assertFalse(self:SetCompletion("page"))
end

function TestStatsCompletion:test_GetCompletion_returns_page_set()
    self:SetCompletion({ percent = 10 })

    local page = self:CallStats(function(api)
        return api.GetCompletion()
    end)

    lu.assertEquals(page, { percent = 10 })
end

function TestStatsCompletion:test_SetCompletion_nil_clears_page()
    self:SetCompletion({ percent = 10 })

    self:SetCompletion(nil)

    lu.assertNil(self:CallStats(function(api)
        return api.GetCompletion()
    end))
end

function TestStatsCompletion:test_consumer_stopping_clears_page()
    self:SetCompletion({ percent = 10 })

    self.mock.stop("second")
    self.mock.ticks(2)

    lu.assertNil(self.mock.resources["native-stats"].env.NativeStats.Completion.Get())
end

function TestStatsCompletion:test_OpenCompletion_refuses_without_page()
    local ok, reason = self:OpenCompletion()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "noPage")
end

function TestStatsCompletion:test_OpenCompletion_launches_story_progress_pages()
    self:SetCompletion(PAGE)

    local ok = self:OpenCompletion()

    local app = self.mock.GetApp("progress_menu")
    lu.assertTrue(ok)
    lu.assertTrue(app.running)
    lu.assertEquals(app.entry, self.mock.u32(self.mock.joaat("sp")))
end

function TestStatsCompletion:test_OpenCompletion_refuses_while_app_cant_launch()
    self:SetCompletion(PAGE)
    self.mock.GetApp("progress_menu").launchResult = 1

    local ok, reason = self:OpenCompletion()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "busy")
end

function TestStatsCompletion:test_focused_row_shows_its_info_box()
    self:SetCompletion(PAGE)
    self:OpenCompletion()
    local row = self:GetEntries(PROGRESS .. ".itemList")[3].id

    self.mock.PostUiEvent(CHANNEL, {
        event = self.mock.u32(self.mock.joaat("ITEM_FOCUSED")),
        intParam = 0,
        hash = self.mock.joaat("PAUSE_UI_COMPLETION_PROGRESS_ITEM_FOCUS"),
        datastore = row,
    })
    self.mock.ticks(2)

    lu.assertEquals(self.mock.get(PROGRESS .. ".descriptionText"), "Every jump counts.")
end

function TestStatsCompletion:test_focused_row_sends_completionFocus()
    -- Arrange
    local heard = {}
    self.mock.run("second", function()
        self.mock.globals.AddEventHandler("native-stats:completionFocus", function(index, row)
            heard[#heard + 1] = { index = index, row = row }
        end)
    end)
    self:SetCompletion(PAGE)
    self:OpenCompletion()
    local row = self:GetEntries(PROGRESS .. ".itemList")[3].id

    -- Act
    self.mock.PostUiEvent(CHANNEL, {
        event = self.mock.u32(self.mock.joaat("ITEM_FOCUSED")),
        intParam = 0,
        hash = self.mock.joaat("PAUSE_UI_COMPLETION_PROGRESS_ITEM_FOCUS"),
        datastore = row,
    })
    self.mock.ticks(2)

    -- Assert
    lu.assertEquals(#heard, 1)
    lu.assertEquals(heard[1].index, 3)
    lu.assertEquals(heard[1].row.label, "Jumps")
end

function TestStatsCompletion:test_CloseCompletion_closes_app()
    self:SetCompletion(PAGE)
    self:OpenCompletion()

    self:CallStats(function(api)
        api.CloseCompletion()
    end)

    lu.assertFalse(self.mock.GetApp("progress_menu").running)
end

-- ===================================================================
-- Benchmark Overlay
-- ===================================================================

TestStatsBenchmark = setmetatable({}, { __index = Pause })

function TestStatsBenchmark:test_ShowBenchmark_enters_flow_block()
    self:ShowBenchmark()

    local flow = self.mock.flows[self.mock.u32(self.mock.joaat("benchmark_flow"))]
    lu.assertTrue(flow.requested)
    lu.assertEquals(flow.entered, 0)
end

function TestStatsBenchmark:test_ShowBenchmark_writes_live_frame_rate()
    self:ShowBenchmark()

    lu.assertEquals(self.mock.get("BenchmarkDataStore.rawCurrentFps"), "50.0")
end

function TestStatsBenchmark:test_ShowBenchmark_writes_text_over_frame_rate()
    self:ShowBenchmark({ value = "Steady" })

    lu.assertEquals(self.mock.get("BenchmarkDataStore.rawCurrentFps"), "Steady")
end

function TestStatsBenchmark:test_ShowBenchmark_shows_end_screen()
    self:ShowBenchmark({ endScreen = true })

    lu.assertTrue(self.mock.get("BenchmarkDataStore.showEndscreen"))
end

function TestStatsBenchmark:test_ShowBenchmark_again_changes_options()
    self:ShowBenchmark()

    self:ShowBenchmark({ endScreen = true })

    lu.assertTrue(self.mock.get("BenchmarkDataStore.showEndscreen"))
end

function TestStatsBenchmark:test_ShowBenchmark_refuses_non_table()
    lu.assertFalse(self:ShowBenchmark("on"))
end

function TestStatsBenchmark:test_IsBenchmarkShown_returns_true_while_shown()
    self:ShowBenchmark()

    lu.assertTrue(self:CallStats(function(api)
        return api.IsBenchmarkShown()
    end))
end

function TestStatsBenchmark:test_HideBenchmark_releases_flow_block()
    self:ShowBenchmark()

    self:CallStats(function(api)
        api.HideBenchmark()
    end)

    local flow = self.mock.flows[self.mock.u32(self.mock.joaat("benchmark_flow"))]
    lu.assertTrue(flow.released)
end

function TestStatsBenchmark:test_flow_block_that_doesnt_load_hides_overlay()
    self.mock.flowLoadFrames = 100000

    self:ShowBenchmark()
    self.mock.time = self.mock.time + 2500
    self.mock.ticks(3)

    Fixture.TakeLogLines(self.mock, "didn't load")
    lu.assertFalse(self:CallStats(function(api)
        return api.IsBenchmarkShown()
    end))
end

function TestStatsBenchmark:test_consumer_stopping_hides_overlay()
    self:ShowBenchmark()

    self.mock.stop("second")
    self.mock.ticks(2)

    lu.assertNil(self.mock.resources["native-stats"].env.NativeStats.Benchmark.shown)
end

os.exit(lu.LuaUnit.run())
