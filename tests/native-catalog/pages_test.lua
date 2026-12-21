-- Integration tests for what native-catalog's pages show, run against the mock
-- with native-shop and a consumer: live updates of items and sections, stamps,
-- adverts, horse and image pages, the mouse, and the item panel

local lu = require("luaunit")
local Fixture = require("support.fixture")
local CatalogBook = require("support.catalog")

local SOAP <const> = "DynamicCatalogItems.Page_6.Item0."
local PANEL <const> = "DynamicCatalogItems.CatalogItemInspection."
local PANEL_MACHINE <const> = 0xA872702B
local INDEX <const> = "DynamicCatalogItems.Page_1.Page.ContentPageItemsData."
local INDEX_BOTTOM <const> = "DynamicCatalogItems.Page_1_B.Page.ContentPageItemsData."

--- Starts the mock with a catalog on a test and opens it.
---@param test table The test class.
---@param definition table The catalog's keys.
local function startOpen(test, definition)
    test.mock, test.game = CatalogBook.Start()
    test.catalog = CatalogBook.Create(test.mock, definition)
    CatalogBook.Open(test.mock, test.catalog)
end

--- Presses a control as the player.
---@param test table The test class.
---@param control string The control.
local function press(test, control)
    CatalogBook.Press(test.mock, test.game, control)
end

