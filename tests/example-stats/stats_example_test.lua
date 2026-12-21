-- Integration tests for example-stats' pause menu demos, run against the mock with
-- native-stats: /stats_example photo, stars, completion, benchmark and endscreen,
-- the footer every page it opens shows and the example values of the core and
-- horse pages

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-stats"
local EXAMPLE <const> = "resources/[examples]/example-stats"

TestStatsExamplePause = {}

function TestStatsExamplePause:setUp()
    self.mock = Fixture.NewMock()
    self.mock.globals.GetFrameTime = function()
        return 0.025
    end
    self.mock.globals.IsPedJumping = function()
        return false
    end
    -- The attribute and mount natives the pages read, as for a fresh character
    -- with no horse
    for _, name in ipairs({
        "GetAttributeCoreValue",
        "GetAttributeRank",
        "GetAttributePoints",
        "GetAttributeBaseRank",
        "GetMaxAttributeRank",
        "GetMaxAttributePoints",
        "GetAttributeBonusRank",
        "GetMountOwnedByPlayer",
        "GetMount",
        "GetLastMount",
    }) do
        self.mock.globals[name] = function()
            return 0
        end
    end
    self.mock.globals.GetTemperatureAtCoords = function()
        return 12.0
    end
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, CORE)
    self.mock.resources["native-stats"].env.NativeStats.Config.fillPauseMenu = false
    Fixture.StartResource(self.mock, EXAMPLE)
    self.mock.ticks(2)
end

function TestStatsExamplePause:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Runs /stats_example with an argument.
---@param argument string
function TestStatsExamplePause:Run(argument)
    Fixture.RunCommand(self.mock, "stats_example", { argument }, 3)
end

function TestStatsExamplePause:test_photo_turns_photo_mode_item_on()
    self:Run("photo")

    lu.assertTrue(self.mock.get("@root.bEnablePauseMenuPhotoMode"))
    lu.assertTrue(self.mock.get("@root.bPauseMenuPhotoModeVisible"))
end

function TestStatsExamplePause:test_photo_again_gives_item_back_to_game()
    self:Run("photo")

    self:Run("photo")

    lu.assertEquals(self.mock.resources["native-stats"].env.NativeStats.Flags.Get(), {})
end

function TestStatsExamplePause:test_stars_turns_new_content_stars_on()
    self:Run("stars")

    lu.assertTrue(self.mock.get("pause_menu_root.hub_new_star_visible"))
    lu.assertTrue(self.mock.get("pause_menu_root.progress_new_star_visible"))
end

function TestStatsExamplePause:test_stars_again_hides_them()
    self:Run("stars")

    self:Run("stars")

    lu.assertFalse(self.mock.get("pause_menu_root.hub_new_star_visible"))
end

function TestStatsExamplePause:test_completion_sets_page_with_checklist()
    self:Run("completion")

    lu.assertEquals(self.mock.get("progress.nameText"), "Session Goals")
    lu.assertEquals(#self.mock.get("progress.checklist").items, 5)
    lu.assertEquals(#self.mock.get("progress.itemList").items, 4)
end

function TestStatsExamplePause:test_completion_shows_player_picture()
    self:Run("completion")

    lu.assertEquals(self.mock.get("progress.textureName"), "MULTIPLAYER_PLAYER")
    lu.assertEquals(self.mock.get("progress.textureTxd"), self.mock.joaat("pm_player_mp"))
end

function TestStatsExamplePause:test_completion_shows_partial_progress()
    self:Run("completion")

    lu.assertEquals(self.mock.get("progress.completionPercent"), "25%")
    lu.assertTrue(self.mock.get("progress.checklistItem0.isComplete"))
    lu.assertFalse(self.mock.get("progress.checklistItem1.isComplete"))
end

--- Builds a page through native-stats with the example's builders.
---@param id string
---@return table page
function TestStatsExamplePause:BuildPage(id)
    return (self.mock.resources["native-stats"].env.NativeStats.Pages.Build(id))
end

function TestStatsExamplePause:test_horse_page_without_horse_shows_example_horse()
    local page = self:BuildPage("horse")

    local overview = page.rows[2].info
    lu.assertEquals(#page.rows, 5)
    lu.assertEquals(overview.horse.health, { value = 0.6, core = 12 })
    lu.assertTrue(overview.horse.bonding)
    lu.assertEquals(overview.attributes[1].bar.value, 60)
end

function TestStatsExamplePause:test_index_names_horse_tile_without_horse()
    local index = self:BuildPage("index")

    lu.assertEquals(index.horseName.__nativeText, "horse.name")
end

function TestStatsExamplePause:test_core_page_shows_example_level_and_session_rows()
    local page = self:BuildPage("stamina")

    local progression = page.rows[3]
    lu.assertEquals(progression.info.progression, {
        "toast_rpg_level_stamina",
        "TOAST_RPG_LEVEL_3_0",
    })
    lu.assertEquals(#progression.info.attributes, 2)
    lu.assertEquals(page.rows[4].group.__nativeText, "session.group")
    lu.assertEquals(#page.rows, 6)
    lu.assertEquals(#page.card.lines, 2)
end

function TestStatsExamplePause:test_core_page_keeps_game_level_with_icon()
    self.mock.globals.GetAttributeRank = function()
        return 5
    end

    local page = self:BuildPage("health")

    lu.assertEquals(page.rows[3].info.progression, {
        "toast_rpg_level_health",
        "TOAST_RPG_LEVEL_5_0",
    })
end

function TestStatsExamplePause:test_completion_opens_story_progress_pages()
    self:Run("completion")

    lu.assertTrue(self.mock.GetApp("progress_menu").running)
end

function TestStatsExamplePause:test_completion_shows_footer()
    self:Run("completion")

    lu.assertNotEquals(self.mock.get("progress.tooltipText") or 0, 0)
end

function TestStatsExamplePause:test_every_page_shows_footer()
    local empty = {}
    for _, page in ipairs({ "general", "health", "stamina", "deadeye", "horse" }) do
        Fixture.RunCommand(self.mock, "stats_example", { page }, 6)
        if (self.mock.get("playerSkillsInfoboxDatastore.tooltipText") or 0) == 0 then
            empty[#empty + 1] = page
        end
        Fixture.CallApi(self.mock, "example-stats", "NativeStats", function(api)
            api.Close()
        end)
        self.mock.ticks(4)
    end

    lu.assertEquals(empty, {})
end

function TestStatsExamplePause:test_benchmark_shows_frame_rate()
    self:Run("benchmark")

    lu.assertEquals(self.mock.get("BenchmarkDataStore.rawCurrentFps"), "40.0")
    lu.assertFalse(self.mock.get("BenchmarkDataStore.showEndscreen"))
end

function TestStatsExamplePause:test_benchmark_again_hides_overlay()
    self:Run("benchmark")

    self:Run("benchmark")

    lu.assertNil(self.mock.resources["native-stats"].env.NativeStats.Benchmark.shown)
end

function TestStatsExamplePause:test_endscreen_shows_end_screen()
    self:Run("endscreen")

    lu.assertTrue(self.mock.get("BenchmarkDataStore.showEndscreen"))
end

os.exit(lu.LuaUnit.run())
