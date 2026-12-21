-- Integration tests that open every menu base-demos makes, debug mode on: no
-- warnings or errors, an uppercase title, a subtitle and rows, a tooltip (the
-- footer) on every row, a label or a text on every price, short prompts and
-- Title Case labels, with Toggle pressed and Adjust stepped where they show

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Demos = require("support.demos")

-- The prompts whose labels stay short
local PROMPTS <const> = { "select", "option", "toggle", "info", "modify", "adjust", "back" }

-- The scenes demo's menus, which it names "scene_" .. name
local SCENES <const> = {
    "menu",
    "horse_menu",
    "weapon_menu",
    "weapon_tabs",
    "price_list",
    "stat_list",
    "description",
    "description_no_tabs",
    "description_no_price",
    "description_price",
    "image_description",
    "effects",
    "recipes",
    "slider",
    "palette",
    "grid",
    "horse",
    "horse_sell",
    "horse_manage",
    "vehicle",
    "vehicle_manage",
    "weapon",
    "saddle",
    "outfit_infobox",
    "horse_infobox",
}

-- Menus of rows that only lead to other demos: a sale or new mark from inside
-- never shows on them (only the Sale & New demo carries marks up)
local INDEX_MENUS <const> = {
    demos = true,
    layout = true,
    rows = true,
    menus = true,
    lists = true,
    scenes = true,
    panels = true,
    styles = true,
    navigation = true,
    built_lists = true,
    examples = true,
}

-- Debug warnings a menu's controls cause on purpose, as the player can, by menu
-- id pattern: the outfit panel's controls and the scene pages turn the climate
-- on beside the warmth, and a row style's controls turn on marks that share a
-- spot, and a number badge with the image it draws in
local EXPECTED <const> = {
    { "^panel_outfit$", "The warmth and climate never show together" },
    { "^scene_", "The warmth and climate never show together" },
    { "^style_", "draws two keys over each other" },
    { "^style_", "which draw in the same place" },
    { "^scene_", "draws two details over each other" },
}

-- Menus whose items builder fails on purpose, to show what the player sees
local FAILING <const> = { list_states_failing = true }

-- Menus whose canEnter keeps the player out until a row of another menu is
-- toggled: that menu, its tab, the row to toggle and the row that opens them
local GUARDED <const> = { dialogs_back_room = { "steps", "guards", "Key", "Back Room" } }

-- The fewest menus the demos make
local MIN_MENUS <const> = 80

-- Words a Title Case label keeps lowercase, unless they start it
local MINOR = {}
for word in ("a an the and but or nor for so yet at by in of on to as per via with from into"):gmatch("%a+") do
    MINOR[word] = true
end

