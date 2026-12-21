-- Integration tests for native-catalog's prompts and sounds, run against the
-- mock with native-shop and a consumer: prompts during a turn, the game's
-- sounds for each outcome, extra prompts, a held Select, back = false, onBlur,
-- and an item that opens a shop menu over the book

local lu = require("luaunit")
local Fixture = require("support.fixture")
local CatalogBook = require("support.catalog")

--- Does nothing, as an item's onSelect.
local function ignore() end

--- Presses a control as the player.
---@param test table The test class.
---@param control string The control.
local function press(test, control)
    CatalogBook.Press(test.mock, test.game, control)
end

--- Gets the shown prompt on the Accept control by its main control, or nil.
---@param Mock table The mock.
---@return table? prompt
local function findAccept(Mock)
    local hash = Mock.u32(Mock.joaat("INPUT_GAME_MENU_ACCEPT"))
    for _, prompt in pairs(Mock.prompts) do
        if prompt.control == hash and prompt.visible and not prompt.deleted then return prompt end
    end

    return nil
end

-- ===================================================================
-- Prompts While Turning
-- ===================================================================

TestCatalogPromptTurn = {}

function TestCatalogPromptTurn:setUp()
    self.mock, self.game = CatalogBook.Start()
    self.catalog = CatalogBook.Create(self.mock, {
        id = "quiet",
        sections = {
            {
                id = "goods",
                label = "Goods",
                items = { { id = "a", label = "A", onSelect = ignore } },
            },
        },
    })
    CatalogBook.Open(self.mock, self.catalog)
end

function TestCatalogPromptTurn:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Checks whether any prompt is on screen.
---@return boolean
function TestCatalogPromptTurn:IsAnyShown()
    for _, prompt in pairs(self.mock.prompts) do
        if prompt.visible and not prompt.deleted then return true end
    end

    return false
end

function TestCatalogPromptTurn:test_prompts_show_on_open_book()
    lu.assertTrue(self:IsAnyShown())
end

function TestCatalogPromptTurn:test_prompts_hide_during_turn()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    self.mock.ticks(2)

    lu.assertFalse(self:IsAnyShown())
end

function TestCatalogPromptTurn:test_prompts_come_back_after_turn()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)

    lu.assertTrue(self:IsAnyShown())
end

-- ===================================================================
-- Sounds
-- ===================================================================

TestCatalogSounds = {}

function TestCatalogSounds:setUp()
    self.mock, self.game = CatalogBook.Start()
    self.catalog = CatalogBook.Create(self.mock, {
        id = "noisy",
        sections = {
            {
                id = "goods",
                label = "Goods",
                items = {
                    { id = "a", label = "A", onSelect = ignore },
                    { id = "b", label = "B", onSelect = ignore, locked = true },
                    { id = "c", label = "C", onSelect = ignore, enabled = false, owned = true },
                    { id = "d", label = "D", onSelect = ignore, enabled = false },
                    { id = "e", label = "E", onSelect = ignore, price = { cash = 1, rank = 5 } },
                },
            },
        },
    })
    CatalogBook.Open(self.mock, self.catalog)
end

function TestCatalogSounds:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Gets the sounds played while a control is pressed.
---@param control string The control.
---@return string sounds
function TestCatalogSounds:Hear(control)
    self.game.sounds = {}
    press(self, control)
    return table.concat(self.game.sounds, ",")
end

--- Selects the section on the index, which turns to its items.
function TestCatalogSounds:EnterSection()
    press(self, "INPUT_GAME_MENU_ACCEPT")
    CatalogBook.Settle(self.mock)
end

function TestCatalogSounds:test_selecting_index_row_plays_Select()
    lu.assertEquals(self:Hear("INPUT_GAME_MENU_ACCEPT"), "SELECT@HUD_SHOP_SOUNDSET")
end

function TestCatalogSounds:test_moving_where_no_item_is_plays_error()
    self:EnterSection()

    lu.assertEquals(self:Hear("INPUT_GAME_MENU_UP"), "NAV_ERROR@HUD_SHOP_SOUNDSET")
end

function TestCatalogSounds:test_move_plays_its_direction()
    self:EnterSection()

    lu.assertEquals(self:Hear("INPUT_GAME_MENU_RIGHT"), "NAV_RIGHT@HUD_SHOP_SOUNDSET")
end

function TestCatalogSounds:test_locked_item_plays_Locked()
    self:EnterSection()
    press(self, "INPUT_GAME_MENU_RIGHT")

    lu.assertEquals(self:Hear("INPUT_GAME_MENU_ACCEPT"), "LOCKED@HUD_SHOP_SOUNDSET")
end