--- Turns to the first section's spread and lets it settle.
---@param test table The test class.
local function turn(test)
    press(test, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(test.mock)
end

-- ===================================================================
-- Live Updates
-- ===================================================================

TestCatalogLiveUpdate = {}

function TestCatalogLiveUpdate:setUp()
    self.mock, self.game = CatalogBook.Start()
    self.catalog = CatalogBook.CreateWheeler(self.mock, {})
    CatalogBook.Open(self.mock, self.catalog)
    press(self, "INPUT_GAME_MENU_DOWN")
    press(self, "INPUT_GAME_MENU_DOWN")
    press(self, "INPUT_GAME_MENU_ACCEPT")
    CatalogBook.Settle(self.mock)
end

function TestCatalogLiveUpdate:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Sets keys of the soap as the consumer.
---@param keys table The keys.
function TestCatalogLiveUpdate:SetSoap(keys)
    local catalog = self.catalog
    CatalogBook.Call(self.mock, function()
        catalog:GetItem("soap"):Set(keys)
    end)
end

--- Updates the Sundries section as the consumer: a new label and a comb.
---@return string label The label read back.
---@return table items The items read back.
---@return string comb The comb's label, read from the catalog.
function TestCatalogLiveUpdate:UpdateSundries()
    local catalog = self.catalog
    return CatalogBook.Call(self.mock, function()
        local section = catalog:GetSection("misc")
        section:Set("label", "Notions")
        section:Update({
            items = {
                { id = "soap", label = "Carbolic Soap", price = { cash = 0.25 } },
                { id = "comb", label = "Comb", price = { cash = 0.1 } },
            },
        })
        return section:Get("label"), section:Get("items"), catalog:GetItem("comb"):Get("label")
    end)
end

function TestCatalogLiveUpdate:test_item_label_repaints()
    local catalog = self.catalog

    CatalogBook.Call(self.mock, function()
        catalog:GetItem("soap"):Set("label", "Carbolic Soap")
    end)

    lu.assertEquals(self.mock.get(SOAP .. "SubHeader"), "Carbolic Soap")
end

function TestCatalogLiveUpdate:test_item_template_fields_each_have_a_key()
    self:SetSoap({
        debug = "Debug Line",
        selection = "Pick One",
        inspect = true,
        price = { cash = 0.25, was = 0.5, wasText = "Half Off" },
    })

    lu.assertEquals(self.mock.get(SOAP .. "Debug"), "Debug Line")
    lu.assertEquals(self.mock.get(SOAP .. "ItemSelection"), "Pick One")
    lu.assertTrue(self.mock.get(SOAP .. "IsFocused"))
end

function TestCatalogLiveUpdate:test_price_wasText_wins_over_worked_out_old_price()
    self:SetSoap({ price = { cash = 0.25, was = 0.5, wasText = "Half Off" } })

    lu.assertEquals(self.mock.get(SOAP .. "ItemOldPrice"), "Half Off")
end

function TestCatalogLiveUpdate:test_debug_false_empties_Debug_line()
    self:SetSoap({ debug = "Debug Line", selection = "Pick One", inspect = true })

    self:SetSoap({
        debug = false,
        selection = false,
        inspect = false,
        price = { cash = 0.25, was = 0.5 },
    })

    lu.assertEquals(self.mock.get(SOAP .. "Debug"), "")
end

function TestCatalogLiveUpdate:test_section_handle_reads_changes_back()
    local label, items, comb = self:UpdateSundries()

    lu.assertEquals(label, "Notions")
    lu.assertEquals(#items, 2)
    lu.assertEquals(comb, "Comb")
end

function TestCatalogLiveUpdate:test_section_update_keeps_focus_and_shows_new_item()
    self:UpdateSundries()

    lu.assertTrue(self.mock.get(SOAP .. "IsSelected"))
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_6.Item1.SubHeader"), "Comb")
end

-- ===================================================================
-- Stamps
-- ===================================================================

TestCatalogStamps = {}

function TestCatalogStamps:setUp()
    startOpen(self, {
        id = "stamped",
        sections = {
            {
                id = "goods",
                label = "Goods",
                layout = "grid4",
                items = {
                    { id = "a", label = "A", owned = true, price = { cash = 1 } },
                    { id = "b", label = "B", price = { gold = 3 }, locked = true },
                    { id = "c", label = "C", stamps = "sale" },
                    {
                        id = "d",
                        label = "D",
                        stamps = { { image = { "my_dict", "my_stamp" }, like = "new" } },
                    },
                    { id = "e", label = "E", new = "unseen" },
                },
            },
        },
    })
    turn(self)
end

function TestCatalogStamps:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Runs a frame and gets the sprites it drew, by texture.
---@return table byTexture
function TestCatalogStamps:Draw()
    self.mock.sprites = {}
    self.mock.tick()
    local byTexture = {}
    for _, sprite in ipairs(self.mock.sprites) do
        byTexture[sprite.texture] = byTexture[sprite.texture] or {}
        local list = byTexture[sprite.texture]
        list[#list + 1] = sprite
    end

    return byTexture
end

function TestCatalogStamps:test_owned_stamp_drawn_on_both_sheets()
    local sprites = self:Draw()

    lu.assertEquals(#sprites.STAMP_OWNED, 2)
end

function TestCatalogStamps:test_text_stamp_drawn_from_language_dictionary_into_shape_target()
    local sprites = self:Draw()

    lu.assertEquals(sprites.STAMP_OWNED[1].dict, "elements_stamps_text_en")
    lu.assertEquals(sprites.STAMP_OWNED[1].target, "cata_mp_stamp_ct")
end

function TestCatalogStamps:test_gold_price_draws_gold_icon()
    local sprites = self:Draw()

    lu.assertEquals(sprites.STAMP_GOLD[1].dict, "elements_stamps_icons")
end

function TestCatalogStamps:test_stamp_by_name_and_custom_stamp_drawn()
    local sprites = self:Draw()

    lu.assertNotNil(sprites.STAMP_SALE)
    lu.assertEquals(sprites.my_stamp[1].dict, "my_dict")
end

function TestCatalogStamps:test_unseen_item_drawn_new_on_right_page()
    local sprites = self:Draw()

    lu.assertEquals(#sprites.STAMP_NEW, 2)
    lu.assertTrue(sprites.STAMP_NEW[1].x > 0.5)
end

function TestCatalogStamps:test_bottom_sheet_drawn_half_target_lower()
    local sprites = self:Draw()

    local ys = { sprites.STAMP_OWNED[1].y, sprites.STAMP_OWNED[2].y }
    table.sort(ys)
    lu.assertEquals(ys[2] - ys[1], 0.5)
end

function TestCatalogStamps:test_script_draws_go_back_to_screen_after_stamps()
    self:Draw()

    lu.assertEquals(self.mock.renderId, 0)
end

function TestCatalogStamps:test_lock_moves_price_label_to_rank_line()
    lu.assertNotEquals(self.mock.get("DynamicCatalogItems.Page_2.Item0.PriceLabel"), "")
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_2.Item1.PriceLabel"), "")
    lu.assertNotEquals(self.mock.get("DynamicCatalogItems.Page_2.Item1.ItemRank"), "")
end

function TestCatalogStamps:test_new_stays_while_focused()
    press(self, "INPUT_GAME_MENU_RIGHT")
    press(self, "INPUT_GAME_MENU_RIGHT")

    lu.assertNotNil(self:Draw().STAMP_NEW)
end

function TestCatalogStamps:test_new_goes_once_focus_leaves_item()
    press(self, "INPUT_GAME_MENU_RIGHT")
    press(self, "INPUT_GAME_MENU_RIGHT")

    press(self, "INPUT_GAME_MENU_LEFT")

    lu.assertNil(self:Draw().STAMP_NEW)
end

function TestCatalogStamps:test_Close_releases_render_targets()
    CatalogBook.Close(self.mock, self.catalog)

    lu.assertNil(next(self.mock.renderTargets))
    lu.assertNotEquals(type(self.mock.renderId), "string")
end

-- ===================================================================
-- Adverts and Page Kinds
-- ===================================================================

TestCatalogAdvert = {}

function TestCatalogAdvert:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Opens a catalog with a section advert, on its first spread.
function TestCatalogAdvert:OpenSectionAdvert()
    startOpen(self, {
        id = "advertised",
        sections = {
            {
                id = "goods",
                label = "Goods",
                advert = { "my_dict", "my_advert" },
                items = {
                    { id = "a", label = "A" },
                    { id = "b", label = "B" },
                    { id = "c", label = "C" },
                },
            },
        },
    })
    turn(self)
end

--- Opens a catalog with grid3 advert slots and a hand page's advert, on its
--- first spread.
function TestCatalogAdvert:OpenAdvertSlots()
    startOpen(self, {
        id = "advertised",
        sections = {
            {
                id = "goods",
                label = "Goods",
                layout = { "grid3", "grid4" },
                items = {
                    { id = "a", label = "A" },
                    { id = "b", label = "B" },
                    { id = "c", label = "C" },
                },
            },
            {
                id = "hand",
                label = "Hand",
                pages = {
                    {
                        layout = "grid3b",
                        advert = { "my_dict", "my_advert" },
                        items = { { id = "d", label = "D" }, { id = "e", label = "E" } },
                    },
                },
            },
        },
    })
    turn(self)
end

function TestCatalogAdvert:test_section_advert_fills_grid3_page_beside_items()
    self:OpenSectionAdvert()

    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_2.Item2.AdvertTextureName"), "my_advert")
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_2.Item0.SubHeader"), "A")
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_3.Item0.SubHeader"), "C")
end

function TestCatalogAdvert:test_section_advert_takes_no_focus()
    self:OpenSectionAdvert()

    press(self, "INPUT_GAME_MENU_DOWN")

    lu.assertFalse(self.mock.get("DynamicCatalogItems.Page_2.Item2.IsSelected"))
    lu.assertTrue(self.mock.get("DynamicCatalogItems.Page_2.Item0.IsSelected"))
end

function TestCatalogAdvert:test_advert_slot_holds_game_cover_never_an_item()
    self:OpenAdvertSlots()

    lu.assertNil(self.mock.get("DynamicCatalogItems.Page_2.Item2.SubHeader"))
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_2.Item2.AdvertTextureName"), "Interior_Cover")
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_3.Item0.SubHeader"), "C")
end

function TestCatalogAdvert:test_hand_page_advert_and_items_fill_their_slots()
    self:OpenAdvertSlots()

    turn(self)

    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_4.Item0.AdvertTextureName"), "my_advert")
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_4.Item1.SubHeader"), "D")
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_4.Item2.SubHeader"), "E")
end

function TestCatalogAdvert:test_horse_page_writes_its_own_fields()
    startOpen(self, {
        id = "stable",
        sections = {
            {
                id = "horses",
                label = "Horses",
                layout = "horse",
                items = {
                    {
                        id = "arabian",
                        label = "Arabian",
                        subtitle = "White",
                        price = { cash = 150, tokens = 2 },
                    },
                },
            },
            {
                id = "posters",
                label = "Posters",
                layout = "image",
                items = { { id = "poster", label = "Poster" } },
            },
        },
    })

    turn(self)

    local horse = "DynamicCatalogItems.Page_2.Item0."
    lu.assertEquals(self.mock.get(horse .. "ItemName"), "Arabian")
    lu.assertEquals(self.mock.get(horse .. "ItemSubHeader"), "White")
    lu.assertTrue(self.mock.get(horse .. "ItemTokenVisible"))
    lu.assertEquals(self.mock.get(horse .. "ItemTokenPrice"), "2")
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_3.Item0.ItemName"), "Poster")
end

-- ===================================================================
-- The Mouse
-- ===================================================================

TestCatalogMouse = {}

function TestCatalogMouse:setUp()
    startOpen(self, {
        id = "hovered",
        sections = {
            { id = "goods", label = "Goods", items = { { id = "a", label = "A" } } },
            { id = "more", label = "More", items = { { id = "b", label = "B" } } },
        },
    })
    self.mock.globals.IsUsingKeyboardAndMouse = function()
        return true
    end
end

function TestCatalogMouse:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogMouse:test_hover_on_top_sheet_copy_gives_no_focus()
    self.mock.set(INDEX .. "Item1.Hovered", true)
    self.mock.ticks(2)

    lu.assertFalse(self.mock.get(INDEX .. "Item1.Selected"))
end

function TestCatalogMouse:test_hover_on_bottom_sheet_copy_focuses_row()
    self.mock.set(INDEX_BOTTOM .. "Item1.Hovered", true)
    self.mock.ticks(2)

    lu.assertTrue(self.mock.get(INDEX .. "Item1.Selected"))
end

-- ===================================================================
-- The Item Panel
-- ===================================================================

--- Runs frames one by one, noting each as "+" while the panel shows (visible, on
--- its state machine) and "-" while it is hidden (neither).
---@param test table The test class.
---@param count integer The number of frames.
---@return string frames One character per frame; "?" for a mixed state.
local function sampleFrames(test, count)
    local frames = {}
    for _ = 1, count do
        test.mock.ticks(1)
        local visible = test.mock.get(PANEL .. "isVisible") == true
        local machine = test.mock.stateMachines[PANEL_MACHINE] == true
        if visible and machine then
            frames[#frames + 1] = "+"
        elseif not visible and not machine then
            frames[#frames + 1] = "-"
        else
            frames[#frames + 1] = "?"
        end
    end

    return table.concat(frames)
end

TestCatalogPanel = {}

function TestCatalogPanel:setUp()
    startOpen(self, {
        id = "inspected",
        sections = {
            {
                id = "goods",
                label = "Goods",
                items = {
                    {
                        id = "stew",
                        label = "Stew",
                        description = "Hearty.",
                        price = { cash = 1.5 },
                        effects = { health = 2 },
                    },
                    { id = "rifle", label = "Rifle", weaponStats = { power = 60, range = 40 } },
                    {
                        id = "shells",
                        label = "Shells",
                        effects = { health = 1 },
                        ammo = { current = 3, max = 10 },
                    },
                },
            },
        },
    })
end

function TestCatalogPanel:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogPanel:test_no_panel_on_index()
    lu.assertNotEquals(self.mock.get(PANEL .. "isVisible"), true)
end

function TestCatalogPanel:test_panel_shows_focused_item()
    turn(self)

    lu.assertTrue(self.mock.get(PANEL .. "isVisible"))
    lu.assertEquals(self.mock.get(PANEL .. "itemDescription"), "Hearty.")
    lu.assertEquals(self.mock.get(PANEL .. "purchasePrice"), 150)
end

function TestCatalogPanel:test_panel_shows_effects_without_ammo()
    turn(self)

    lu.assertEquals(self.mock.get(PANEL .. "effects.health"), 2)
    lu.assertTrue(self.mock.get(PANEL .. "effects.areValid"))
    lu.assertFalse(self.mock.get(PANEL .. "ammoVisible"))
end

function TestCatalogPanel:test_panel_uses_item_screen()
    turn(self)

    lu.assertEquals(self.mock.cardEntry, 0xD61B3290)
end

function TestCatalogPanel:test_weapon_shows_bars_on_weapon_screen()
    turn(self)

    press(self, "INPUT_GAME_MENU_RIGHT")
    self.mock.ticks(2)

    lu.assertEquals(self.mock.get(PANEL .. "stats.damage"), 60)
    lu.assertEquals(self.mock.get(PANEL .. "compareStats.range"), 40)
    lu.assertFalse(self.mock.get(PANEL .. "effects.areValid"))
    lu.assertEquals(self.mock.cardEntry, 0x03378F9E)
end

function TestCatalogPanel:test_ammo_count_takes_effect_icons_place()
    turn(self)
    press(self, "INPUT_GAME_MENU_RIGHT")
    self.mock.ticks(2)

    press(self, "INPUT_GAME_MENU_LEFT")
    press(self, "INPUT_GAME_MENU_DOWN")
    self.mock.ticks(2)

    lu.assertTrue(self.mock.get(PANEL .. "ammoVisible"))
    lu.assertEquals(self.mock.get(PANEL .. "ammoTexture"), "")
    lu.assertFalse(self.mock.get(PANEL .. "effects.areValid"))
end

function TestCatalogPanel:test_View_hides_panel()
    turn(self)

    press(self, "INPUT_GAME_MENU_EXTRA_OPTION")
    self.mock.ticks(2)

    lu.assertFalse(self.mock.get(PANEL .. "isVisible"))
end

function TestCatalogPanel:test_View_again_shows_panel()
    turn(self)
    press(self, "INPUT_GAME_MENU_EXTRA_OPTION")
    self.mock.ticks(2)

    press(self, "INPUT_GAME_MENU_EXTRA_OPTION")
    self.mock.ticks(2)

    lu.assertTrue(self.mock.get(PANEL .. "isVisible"))
end

function TestCatalogPanel:test_panel_stays_on_its_own_state_machine()
    turn(self)

    local frames = sampleFrames(self, 10)

    lu.assertEquals(frames, string.rep("+", 10))
end

function TestCatalogPanel:test_View_toggles_keep_panel_state()
    turn(self)
    local shown = {}

    for _ = 1, 3 do
        press(self, "INPUT_GAME_MENU_EXTRA_OPTION")
        self.mock.ticks(2)
        shown[#shown + 1] = sampleFrames(self, 10)
    end

    lu.assertEquals(shown, { string.rep("-", 10), string.rep("+", 10), string.rep("-", 10) })
end

function TestCatalogPanel:test_panel_steps_aside_for_info_card()
    turn(self)
    press(self, "INPUT_GAME_MENU_EXTRA_OPTION")
    self.mock.ticks(2)
    self.mock.stateMachines[PANEL_MACHINE] = true

    press(self, "INPUT_GAME_MENU_EXTRA_OPTION")
    self.mock.ticks(10)

    lu.assertFalse(self.mock.get(PANEL .. "isVisible"))
end

function TestCatalogPanel:test_panel_hides_rank_badge_and_mail_by_default()
    turn(self)

    lu.assertFalse(self.mock.get(PANEL .. "rankLocked"))
    lu.assertEquals(self.mock.get(PANEL .. "rank"), "")
    lu.assertEquals(self.mock.get(PANEL .. "rankTexture"), self.mock.joaat("STAMP_LOCKED_RANK"))
    lu.assertFalse(self.mock.get(PANEL .. "mailVisible"))
    lu.assertEquals(self.mock.get(PANEL .. "mailCurrent"), "")
end

TestCatalogPanelKeys = {}

function TestCatalogPanelKeys:setUp()
    startOpen(self, {
        id = "inspected",
        sections = {
            {
                id = "goods",
                label = "Goods",
                items = {
                    {
                        id = "hat",
                        label = "Hat",
                        price = {
                            cash = 2,
                            rank = { level = 12, texture = "MENU_ICON_TICK" },
                        },
                        mail = "1 in the mailbox",
                    },
                    { id = "boots", label = "Boots", price = { cash = 3, rank = 5 } },
                },
            },
        },
    })
    turn(self)
end

function TestCatalogPanelKeys:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogPanelKeys:test_rank_table_writes_badge_with_its_texture()
    lu.assertTrue(self.mock.get(PANEL .. "rankLocked"))
    lu.assertEquals(self.mock.get(PANEL .. "rank"), "12")
    lu.assertEquals(self.mock.get(PANEL .. "rankTexture"), self.mock.joaat("MENU_ICON_TICK"))
end

function TestCatalogPanelKeys:test_rank_table_writes_footer_rank()
    lu.assertTrue(self.mock.get(PANEL .. "itemPriceRankLocked"))
    lu.assertEquals(self.mock.get(PANEL .. "itemPriceRank"), 12)
end

function TestCatalogPanelKeys:test_mail_shows_mailbox_line()
    lu.assertTrue(self.mock.get(PANEL .. "mailVisible"))
    lu.assertEquals(self.mock.get(PANEL .. "mailCurrent"), "1 in the mailbox")
end

function TestCatalogPanelKeys:test_rank_number_writes_badge_with_lock_texture()
    press(self, "INPUT_GAME_MENU_RIGHT")
    self.mock.ticks(2)

    lu.assertEquals(self.mock.get(PANEL .. "rank"), "5")
    lu.assertEquals(self.mock.get(PANEL .. "rankTexture"), self.mock.joaat("STAMP_LOCKED_RANK"))
end

TestCatalogPanelBadKey = {}

function TestCatalogPanelBadKey:setUp()
    startOpen(self, {
        id = "inspected",
        sections = {
            {
                id = "goods",
                label = "Goods",
                items = {
                    {
                        id = "shells",
                        label = "Shells",
                        description = "Spare.",
                        price = { was = "lots" },
                    },
                },
            },
        },
    })
end

function TestCatalogPanelBadKey:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogPanelBadKey:test_bad_key_keeps_panel_shown()
    turn(self)

    local frames = sampleFrames(self, 10)

    lu.assertEquals(frames, string.rep("+", 10))
    lu.assertEquals(self.mock.get(PANEL .. "itemDescription"), "Spare.")
end

function TestCatalogPanelBadKey:test_bad_key_warns_once()
    turn(self)
    self.mock.ticks(10)

    local count = Fixture.TakeLogLines(self.mock, "The item panel could not write an item")

    lu.assertEquals(count, 1)
end

os.exit(lu.LuaUnit.run())
