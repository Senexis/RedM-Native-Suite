-- Integration tests for example-gunsmith, run against the mock with
-- native-shop: its own main menu lists weapons on tabs; a weapon bought is
-- customized on the menus its itemDatabaseMenu opens, built from the item
-- database, where a part is tried on when focused, put back on Back and kept
-- when bought, "None" takes a part off and a metal comes from the palette

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")

-- The running test's mock and the examples' world
local Mock, World

-- The revolver and its components' hashes, set in setUp
local cattleman, short, long, ivory, gold

TestGunsmith = {}

function TestGunsmith:setUp()
    World = Examples.Start({ "example-gunsmith" })
    Mock = World.Mock
    self.mock = Mock
    cattleman = Mock.joaat("WEAPON_REVOLVER_CATTLEMAN")
    short = Mock.u32(Mock.joaat("COMPONENT_CATTLEMAN_BARREL_SHORT"))
    long = Mock.u32(Mock.joaat("COMPONENT_CATTLEMAN_BARREL_LONG"))
    ivory = Mock.u32(Mock.joaat("COMPONENT_CATTLEMAN_GRIP_IVORY"))
    gold = Mock.u32(Mock.joaat("COMPONENT_CATTLEMAN_FRAME_GOLD"))
    World.player.components[cattleman] = { [short] = true, [ivory] = true }
    World.Open("gunsmith")
end

function TestGunsmith:tearDown()
    World.Close("example-gunsmith")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Checks whether the cattleman has a component on.
---@param component integer
---@return boolean
local function has(component)
    local components = World.player.components[cattleman]
    return components ~= nil and components[component] == true
end

--- Switches tabs until the one with a label shows, at most once round, and
--- fails when none does.
---@param label string
local function tabTo(label)
    for _ = 1, Mock.get("GenericShop.CategoryCount") or 1 do
        if Mock.player.subtitle() == label then return end

        Mock.player.tab(1)
        Mock.ticks(8)
    end

    lu.assertEquals(Mock.player.subtitle(), label)
end

--- Buys the cattleman on the Revolvers tab.
local function buyCattleman()
    tabTo("Revolvers")
    World.Focus(0)
    World.Press("select")
    Mock.ticks(30)
end

--- Buys the cattleman and opens its customization menu.
local function openWeaponMenu()
    buyCattleman()
    World.Press("select")
    Mock.ticks(15)
end

--- Opens one of the weapon menu's rows.
---@param row integer 1 for parts, 2 for metals.
local function openWeaponRow(row)
    World.Focus(row)
    World.Press("select")
    Mock.ticks(15)
end

--- Buys the long barrel on the parts menu, as the game sends Select for the
--- row the UI has focused while the core has another row focused.
local function buyLongBarrel()
    openWeaponMenu()
    openWeaponRow(1)
    World.Focus(1)
    Mock.ticks(10)
    World.Focus(0)
    Mock.ticks(10)
    Mock.shopApp.focus = 1
    Mock.post(1, Mock.joaat("ITEM_SELECTED"), 1, Mock.joaat("GENERIC_SHOP_UI_SELECT"))
    Mock.ticks(15)
end

--- Opens the metals menu and steps the frame's palette to gold.
local function tryGold()
    openWeaponMenu()
    openWeaponRow(2)
    World.Focus(0)
    Mock.player.palette(1)
    Mock.ticks(10)
end

function TestGunsmith.test_lists_weapons_on_nine_tabs()
    lu.assertEquals(Mock.player.title(), "GUNSMITH")
    lu.assertEquals(Mock.get("GenericShop.CategoryCount"), 9)
end

function TestGunsmith.test_revolvers_tab_lists_eight_to_buy()
    tabTo("Revolvers")

    World.Focus(1)
    local secondLabel = World.GetPromptLabel("select")
    World.Focus(0)

    lu.assertEquals(Mock.shopApp.size, 8)
    lu.assertEquals(secondLabel, "Buy")
    lu.assertEquals(World.GetPromptLabel("select"), "Buy")
end

function TestGunsmith.test_weapon_without_game_price_has_its_own()
    tabTo("Revolvers")

    lu.assertEquals(Mock.player.row(1).price, 15000)
    lu.assertTrue(Mock.player.row(1).forSale)
end

function TestGunsmith.test_weapon_with_no_price_is_not_offered()
    tabTo("Melee")

    lu.assertEquals(Mock.shopApp.size, 11)
end