function TestCatalogSounds:test_disabled_item_plays_Unaffordable()
    self:EnterSection()
    press(self, "INPUT_GAME_MENU_RIGHT")
    press(self, "INPUT_GAME_MENU_DOWN")

    lu.assertEquals(self:Hear("INPUT_GAME_MENU_ACCEPT"), "UNAFFORDABLE@HUD_SHOP_SOUNDSET")
end

function TestCatalogSounds:test_owned_item_plays_Maxed_Out()
    self:EnterSection()
    press(self, "INPUT_GAME_MENU_DOWN")

    lu.assertEquals(self:Hear("INPUT_GAME_MENU_ACCEPT"), "MAXED_OUT@HUD_SHOP_SOUNDSET")
end

function TestCatalogSounds:test_working_Select_plays_Select()
    self:EnterSection()

    lu.assertEquals(self:Hear("INPUT_GAME_MENU_ACCEPT"), "SELECT@HUD_SHOP_SOUNDSET")
end

function TestCatalogSounds:test_rank_locked_item_plays_Locked()
    self:EnterSection()
    press(self, "INPUT_GAME_MENU_RIGHT")
    press(self, "INPUT_GAME_MENU_RIGHT")

    lu.assertEquals(self:Hear("INPUT_GAME_MENU_ACCEPT"), "LOCKED@HUD_SHOP_SOUNDSET")
end

function TestCatalogSounds:test_each_sound_stops_the_one_before()
    self:EnterSection()
    press(self, "INPUT_GAME_MENU_UP")
    press(self, "INPUT_GAME_MENU_RIGHT")
    press(self, "INPUT_GAME_MENU_ACCEPT")

    local playing = 0
    for _ in pairs(self.game.playing) do
        playing = playing + 1
    end

    lu.assertEquals(playing, 1)
end

function TestCatalogSounds:test_Close_by_script_only_plays_Quit()
    self.game.sounds = {}

    CatalogBook.Close(self.mock, self.catalog)

    lu.assertEquals(table.concat(self.game.sounds, ","), "QUIT@HUD_SHOP_SOUNDSET")
end

-- ===================================================================
-- Extra Prompts, a Held Select, back = false and onBlur
-- ===================================================================

TestCatalogExtraPrompts = {}

