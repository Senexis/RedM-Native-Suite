-- Integration tests for native-catalog's weapon view at the counter, run
-- against the mock with native-shop and a consumer: View laying a weapon on
-- the counter, Next and Previous Item, Back, a shopkeeper lifting it, and
-- Select and Buy customizing and buying with each attachment's camera

local lu = require("luaunit")
local Fixture = require("support.fixture")
local CatalogBook = require("support.catalog")
local Catalog = require("mocks.catalog")

-- The counter camera's fields of view: at rest, on a rifle, on its sight
local REST_FOV <const> = 44.0
local RIFLE_FOV <const> = 42.9575
local SIGHT_FOV <const> = 29.3458
local FOV_MARGIN <const> = 0.5

--- Presses a control as the player.
---@param test table The test class.
---@param control string The control.
local function press(test, control)
    CatalogBook.Press(test.mock, test.game, control)
end

--- Gets the unsigned hash of a name.
---@param test table The test class.
---@param name string
---@return integer
local function hash(test, name)
    return test.mock.u32(test.mock.joaat(name))
end

--- Gets the key of the text the shown prompt on a control reads.
---@param test table The test class.
---@param control string The control.
---@return string?
local function promptText(test, control)
    return CatalogBook.GetPromptText(test.mock, CatalogBook.FindPrompt(test.mock, control))
end

-- ===================================================================
-- View
-- ===================================================================

TestCatalogWeaponView = {}