function TestGunsmith.test_owned_weapon_row_shows_tick_without_price()
    buyCattleman()

    lu.assertTrue(Mock.player.row(0).owned)
    lu.assertFalse(Mock.player.row(0).forSale)
end

function TestGunsmith.test_buying_gives_weapon_and_offers_customize()
    buyCattleman()

    lu.assertEvalToTrue(World.player.weapons[cattleman], "no revolver given")
    lu.assertEquals(World.GetPromptLabel("select"), "Customize")
    lu.assertEquals(World.GetTooltip(), "Bought")
end

function TestGunsmith.test_customize_opens_weapon_menu_with_weapon_in_hand()
    openWeaponMenu()

    lu.assertEquals(Mock.player.title(), "CATTLEMAN")
    lu.assertEquals(World.player.held, cattleman)
    -- The folder row isn't flattened into its two menus
    lu.assertEquals(Mock.shopApp.size, 3)
end

function TestGunsmith.test_clean_action_row_cleans_weapon_in_place()
    openWeaponMenu()
    World.Focus(0)
    local label = World.GetPromptLabel("select")

    World.Press("select")
    Mock.ticks(15)

    lu.assertEquals(label, "Clean")
    lu.assertEquals(World.player.cleaned, 77)
    lu.assertEquals(World.GetTooltip(), "Cleaned")
    lu.assertEquals(Mock.player.title(), "CATTLEMAN")
end

function TestGunsmith.test_focusing_part_tries_it_on()
    openWeaponMenu()
    openWeaponRow(1)

    World.Focus(1)
    Mock.ticks(10)

    lu.assertEquals(Mock.player.title(), "PARTS")
    lu.assertTrue(has(long))
    lu.assertFalse(has(short))
end

function TestGunsmith.test_back_takes_tried_part_off()
    openWeaponMenu()
    openWeaponRow(1)
    World.Focus(1)
    Mock.ticks(10)

    Mock.player.back()
    Mock.ticks(10)

    lu.assertFalse(has(long))
end

function TestGunsmith.test_part_not_bought_offers_buy()
    openWeaponMenu()
    openWeaponRow(1)

    World.Focus(1)
    Mock.ticks(10)

    lu.assertEquals(World.GetPromptLabel("select"), "Buy")
end

function TestGunsmith.test_buying_ui_focused_part_keeps_focus_and_part()
    buyLongBarrel()

    lu.assertEquals(Mock.shopApp.focus, 1)
    lu.assertTrue(has(long))
    lu.assertFalse(has(short))
end

function TestGunsmith.test_bought_part_stays_on_after_back()
    buyLongBarrel()

    Mock.player.back()
    Mock.ticks(10)

    lu.assertTrue(has(long))
    lu.assertFalse(has(short))
end

function TestGunsmith.test_none_takes_grip_off()
    openWeaponMenu()
    openWeaponRow(1)
    tabTo("Grip")

    World.Focus(0)
    Mock.ticks(10)

    lu.assertFalse(has(ivory))
    lu.assertEquals(World.GetPromptLabel("select"), "Remove")
end

function TestGunsmith.test_focusing_grip_after_none_puts_it_back()
    openWeaponMenu()
    openWeaponRow(1)
    tabTo("Grip")
    World.Focus(0)
    Mock.ticks(10)

    World.Focus(1)
    Mock.ticks(10)

    lu.assertTrue(has(ivory))
end

function TestGunsmith.test_palette_step_tries_metal_on()
    tryGold()

    lu.assertEquals(Mock.player.title(), "METALS")
    lu.assertTrue(has(gold))
end

function TestGunsmith.test_buy_on_palette_row_keeps_focus_and_metal()
    tryGold()

    -- The game sends Buy on a palette row with the swatch's index
    Mock.post(1, Mock.joaat("ITEM_SELECTED"), 1, Mock.joaat("GENERIC_SHOP_UI_SELECT"))
    Mock.ticks(15)

    lu.assertEquals(Mock.shopApp.focus, 0)
    lu.assertTrue(has(gold))
end

function TestGunsmith.test_bought_metal_stays_on_after_back()
    tryGold()
    Mock.post(1, Mock.joaat("ITEM_SELECTED"), 1, Mock.joaat("GENERIC_SHOP_UI_SELECT"))
    Mock.ticks(15)

    Mock.player.back()
    Mock.ticks(10)

    lu.assertTrue(has(gold))
end

os.exit(lu.LuaUnit.run())