function TestCatalogExtraPrompts:setUp()
    self.mock, self.game = CatalogBook.Start()
    local log = {}
    self.log = log

    --- Creates a handler that logs its prompt or item with a prefix.
    ---@param prefix string The prefix.
    ---@return function handler
    local function note(prefix)
        return function(event)
            log[#log + 1] = prefix .. ":" .. tostring(event.prompt or (event.item and event.item.id))
        end
    end

    self.catalog = CatalogBook.Create(self.mock, {
        id = "extras",
        prompts = {
            back = false,
            gold = { label = "Use Gold", control = "INPUT_SHOP_CHANGE_CURRENCY" },
        },
        sections = {
            {
                id = "a",
                label = "A",
                layout = "grid4",
                items = {
                    {
                        id = "held",
                        label = "Held",
                        price = { cash = 1 },
                        prompts = { select = { label = "Take", hold = true } },
                    },
                    { id = "fresh", label = "Fresh", new = "unseen", price = { cash = 1 } },
                },
            },
            {
                id = "b",
                label = "B",
                layout = "grid4",
                items = { { id = "other", label = "Other", price = { cash = 1 } } },
            },
            {
                id = "c",
                label = "C",
                sections = {
                    {
                        id = "c1",
                        label = "C1",
                        layout = "grid4",
                        items = { { id = "deep", label = "Deep", price = { cash = 1 } } },
                    },
                },
            },
        },
        onSelect = note("select"),
        onPrompt = note("prompt"),
        onBlur = note("blur"),
    })
    CatalogBook.Open(self.mock, self.catalog, { item = "held" })
end

function TestCatalogExtraPrompts:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogExtraPrompts:test_back_false_hides_Back()
    lu.assertNil(CatalogBook.FindPrompt(self.mock, "INPUT_GAME_MENU_CANCEL"))
end

function TestCatalogExtraPrompts:test_back_false_makes_Back_do_nothing()
    press(self, "INPUT_GAME_MENU_CANCEL")
    CatalogBook.Settle(self.mock)

    lu.assertTrue(CatalogBook.IsOpen(self.mock, self.catalog))
end

function TestCatalogExtraPrompts:test_extra_prompt_runs_onPrompt_with_its_name()
    local gold = CatalogBook.FindPrompt(self.mock, "INPUT_SHOP_CHANGE_CURRENCY")
    lu.assertNotNil(gold)

    CatalogBook.CompletePrompt(self.mock, gold)

    lu.assertEquals(self.log[#self.log], "prompt:gold")
end

function TestCatalogExtraPrompts:test_select_hold_makes_Select_a_hold()
    local select = CatalogBook.FindPrompt(self.mock, "INPUT_GAME_MENU_ACCEPT")

    lu.assertEquals(select.mode, "hold")
end

function TestCatalogExtraPrompts:test_tap_on_held_Select_does_not_select()
    local before = #self.log

    press(self, "INPUT_GAME_MENU_ACCEPT")
    self.mock.ticks(2)

    lu.assertEquals(#self.log, before)
end

function TestCatalogExtraPrompts:test_completed_hold_selects()
    local select = CatalogBook.FindPrompt(self.mock, "INPUT_GAME_MENU_ACCEPT")

    CatalogBook.CompletePrompt(self.mock, select)

    lu.assertEquals(self.log[#self.log], "select:held")
end

function TestCatalogExtraPrompts:test_moving_focus_blurs_item()
    press(self, "INPUT_GAME_MENU_RIGHT")
    self.mock.ticks(2)

    lu.assertEquals(self.log[#self.log], "blur:held")
end

function TestCatalogExtraPrompts:test_turn_blurs_item_it_takes_focus_from()
    press(self, "INPUT_GAME_MENU_RIGHT")
    self.mock.ticks(2)

    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.log[#self.log], "blur:fresh")
end

function TestCatalogExtraPrompts:test_Get_reads_sub_sections_without_core_keys()
    local sections = CatalogBook.Invoke(self.mock, self.catalog, "Get", "sections")

    lu.assertEquals(sections[3].sections[1].id, "c1")
    lu.assertNil(sections[3].sections[1].parent)
end

function TestCatalogExtraPrompts:test_Close_removes_extra_prompt()
    CatalogBook.Close(self.mock, self.catalog)

    lu.assertNil(CatalogBook.FindPrompt(self.mock, "INPUT_SHOP_CHANGE_CURRENCY"))
end

-- ===================================================================
-- An Item That Opens a Menu
-- ===================================================================

TestCatalogOpensMenu = {}

function TestCatalogOpensMenu:setUp()
    self.mock, self.game = CatalogBook.Start()
    local log = {}
    self.log = log
    self.catalog, self.tailor = CatalogBook.Call(self.mock, function(api, shop)
        local tailor = shop.CreateMenu({
            id = "tailor",
            title = "Tailor",
            items = { { id = "hat", label = "Hat", description = "A hat.", tooltip = "Hats" } },
        })
        return api.Create({
            id = "opener",
            sections = {
                {
                    id = "wear",
                    label = "Clothing",
                    items = {
                        { id = "plain", label = "Plain", price = { cash = 1 } },
                        {
                            id = "hats",
                            label = "Hats",
                            price = { text = "Styles" },
                            opens = tailor,
                        },
                    },
                },
            },
            onClose = function(event)
                log[#log + 1] = "close:" .. event.reason
            end,
            onOpen = function()
                log[#log + 1] = "open"
            end,
        }), tailor
    end)
    CatalogBook.Open(self.mock, self.catalog, { item = "hats" })
    self.select = findAccept(self.mock)
end

function TestCatalogOpensMenu:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Selects the item, which opens its menu, and waits for it.
function TestCatalogOpensMenu:SelectHats()
    press(self, "INPUT_GAME_MENU_ACCEPT")
    CatalogBook.Settle(self.mock)
    self.mock.ticks(40)
end

--- Checks whether native-shop's menu is open.
---@return boolean
function TestCatalogOpensMenu:IsMenuOpen()
    return CatalogBook.Call(self.mock, function(_, shop)
        return shop.IsOpen()
    end)
end

function TestCatalogOpensMenu:test_item_shows_Select()
    lu.assertEquals(self.log[1], "open")
    lu.assertNotNil(self.select)
end

function TestCatalogOpensMenu:test_Select_opens_item_menu_over_open_book()
    self:SelectHats()

    lu.assertNil(self.log[2])
    lu.assertTrue(self:IsMenuOpen())
    lu.assertEquals(self.mock.player.title(), "Tailor")
end

function TestCatalogOpensMenu:test_book_prompts_hide_under_menu()
    self:SelectHats()

    lu.assertTrue(not self.select.visible or self.select.deleted)
end

function TestCatalogOpensMenu:test_Back_from_menu_goes_back_to_book_at_item()
    self:SelectHats()

    self.mock.player.back()
    self.mock.ticks(80)

    lu.assertFalse(self:IsMenuOpen())
    lu.assertNil(self.log[2])
    lu.assertNotNil(findAccept(self.mock))
    lu.assertTrue(self.mock.get("DynamicCatalogItems.Page_2.Item1.IsSelected"))
end

function TestCatalogOpensMenu:test_removed_item_menu_no_longer_opens()
    CatalogBook.Close(self.mock, self.catalog)

    local tailor = self.tailor
    local opened = CatalogBook.Call(self.mock, function(_, shop)
        tailor:Remove()
        return shop.Open("tailor")
    end)

    lu.assertFalse(opened)
end

os.exit(lu.LuaUnit.run())
