-- Integration tests for native-satchel's menu, run against the mock with
-- example-satchel giving it items and a consumer resource listening: opening,
-- tabs, item rows and the panel, the item database's keys, folders, the
-- example's own items, closing, other inventories, shop mode, the title,
-- refusals, the satchel key, a failed draw, restarts and extra prompts

local lu = require("luaunit")
local Fixture = require("support.fixture")
local SatchelMenu = require("support.satchel")

local CORE <const> = "resources/native-satchel"
local EXAMPLE <const> = "resources/[examples]/example-satchel"
local API <const> = "resources/native-satchel/client/api.lua"

local GRID <const> = SatchelMenu.GRID
local LIST <const> = SatchelMenu.LIST
local TABS <const> = SatchelMenu.TABS

-- native-lib's text for a locked slot, in English
local LOCKED_TEXT <const> = "This slot is locked."

-- The example stash's own text for its locked slots
local STASH_LOCKED_TEXT <const> = "Buy more stash space to use this slot."

-- The events the consumer listens to, from every resource
local EVENTS <const> = { "open", "close", "use", "category", "focus", "folder", "extra1", "extra2" }

-- The game's tabs, by id
local GAME_TABS <const> = {
    "recent",
    "provisions",
    "remedies",
    "ingredients",
    "materials",
    "kit",
    "valuables",
    "documents",
    "horse",
    "wagon",
    "donations",
    "send",
    "sell",
}

--- Starts native-lib, native-satchel, example-satchel and the consumer
--- "other", which hears every resource's events.
---@return table Mock
---@return table game The game table of tests/mocks/satchel.lua.
---@return table heard The events "other" heard, as lists by name.
local function startSatchel()
    local Mock = Fixture.NewMock()
    local game = require("mocks.satchel").Install(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Fixture.StartResource(Mock, EXAMPLE)
    Mock.start("other", { API })
    Mock.ticks(2)

    local heard = {}
    for _, name in ipairs(EVENTS) do
        heard[name] = {}
    end

    Fixture.CallApi(Mock, "other", "NativeSatchel", function(api)
        for _, name in ipairs(EVENTS) do
            api.AddEventHandler(name, function(event)
                heard[name][#heard[name] + 1] = event
            end, { allResources = true })
        end
    end)
    return Mock, game, heard
end

--- Calls body as a resource, with its NativeSatchel.
---@param Mock table The mock.
---@param resource string "other" or "example-satchel".
---@param body function Gets NativeSatchel.
---@return any ... What body returns.
local function callSatchel(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeSatchel", body)
end

--- Checks whether the satchel is open, as a resource asks.
---@param Mock table The mock.
---@return boolean
local function isOpen(Mock)
    return callSatchel(Mock, "other", function(api)
        return api.IsOpen()
    end)
end

--- Counts the help notices posted.
---@param Mock table The mock.
---@return integer count
local function countNotices(Mock)
    local count = 0
    for _, call in ipairs(Mock.natives or {}) do
        if call.hash == 0x049D5C615BD38BAD then -- _UI_FEED_POST_HELP_TEXT
            count = count + 1
        end
    end

    return count
end

--- Makes a test class whose setUp opens the satchel, on a tab when given one.
---@param tab string? The tab's id.
---@param options table? Open's options.
---@return table class
local function newOpenClass(tab, options)
    local class = {}

    function class:setUp()
        self.mock, self.game, self.heard = startSatchel()
        self.ok, self.reason = SatchelMenu.Open(self.mock, self.game, "other", options)
        if tab then
            self.tab = SatchelMenu.GoToTabById(self.mock, tab, self.heard.category)
        end
    end

    function class:tearDown()
        Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
    end

    --- Finds the row of an item by its item database name.
    ---@param list string The list's path.
    ---@param item string The item's database name.
    ---@return integer? index
    function class:FindItem(list, item)
        return SatchelMenu.FindItemRow(self.mock, self.game, list, item)
    end

    --- Reads a field of a grid row.
    ---@param index integer The row's 0-based index.
    ---@param name string The field.
    ---@return any
    function class:ReadGrid(index, name)
        return SatchelMenu.ReadRow(self.mock, GRID, index, name)
    end

    --- Reads a field of the datastore.
    ---@param path string The path under Satchel.
    ---@return any
    function class:Read(path)
        return SatchelMenu.Read(self.mock, path)
    end

    --- Focuses a row.
    ---@param list string The list's path.
    ---@param index integer The row's 0-based index.
    function class:Focus(list, index)
        SatchelMenu.Focus(self.mock, self.game, list, index)
    end

    --- Uses a prompt on a row.
    ---@param list string The list's path.
    ---@param index integer The row's 0-based index.
    ---@param prompt string The prompt's hash name.
    function class:Select(list, index, prompt)
        SatchelMenu.Select(self.mock, self.game, list, index, prompt)
    end

    return class
end

TestSatchelConfig = {}

function TestSatchelConfig:setUp()
    self.mock = startSatchel()
end

function TestSatchelConfig:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestSatchelConfig:test_config_names_only_settings_library_has()
    lu.assertNotStrContains(Fixture.GetLogSince(self.mock), "NativeLib.Set")
end

function TestSatchelConfig:test_game_tabs_have_handles()
    for _, id in ipairs(GAME_TABS) do
        local tab = callSatchel(self.mock, "other", function(api)
            return api.GetCategoryHandle(id)
        end)

        lu.assertNotNil(tab, id)
    end
end

function TestSatchelConfig:test_example_tabs_have_handles()
    for _, id in ipairs({ "example_quest", "example_stash" }) do
        local tab = callSatchel(self.mock, "example-satchel", function(api)
            return api.GetCategoryHandle(id)
        end)

        lu.assertNotNil(tab, id)
    end
end

function TestSatchelConfig:test_game_folder_has_handle()
    local folder = callSatchel(self.mock, "other", function(api)
        return api.GetFolderHandle("collector_card_swords")
    end)

    lu.assertNotNil(folder)
end

function TestSatchelConfig:test_example_folder_has_handle()
    local folder = callSatchel(self.mock, "example-satchel", function(api)
        return api.GetFolderHandle("example_keys")
    end)

    lu.assertNotNil(folder)
end

TestSatchelOpen = newOpenClass()

function TestSatchelOpen:test_opens_game_app()
    lu.assertTrue(self.ok)
    lu.assertTrue(self.mock.GetApp("satchel").running)
end

function TestSatchelOpen:test_enters_ingame_entry()
    lu.assertEquals(self.mock.GetApp("satchel").entry, self.mock.u32(self.mock.joaat("ingame")))
end

function TestSatchelOpen:test_shows_player_tabs_and_example_tabs()
    lu.assertEquals(SatchelMenu.GetSize(self.game, TABS), 10)
end

function TestSatchelOpen:test_first_tab_is_current_Recent()
    lu.assertEquals(SatchelMenu.ReadRow(self.mock, TABS, 0, "IconTexture"), self.mock.joaat("satchel_nav_all"))
    lu.assertTrue(SatchelMenu.ReadRow(self.mock, TABS, 0, "CurrentCategory"))
    lu.assertEquals(self:Read("Selected.Category"), 0x504364F1)
end

function TestSatchelOpen:test_open_is_heard()
    lu.assertEquals(#self.heard.open, 1)
end

function TestSatchelOpen:test_Recent_shows_sixteen_items()
    lu.assertEquals(#SatchelMenu.GetGridIds(self.mock, self.game), 16)
end

TestSatchelItems = newOpenClass("provisions")

function TestSatchelItems:test_tab_shows_its_title_and_is_heard()
    lu.assertNotNil(self.tab)
    lu.assertEquals(self:Read("Selected.Category"), 0x3B1DCCD8)
end

function TestSatchelItems:test_tab_shows_only_its_items()
    lu.assertNotNil(self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))
    lu.assertNil(self:FindItem(GRID, "CONSUMABLE_SPECIAL_TONIC_CRAFTED"))
end

function TestSatchelItems:test_item_row_shows_count_icon_and_white()
    local bread = self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK")

    lu.assertEquals(self:ReadGrid(bread, "count"), 3)
    lu.assertEquals(self:ReadGrid(bread, "ItemTexture"), self.mock.joaat("consumable_bread"))
    lu.assertEquals(self:ReadGrid(bread, "color"), self.mock.joaat("COLOR_PURE_WHITE"))
end

function TestSatchelItems:test_item_row_takes_inventory_item_template()
    local bread = self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK")

    lu.assertEquals(self:ReadGrid(bread, "uiItemType"), "inventory_item")
    lu.assertEquals(SatchelMenu.GetTemplate(self.game, GRID, bread), self.mock.joaat("inventory_item"))
end

function TestSatchelItems:test_focus_shows_name_from_item_database()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Bread")
end

function TestSatchelItems:test_focus_shows_Eat_for_eat_tag()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self:Read("PromptSelectLabel"), self.mock.joaat("SATCHEL_PROMPT_EAT"))
    lu.assertTrue(self:Read("PromptSelectVisible"))
end

function TestSatchelItems:test_focus_shows_drop_and_discard_for_item_that_can_be_discarded()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertTrue(self:Read("PromptDropVisibile"))
    lu.assertEquals(self:Read("PromptDiscardAllLabel"), "Discard All")
end

function TestSatchelItems:test_focus_writes_select_label_as_send_label_too()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self:Read("PromptSendLabel"), self:Read("PromptSelectLabel"))
    lu.assertEquals(self:Read("PromptSendLabel"), self.mock.joaat("SATCHEL_PROMPT_EAT"))
end

function TestSatchelItems:test_focus_shows_capacity_tip()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self:Read("Selected.Tip"), "3 of 10")
end

function TestSatchelItems:test_focus_shows_effects_from_item_database()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self:Read("Selected.effects.health"), 2)
    lu.assertEquals(self:Read("Selected.effects.healthDurationCategory"), self.mock.joaat("EFFECT_DURATION_CATEGORY_2"))