function TestCatalogWeaponView:setUp()
    self.mock, self.game = CatalogBook.Start()
    local log = {}
    self.log = log

    --- Creates a page with one weapon.
    ---@param id string The page's item id.
    ---@param weapon string The weapon.
    ---@return table page
    local function gun(id, weapon)
        return {
            layout = "single1",
            item = { id = id, label = id, price = { cash = 50 }, weapon = weapon },
        }
    end

    self.catalog = CatalogBook.Create(self.mock, {
        id = "armory",
        sections = {
            {
                id = "guns",
                label = "Guns",
                pages = {
                    gun("springfield", "WEAPON_RIFLE_SPRINGFIELD"),
                    gun("schofield", "WEAPON_REVOLVER_SCHOFIELD"),
                    gun("bow", "WEAPON_BOW"),
                    {
                        layout = "single1",
                        item = { id = "lasso", label = "Lasso", price = { cash = 5 } },
                    },
                },
            },
        },
        onView = function(event)
            log[#log + 1] = "view:" .. tostring(event.item.id) .. ":" .. tostring(event.weapon)
        end,
        onClose = function(event)
            log[#log + 1] = "close:" .. event.reason
        end,
    })
end

function TestCatalogWeaponView:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Opens the armory at the counter's place at an item.
---@param item string The item's id.
function TestCatalogWeaponView:OpenAt(item)
    CatalogBook.Open(self.mock, self.catalog, {
        mode = "counter",
        at = CatalogBook.PLACE,
        item = item,
    })
    self.scene = CatalogBook.GetPlayerScene(self.game)
end

--- Presses View and runs two frames.
function TestCatalogWeaponView:View()
    press(self, "INPUT_GAME_MENU_EXTRA_OPTION")
    self.mock.ticks(2)
end

--- Presses a control and runs two frames.
---@param control string The control.
function TestCatalogWeaponView:Step(control)
    press(self, control)
    self.mock.ticks(2)
end

function TestCatalogWeaponView:test_View_runs_onView_and_lifts_rifle_with_rifle_playlist()
    self:OpenAt("springfield")

    self:View()

    lu.assertEquals(self.log[1], "view:springfield:true")
    lu.assertEquals(self.scene.playlist, "PBL_BUY_RIFLE_VIEW_ENTER")
end

function TestCatalogWeaponView:test_View_makes_item_weapon_twice_as_large()
    self:OpenAt("springfield")

    self:View()

    local object = CatalogBook.GetWeaponObject(self.game)
    lu.assertEquals(object.weapon, hash(self, "WEAPON_RIFLE_SPRINGFIELD"))
    lu.assertEquals(object.scale, 2.0)
end

function TestCatalogWeaponView:test_without_shopkeeper_weapon_lies_frozen_on_counter()
    self:OpenAt("springfield")

    self:View()

    local object = CatalogBook.GetWeaponObject(self.game)
    lu.assertNil(self.scene.entities.RIFLE_1)
    lu.assertTrue(object.placed)
    lu.assertTrue(object.frozen)
end

function TestCatalogWeaponView:test_no_prompts_while_weapon_lifts()
    self:OpenAt("springfield")

    self:View()

    lu.assertNil(CatalogBook.FindPrompt(self.mock, "INPUT_GAME_MENU_TAB_RIGHT"))
end

function TestCatalogWeaponView:test_camera_moves_to_rifle()
    self:OpenAt("springfield")
    self:View()

    CatalogBook.Settle(self.mock)

    lu.assertAlmostEquals(self.game.counter.fov, RIFLE_FOV, FOV_MARGIN)
end

function TestCatalogWeaponView:test_first_weapon_shows_Next_Item_Back_and_no_Zoom()
    self:OpenAt("springfield")
    self:View()

    CatalogBook.Settle(self.mock)

    local zoom = CatalogBook.FindZoomPrompt(self.mock)
    lu.assertEquals(promptText(self, "INPUT_GAME_MENU_TAB_RIGHT"), "SHOP_NEXT_ITEM")
    lu.assertNil(CatalogBook.FindPrompt(self.mock, "INPUT_GAME_MENU_TAB_LEFT"))
    lu.assertEquals(promptText(self, "INPUT_GAME_MENU_CANCEL"), "SHOP_CATALOG")
    lu.assertTrue(zoom == nil or not zoom.visible)
end

function TestCatalogWeaponView:test_Previous_on_first_weapon_swaps_to_nothing()
    self:OpenAt("springfield")
    self:View()
    CatalogBook.Settle(self.mock)
    local _, first = CatalogBook.GetWeaponObject(self.game)

    self:Step("INPUT_GAME_MENU_TAB_LEFT")

    local _, stayed = CatalogBook.GetWeaponObject(self.game)
    lu.assertEquals(stayed, first)
end

function TestCatalogWeaponView:test_Next_swaps_to_next_weapon_and_moves_focus()
    self:OpenAt("springfield")
    self:View()
    CatalogBook.Settle(self.mock)
    local _, first = CatalogBook.GetWeaponObject(self.game)

    self:Step("INPUT_GAME_MENU_TAB_RIGHT")

    local swapped = CatalogBook.GetWeaponObject(self.game)
    lu.assertTrue(self.game.counter.objects[first].deleted)
    lu.assertEquals(swapped.weapon, hash(self, "WEAPON_REVOLVER_SCHOFIELD"))
    lu.assertTrue(self.mock.get("DynamicCatalogItems.Page_3.Item0.IsSelected"))
    lu.assertFalse(self.mock.get("DynamicCatalogItems.Page_2.Item0.IsSelected"))
end

function TestCatalogWeaponView:test_items_both_ways_share_one_Items_prompt()
    self:OpenAt("springfield")
    self:View()
    CatalogBook.Settle(self.mock)

    self:Step("INPUT_GAME_MENU_TAB_RIGHT")

    local items = CatalogBook.FindPrompt(self.mock, "INPUT_GAME_MENU_TAB_LEFT")
    lu.assertNotNil(items)
    lu.assertIs(CatalogBook.FindPrompt(self.mock, "INPUT_GAME_MENU_TAB_RIGHT"), items)
end

function TestCatalogWeaponView:test_Next_reaches_weapon_on_next_spread_without_turning()
    self:OpenAt("springfield")
    self:View()
    CatalogBook.Settle(self.mock)
    self:Step("INPUT_GAME_MENU_TAB_RIGHT")

    self:Step("INPUT_GAME_MENU_TAB_RIGHT")

    local bow = CatalogBook.GetWeaponObject(self.game)
    lu.assertEquals(bow.weapon, hash(self, "WEAPON_BOW"))
    lu.assertEquals(CatalogBook.GetShownPages(self.mock, self.game)[0], 4)
    lu.assertTrue(self.mock.get("DynamicCatalogItems.Page_4.Item0.IsSelected"))
end

function TestCatalogWeaponView:test_item_without_weapon_gives_no_Next_Item()
    self:OpenAt("springfield")
    self:View()
    CatalogBook.Settle(self.mock)
    self:Step("INPUT_GAME_MENU_TAB_RIGHT")

    self:Step("INPUT_GAME_MENU_TAB_RIGHT")

    lu.assertNil(CatalogBook.FindPrompt(self.mock, "INPUT_GAME_MENU_TAB_RIGHT"))
end

function TestCatalogWeaponView:test_Previous_swaps_back()
    self:OpenAt("springfield")
    self:View()
    CatalogBook.Settle(self.mock)
    self:Step("INPUT_GAME_MENU_TAB_RIGHT")
    self:Step("INPUT_GAME_MENU_TAB_RIGHT")

    self:Step("INPUT_GAME_MENU_TAB_LEFT")

    local revolver = CatalogBook.GetWeaponObject(self.game)
    lu.assertEquals(revolver.weapon, hash(self, "WEAPON_REVOLVER_SCHOFIELD"))
end

function TestCatalogWeaponView:test_Back_lays_revolver_down_with_pistol_exit()
    self:OpenAt("schofield")
    self:View()
    CatalogBook.Settle(self.mock)

    self:Step("INPUT_GAME_MENU_CANCEL")

    lu.assertEquals(self.scene.playlist, "PBL_BUY_PISTOL_VIEW_EXIT")
    lu.assertNil(self.scene.entities.PISTOL_2)
end

function TestCatalogWeaponView:test_Back_removes_weapon_and_restores_book()
    self:OpenAt("schofield")
    self:View()
    CatalogBook.Settle(self.mock)
    local _, id = CatalogBook.GetWeaponObject(self.game)

    self:Step("INPUT_GAME_MENU_CANCEL")
    CatalogBook.Settle(self.mock)

    local pages = nil
    for _, prompt in pairs(self.mock.prompts) do
        local text = prompt.visible and not prompt.deleted and self.mock.varText[prompt.text]
        if text == "SHOP_PAGES" or text == "SHOP_PREV_PAGE" or text == "SHOP_NEXT_PAGE" then
            pages = prompt
        end
    end
    lu.assertTrue(self.game.counter.objects[id].deleted)
    lu.assertNotNil(pages)
    lu.assertTrue(CatalogBook.FindZoomPrompt(self.mock).visible)
    lu.assertAlmostEquals(self.game.counter.fov, REST_FOV, FOV_MARGIN)
end

function TestCatalogWeaponView:test_Close_lays_weapon_down_first()
    self:OpenAt("schofield")
    self:View()
    CatalogBook.Settle(self.mock)

    CatalogBook.Invoke(self.mock, self.catalog, "Close")
    self.mock.ticks(2)

    lu.assertEquals(self.scene.playlist, "PBL_BUY_PISTOL_VIEW_EXIT")
end

function TestCatalogWeaponView:test_Close_then_closes_book_by_script()
    self:OpenAt("schofield")
    self:View()
    CatalogBook.Settle(self.mock)

    CatalogBook.Close(self.mock, self.catalog)
    self.mock.ticks(40)

    lu.assertEquals(self.scene.played[#self.scene.played], "PBL_EXIT_SECTION")
    lu.assertEquals(self.log[#self.log], "close:script")
end

function TestCatalogWeaponView:test_shopkeeper_leaves_player_unarmed()
    self.game.counter.keeperPoint = 42
    self.game.counter.held = self.mock.joaat("WEAPON_REVOLVER_CATTLEMAN")

    CatalogBook.Open(self.mock, self.catalog, {
        mode = "counter",
        shopkeeper = Catalog.KEEPER,
        item = "springfield",
    })

    lu.assertEquals(self.mock.u32(self.game.counter.held), hash(self, "WEAPON_UNARMED"))
end

function TestCatalogWeaponView:test_shopkeeper_scene_is_given_weapon_before_it_freezes()
    self.game.counter.keeperPoint = 42
    CatalogBook.Open(self.mock, self.catalog, {
        mode = "counter",
        shopkeeper = Catalog.KEEPER,
        item = "springfield",
    })
    local scene = CatalogBook.GetPlayerScene(self.game)

    self:View()

    local lifted, id = CatalogBook.GetWeaponObject(self.game)
    lu.assertEquals(scene.entities.RIFLE_1, id)
    lu.assertTrue(lifted.frozen)
    lu.assertNil(lifted.sceneWhileFrozen)
    lu.assertNil(lifted.placed)
end

function TestCatalogWeaponView:test_Back_lays_shopkeeper_rifle_down()
    self.game.counter.keeperPoint = 42
    CatalogBook.Open(self.mock, self.catalog, {
        mode = "counter",
        shopkeeper = Catalog.KEEPER,
        item = "springfield",
    })
    local scene = CatalogBook.GetPlayerScene(self.game)
    self:View()
    CatalogBook.Settle(self.mock)

    self:Step("INPUT_GAME_MENU_CANCEL")

    lu.assertEquals(scene.playlist, "PBL_BUY_RIFLE_VIEW_EXIT")
end

-- ===================================================================
-- Customizing and Buying
-- ===================================================================

TestCatalogWeaponCustomize = {}

function TestCatalogWeaponCustomize:setUp()
    self.mock, self.game = CatalogBook.Start()
    for _, name in ipairs({
        "COMPONENT_RIFLE_SPRINGFIELD_SIGHT_A",
        "COMPONENT_RIFLE_SPRINGFIELD_SIGHT_B",
        "COMPONENT_RIFLE_SPRINGFIELD_GRIP_A",
    }) do
        self.mock.catalogue[name] = { label = name, description = name }
    end
    self.mock.catalogue.AMMO_RIFLE_AMMOBOX = {
        label = "Rifle Ammo",
        description = "A box of rounds.",
    }

    local log = {}
    self.log = log
    self.catalog = CatalogBook.Call(self.mock, function(api, shop)
        local sights = shop.CreateMenu({
            id = "sights",
            title = "Sights",
            items = {
                {
                    id = "iron",
                    label = "Iron Sight",
                    tooltip = "Sights",
                    component = "COMPONENT_RIFLE_SPRINGFIELD_SIGHT_A",
                    equipped = true,
                },
                {
                    id = "peep",
                    label = "Peep Sight",
                    tooltip = "Sights",
                    component = "COMPONENT_RIFLE_SPRINGFIELD_SIGHT_B",
                },
                { id = "bare", label = "No Sight", tooltip = "Sights", component = false },
            },
        })
        return api.Create({
            id = "gunsmith",
            prompts = { buy = true },
            sections = {
                {
                    id = "guns",
                    label = "Guns",
                    pages = {
                        {
                            layout = "single1",
                            item = {
                                id = "springfield",
                                label = "Springfield",
                                price = { cash = 50 },
                                weapon = "WEAPON_RIFLE_SPRINGFIELD",
                                components = { "COMPONENT_RIFLE_SPRINGFIELD_GRIP_A" },
                                customize = sights,
                            },
                        },
                        {
                            layout = "single1",
                            item = {
                                id = "ammo",
                                label = "Ammo",
                                price = { cash = 2 },
                                itemDatabase = "AMMO_RIFLE_AMMOBOX",
                            },
                        },
                        {
                            layout = "single1",
                            item = {
                                id = "schofield",
                                label = "Schofield",
                                price = { cash = 40 },
                                weapon = "WEAPON_REVOLVER_SCHOFIELD",
                            },
                        },
                    },
                },
            },
            onCustomize = function(event)
                log[#log + 1] = "customize:" .. tostring(event.item.id) .. ":" .. tostring(event.open)
            end,
            onBuy = function(event)
                log[#log + 1] = "buy:" .. tostring(event.item.id)
            end,
        })
    end)
end

function TestCatalogWeaponCustomize:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Opens the gunsmith at the counter's place at an item.
---@param item string The item's id.
function TestCatalogWeaponCustomize:OpenAt(item)
    CatalogBook.Open(self.mock, self.catalog, {
        mode = "counter",
        at = CatalogBook.PLACE,
        item = item,
    })
    self.scene = CatalogBook.GetPlayerScene(self.game)
end

--- Opens at the rifle and presses Select, which lifts it and opens its menu.
function TestCatalogWeaponCustomize:Customize()
    self:OpenAt("springfield")
    press(self, "INPUT_GAME_MENU_ACCEPT")
    self.mock.ticks(2)
    CatalogBook.Settle(self.mock)
    self.mock.ticks(20)
end

--- Checks whether native-shop's menu is open.
---@return boolean
function TestCatalogWeaponCustomize:IsMenuOpen()
    return CatalogBook.Call(self.mock, function(_, shop)
        return shop.IsOpen()
    end)
end

--- Checks whether the newest weapon object carries a component.
---@param component string The component.
---@return boolean
function TestCatalogWeaponCustomize:IsOn(component)
    return CatalogBook.Carries(self.mock, CatalogBook.GetWeaponObject(self.game), component)
end

function TestCatalogWeaponCustomize:test_Select_and_Buy_share_one_Accept_prompt_reading_Select()
    self:OpenAt("springfield")

    local accepts = 0
    for _, prompt in pairs(self.mock.prompts) do
        if prompt.control == hash(self, "INPUT_GAME_MENU_ACCEPT") and prompt.visible and not prompt.deleted then
            accepts = accepts + 1
        end
    end
    local text = promptText(self, "INPUT_GAME_MENU_ACCEPT")
    lu.assertEquals(accepts, 1)
    lu.assertTrue(text == "IB_SELECT" or text == "Select", tostring(text))
end

function TestCatalogWeaponCustomize:test_Select_lifts_rifle_first()
    self:OpenAt("springfield")

    press(self, "INPUT_GAME_MENU_ACCEPT")
    self.mock.ticks(2)

    lu.assertEquals(self.scene.playlist, "PBL_BUY_RIFLE_VIEW_ENTER")
end

function TestCatalogWeaponCustomize:test_Select_then_opens_customize_menu_over_book()
    self:Customize()

    lu.assertTrue(self:IsMenuOpen())
    lu.assertEquals(self.mock.player.title(), "Sights")
    lu.assertEquals(self.log[1], "customize:springfield:true")
end

function TestCatalogWeaponCustomize:test_item_components_and_focused_sight_go_on()
    self:Customize()

    lu.assertTrue(self:IsOn("COMPONENT_RIFLE_SPRINGFIELD_GRIP_A"))
    lu.assertTrue(self:IsOn("COMPONENT_RIFLE_SPRINGFIELD_SIGHT_A"))
end

function TestCatalogWeaponCustomize:test_camera_moves_to_sight_with_Zoom_Out()
    self:Customize()

    local zoom = CatalogBook.FindZoomPrompt(self.mock)
    lu.assertAlmostEquals(self.game.counter.fov, SIGHT_FOV, FOV_MARGIN)
    lu.assertTrue(zoom.visible)
    lu.assertEquals(CatalogBook.GetPromptText(self.mock, zoom), "SHOP_ZOOM_OUT")
end

function TestCatalogWeaponCustomize:test_held_Zoom_shows_whole_rifle()
    self:Customize()

    self.mock.pressed[hash(self, "INPUT_INSPECT_ZOOM")] = true
    self.mock.ticks(40)

    lu.assertAlmostEquals(self.game.counter.fov, RIFLE_FOV, FOV_MARGIN)
end

function TestCatalogWeaponCustomize:test_released_Zoom_goes_back_to_sight()
    self:Customize()
    self.mock.pressed[hash(self, "INPUT_INSPECT_ZOOM")] = true
    self.mock.ticks(40)

    self.mock.pressed[hash(self, "INPUT_INSPECT_ZOOM")] = nil
    self.mock.ticks(40)

    lu.assertAlmostEquals(self.game.counter.fov, SIGHT_FOV, FOV_MARGIN)
end

function TestCatalogWeaponCustomize:test_focusing_next_sight_swaps_sights()
    self:Customize()

    self.mock.player.focus(1)
    self.mock.ticks(5)

    lu.assertTrue(self:IsOn("COMPONENT_RIFLE_SPRINGFIELD_SIGHT_B"))
    lu.assertFalse(self:IsOn("COMPONENT_RIFLE_SPRINGFIELD_SIGHT_A"))
end

function TestCatalogWeaponCustomize:test_No_Sight_takes_sight_off_with_rifle_camera()
    self:Customize()
    self.mock.player.focus(1)
    self.mock.ticks(5)

    self.mock.player.focus(2)
    self.mock.ticks(40)

    lu.assertFalse(self:IsOn("COMPONENT_RIFLE_SPRINGFIELD_SIGHT_B"))
    lu.assertTrue(self:IsOn("COMPONENT_RIFLE_SPRINGFIELD_GRIP_A"))
    lu.assertAlmostEquals(self.game.counter.fov, RIFLE_FOV, FOV_MARGIN)
end

function TestCatalogWeaponCustomize:test_Back_closes_menu_and_lays_rifle_down()
    self:Customize()

    self.mock.player.back()
    self.mock.ticks(2)

    lu.assertFalse(self:IsMenuOpen())
    lu.assertEquals(self.log[2], "customize:springfield:false")
    lu.assertEquals(self.scene.playlist, "PBL_BUY_RIFLE_VIEW_EXIT")
end

function TestCatalogWeaponCustomize:test_rifle_is_removed_once_book_is_back()
    self:Customize()
    local _, id = CatalogBook.GetWeaponObject(self.game)

    self.mock.player.back()
    self.mock.ticks(2)
    CatalogBook.Settle(self.mock)

    lu.assertTrue(self.game.counter.objects[id].deleted)
    lu.assertTrue(CatalogBook.FindZoomPrompt(self.mock).visible)
end

function TestCatalogWeaponCustomize:test_Next_Item_lays_ammo_as_its_model()
    self:OpenAt("springfield")
    press(self, "INPUT_GAME_MENU_EXTRA_OPTION")
    CatalogBook.Settle(self.mock)

    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    self.mock.ticks(2)

    local counter = self.game.counter
    lu.assertEquals(counter.objects[counter.nextObject].model, hash(self, "P_AMMOBOX01X"))
end

function TestCatalogWeaponCustomize:test_ammo_is_laid_down_from_pistol_place()
    self:OpenAt("springfield")
    press(self, "INPUT_GAME_MENU_EXTRA_OPTION")
    CatalogBook.Settle(self.mock)
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    self.mock.ticks(2)

    press(self, "INPUT_GAME_MENU_CANCEL")
    self.mock.ticks(2)

    lu.assertEquals(self.scene.playlist, "PBL_BUY_PISTOL_VIEW_EXIT")
end

function TestCatalogWeaponCustomize:test_Buy_on_weapon_lifts_it_then_buys()
    self:OpenAt("schofield")
    local buy = CatalogBook.FindPrompt(self.mock, "INPUT_GAME_MENU_ACCEPT")
    lu.assertEquals(CatalogBook.GetPromptText(self.mock, buy), "SHOP_BUY")

    CatalogBook.CompletePrompt(self.mock, buy)
    local playlist = self.scene.playlist
    CatalogBook.Settle(self.mock)

    lu.assertEquals(playlist, "PBL_BUY_PISTOL_VIEW_ENTER")
    lu.assertEquals(self.log[#self.log], "buy:schofield")
end

os.exit(lu.LuaUnit.run())