--- Gets every menu id the demos' files name that the demos have, and the
--- scenes demo's menus.
---@return string[] ids
local function getMenuIds()
    local Mock = Demos.Start(true)
    local ids = {}
    local seen = {}
    for _, path in ipairs(Fixture.GetScriptFiles(Demos.FOLDER, "client")) do
        if path:sub(1, #Demos.FOLDER + 1) == Demos.FOLDER .. "/" then
            local handle = assert(io.open(path))
            local source = handle:read("a")
            handle:close()
            for id in (source .. source:gsub('style%(%s*"([%w_]+)"', 'id = "%1"')):gmatch('id = "([%w_]+)"') do
                if not seen[id] then
                    seen[id] = true
                    if Demos.Call(Mock, "GetMenu", id) then
                        ids[#ids + 1] = id
                    end
                end
            end
        end
    end

    for _, name in ipairs(SCENES) do
        ids[#ids + 1] = "scene_" .. name
    end

    return ids
end

local MENU_IDS <const> = getMenuIds()

-- The running test's mock
local Mock

--- Checks whether the footer (the focused row's tooltip) shows.
---@return boolean
local function isFooterShown()
    return Mock.get("GenericShop.Scene.ItemTooltipVisible") == true
end

--- Gets what is wrong with the price shown, if anything: a price needs a label
--- or a text.
---@return string?
local function getPriceProblem()
    if Mock.get("GenericShop.Scene.price_details.visible") ~= true then return nil end

    local label = Mock.get("GenericShop.Scene.price_details.purchaseLabel")
    local text = Mock.get("GenericShop.Scene.price_details.rightPriceTextVisible")
    if (label == nil or label == "") and text ~= true then return "a price without a label" end
end

--- Fails unless a row's label is Title Case and writes '&' for 'and'.
---@param label string
local function assertTitleCase(label)
    if label:find("_") or label:match("^row %d+$") then return end

    for position, word in label:gmatch("()(%a[%w']*)") do
        lu.assertFalse(word == "and" or word == "And", ("%s: 'and' is '&' in a label"):format(label))
        lu.assertFalse(word:match("^%l") ~= nil and (position == 1 or not MINOR[word]), ("%s: '%s' is not Title Case"):format(label, word))
    end
end

--- Focuses a row and fails unless it shows its footer, short prompts, a
--- labelled price, a Title Case label and no mark carried up; it then presses
--- Toggle and steps Adjust where they show.
---@param id string The menu's id.
---@param row integer The row, from 0.
local function walkRow(id, row)
    Mock.player.focus(row)
    Mock.ticks(3)

    local label = Mock.player.rowLabel(row) or ("row " .. row)
    local where = ("%s, %s"):format(id, label)
    lu.assertTrue(isFooterShown(), where .. ": no footer")
    for _, name in ipairs(PROMPTS) do
        local prompt = Mock.player.prompt(name)
        local words = prompt and select(2, tostring(prompt.label):gsub("%S+", "")) or 0
        lu.assertTrue(words <= 2, ("%s: prompt %s is long"):format(where, prompt and tostring(prompt.label)))
    end

    lu.assertNil(getPriceProblem(), where)
    local shown = Mock.player.row(row) or {}
    lu.assertFalse(INDEX_MENUS[id] == true and (shown.uiItemSale == true or shown.uiItemNew == true), where .. ": a sale or new mark carried up")
    assertTitleCase(label)

    if Mock.player.prompt("toggle") then
        Mock.player.press("toggle")
        Mock.ticks(3)
        lu.assertNil(getPriceProblem(), where .. " after Toggle")
    end

    if Mock.player.prompt("adjust") then
        Mock.player.adjust(1)
        Mock.ticks(3)
    end
end

--- Focuses the row that shows a label; fails when none does.
---@param label string
local function focusLabel(label)
    for index = 0, (Mock.shopApp.size or 0) - 1 do
        if Mock.player.rowLabel(index) == label then
            Mock.player.focus(index)
            Mock.ticks(3)
            return
        end
    end

    lu.fail(("no row shows '%s'"):format(label))
end

--- Enters a guarded menu as the player does: toggles the row that lets them
--- in on another menu's tab, then selects the row that opens it.
---@param menu string The other menu's id.
---@param tab string The tab the rows are on.
---@param toggleLabel string The row that lets the player in.
---@param opensLabel string The row that opens the guarded menu.
local function enterGuarded(menu, tab, toggleLabel, opensLabel)
    Demos.Open(Mock, menu, 3)
    Fixture.CallApi(Mock, "base-demos", "NativeShop", function(api)
        api.GetMenu(menu):Set("tab", tab)
    end)
    Mock.ticks(8)
    focusLabel(toggleLabel)
    Mock.player.press(Mock.player.prompt("toggle") and "toggle" or "select")
    Mock.ticks(3)
    focusLabel(opensLabel)
    Mock.player.press("select")
    Mock.ticks(8)
end

TestDemoMenus = {}

function TestDemoMenus:setUp()
    Mock = Demos.Start(true)
    self.mock = Mock
end

function TestDemoMenus:tearDown()
    -- Closing runs the shop's and the menus' close handlers too
    Demos.Call(Mock, "Close")
    Mock.ticks(3)
    Demos.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
end

function TestDemoMenus.test_dialogs_back_room_stays_shut_without_key()
    Demos.Open(Mock, "dialogs_back_room", 3)

    lu.assertNil(Mock.player.title())
end

function TestDemoMenus.test_demos_make_many_menus()
    lu.assertTrue(#MENU_IDS > MIN_MENUS, ("%d menus"):format(#MENU_IDS))
end

for _, id in ipairs(MENU_IDS) do
    if FAILING[id] then
        TestDemoMenus[("test_%s_goes_back_when_its_builder_fails"):format(id)] = function()
            Demos.Call(Mock, "Open", id)

            Mock.ticks(200)

            local back = Mock.resources["native-shop"].env.NativeShop.Nav.GetCurrentKey()
            lu.assertNotNil(back)
            lu.assertNotEquals(back, "base-demos:" .. id)
            Mock.log = {}
            Mock.errors = {}
        end
    else
        TestDemoMenus[("test_%s_opens_cleanly"):format(id)] = function()
            local guard = GUARDED[id]
            if guard then
                enterGuarded(table.unpack(guard))
            else
                Demos.Open(Mock, id, 3)
            end

            local title = Mock.player.title()
            lu.assertNotNil(title, id .. ": no title")
            lu.assertEquals(title, title:upper())
            lu.assertNotStrContains(title, "_")
            lu.assertNotEquals(Mock.player.subtitle() or "", "", id .. ": no subtitle")
            local box = id:find("infobox")
            if not box then
                lu.assertTrue((Mock.shopApp.size or 0) > 0, id .. ": no rows")
            elseif not id:find("horse") then
                lu.assertTrue(isFooterShown(), id .. ": no footer")
            end

            for row = 0, math.min((Mock.shopApp.size or 0) - 1, 20) do
                walkRow(id, row)
            end

            for _, expected in ipairs(EXPECTED) do
                if id:find(expected[1]) then
                    Fixture.TakeLogLines(Mock, expected[2])
                end
            end
        end
    end
end

os.exit(lu.LuaUnit.run())