end

function TestSatchelItems:test_focus_shows_no_value_outside_shop_mode()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self:Read("Selected.Price"), "")
end

function TestSatchelItems:test_focus_starts_item_preview()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self.game.previews[#self.game.previews].item, self.mock.u32(self.mock.joaat("CONSUMABLE_BREAD_CHUNK")))
end

function TestSatchelItems:test_count_change_rewrites_fields_in_place()
    local bread = self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK")
    self:Focus(GRID, bread)
    self.mock.adds = {}

    self:Select(GRID, bread, "USABLE_ITEM")

    lu.assertEquals(self:ReadGrid(bread, "count"), 2)
    lu.assertNil(self.mock.adds.count)
    lu.assertNil(self.mock.adds.Tip)
    lu.assertEquals(self:Read("Selected.Tip"), "2 of 10")
end

function TestSatchelItems:test_use_is_heard_with_item_and_prompt_kind()
    local bread = self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK")
    self:Focus(GRID, bread)

    self:Select(GRID, bread, "USABLE_ITEM")

    local used = self.heard.use[#self.heard.use]
    lu.assertEquals(used and used.item.id, "bread")
    lu.assertEquals(used.prompt, "eat")
end

function TestSatchelItems:test_focus_shows_Drink_for_drink_tag()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_TENN_WHISKEY"))

    lu.assertEquals(self:Read("PromptSelectLabel"), self.mock.joaat("SATCHEL_PROMPT_DRINK"))
end

function TestSatchelItems:test_focus_shows_Cook_hold_prompt_for_raw_meat()
    self:Focus(GRID, self:FindItem(GRID, "PROVISION_PRIME_BEEF"))

    lu.assertEquals(self:Read("PromptHoldSelectLabel"), self.mock.joaat("SATCHEL_PROMPT_COOK"))
    lu.assertTrue(self:Read("PromptHoldSelectVisible"))
end

function TestSatchelItems:test_prompt_item_does_not_show_does_nothing()
    local beef = self:FindItem(GRID, "PROVISION_PRIME_BEEF")
    self:Focus(GRID, beef)

    self:Select(GRID, beef, "USABLE_ITEM")

    lu.assertEquals(#self.heard.use, 0)
end

function TestSatchelItems:test_unfocus_clears_panel_and_stops_preview()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    SatchelMenu.Send(self.mock, "ITEM_UNFOCUSED")

    lu.assertEquals(self:Read("Selected.Name"), 0)
    lu.assertTrue(self.game.previews[#self.game.previews].stop)
end

TestSatchelValuables = newOpenClass("valuables")

function TestSatchelValuables:test_cannot_discard_tag_hides_drop_and_discard()
    self:Focus(GRID, self:FindItem(GRID, "PROVISION_NECKLACE_GOLD"))

    lu.assertFalse(self:Read("PromptDropVisibile"))
    lu.assertFalse(self:Read("PromptDiscardAllVisible"))
end

TestSatchelMaterials = newOpenClass("materials")

function TestSatchelMaterials:test_can_breakdown_tag_gives_Break_Down_hold_prompt()
    self:Focus(GRID, self:FindItem(GRID, "PROVISION_BIRD_FEATHER_FLIGHT"))

    lu.assertEquals(self:Read("PromptHoldSelectLabel"), self.mock.joaat("SATCHEL_PROMPT_BREAKDOWN"))
    lu.assertTrue(self:Read("PromptHoldSelectVisible"))
end

function TestSatchelMaterials:test_high_quality_flag_shows_two_stars()
    local wolf = self:FindItem(GRID, "PROVISION_ANIMAL_CARCASS_WOLF_HIGH_QUALITY")

    lu.assertEquals(self:ReadGrid(wolf, "quality"), 2)
end

function TestSatchelMaterials:test_legendary_tag_gives_gold_tint()
    local pelt = self:FindItem(GRID, "PROVISION_ROLE_NATURALIST_PELT_BEAVER_LEGENDARY_01")

    lu.assertTrue(self:ReadGrid(pelt, "overpowered"))
end

TestSatchelFolders = newOpenClass("documents")

--- Gets the row of the swords cards' folder tile.
---@return integer? index
function TestSatchelFolders:FindCards()
    return SatchelMenu.FindFolderRow(self.mock, self.game, "collector_card_swords")
end

--- Calls body as "other" with the game folder's handle, then runs two frames.
---@param body function Gets the handle.
function TestSatchelFolders:OnCards(body)
    callSatchel(self.mock, "other", function(api)
        return body(api.GetFolderHandle("collector_card_swords"))
    end)
    self.mock.ticks(2)
end

function TestSatchelFolders:test_items_with_folder_tag_show_as_folder_tile()
    lu.assertNotNil(self:FindCards())
    lu.assertNil(self:FindItem(GRID, "DOCUMENT_CARD_ACE_SWORDS"))
end

function TestSatchelFolders:test_folder_tile_takes_folder_template()
    lu.assertEquals(SatchelMenu.GetTemplate(self.game, GRID, self:FindCards()), self.mock.joaat("folder_item"))
end

function TestSatchelFolders:test_folder_tile_shows_no_count_as_game_does()
    lu.assertEquals(self:ReadGrid(self:FindCards(), "count"), 1)
end

function TestSatchelFolders:test_count_true_shows_how_many_folder_holds()
    self:OnCards(function(cards)
        return cards:Update({ count = true })
    end)

    lu.assertEquals(self:ReadGrid(self:FindCards(), "count"), 3)
end

function TestSatchelFolders:test_focused_folder_tip_says_how_many_it_holds()
    self:Focus(GRID, self:FindCards())

    lu.assertStrContains(self:Read("Selected.Tip"), "3")
end

function TestSatchelFolders:test_folder_tip_wins_over_count()
    self:OnCards(function(cards)
        return cards:Update({ tip = "A full set" })
    end)

    self:Focus(GRID, self:FindCards())

    lu.assertEquals(self:Read("Selected.Tip"), "A full set")
end

function TestSatchelFolders:test_openEnabled_false_grays_Open()
    self:OnCards(function(cards)
        return cards:Update({ openEnabled = false })
    end)

    self:Focus(GRID, self:FindCards())

    lu.assertFalse(self:Read("PromptSelectEnabled"))
end

function TestSatchelFolders:test_Remove_brings_game_folder_back()
    self:OnCards(function(cards)
        return cards:Update({ count = true, openEnabled = false })
    end)

    self:OnCards(function(cards)
        return cards:Remove()
    end)

    self:Focus(GRID, self:FindCards())
    lu.assertEquals(self:ReadGrid(self:FindCards(), "count"), 1)
    lu.assertTrue(self:Read("PromptSelectEnabled"))
end

function TestSatchelFolders:test_focus_shows_Open_and_fills_list()
    self:Focus(GRID, self:FindCards())

    lu.assertEquals(self:Read("PromptSelectLabel"), self.mock.joaat("SATCHEL_PROMPT_OPEN"))
    lu.assertEquals(SatchelMenu.GetSize(self.game, LIST), 3)
end

function TestSatchelFolders:test_focus_event_says_folder()
    self:Focus(GRID, self:FindCards())

    lu.assertEquals(self.heard.focus[#self.heard.focus].folder, "collector_card_swords")
end

function TestSatchelFolders:test_opening_folder_is_heard_and_shows_items()
    local cards = self:FindCards()
    self:Focus(GRID, cards)

    self:Select(GRID, cards, "FOLDER_ITEM")

    lu.assertEquals(self.heard.folder[#self.heard.folder].folder, "collector_card_swords")
    lu.assertFalse(self:Read("FolderEmpty"))
end

function TestSatchelFolders:test_list_row_shows_item_label()
    self:Focus(GRID, self:FindCards())

    local ace = self:FindItem(LIST, "DOCUMENT_CARD_ACE_SWORDS")

    lu.assertEquals(self.mock.text(SatchelMenu.ReadRow(self.mock, LIST, ace, "label")), "Ace of Swords")
end

function TestSatchelFolders:test_list_row_focus_shows_Send_All()
    self:Focus(GRID, self:FindCards())

    self:Focus(LIST, self:FindItem(LIST, "DOCUMENT_CARD_ACE_SWORDS"))

    lu.assertTrue(self:Read("PromptSendAllVisible"))
end

function TestSatchelFolders:test_item_at_zero_leaves_list()
    self:Focus(GRID, self:FindCards())

    self:Select(LIST, self:FindItem(LIST, "DOCUMENT_CARD_ACE_SWORDS"), "SEND_ALL")

    lu.assertEquals(SatchelMenu.GetSize(self.game, LIST), 2)
end

function TestSatchelFolders:test_folder_with_one_item_shows_it_on_its_own()
    self:Focus(GRID, self:FindCards())
    self:Select(LIST, self:FindItem(LIST, "DOCUMENT_CARD_ACE_SWORDS"), "SEND_ALL")

    self:Select(LIST, self:FindItem(LIST, "DOCUMENT_CARD_TWO_SWORDS"), "SEND_ALL")

    lu.assertNil(self:FindCards())
    lu.assertNotNil(self:FindItem(GRID, "DOCUMENT_CARD_THREE_SWORDS"))
end

--- Opens the swords cards' folder from its tile and sends every card, the last
--- focused in the list.
function TestSatchelFolders:EmptyCards()
    local tile = self:FindCards()
    self:Focus(GRID, tile)
    self:Select(GRID, tile, "FOLDER_ITEM")
    for _, card in ipairs({
        "DOCUMENT_CARD_ACE_SWORDS",
        "DOCUMENT_CARD_TWO_SWORDS",
        "DOCUMENT_CARD_THREE_SWORDS",
    }) do
        local row = self:FindItem(LIST, card)
        self:Focus(LIST, row)
        self:Select(LIST, row, "SEND_ALL")
    end
end

--- Counts the transitions the satchel app was asked for by name.
---@param name string
---@return integer count
function TestSatchelFolders:CountTransitions(name)
    local count = 0
    for _, transition in ipairs(self.mock.GetApp("satchel").transitions) do
        if transition == self.mock.u32(self.mock.joaat(name)) then
            count = count + 1
        end
    end

    return count
end

function TestSatchelFolders:test_open_folder_emptied_goes_back_to_grid_once()
    self:EmptyCards()
    self.mock.ticks(4)

    lu.assertTrue(self:Read("FolderEmpty"))
    lu.assertEquals(SatchelMenu.GetSize(self.game, LIST), 0)
    lu.assertEquals(self:CountTransitions("check_folder_empty_flag"), 1)
end

function TestSatchelFolders:test_open_folder_emptied_focuses_row_at_tile_place()
    local tile = self:FindCards()

    self:EmptyCards()

    local id = SatchelMenu.ReadRow(self.mock, GRID, math.min(tile, SatchelMenu.GetSize(self.game, GRID) - 1), "uiItemID")
    lu.assertNotEquals(self:Read("Selected.Name"), 0, tostring(id))
end

function TestSatchelFolders:test_list_item_shows_its_own_extra_hold()
    callSatchel(self.mock, "example-satchel", function(api)
        return api.UpdateItem("card_ace", { extra1 = "Mark", extra1Hold = true })
    end)
    self.mock.ticks(3)
    local tile = self:FindCards()
    self:Focus(GRID, tile)
    self:Select(GRID, tile, "FOLDER_ITEM")

    self:Focus(LIST, self:FindItem(LIST, "DOCUMENT_CARD_ACE_SWORDS"))

    local shown = {}
    for _, prompt in ipairs(self.mock.prompts) do
        if not prompt.deleted and prompt.mode then
            shown[#shown + 1] = self.mock.varText[prompt.text] .. "/" .. prompt.mode .. "/" .. tostring(prompt.visible)
        end
    end
    lu.assertEquals(shown, { "Mark/hold/true" })
end

--- Opens the swords cards' folder and focuses the ace in its list.
function TestSatchelFolders:FocusAceInList()
    local tile = self:FindCards()
    self:Focus(GRID, tile)
    self:Select(GRID, tile, "FOLDER_ITEM")
    self:Focus(LIST, self:FindItem(LIST, "DOCUMENT_CARD_ACE_SWORDS"))
end

--- Gets the extra prompts on screen, in order.
---@return table[] prompts
function TestSatchelFolders:GetExtras()
    local list = {}
    for _, prompt in ipairs(self.mock.prompts) do
        if not prompt.deleted and prompt.mode then
            list[#list + 1] = prompt
        end
    end

    return list
end

function TestSatchelFolders:test_folder_tile_shows_its_extras()
    self:OnCards(function(folder)
        folder:Update({ extra1 = "Peek", extra2 = "Sort", extra2Hold = true })
    end)

    self:Focus(GRID, self:FindCards())

    local shown = {}
    for _, prompt in ipairs(self:GetExtras()) do
        shown[#shown + 1] = self.mock.varText[prompt.text] .. "/" .. prompt.mode
    end
    lu.assertEquals(shown, { "Peek/press", "Sort/hold" })
end

function TestSatchelFolders:test_folder_tile_extra_sends_event_with_folder()
    self:OnCards(function(folder)
        folder:Update({ extra1 = "Peek" })
    end)
    self:Focus(GRID, self:FindCards())
    local prompt = self:GetExtras()[1]

    prompt.completed = true
    self.mock.ticks(2)

    lu.assertEquals(#self.heard.extra1, 1)
    lu.assertEquals(self.heard.extra1[1].folder, "collector_card_swords")
    lu.assertEquals(self.heard.extra1[1].inventory, "player")
    lu.assertNil(self.heard.extra1[1].item)
end

function TestSatchelFolders:test_list_item_extra2_alone_takes_extra1_control()
    self:FocusAceInList()

    local extras = self:GetExtras()
    lu.assertEquals(#extras, 1)
    lu.assertEquals(self.mock.varText[extras[1].text], "Favorite")
    lu.assertEquals(extras[1].control, self.mock.u32(self.mock.joaat("INPUT_GAME_MENU_TAB_LEFT_SECONDARY")))
end

function TestSatchelFolders:test_list_item_extra2_on_extra1_control_sends_extra2()
    self:FocusAceInList()
    local prompt = self:GetExtras()[1]

    prompt.completed = true
    self.mock.ticks(2)
    prompt.completed = false
    self.mock.ticks(2)

    lu.assertEquals(#self.heard.extra2, 1)
    lu.assertEquals(#self.heard.extra1, 0)
end

function TestSatchelFolders:test_grid_item_extra2_keeps_its_control()
    callSatchel(self.mock, "example-satchel", function(api)
        return api.UpdateItem("card_ace", { folder = false })
    end)
    self.mock.ticks(3)

    self:Focus(GRID, self:FindItem(GRID, "DOCUMENT_CARD_ACE_SWORDS"))

    lu.assertEquals(self:GetExtras()[1].control, self.mock.u32(self.mock.joaat("INPUT_GAME_MENU_TAB_RIGHT_SECONDARY")))
end

function TestSatchelFolders:test_list_item_with_both_extras_leaves_extra2_out_with_debug_warning()
    callSatchel(self.mock, "example-satchel", function(api)
        api.SetDebug(true)
        return api.UpdateItem("card_ace", { extra1 = "Mark" })
    end)
    self.mock.ticks(3)

    self:FocusAceInList()

    lu.assertEquals(#self:GetExtras(), 1)
    lu.assertStrContains(Fixture.GetLogSince(self.mock), "extra2 doesn't show in an open folder's list")
end

function TestSatchelFolders:test_folder_with_items_left_stays_open()
    local tile = self:FindCards()
    self:Focus(GRID, tile)
    self:Select(GRID, tile, "FOLDER_ITEM")

    self:Select(LIST, self:FindItem(LIST, "DOCUMENT_CARD_ACE_SWORDS"), "SEND_ALL")

    lu.assertEquals(self:CountTransitions("check_folder_empty_flag"), 0)
end

TestSatchelOwnItems = newOpenClass("example_quest")

--- Finds the grid row of one of the example's own items by its texture.
---@param texture string
---@return integer? index
function TestSatchelOwnItems:FindByTexture(texture)
    return SatchelMenu.FindRow(self.mock, self.game, GRID, "ItemTexture", self.mock.joaat(texture))
end

--- Changes keys of the example's lockpick, then runs three frames.
---@param patch table
function TestSatchelOwnItems:UpdateLockpick(patch)
    callSatchel(self.mock, "example-satchel", function(api)
        return api.UpdateItem("lockpick", patch)
    end)
    self.mock.ticks(3)
end

function TestSatchelOwnItems:test_folderOnly_items_show_as_folder_first_by_order()
    lu.assertNotNil(SatchelMenu.FindFolderRow(self.mock, self.game, "example_keys"))
    lu.assertEquals(SatchelMenu.GetGridIds(self.mock, self.game)[1], "folder:example_keys")
end

function TestSatchelOwnItems:test_item_shows_its_own_quality_and_gold_tint()
    local coin = self:FindByTexture("provision_coin_set")

    lu.assertEquals(self:ReadGrid(coin, "quality"), 3)
    lu.assertTrue(self:ReadGrid(coin, "overpowered"))
end

function TestSatchelOwnItems:test_item_shows_its_own_prompt_text()
    self:Focus(GRID, self:FindByTexture("provision_coin_set"))

    lu.assertEquals(self.mock.text(self:Read("PromptSelectLabel")), "Flip")
end

function TestSatchelOwnItems:test_read_use_shows_Read_with_translated_label()
    self:Focus(GRID, self:FindByTexture("generic_note"))

    lu.assertEquals(self:Read("PromptSelectLabel"), self.mock.joaat("READ"))
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "A Letter from Home")
end

function TestSatchelOwnItems:test_count_at_its_max_is_not_red_by_default()
    lu.assertFalse(self:ReadGrid(self:FindByTexture("consumable_lock_breaker"), "maxCount"))
end

function TestSatchelOwnItems:test_maxCount_sets_red_count()
    self:UpdateLockpick({ maxCount = true })

    lu.assertTrue(self:ReadGrid(self:FindByTexture("consumable_lock_breaker"), "maxCount"))
end

function TestSatchelOwnItems:test_item_keys_win_over_rules()
    self:UpdateLockpick({
        useEnabled = true,
        useVisible = false,
        discard = true,
        discardVisible = false,
        indexText = "Picks",
    })

    self:Focus(GRID, self:FindByTexture("consumable_lock_breaker"))

    lu.assertTrue(self:Read("PromptSelectEnabled"))
    lu.assertFalse(self:Read("PromptSelectVisible"))
    lu.assertTrue(self:Read("PromptDiscardAllEnabled"))
    lu.assertFalse(self:Read("PromptDiscardAllVisible"))
    lu.assertEquals(self:Read("Selected.IndexDescription"), "Picks")
end

function TestSatchelOwnItems:test_key_that_does_not_move_item_keeps_focus()
    self:Focus(GRID, self:FindByTexture("consumable_lock_breaker"))
    local sizeWrites = self.game.sizeWrites

    self:UpdateLockpick({ indexText = "Picks" })

    lu.assertEquals(self.game.sizeWrites, sizeWrites)
end

function TestSatchelOwnItems:test_unset_gives_keys_back_to_rules()
    self:UpdateLockpick({ maxCount = true, useVisible = false })
    callSatchel(self.mock, "example-satchel", function(api)
        return api.UpdateItem("lockpick", { maxCount = api.unset, useVisible = api.unset })
    end)
    self.mock.ticks(3)

    lu.assertFalse(self:ReadGrid(self:FindByTexture("consumable_lock_breaker"), "maxCount"))
end

function TestSatchelOwnItems:test_folder_holds_its_items_with_equipped_tick()
    self:Focus(GRID, SatchelMenu.FindFolderRow(self.mock, self.game, "example_keys"))

    local cabin = SatchelMenu.FindRow(self.mock, self.game, LIST, "equipped", true)
    lu.assertEquals(SatchelMenu.GetSize(self.game, LIST), 2)
    lu.assertEquals(self.mock.text(SatchelMenu.ReadRow(self.mock, LIST, cabin, "label")), "Cabin Key")
end

TestSatchelClose = newOpenClass()

function TestSatchelClose:test_player_closing_ends_session_with_reason_back()
    SatchelMenu.CloseByPlayer(self.mock, self.game)

    lu.assertFalse(isOpen(self.mock))
    lu.assertEquals(self.heard.close[#self.heard.close].reason, "back")
end

function TestSatchelClose:test_player_closing_removes_datastore()
    SatchelMenu.CloseByPlayer(self.mock, self.game)

    lu.assertNil(self.mock.get("Satchel"))
end

function TestSatchelClose:test_script_Close_says_so()
    callSatchel(self.mock, "other", function(api)
        return api.Close()
    end)
    self.mock.ticks(2)

    lu.assertEquals(self.heard.close[#self.heard.close].reason, "script")
end

TestSatchelHorse = newOpenClass(nil, { inventories = { "player", "horse" }, category = "horse" })

function TestSatchelHorse:test_opens_on_horse_tab_after_player_tabs()
    lu.assertTrue(self.ok)
    lu.assertEquals(self:Read("Selected.CategoryIndex"), self:Read("Selected.CategoryCount") - 1)
end

function TestSatchelHorse:test_shows_horse_items()
    lu.assertNotNil(self:FindItem(GRID, "CONSUMABLE_HORSE_REVIVER"))
end

TestSatchelStash = newOpenClass(nil, { inventories = { "stash" } })

function TestSatchelStash:test_opens_with_one_tab()
    lu.assertEquals(SatchelMenu.GetSize(self.game, TABS), 1)
end

function TestSatchelStash:test_shows_items_then_empty_then_locked_slots()
    local ids = SatchelMenu.GetGridIds(self.mock, self.game)

    lu.assertEquals(#ids, 16)
    lu.assertEquals(ids[4], "empty:4")
    lu.assertEquals(ids[11], "locked:11")
end

function TestSatchelStash:test_locked_slot_shows_lock_and_cannot_be_focused()
    lu.assertEquals(self:ReadGrid(10, "ItemTexture"), self.mock.joaat("lock"))
    lu.assertFalse(self:ReadGrid(10, "focusable"))
end

function TestSatchelStash:test_locked_slot_of_stash_with_items_shows_locked_text()
    self:Focus(GRID, 10)

    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Stash")
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), STASH_LOCKED_TEXT)
    lu.assertEquals(self:Read("Selected.Tip"), "")
end

function TestSatchelStash:test_empty_slot_of_stash_with_items_shows_title_and_description()
    self:Focus(GRID, 3)

    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Stash")
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), "Holds what you leave behind.")
end

function TestSatchelStash:test_empty_slot_of_emptied_stash_shows_empty_text_and_locked_slot_locked_text()
    callSatchel(self.mock, "example-satchel", function(api)
        api.ClearItems("stash")
    end)
    self.mock.ticks(4)

    self:Focus(GRID, 0)
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Stash")
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), "Your stash is empty.")

    self:Focus(GRID, 10)
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Stash")
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), STASH_LOCKED_TEXT)
end

-- A tab of "other" with a description and empty texts, on an inventory of its own
TestSatchelTabPanel = {}

function TestSatchelTabPanel:setUp()
    self.mock, self.game, self.heard = startSatchel()
end

function TestSatchelTabPanel:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Adds the chest tab, gives the chest items when asked, and opens on it.
---@param category table Keys to add to the tab.
---@param withItems boolean? Whether the chest holds a peach.
function TestSatchelTabPanel:OpenChest(category, withItems)
    callSatchel(self.mock, "other", function(api)
        local definition = { id = "chest", inventory = "chest", show = "all", title = "Chest" }
        for key, value in pairs(category) do
            definition[key] = value
        end

        api.AddCategory(definition)
        if withItems then
            api.AddItem({ id = "peach", count = 1, itemDatabase = "CONSUMABLE_PEACH" }, "chest")
        end
    end)
    self.mock.ticks(2)
    lu.assertTrue((SatchelMenu.Open(self.mock, self.game, "other", { inventories = { "chest" } })))
end

function TestSatchelTabPanel:test_empty_tab_shows_empty_texts()
    self:OpenChest({
        description = "Holds what you keep.",
        empty = { label = "Nothing Here", description = "The chest is empty." },
    })

    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Nothing Here")
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), "The chest is empty.")
end

function TestSatchelTabPanel:test_empty_tab_without_empty_texts_shows_title_and_description()
    self:OpenChest({ description = "Holds what you keep." })

    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Chest")
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), "Holds what you keep.")
end

function TestSatchelTabPanel:test_empty_slot_of_tab_with_items_shows_title_and_description()
    self:OpenChest({
        description = "Holds what you keep.",
        empty = { description = "The chest is empty." },
        slots = 2,
    }, true)

    self:Focus(1)

    lu.assertEquals(SatchelMenu.ReadRow(self.mock, GRID, 1, "uiItemID"), "empty:2")
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Chest")
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), "Holds what you keep.")
end

function TestSatchelTabPanel:test_locked_slot_shows_its_own_texts_with_or_without_items()
    for _, withItems in ipairs({ true, false }) do
        self:OpenChest({
            description = "Holds what you keep.",
            empty = { description = "The chest is empty." },
            locked = { label = "Locked", description = "Buy a bigger chest." },
            slots = 2,
        }, withItems)

        local index = withItems and 2 or 3
        self:Focus(index)

        lu.assertEquals(SatchelMenu.ReadRow(self.mock, GRID, index, "uiItemID"), "locked:" .. (index + 1))
        lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Locked")
        lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), "Buy a bigger chest.")
        SatchelMenu.CloseByPlayer(self.mock, self.game)
    end
end

function TestSatchelTabPanel:test_locked_slot_of_empty_tab_shows_title_and_default_locked_text()
    self:OpenChest({
        description = "Holds what you keep.",
        empty = { description = "The chest is empty." },
        slots = 2,
    })

    self:Focus(2)

    lu.assertEquals(SatchelMenu.ReadRow(self.mock, GRID, 2, "uiItemID"), "locked:3")
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Chest")
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), LOCKED_TEXT)
end

--- Focuses a grid row.
---@param index integer The row's 0-based index.
function TestSatchelTabPanel:Focus(index)
    SatchelMenu.Focus(self.mock, self.game, GRID, index)
end

TestSatchelStashWithPlayer = newOpenClass(nil, {
    inventories = { "player", "stash" },
    category = "example_stash",
})

function TestSatchelStashWithPlayer:test_tab_bar_has_player_tabs_then_stash_tab()
    local count = self:Read("Selected.CategoryCount")

    lu.assertTrue(count > 1)
    lu.assertEquals(SatchelMenu.GetSize(self.game, TABS), count)
    lu.assertEquals(self:Read("Selected.CategoryIndex"), count - 1)
    lu.assertTrue(SatchelMenu.ReadRow(self.mock, TABS, count - 1, "CurrentCategory"))
    lu.assertFalse(SatchelMenu.ReadRow(self.mock, TABS, 0, "CurrentCategory"))
end

function TestSatchelStashWithPlayer:test_stash_tab_keeps_its_slots()
    local ids = SatchelMenu.GetGridIds(self.mock, self.game)

    lu.assertEquals(#ids, 16)
    lu.assertEquals(ids[11], "locked:11")
end

TestSatchelShop = newOpenClass("provisions", { mode = "shop" })

--- Checks whether the inspect item HUD context is on.
---@return boolean
function TestSatchelShop:IsInspectOn()
    return self.game.contexts[self.mock.u32(self.mock.joaat("HUD_CTX_INSPECT_ITEM"))] == true
end

function TestSatchelShop:test_opens_shop_entry_with_inspect_context()
    lu.assertEquals(self.mock.GetApp("satchel").entry, self.mock.u32(self.mock.joaat("shop")))
    lu.assertTrue(self:IsInspectOn())
end

function TestSatchelShop:test_focus_shows_value_under_Value()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self:Read("Selected.Price"), "25¢")
    lu.assertEquals(self:Read("Selected.PriceLabel"), self.mock.joaat("SHOP_VALUE"))
end

function TestSatchelShop:test_focus_shows_total_value()
    callSatchel(self.mock, "example-satchel", function(api)
        return api.UpdateItem("bread", { totalValue = 1.5 })
    end)

    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self:Read("Selected.Value"), "$1.50")
end

function TestSatchelShop:test_focus_shows_no_total_value_by_default()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_PEACH"))

    lu.assertEquals(self:Read("Selected.Value"), "")
end

function TestSatchelShop:test_focus_shows_selection_value_with_its_label()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self:Read("SelectedItems.Value"), "60¢")
    lu.assertEquals(self:Read("SelectedItems.label"), "Offer for all:")
end

function TestSatchelShop:test_selection_label_defaults_to_the_game_text()
    callSatchel(self.mock, "example-satchel", function(api)
        return api.UpdateItem("bread", { selectionLabel = api.unset })
    end)

    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self:Read("SelectedItems.Value"), "60¢")
    lu.assertNotNil(self:Read("SelectedItems.label"))
