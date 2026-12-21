-- Integration tests for native-stats, run against the mock with example-stats
-- and a second consumer: the first screen and its cards, the pages the app's
-- events show, a focused row's info box, refreshes, builders, page handles, the
-- horse page, closing, interrupts, the game's own launch, the server's open,
-- the builders' lifetimes and the pause menu's player screens

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-stats"
local EXAMPLE <const> = "resources/[examples]/example-stats"
local API <const> = "resources/native-stats/client/api.lua"

local CHANNEL <const> = "pause_menu"
local SKILLS <const> = "playerSkillsDatastore"
local INFO <const> = "playerSkillsInfoboxDatastore"

-- The player's and a horse's entities
local PLAYER <const> = 1
local HORSE <const> = 50

-- The game's texts the pages read
local GAME_TEXTS <const> = {
    PMPLAYER_GENERAL = "General",
    PMPLAYER_HEALTH = "Health",
    PMPLAYER_STAMINA = "Stamina",
    PMPLAYER_DEADEYE = "Dead Eye",
    PMPLAYER_GENERAL_STATS = "General Stats",
    PMPLAYER_HORSE = "Horse",
    AT_HORSE = "Horse",
    PMPLAYER_OVERVIEW = "Overview",
    PMPLAYER_PROGRESSION = "Progression",
    PMPLAYER_STATISTICS = "Statistics",
    PMPLAYER_CONDITIONS = "Conditions",
    PMPLAYER_LIFE_STATS = "Life Stats",
    PMPLAYER_CORE_PC = "Core % Remaining",
    PMPLAYER_CORE_PC_VALUE = "~1~%",
    PMPLAYER_VALUE_X_OF_Y = "~1~/~2~",
    PMPLAYER_VALUE_LEVEL = "Level ~1~",
    PMPLAYER_PROGRESSION_STAT_NEXT = "Progress to Next Level",
    PMPLAYER_HEALTH_PROGRESSION_STAT_MAX = "Max Health",
    HORSE_BONDING_LEVEL = "Level ~1~",
    PMPLAYER_HORSE_PHYSIQUE_STAT_SPEED = "Speed",
    PMPLAYER_HORSE_PHYSIQUE_STAT_ACCELERATION = "Acceleration",
}

--- Installs the player's and a horse's attributes into the mock's globals.
---@param Mock table The mock.
---@return table game { cores, ranks, baseRanks, points, ownedHorse,
--- temperature, clears }.
local function installGame(Mock)
    local globals = Mock.globals
    local game = {
        cores = { [PLAYER] = { [0] = 75, [1] = 40, [2] = 100 }, [HORSE] = { [0] = 60, [1] = 80 } },
        ranks = { [PLAYER] = { [0] = 3, [1] = 2, [2] = 1 }, [HORSE] = { [7] = 2 } },
        baseRanks = { [HORSE] = { [0] = 4, [1] = 5, [5] = 6, [6] = 3 } },
        points = { [PLAYER] = { [0] = 120 } },
        ownedHorse = 0,
        temperature = 12.0,
        clears = 0,
    }

    for key, text in pairs(GAME_TEXTS) do
        globals.AddTextEntry(key, text)
    end

    --- Reads an entity's attribute value from one of the game's tables.
    ---@param list table
    ---@param entity integer
    ---@param attribute integer
    ---@return number
    local function readValue(list, entity, attribute)
        local values = list[entity]
        return values and values[attribute] or 0
    end

    globals.GetAttributeCoreValue = function(entity, attribute)
        return readValue(game.cores, entity, attribute)
    end
    globals.GetAttributeRank = function(entity, attribute)
        return readValue(game.ranks, entity, attribute)
    end
    globals.GetAttributePoints = function(entity, attribute)
        return readValue(game.points, entity, attribute)
    end
    globals.GetAttributeBaseRank = function(entity, attribute)
        return readValue(game.baseRanks, entity, attribute)
    end
    globals.GetMaxAttributeRank = function()
        return 10
    end
    globals.GetMaxAttributePoints = function()
        return 400
    end
    globals.GetAttributeBonusRank = function()
        return 1
    end
    globals.GetMountOwnedByPlayer = function()
        return game.ownedHorse
    end
    globals.GetMount = function()
        return 0
    end
    globals.GetLastMount = function()
        return 0
    end
    globals.DoesEntityExist = function(entity)
        return entity == PLAYER or (entity == HORSE and game.ownedHorse == HORSE)
    end
    globals.GetPlayerName = function()
        return "Arthur"
    end
    globals.IsPedJumping = function()
        return false
    end
    globals.GetTemperatureAtCoords = function()
        return game.temperature
    end
    local clear = globals.DatabindingClearBindingArray
    globals.DatabindingClearBindingArray = function(...)
        game.clears = game.clears + 1
        return clear(...)
    end

    return game