end

function TestSatchelShop:test_focus_clears_selection_value_on_another_item()
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))
    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_PEACH"))

    lu.assertEquals(self:Read("SelectedItems.Value"), "")
    lu.assertEquals(self:Read("SelectedItems.label"), "")
end

function TestSatchelShop:test_focus_starts_no_preview()
    local count = #self.game.previews

    self:Focus(GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(#self.game.previews, count)
end

function TestSatchelShop:test_closing_ends_inspect_context()
    SatchelMenu.CloseByPlayer(self.mock, self.game)

    lu.assertFalse(self:IsInspectOn())
end

TestSatchelTitle = newOpenClass(nil, { title = "Saddlebags" })

function TestSatchelTitle:test_title_shows()
    lu.assertEquals(self.mock.globals.GetStringFromHashKey("SATCHEL_TITLE"), "Saddlebags")
end

function TestSatchelTitle:test_closing_puts_game_title_back()
    SatchelMenu.CloseByPlayer(self.mock, self.game)

    lu.assertEquals(self.mock.globals.GetStringFromHashKey("SATCHEL_TITLE"), "Satchel")
end

TestSatchelRefusals = {}

function TestSatchelRefusals:setUp()
    self.mock, self.game, self.heard = startSatchel()
end

function TestSatchelRefusals:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Opens the satchel as "other".
---@param options table? Open's options.
---@return boolean ok
---@return string? reason
function TestSatchelRefusals:Open(options)
    return SatchelMenu.Open(self.mock, self.game, "other", options)
end

function TestSatchelRefusals:test_interrupt_keeps_it_shut()
    self.mock.ped.dead = true

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "dead")
end

function TestSatchelRefusals:test_open_can_turn_interrupts_off()
    self.mock.ped.dead = true

    local ok = self:Open({ interrupts = false })

    lu.assertTrue(ok)
end

function TestSatchelRefusals:test_deep_water_closes_it_with_notice()
    self:Open()
    local notices = countNotices(self.mock)

    self.mock.ped.swimming = true
    self.mock.ticks(40)

    lu.assertFalse(isOpen(self.mock))
    lu.assertEquals(countNotices(self.mock) - notices, 1)
end

function TestSatchelRefusals:test_game_closing_it_in_deep_water_gives_notice()
    self:Open()
    local notices = countNotices(self.mock)

    self.mock.ped.swimming = true
    self.mock.GetApp("satchel").running = false
    self.mock.ticks(2)

    lu.assertFalse(isOpen(self.mock))
    lu.assertEquals(countNotices(self.mock) - notices, 1)
end

function TestSatchelRefusals:test_open_with_no_tabs_is_refused()
    local ok, reason = self:Open({ inventories = { "nobody" } })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "empty")
end

function TestSatchelRefusals:test_before_handler_can_cancel_open()
    callSatchel(self.mock, "other", function(api)
        return api.AddEventHandler("open", function()
            return false
        end, { phase = "before" })
    end)

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "canceled")
end

function TestSatchelRefusals:test_opens_once_before_handler_is_gone()
    local off = callSatchel(self.mock, "other", function(api)
        return api.AddEventHandler("open", function()
            return false
        end, { phase = "before" })
    end)
    self.mock.run("other", off)

    local ok = self:Open()

    lu.assertTrue(ok)
end

function TestSatchelRefusals:test_does_not_open_twice()
    self:Open()

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "open")
end

TestSatchelKey = {}

function TestSatchelKey:setUp()
    self.mock, self.game = startSatchel()
    local hold = self.mock.u32(self.mock.joaat("INPUT_OPEN_SATCHEL_MENU"))
    self.before = #self.mock.prompts
    self.mock.pressed[hold] = true
    self.mock.ticks(5)
    self.mock.pressed[hold] = nil
    self.prompt = self.mock.prompts[#self.mock.prompts]
end

function TestSatchelKey:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Fills the hold, then runs frames until the satchel opens.
function TestSatchelKey:CompleteHold()
    self.prompt.progress = 0.5
    self.mock.ticks(10)
    self.prompt.progress = 1.0
    for _ = 1, 20 do
        self.mock.tick()
        if isOpen(self.mock) then
            break
        end
    end
end

function TestSatchelKey:test_holding_key_starts_250_ms_hold()
    lu.assertTrue(#self.mock.prompts > self.before)
    lu.assertEquals(self.prompt.hold, 250)
end

function TestSatchelKey:test_completed_hold_opens_it()
    self:CompleteHold()

    lu.assertTrue(isOpen(self.mock))
end

function TestSatchelKey:test_completed_hold_removes_prompt()
    self:CompleteHold()

    lu.assertTrue(self.prompt.deleted)
end

TestSatchelFailedDraw = {}

function TestSatchelFailedDraw:setUp()
    self.mock, self.game = startSatchel()
    local globals = self.mock.globals
    local getRow = globals.DatabindingGetDataContainerFromChildIndex
    globals.DatabindingGetDataContainerFromChildIndex = function()
        error("exception at address")
    end

    SatchelMenu.Open(self.mock, self.game, "other")
    globals.DatabindingGetDataContainerFromChildIndex = getRow
    self.mock.ticks(3)
end

-- The draw's error line is what these tests expect, so only thread errors fail
function TestSatchelFailedDraw:tearDown()
    lu.assertNil(Fixture.ReleaseMock(self).errors)
end

function TestSatchelFailedDraw:test_row_it_could_not_write_closes_it_and_app()
    lu.assertFalse(isOpen(self.mock))
    lu.assertFalse(self.mock.GetApp("satchel").running)
end

function TestSatchelFailedDraw:test_row_it_could_not_write_logs_error()
    lu.assertStrContains(Fixture.GetLogSince(self.mock), "The satchel couldn't be drawn, so it closes")
end

TestSatchelRestart = {}

function TestSatchelRestart:setUp()
    self.mock, self.game, self.heard = startSatchel()
end

function TestSatchelRestart:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Opens the satchel as "other".
---@return boolean ok
function TestSatchelRestart:Open()
    return SatchelMenu.Open(self.mock, self.game, "other")
end

function TestSatchelRestart:test_resource_that_gave_items_stopping_closes_it()
    self:Open()

    self.mock.stop("example-satchel")
    self.mock.ticks(2)

    lu.assertFalse(isOpen(self.mock))
    lu.assertFalse(self.mock.GetApp("satchel").running)
    lu.assertEquals(self.heard.close[#self.heard.close].reason, "stopped")
end

function TestSatchelRestart:test_opens_again_after_example_restarted()
    self:Open()
    self.mock.stop("example-satchel")
    self.mock.ticks(2)
    Fixture.StartResource(self.mock, EXAMPLE)
    self.mock.ticks(3)
    self.game.Unstream()

    local ok = self:Open()

    lu.assertTrue(ok)
end

function TestSatchelRestart:test_resource_that_gave_nothing_stopping_leaves_it_open()
    self.mock.start("idle", { API })
    self:Open()

    self.mock.stop("idle")
    self.mock.ticks(2)

    lu.assertTrue(isOpen(self.mock))
end

function TestSatchelRestart:test_example_gives_tab_and_items_again_after_core_restart()
    self.mock.stop("native-satchel")
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(3)

    self:Open()

    lu.assertEquals(SatchelMenu.GetSize(self.game, TABS), 10)
    lu.assertEquals(#SatchelMenu.GetGridIds(self.mock, self.game), 16)
end

function TestSatchelRestart:test_stopping_core_closes_app()
    self:Open()

    self.mock.stop("native-satchel")

    lu.assertFalse(self.mock.GetApp("satchel").running)
end

function TestSatchelRestart:test_starting_core_closes_satchel_left_open()
    self.mock.stop("native-satchel")
    self.mock.GetApp("satchel").running = true

    Fixture.StartResource(self.mock, CORE)

    lu.assertFalse(self.mock.GetApp("satchel").running)
end

TestSatchelExtraPrompts = newOpenClass(nil, {
    inventories = { "player", "stash" },
    category = "example_stash",
    prompts = {
        stash = { extra1 = "Take", extra2 = "Mark", extra2Hold = true, discard = false },
        player = { extra1 = "Store" },
        horse = { extra1 = "Saddle" },
        wrong = "Lost",
    },
})

--- Gets the extra prompts on screen, in the order they were made.
---@return table[] prompts { control, text, mode, enabled, visible, completed }
function TestSatchelExtraPrompts:GetExtras()
    local list = {}
    for _, prompt in ipairs(self.mock.prompts) do
        if not prompt.deleted and prompt.mode then
            list[#list + 1] = prompt
        end
    end

    return list
end

--- Gets the texts of the extra prompts on screen, in order.
---@return string[] texts
function TestSatchelExtraPrompts:GetTexts()
    local texts = {}
    for index, prompt in ipairs(self:GetExtras()) do
        texts[index] = self.mock.varText[prompt.text]
    end

    return texts
end

--- Focuses the stash's whiskey.
function TestSatchelExtraPrompts:FocusStashItem()
    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem(GRID, "CONSUMABLE_TENN_WHISKEY"))
end

--- Adds a peach of "other" to the stash and focuses it.
---@param keys table The peach's prompt keys.
function TestSatchelExtraPrompts:FocusOwnPeach(keys)
    callSatchel(self.mock, "other", function(api)
        local item = { id = "peach", count = 3, itemDatabase = "CONSUMABLE_PEACH" }
        for key, value in pairs(keys) do
            item[key] = value
        end

        return api.AddItem(item, "stash")
    end)
    self.mock.ticks(4)
    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem(GRID, "CONSUMABLE_PEACH"))
end

--- Completes a prompt for two frames, then lets it go.
---@param prompt table
function TestSatchelExtraPrompts:Complete(prompt)
    prompt.completed = true
    self.mock.ticks(2)
    prompt.completed = false
    self.mock.ticks(2)
end

function TestSatchelExtraPrompts:test_stash_item_shows_its_inventory_slots_in_order()
    self:FocusStashItem()

    lu.assertEquals(self:GetTexts(), { "Take", "Mark" })
end

function TestSatchelExtraPrompts:test_slots_are_on_z_and_x()
    self:FocusStashItem()
    local extras = self:GetExtras()

    lu.assertEquals(extras[1].control, self.mock.u32(self.mock.joaat("INPUT_GAME_MENU_TAB_LEFT_SECONDARY")))
    lu.assertEquals(extras[1].mode, "press")
    lu.assertEquals(extras[2].control, self.mock.u32(self.mock.joaat("INPUT_GAME_MENU_TAB_RIGHT_SECONDARY")))
    lu.assertEquals(extras[2].mode, "hold")
end

function TestSatchelExtraPrompts:test_focused_slots_are_visible_and_enabled()
    self:FocusStashItem()

    lu.assertTrue(self:GetExtras()[1].visible)
    lu.assertTrue(self:GetExtras()[1].enabled)
end

function TestSatchelExtraPrompts:test_player_item_shows_its_inventory_slot()
    SatchelMenu.GoToTabById(self.mock, "provisions", self.heard.category)
    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertEquals(self:GetTexts(), { "Store", "Favorite" })
end

function TestSatchelExtraPrompts:test_folder_list_item_shows_its_inventory_slot()
    SatchelMenu.GoToTabById(self.mock, "documents", self.heard.category)
    local cards = SatchelMenu.FindFolderRow(self.mock, self.game, "collector_card_swords")
    SatchelMenu.Focus(self.mock, self.game, GRID, cards)
    SatchelMenu.Select(self.mock, self.game, GRID, cards, "FOLDER_ITEM")

    SatchelMenu.Focus(self.mock, self.game, LIST, self:FindItem(LIST, "DOCUMENT_CARD_ACE_SWORDS"))

    lu.assertEquals(self:GetTexts(), { "Store" })
end

function TestSatchelExtraPrompts:test_folder_tile_takes_no_slot_from_open()
    SatchelMenu.GoToTabById(self.mock, "documents", self.heard.category)

    SatchelMenu.Focus(self.mock, self.game, GRID, SatchelMenu.FindFolderRow(self.mock, self.game, "collector_card_swords"))

    lu.assertEquals(self:GetTexts(), {})
end

function TestSatchelExtraPrompts:test_open_keys_win_over_item_database()
    self:FocusStashItem()

    lu.assertFalse(self:Read("PromptDiscardAllVisible"))
end

function TestSatchelExtraPrompts:test_open_keys_leave_other_inventories_alone()
    SatchelMenu.GoToTabById(self.mock, "provisions", self.heard.category)

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem(GRID, "CONSUMABLE_BREAD_CHUNK"))

    lu.assertTrue(self:Read("PromptDiscardAllVisible"))
end

function TestSatchelExtraPrompts:test_item_own_keys_win_over_open()
    self:FocusOwnPeach({ extra1 = "Own", extra2 = false })

    lu.assertEquals(self:GetTexts(), { "Own" })
end

function TestSatchelExtraPrompts:test_item_own_hold_wins_over_open()
    self:FocusOwnPeach({ extra2Hold = false })

    lu.assertEquals(self:GetExtras()[2].mode, "press")
end

function TestSatchelExtraPrompts:test_disabled_slot_hides_by_default()
    self:FocusOwnPeach({ extra1Enabled = false })

    lu.assertEquals(self:GetTexts(), { "Mark" })
end

function TestSatchelExtraPrompts:test_disabled_visible_slot_is_grayed()
    self:FocusOwnPeach({ extra1Enabled = false, extra1Visible = true })

    lu.assertEquals(self:GetTexts(), { "Take", "Mark" })
    lu.assertFalse(self:GetExtras()[1].enabled)
end

function TestSatchelExtraPrompts:test_invisible_slot_hides()
    self:FocusOwnPeach({ extra2Visible = false })

    lu.assertEquals(self:GetTexts(), { "Take" })
end

function TestSatchelExtraPrompts:test_slot_label_updates_in_place()
    self:FocusOwnPeach({ extra1 = "Own" })
    local prompt = self:GetExtras()[1]

    callSatchel(self.mock, "other", function(api)
        return api.UpdateItem("peach", { extra1 = "Changed" }, "stash")
    end)
    self.mock.ticks(4)

    lu.assertNil(prompt.deleted)
    lu.assertEquals(self:GetTexts(), { "Changed", "Mark" })
end

function TestSatchelExtraPrompts:test_wrong_key_kind_is_refused()
    self:FocusOwnPeach({ extra1 = true })

    lu.assertEquals(self:GetTexts(), { "Take", "Mark" })
end

function TestSatchelExtraPrompts:test_empty_slot_shows_none()
    self:FocusStashItem()
    SatchelMenu.Focus(self.mock, self.game, GRID, 5)

    lu.assertEquals(self:GetTexts(), {})
end

function TestSatchelExtraPrompts:test_nothing_shows_before_focus()
    lu.assertEquals(self:GetTexts(), {})
end

function TestSatchelExtraPrompts:test_press_sends_slot_event_with_item()
    self:FocusStashItem()

    self:Complete(self:GetExtras()[1])

    lu.assertEquals(#self.heard.extra1, 1)
    lu.assertEquals(#self.heard.extra2, 0)
    local event = self.heard.extra1[1]
    lu.assertEquals(event.inventory, "stash")
    lu.assertEquals(event.item, { resource = "example-satchel", id = "whiskey" })
    lu.assertEquals(event.count, 2)
end

function TestSatchelExtraPrompts:test_press_plays_satchel_accept_sound()
    self:FocusStashItem()
    self.mock.sounds = {}

    self:Complete(self:GetExtras()[1])

    lu.assertEquals(self.mock.sounds, { "AFFIRM_ACCEPT@HUD_SATCHEL_SOUNDSET" })
end

function TestSatchelExtraPrompts:test_completed_hold_plays_satchel_accept_sound()
    self:FocusStashItem()
    self.mock.sounds = {}

    self:Complete(self:GetExtras()[2])

    lu.assertEquals(self.mock.sounds, { "AFFIRM_ACCEPT@HUD_SATCHEL_SOUNDSET" })
end

function TestSatchelExtraPrompts:test_hold_sends_its_slot_event()
    self:FocusStashItem()

    self:Complete(self:GetExtras()[2])

    lu.assertEquals(#self.heard.extra2, 1)
    lu.assertEquals(#self.heard.extra1, 0)
end

function TestSatchelExtraPrompts:test_grayed_slot_sends_nothing()
    self:FocusOwnPeach({ extra1Enabled = false, extra1Visible = true })

    self:Complete(self:GetExtras()[1])

    lu.assertEquals(#self.heard.extra1, 0)
    lu.assertEquals(self.mock.sounds, {})
end

--- Counts the printed lines that contain a text.
---@param text string
---@return integer count
function TestSatchelExtraPrompts:CountLog(text)
    local count = 0
    for _, line in ipairs(self.mock.log) do
        if line:find(text, 1, true) then
            count = count + 1
        end
    end

    return count
end

function TestSatchelExtraPrompts:test_undrawn_prompt_warns_in_debug_mode()
    callSatchel(self.mock, "other", function(api)
        api.SetDebug(true)
    end)
    self:FocusStashItem()

    self:GetExtras()[2].undrawn = true
    self.mock.ticks(40)

    lu.assertEquals(self:CountLog("the game doesn't draw it"), 1)
end

function TestSatchelExtraPrompts:test_drawn_prompt_does_not_warn()
    callSatchel(self.mock, "other", function(api)
        api.SetDebug(true)
    end)
    self:FocusStashItem()

    self.mock.ticks(40)

    lu.assertEquals(self:CountLog("the game doesn't draw it"), 0)
end

function TestSatchelExtraPrompts:test_closing_removes_prompts()
    self:FocusStashItem()

    SatchelMenu.CloseByPlayer(self.mock, self.game)

    lu.assertEquals(self:GetTexts(), {})
end

-- A tab of "other" placed after Recent, and items of its that list it in their
-- categories key: one of the example's Quest tab, one in its Keys folder
TestSatchelListedTab = {}

function TestSatchelListedTab:setUp()
    self.mock, self.game, self.heard = startSatchel()
    callSatchel(self.mock, "other", function(api)
        api.AddCategory({
            id = "marked",
            inventory = "player",
            after = "recent",
            icon = "satchel_nav_fire",
            title = "Marked",
        })
        api.AddItem({
            id = "note",
            count = 1,
            category = "example_quest",
            label = "Note",
            categories = { "marked" },
        })
        api.AddItem({
            id = "spare_key",
            count = 1,
            folder = "example_keys",
            folderOnly = true,
            label = "Spare Key",
            categories = { "marked" },
        })
    end)
    self.mock.ticks(2)
    SatchelMenu.Open(self.mock, self.game, "other")
end

function TestSatchelListedTab:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Gets the uiItemIDs of a tab's grid.
---@param id string The tab's id.
---@return string[] ids
function TestSatchelListedTab:GetTabIds(id)
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, id, self.heard.category), id)
    return SatchelMenu.GetGridIds(self.mock, self.game)
end

--- Counts the folder tiles among grid ids.
---@param ids string[]
---@return integer count
local function countFolders(ids)
    local count = 0
    for _, id in ipairs(ids) do
        if tostring(id):find("^folder:") then
            count = count + 1
        end
    end

    return count
end

function TestSatchelListedTab:test_tabs_with_after_follow_that_tab_in_order_added()
    SatchelMenu.CloseByPlayer(self.mock, self.game)
    callSatchel(self.mock, "other", function(api)
        return api.AddCategory({
            id = "marked_later",
            inventory = "player",
            after = "marked",
            icon = "satchel_nav_all",
            title = "Later",
        })
    end)
    self.mock.ticks(2)
    SatchelMenu.Open(self.mock, self.game, "other")

    local titles = {}
    for index = 0, 4 do
        titles[#titles + 1] = SatchelMenu.ReadRow(self.mock, TABS, index, "IconTexture")
    end

    -- Recent, the example's Favorites, Marked, Later (after Marked), Provisions
    lu.assertEquals(titles, {
        self.mock.joaat("satchel_nav_all"),
        self.mock.joaat("satchel_nav_fire"),
        self.mock.joaat("satchel_nav_fire"),
        self.mock.joaat("satchel_nav_all"),
        self.mock.joaat("satchel_nav_provisions"),
    })
end

function TestSatchelListedTab:test_listed_tab_shows_items_on_their_own()
    local ids = self:GetTabIds("marked")

    lu.assertEquals(#ids, 2)
    lu.assertEquals(countFolders(ids), 0)
end

function TestSatchelListedTab:test_item_without_picture_shows_its_folders_outside_it()
    self:GetTabIds("marked")

    local texture = self.mock.joaat("folder_kit_keychain")
    lu.assertNotNil(SatchelMenu.FindRow(self.mock, self.game, GRID, "ItemTexture", texture))
    lu.assertEquals(SatchelMenu.ReadRow(self.mock, GRID, SatchelMenu.FindRow(self.mock, self.game, GRID, "ItemTexture", texture), "ItemTXD"), self.mock.joaat("inventory_items"))
end

function TestSatchelListedTab:test_items_stay_in_their_own_tab_and_folder()
    local ids = self:GetTabIds("example_quest")

    lu.assertEquals(ids[1], "folder:example_keys")
    lu.assertEquals(countFolders(ids), 1)
    lu.assertEquals(#ids, 5)
end

function TestSatchelListedTab:test_unlisting_takes_item_out_of_tab()
    self:GetTabIds("marked")

    callSatchel(self.mock, "other", function(api)
        return api.UpdateItem("note", { categories = api.unset })
    end)
    self.mock.ticks(3)

    lu.assertEquals(#SatchelMenu.GetGridIds(self.mock, self.game), 1)
end

os.exit(lu.LuaUnit.run())