end

--- Creates a test class with native-stats, example-stats and the consumer
--- "second" started, and the app opened unless told not to.
---@param opened boolean? Whether setUp opens the app.
---@return table class
local function newClass(opened)
    local class = {}

    function class:setUp()
        self.mock = Fixture.NewMock()
        self.mock.convars.native_stats_debug = "1"
        self.game = installGame(self.mock)
        Fixture.StartLibrary(self.mock)
        Fixture.StartResource(self.mock, CORE)
        Fixture.StartResource(self.mock, EXAMPLE)
        self.mock.start("second", { API })
        self.app = self.mock.GetApp("stats_menu")
        self.events = {}
        self.mock.run("second", function()
            for _, name in ipairs({ "opened", "closed", "page" }) do
                self.mock.globals.AddEventHandler("native-stats:" .. name, function(value)
                    self.events[#self.events + 1] = { name = name, value = value }
                end)
            end
        end)

        if opened then
            self.ok, self.reason = self:Open()
        end
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Calls body as "second", with its NativeStats.
    ---@param body function Gets NativeStats.
    ---@return any ... What body returns.
    function class:CallStats(body)
        return Fixture.CallApi(self.mock, "second", "NativeStats", body)
    end

    --- Opens the app as "second", in a thread, and lets it finish.
    ---@param options table?
    ---@return boolean? ok
    ---@return string? reason
    function class:Open(options)
        local ok, reason
        self.app.closing = 0
        self.mock.spawn("second", function()
            ok, reason = self.mock.resources.second.env.NativeStats.Open(options)
        end)
        self.mock.ticks(5)
        return ok, reason
    end

    --- Closes the app as "second".
    function class:Close()
        self:CallStats(function(api)
            api.Close()
        end)
        self.mock.ticks(2)
    end

    --- Gets the value of the last core event of a name.
    ---@param name string "opened", "closed" or "page".
    ---@return any value nil when none was raised.
    ---@return boolean raised
    function class:GetLastEvent(name)
        for index = #self.events, 1, -1 do
            if self.events[index].name == name then return self.events[index].value, true end
        end

        return nil, false
    end

    --- Lists a list's entries as { template, name, id }.
    ---@param path string
    ---@return table[]
    function class:GetEntries(path)
        local list = self.mock.get(path)
        local result = {}
        for _, item in ipairs(list and list.items or {}) do
            local record = self.mock.databinding.entries[item.entry]
            result[#result + 1] = {
                template = item.template,
                name = record and record.name,
                id = item.entry,
            }
        end

        return result
    end

    --- Sends one of the app's events on the pause menu's channel, then two
    --- frames.
    ---@param event string "ITEM_SELECTED" or "ITEM_FOCUSED".
    ---@param hash string The event's hash name.
    ---@param datastore integer? The row's entry.
    function class:PostEvent(event, hash, datastore)
        self.mock.PostUiEvent(CHANNEL, {
            event = self.mock.u32(self.mock.joaat(event)),
            intParam = 0,
            hash = self.mock.joaat(hash),
            datastore = datastore or 0,
        })
        self.mock.ticks(2)
    end

    --- Shows the Health page through its select event.
    function class:ShowHealth()
        self:PostEvent("ITEM_SELECTED", "PAUSE_UI_RPG_DETAIL_HEALTH_SELECT_EVENT")
    end

    --- Runs frames past the core's next refresh.
    function class:RunRefresh()
        local config = self.mock.resources["native-stats"].env.NativeStats.Config
        self.mock.time = self.mock.time + config.refreshIntervalMs + 10
        self.mock.ticks(2)
    end

    --- Runs /stats_example with an argument.
    ---@param argument string
    function class:RunExample(argument)
        Fixture.RunCommand(self.mock, "stats_example", { argument }, 1)
    end

    --- Runs /native_stats state and gets what it prints.
    ---@return string
    function class:GetState()
        local from = #self.mock.log
        Fixture.RunCommand(self.mock, "native_stats", { "state" }, 0)
        return Fixture.GetLogSince(self.mock, from)
    end

    return class
end

--- Gets the hash a text field holds for a game text key.
---@param Mock table The mock.
---@param key string
---@return integer
local function getLabel(Mock, key)
    return Mock.joaat(key)
end

TestStatsOpen = newClass(true)

function TestStatsOpen:test_Open_returns_true()
    lu.assertTrue(self.ok, tostring(self.reason))
end

function TestStatsOpen:test_Open_launches_app_on_first_screen()
    lu.assertTrue(self.app.running)
    lu.assertEquals(self.app.entry or 0, 0)
end

function TestStatsOpen:test_Open_raises_opened()
    local _, raised = self:GetLastEvent("opened")

    lu.assertTrue(raised)
end

function TestStatsOpen:test_Open_writes_player_and_horse_tile_names()
    lu.assertEquals(self.mock.get("@root.playerName"), "Arthur")
    lu.assertEquals(self.mock.get("@root.horseName"), "Boadicea")
end

function TestStatsOpen:test_Open_writes_player_tile_picture()
    lu.assertEquals(self.mock.get("player.multiplayerPlayerTexture"), "MULTIPLAYER_PLAYER")
    lu.assertEquals(self.mock.get("player.multiplayerPlayerTXD"), "pm_player_mp")
end

function TestStatsOpen:test_Open_lets_horse_tile_be_picked_without_horse()
    lu.assertTrue(self.mock.get("sessionInfo.isHorseAlive"))
end

function TestStatsOpen:test_Open_writes_cards_title()
    lu.assertEquals(self.mock.get("sessionInfo.characterName"), "Arthur")
end

function TestStatsOpen:test_Open_turns_delete_prompt_off_by_default()
    lu.assertFalse(self.mock.get("sessionInfo.isCharacterDeleteAvailable"))
end

function TestStatsOpen:test_Open_writes_four_core_cards_and_general_stats()
    local cards = self:GetEntries(SKILLS .. ".playerSkillPanel")

    lu.assertEquals(#cards, 5)
    lu.assertEquals(cards[1].template, "pause_info_panel_list")
end

function TestStatsOpen:test_Open_writes_health_card()
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgPanel1.label"), getLabel(self.mock, "PMPLAYER_HEALTH"))
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgPanel1.textureName"), "MP_PLAYER_HEALTH")
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgPanel1.iconTextureName"), "ITEMTYPE_PLAYER_HEALTH")
end

function TestStatsOpen:test_Open_links_cards_to_their_pages()
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgPanel1.link"), getLabel(self.mock, "to_health"))
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgPanel4.link"), getLabel(self.mock, "to_mp_general_stat"))
end

function TestStatsOpen:test_Open_writes_health_core_line()
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgLines01.value"), "75%")
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgLines01.label"), "Core % Remaining")
    lu.assertEquals(#self:GetEntries(SKILLS .. ".rpgPanel1.attributes"), 2)
end

function TestStatsOpen:test_Open_adds_example_lines_to_general_card()
    lu.assertEquals(#self:GetEntries(SKILLS .. ".rpgPanel0.attributes"), 2)
end

function TestStatsOpen:test_Open_shows_no_temperature_icon_or_footer_when_fair()
    lu.assertFalse(self.mock.get(SKILLS .. ".rpgPanel0.isTemperatureVisible"))
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgPanel0.footerText"), "")
end

TestStatsPage = newClass(true)

local openForPage = TestStatsPage.setUp

function TestStatsPage:setUp()
    openForPage(self)
    self:ShowHealth()
    self.rows = self:GetEntries(INFO .. ".itemList")
end

--- Focuses the Health page's Progression row.
function TestStatsPage:FocusProgression()
    self:PostEvent("ITEM_FOCUSED", "PAUSE_UI_RPG_DETAIL_ITEM_FOCUS", self.rows[3].id)
end

function TestStatsPage:test_select_writes_game_rows_and_example_session_rows()
    lu.assertEquals(#self.rows, 6)
    lu.assertEquals(self.rows[1].template, "player_group_item")
    lu.assertEquals(self.rows[2].template, "player_list_item")
end

function TestStatsPage:test_select_writes_page_title()
    lu.assertEquals(self.mock.get(INFO .. ".pageTitle"), "Health")
end

function TestStatsPage:test_select_writes_level_and_place_of_row()
    lu.assertEquals(self.mock.get(INFO .. ".rpgItems2.value"), "Level 3")
    lu.assertEquals(self.mock.get(INFO .. ".rpgItems2.rpg_pause_item_index"), 2)
end

function TestStatsPage:test_select_writes_first_row_info_box()
    lu.assertEquals(self.mock.get(INFO .. ".label"), getLabel(self.mock, "PMPLAYER_OVERVIEW"))
end

function TestStatsPage:test_overview_shows_health_core_only()
    lu.assertTrue(self.mock.get(INFO .. ".RPGPlayerHealthVisible"))
    lu.assertFalse(self.mock.get(INFO .. ".RPGPlayerStaminaVisible"))
end

function TestStatsPage:test_overview_writes_attribute_line_with_icon()
    lu.assertEquals(self.mock.get(INFO .. ".rpgInfo0.value"), "75%")
    lu.assertEquals(self.mock.get(INFO .. ".rpgInfo0.iconTexture"), "RPG_Health")
end

function TestStatsPage:test_select_raises_page_with_page()
    lu.assertEquals(self:GetLastEvent("page"), "health")
end

function TestStatsPage:test_IsOpen_returns_page_shown()
    local _, page = self:CallStats(function(api)
        return api.IsOpen()
    end)

    lu.assertEquals(page, "health")
end

function TestStatsPage:test_focus_writes_row_info_box_without_core()
    self:FocusProgression()

    lu.assertEquals(self.mock.get(INFO .. ".label"), getLabel(self.mock, "PMPLAYER_PROGRESSION"))
    lu.assertFalse(self.mock.get(INFO .. ".RPGPlayerHealthVisible"))
end

function TestStatsPage:test_focus_writes_level_icon()
    self:FocusProgression()

    lu.assertEquals(self.mock.get(INFO .. ".RPGPlayerProgressionIconTxn"), "TOAST_RPG_LEVEL_3_0")
    lu.assertEquals(self.mock.get(INFO .. ".RPGPlayerProgressionIconTxd"), "toast_rpg_level_health")
end

function TestStatsPage:test_focus_writes_progress_and_level_lines()
    self:FocusProgression()

    lu.assertEquals(#self:GetEntries(INFO .. ".attributes"), 2)
    lu.assertEquals(self.mock.get(INFO .. ".rpgInfo0.value"), "120/400")
    lu.assertEquals(self.mock.get(INFO .. ".rpgInfo1.value"), "3/10")
end

function TestStatsPage:test_refresh_writes_new_core_and_level()
    self.game.cores[PLAYER][0] = 50
    self.game.ranks[PLAYER][0] = 4

    self:RunRefresh()

    lu.assertEquals(self.mock.get(SKILLS .. ".rpgLines01.value"), "50%")
    lu.assertEquals(self.mock.get(INFO .. ".rpgItems2.value"), "Level 4")
end

function TestStatsPage:test_refresh_keeps_focused_row_info_box()
    self:FocusProgression()

    self:RunRefresh()

    lu.assertEquals(self.mock.get(INFO .. ".label"), getLabel(self.mock, "PMPLAYER_PROGRESSION"))
end

function TestStatsPage:test_refresh_clears_no_list_when_rows_are_same()
    local clears = self.game.clears

    self:RunRefresh()

    lu.assertEquals(self.game.clears, clears)
end

--- Adds a builder to the Health page that adds a row and keeps its context.
---@return table builder
function TestStatsPage:AddTonicBuilder()
    return self:CallStats(function(api)
        return api.AddBuilder("health", function(page, context)
            self.context = context
            page.rows[#page.rows + 1] = {
                label = "Max Health Tonic",
                value = "2",
                accent = true,
                info = { description = "A tonic." },
            }
            page.tooltip = "Drink tonics"
        end)
    end)
end

function TestStatsPage:test_AddBuilder_returns_builder()
    lu.assertNotNil(self:AddTonicBuilder())
end

function TestStatsPage:test_AddBuilder_adds_row_to_shown_page()
    self:AddTonicBuilder()

    lu.assertEquals(#self:GetEntries(INFO .. ".itemList"), 7)
    lu.assertTrue(self.mock.get(INFO .. ".rpgItems6.isAccentColorActive"))
end

function TestStatsPage:test_AddBuilder_gives_page_and_ped_in_context()
    self:AddTonicBuilder()

    lu.assertEquals(self.context.page, "health")
    lu.assertEquals(self.context.ped, PLAYER)
end

--- Adds a builder to the Health page that raises an error, and takes the
--- lines it logs out of the log, so tearDown doesn't fail on them.
---@return string log What it logged.
function TestStatsPage:AddFailingBuilder()
    local from = #self.mock.log
    self:CallStats(function(api)
        return api.AddBuilder("health", function()
            error("broken builder")
        end)
    end)

    local log = Fixture.GetLogSince(self.mock, from)
    for index = #self.mock.log, from + 1, -1 do
        self.mock.log[index] = nil
    end

    return log
end

function TestStatsPage:test_failing_builder_keeps_page_as_builders_before_made_it()
    self:AddTonicBuilder()

    self:AddFailingBuilder()

    lu.assertEquals(#self:GetEntries(INFO .. ".itemList"), 7)
end

function TestStatsPage:test_failing_builder_logs_its_error()
    local log = self:AddFailingBuilder()

    lu.assertStrContains(log, "broken builder")
end

function TestStatsPage:test_RemoveBuilder_takes_its_row_away()
    local builder = self:AddTonicBuilder()

    self:CallStats(function(api)
        api.RemoveBuilder(builder)
    end)

    lu.assertEquals(#self:GetEntries(INFO .. ".itemList"), 6)
end

function TestStatsPage:test_AddBuilder_refuses_unknown_page()
    local builder = self:CallStats(function(api)
        return api.AddBuilder("nowhere", function() end)
    end)

    lu.assertNil(builder)
end

function TestStatsPage:test_GetPage_returns_page_with_example_rows()
    local page = self:CallStats(function(api)
        return api.GetPage("general")
    end)

    lu.assertEquals(#page.rows, 4)
end

function TestStatsPage:test_page_handle_setters_set_keys_over_game()
    local title, tooltip = self:CallStats(function(api)
        local health = api.GetPageHandle("health")
        health:SetTitle("Vigor")
        health:Set({ tooltip = "Eat well." })
        return health:GetTitle(), health:Get("tooltip")
    end)

    lu.assertEquals(title, "Vigor")
    lu.assertEquals(tooltip, "Eat well.")
end

function TestStatsPage:test_page_handle_Set_nil_gives_key_back_to_game()
    local title = self:CallStats(function(api)
        local health = api.GetPageHandle("health")
        health:SetTitle("Vigor")
        health:Set("title", nil)
        health:Update({ tooltip = api.unset })
        return health:GetTitle()
    end)

    lu.assertNotEquals(title, "Vigor")
end

TestStatsExample = newClass(true)

function TestStatsExample:test_cold_lights_temperature_icon_and_footer()
    self.game.temperature = -5.0

    self:CallStats(function(api)
        api.Refresh()
    end)

    lu.assertTrue(self.mock.get(SKILLS .. ".rpgPanel0.isTemperatureVisible"))
    lu.assertTrue(self.mock.get(SKILLS .. ".rpgPanel0.isTemperatureActive"))
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgPanel0.TemperatureTexture"), "rpg_cold")
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgPanel0.footerText"), "Conditions")
end

function TestStatsExample:test_general_stats_page_shows_example_rows()
    self:PostEvent("ITEM_SELECTED", "PAUSE_UI_RPG_DETAIL_STATS_SELECT_EVENT")

    lu.assertEquals(#self:GetEntries(INFO .. ".itemList"), 5)
    lu.assertEquals(self.mock.get(INFO .. ".pageTitle"), "General Stats")
    lu.assertEquals(self.mock.get(INFO .. ".textureName"), "MP_PLAYER_GENERAL_LIFE_STATS")
end

function TestStatsExample:test_off_empties_shown_general_stats_page()
    self:PostEvent("ITEM_SELECTED", "PAUSE_UI_RPG_DETAIL_STATS_SELECT_EVENT")

    self:RunExample("off")

    lu.assertEquals(#self:GetEntries(INFO .. ".itemList"), 0)
end

function TestStatsExample:test_off_removes_general_stats_card()
    self:RunExample("off")

    lu.assertEquals(#self:GetEntries(SKILLS .. ".playerSkillPanel"), 4)
end

function TestStatsExample:test_on_brings_general_stats_card_back()
    self:RunExample("off")

    self:RunExample("on")

    lu.assertEquals(#self:GetEntries(SKILLS .. ".playerSkillPanel"), 5)
end

TestStatsClose = newClass(true)

function TestStatsClose:test_player_closing_raises_closed_with_back()
    self.app.running = false
    self.mock.ticks(2)

    lu.assertEquals(self:GetLastEvent("closed"), "back")
end

function TestStatsClose:test_IsOpen_returns_false_when_player_closed_app()
    self.app.running = false
    self.mock.ticks(2)

    local open = self:CallStats(function(api)
        return api.IsOpen()
    end)

    lu.assertFalse(open)
end

function TestStatsClose:test_Close_closes_app_and_raises_closed_with_script()
    self:Close()

    lu.assertFalse(self.app.running)
    lu.assertEquals(self:GetLastEvent("closed"), "script")
end

function TestStatsClose:test_damage_closes_app_as_interrupt()
    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", { PLAYER, 0, 0, 0, 0, 0, 0, 0, 0 })
    self.mock.ticks(3)

    lu.assertEquals(self:GetLastEvent("closed"), "interrupt")
end

function TestStatsClose:test_Open_opens_again_after_Close()
    self:Close()
    self.mock.ticks(10)

    local ok = self:Open()

    lu.assertTrue(ok)
end

function TestStatsClose:test_Open_opens_again_after_interrupt_ends()
    self:Close()
    self.mock.ped.dead = true
    self:Open()
    self.mock.ped.dead = false

    local ok = self:Open()

    lu.assertTrue(ok)
end

TestStatsOpenRefused = newClass()

function TestStatsOpenRefused:test_Open_refuses_general_stats_page()
    local _, reason = self:Open({ page = "stats" })

    lu.assertEquals(reason, "unknownPage")
end

function TestStatsOpenRefused:test_Open_refuses_hidden_page()
    self:CallStats(function(api)
        api.GetPageHandle("health"):SetHidden(true)
    end)

    local _, reason = self:Open({ page = "health" })

    lu.assertEquals(reason, "hidden")
end

function TestStatsOpenRefused:test_Open_opens_page_again_when_hidden_is_nil()
    self:CallStats(function(api)
        api.GetPageHandle("health"):SetHidden(true)
        api.GetPageHandle("health"):SetHidden(nil)
    end)

    local ok = self:Open({ page = "health" })

    lu.assertTrue(ok)
end

function TestStatsOpenRefused:test_Open_refuses_when_interrupted()
    self.mock.ped.dead = true

    local ok, reason = self:Open()

    lu.assertFalse(ok == true)
    lu.assertNotNil(reason)
end

TestStatsHorse = newClass()

local startForHorse = TestStatsHorse.setUp

function TestStatsHorse:setUp()
    startForHorse(self)
    self.game.ownedHorse = HORSE
    self.ok, self.reason = self:Open({ page = "horse" })
end

function TestStatsHorse:test_Open_opens_horse_page_alone_through_its_entry()
    lu.assertTrue(self.ok, tostring(self.reason))
    lu.assertEquals(self.app.entry, self.mock.u32(self.mock.joaat("stats_horse")))
end

function TestStatsHorse:test_Open_lets_horse_tile_be_picked()
    lu.assertTrue(self.mock.get("sessionInfo.isHorseAlive"))
end

function TestStatsHorse:test_Open_writes_horse_page_and_bonding_level()
    lu.assertEquals(self.mock.get(INFO .. ".pageTitle"), "Horse")
    lu.assertEquals(self.mock.get(INFO .. ".rpgItems2.value"), "Level 2")
end

function TestStatsHorse:test_overview_writes_health_ring()
    local ring = INFO .. ".horseRPGStats.health."

    lu.assertTrue(self.mock.get(ring .. "isVisible"))
    lu.assertEquals(self.mock.get(ring .. "normalizedValue"), 0.5)
    lu.assertEquals(self.mock.get(ring .. "healthCore.status.state"), 9)
end

function TestStatsHorse:test_overview_shows_bonding_and_speed_bar()
    lu.assertTrue(self.mock.get(INFO .. ".horseRPGStats.bonding.isVisible"))
    lu.assertEquals(self.mock.get(INFO .. ".rpgInfo0.statValue"), 70.0)
    lu.assertTrue(self.mock.get(INFO .. ".rpgInfo0.barVisible"))
end

function TestStatsHorse:test_overview_leaves_bonding_icon_to_engine()
    lu.assertNil(self.mock.get(INFO .. ".bonding.bondingRankTexture"))
end

function TestStatsHorse:test_bonding_false_hides_bonding_item()
    self:CallStats(function(api)
        api.AddBuilder("horse", function(page)
            page.rows[2].info.horse.bonding = false
        end)
    end)
    self.mock.ticks(2)

    lu.assertFalse(self.mock.get(INFO .. ".horseRPGStats.bonding.isVisible"))
end

TestStatsLaunch = newClass()

function TestStatsLaunch:test_takes_over_game_own_launch()
    self.app.running = true
    self.mock.ticks(10)

    local open = self:CallStats(function(api)
        return api.IsOpen()
    end)

    lu.assertTrue(open)
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgPanel1.label"), getLabel(self.mock, "PMPLAYER_HEALTH"))
end

function TestStatsLaunch:test_server_open_opens_page_it_names()
    self.mock.trigger("native-stats:open", { page = "deadeye" })
    self.mock.ticks(5)

    lu.assertEquals(self.app.entry, self.mock.u32(self.mock.joaat("stats_deadeye")))
end

function TestStatsLaunch:test_server_close_closes_app()
    self.mock.trigger("native-stats:open", { page = "deadeye" })
    self.mock.ticks(5)

    self.mock.trigger("native-stats:close")
    self.mock.ticks(2)

    lu.assertFalse(self.app.running)
end

function TestStatsLaunch:test_index_builder_writes_first_screen()
    self:CallStats(function(api)
        api.AddBuilder("index", function(index)
            index.characterName = "Second"
        end)
    end)

    self:Open()

    lu.assertEquals(self.mock.get("sessionInfo.characterName"), "Second")
    lu.assertStrContains(self:GetState(), "Builders: index: 2")
end

function TestStatsLaunch:test_deleteAvailable_turns_delete_prompt_on_and_nil_off()
    self:Open()

    self:CallStats(function(api)
        api.GetPageHandle("index"):SetDeleteAvailable(true)
    end)
    self.mock.ticks(2)
    local on = self.mock.get("sessionInfo.isCharacterDeleteAvailable")
    self:CallStats(function(api)
        api.GetPageHandle("index"):Set("deleteAvailable", nil)
    end)
    self.mock.ticks(2)

    lu.assertTrue(on)
    lu.assertFalse(self.mock.get("sessionInfo.isCharacterDeleteAvailable"))
end

function TestStatsLaunch:test_removes_consumer_builders_when_it_stops()
    self:CallStats(function(api)
        api.AddBuilder("index", function(index)
            index.characterName = "Second"
        end)
    end)

    self.mock.stop("second")

    lu.assertStrContains(self:GetState(), "Builders: index: 1")
end

function TestStatsLaunch:test_late_start_event_adds_no_builder_twice()
    local before = self:GetState()

    self.mock.trigger("onClientResourceStart", "native-stats")

    lu.assertEquals(self:GetState(), before)
end

function TestStatsLaunch:test_example_off_removes_its_builders()
    self:RunExample("off")

    local state = self:GetState()
    lu.assertStrContains(state, "Builders: general: 0")
    lu.assertStrContains(state, "Builders: stats: 0")
end

function TestStatsLaunch:test_example_on_adds_its_builders_again()
    self:RunExample("off")

    self:RunExample("on")

    lu.assertNotStrContains(self:GetState(), "Builders: stats: 0")
end

TestStatsPauseMenu = newClass()

local startForPause = TestStatsPauseMenu.setUp

function TestStatsPauseMenu:setUp()
    startForPause(self)
    self.pause = self.mock.GetApp("pause_menu")
    self.pause.running = true
    self.mock.ticks(10)
end

function TestStatsPauseMenu:test_writes_cards_while_pause_menu_is_open()
    lu.assertEquals(self.mock.get(SKILLS .. ".rpgPanel1.label"), getLabel(self.mock, "PMPLAYER_HEALTH"))
end

function TestStatsPauseMenu:test_answers_page_pause_menu_shows()
    self:PostEvent("ITEM_SELECTED", "PAUSE_UI_RPG_DETAIL_STAMINA_SELECT_EVENT")

    lu.assertEquals(self.mock.get(INFO .. ".pageTitle"), "Stamina")
    lu.assertTrue(#self:GetEntries(INFO .. ".itemList") > 0)
end

function TestStatsPauseMenu:test_IsOpen_returns_false_while_pause_menu_shows()
    local open = self:CallStats(function(api)
        return api.IsOpen()
    end)

    lu.assertFalse(open)
end

function TestStatsPauseMenu:test_refreshes_cards_while_pause_menu_is_open()
    self.game.cores[PLAYER][0] = 50

    self:RunRefresh()

    lu.assertEquals(self.mock.get(SKILLS .. ".rpgLines01.value"), "50%")
end

function TestStatsPauseMenu:test_stops_filling_when_pause_menu_closes()
    self.pause.running = false
    self.mock.ticks(10)
    self.game.cores[PLAYER][0] = 50

    self:RunRefresh()

    lu.assertEquals(self.mock.get(SKILLS .. ".rpgLines01.value"), "75%")
end

os.exit(lu.LuaUnit.run())
