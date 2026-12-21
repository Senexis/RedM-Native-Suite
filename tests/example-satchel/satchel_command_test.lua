-- Integration tests for example-satchel, run against the mock with
-- native-satchel: what its prompts do to its items (eating, cooking, discarding,
-- the coin, the stash's Take and Store, which bring an item's folder along,
-- Favorite and the Favorites tab) and the /satchel_example command

local lu = require("luaunit")
local Fixture = require("support.fixture")
local SatchelMenu = require("support.satchel")

local GRID <const> = SatchelMenu.GRID
local TABS <const> = SatchelMenu.TABS
local LIST <const> = SatchelMenu.LIST

TestSatchelExample = {}

function TestSatchelExample:setUp()
    self.mock = Fixture.NewMock()
    self.game = require("mocks.satchel").Install(self.mock)
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-satchel")
    Fixture.StartResource(self.mock, "resources/[examples]/example-satchel")
    self.mock.ticks(2)

    self.categories = {}
    Fixture.CallApi(self.mock, "example-satchel", "NativeSatchel", function(api)
        return api.AddEventHandler("category", function(event)
            self.categories[#self.categories + 1] = event
        end)
    end)
end

function TestSatchelExample:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Opens the satchel as the example, on a tab.
---@param tab string The tab's id.
function TestSatchelExample:OpenOn(tab)
    SatchelMenu.Open(self.mock, self.game, "example-satchel")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, tab, self.categories), tab)
end

--- Finds the grid row of an item by its item database name.
---@param item string
---@return integer? index
function TestSatchelExample:FindItem(item)
    return SatchelMenu.FindItemRow(self.mock, self.game, GRID, item)
end

--- Focuses an item's grid row and uses a prompt on it.
---@param index integer The row's 0-based index.
---@param prompt string The prompt's hash name.
function TestSatchelExample:Use(index, prompt)
    SatchelMenu.Focus(self.mock, self.game, GRID, index)
    SatchelMenu.Select(self.mock, self.game, GRID, index, prompt)
end

--- Runs /satchel_example with arguments, then lets the satchel open.
---@param ... string Its arguments.
function TestSatchelExample:RunCommand(...)
    Fixture.RunCommand(self.mock, "satchel_example", { ... }, 10)
    self.game.Stream()
    self.mock.ticks(3)
end

function TestSatchelExample:test_eating_takes_one()
    self:OpenOn("provisions")
    local bread = self:FindItem("CONSUMABLE_BREAD_CHUNK")

    self:Use(bread, "USABLE_ITEM")

    lu.assertEquals(SatchelMenu.ReadRow(self.mock, GRID, bread, "count"), 2)
end

function TestSatchelExample:test_cooking_takes_one_and_gives_cooked_meat()
    self:OpenOn("provisions")

    self:Use(self:FindItem("PROVISION_PRIME_BEEF"), "BREAKABLE_ITEM")

    lu.assertEquals(SatchelMenu.ReadRow(self.mock, GRID, self:FindItem("PROVISION_PRIME_BEEF"), "count"), 1)
    lu.assertEquals(SatchelMenu.ReadRow(self.mock, GRID, self:FindItem("CONSUMABLE_BIG_GAME_MEAT_COOKED"), "count"), 2)
end

function TestSatchelExample:test_discarding_all_takes_item_out_of_grid()
    self:OpenOn("provisions")

    self:Use(self:FindItem("CONSUMABLE_PEACH"), "DISCARD_ALL")

    lu.assertNil(self:FindItem("CONSUMABLE_PEACH"))
end

function TestSatchelExample:test_coin_tip_says_how_it_landed()
    self:OpenOn("example_quest")
    local coin = SatchelMenu.FindRow(self.mock, self.game, GRID, "ItemTexture", self.mock.joaat("provision_coin_set"))

    self:Use(coin, "USABLE_ITEM")
    self.mock.ticks(4)

    local tip = SatchelMenu.Read(self.mock, "Selected.Tip")
    lu.assertTrue(tip == "Heads" or tip == "Tails", tostring(tip))
end

--- Focuses every item row of the grid and gives back the ones whose tip (the
--- footer) is empty. Folder tiles and empty or locked slots take no tip.
---@return string[] empty The rows' uiItemIDs.
---@return integer focused
function TestSatchelExample:FindEmptyTips()
    local empty = {}
    local focused = 0
    for index = 0, (SatchelMenu.GetSize(self.game, GRID) or 0) - 1 do
        local id = tostring(SatchelMenu.ReadRow(self.mock, GRID, index, "uiItemID") or "")
        local item = id ~= "" and not id:find("^folder:") and not id:find("^empty:") and not id:find("^locked:")
        if item then
            focused = focused + 1
            SatchelMenu.Focus(self.mock, self.game, GRID, index)
            if (SatchelMenu.Read(self.mock, "Selected.Tip") or "") == "" then
                empty[#empty + 1] = id
            end
        end
    end

    return empty, focused
end

function TestSatchelExample:test_every_item_of_own_tab_shows_tip()
    self:OpenOn("example_quest")

    local empty, focused = self:FindEmptyTips()

    lu.assertTrue(focused > 0)
    lu.assertEquals(empty, {})
end

function TestSatchelExample:test_every_stash_item_shows_tip()
    self:RunCommand("stash")

    local empty, focused = self:FindEmptyTips()

    lu.assertTrue(focused > 0)
    lu.assertEquals(empty, {})
end

function TestSatchelExample:test_stash_opens_on_stash_tab_after_player_tabs()
    self:RunCommand("stash")

    local count = SatchelMenu.Read(self.mock, "Selected.CategoryCount")
    lu.assertTrue(count > 1)
    lu.assertEquals(SatchelMenu.GetSize(self.game, TABS), count)
    lu.assertEquals(SatchelMenu.Read(self.mock, "Selected.CategoryIndex"), count - 1)
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Category"), "Stash")
end

function TestSatchelExample:test_stash_tab_shows_stash_items_only()
    self:RunCommand("stash")

    lu.assertNotNil(self:FindItem("CONSUMABLE_TENN_WHISKEY"))
    lu.assertNil(self:FindItem("CONSUMABLE_PEACH"))
end

function TestSatchelExample:test_horse_opens_on_horse_tab()
    self:RunCommand("horse")

    lu.assertEquals(SatchelMenu.Read(self.mock, "Selected.CategoryIndex"), SatchelMenu.Read(self.mock, "Selected.CategoryCount") - 1)
end

function TestSatchelExample:test_shop_opens_sell_screen()
    self:RunCommand("shop")

    lu.assertEquals(self.mock.GetApp("satchel").entry, self.mock.u32(self.mock.joaat("shop")))
end

function TestSatchelExample:test_shop_shows_bread_total_value()
    self:RunCommand("shop")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_BREAD_CHUNK"))

    lu.assertNotEquals(SatchelMenu.Read(self.mock, "Selected.Price") or "", "")
    lu.assertNotEquals(SatchelMenu.Read(self.mock, "Selected.Value") or "", "")
end

function TestSatchelExample:test_shop_recent_tab_shows_tip_on_every_tile()
    self:RunCommand("shop")

    local empty = {}
    for index = 0, (SatchelMenu.GetSize(self.game, GRID) or 0) - 1 do
        local id = tostring(SatchelMenu.ReadRow(self.mock, GRID, index, "uiItemID") or "")
        if id ~= "" and not id:find("^empty:") and not id:find("^locked:") then
            SatchelMenu.Focus(self.mock, self.game, GRID, index)
            if (SatchelMenu.Read(self.mock, "Selected.Tip") or "") == "" then
                empty[#empty + 1] = id
            end
        end
    end

    lu.assertEquals(empty, {})
end

function TestSatchelExample:test_reset_gives_every_item_again()
    self:OpenOn("provisions")
    self:Use(self:FindItem("CONSUMABLE_PEACH"), "DISCARD_ALL")

    Fixture.RunCommand(self.mock, "satchel_example", { "reset" }, 4)

    lu.assertNotNil(self:FindItem("CONSUMABLE_PEACH"))
end

-- The controls of the satchel's extra prompt slots
local SLOT_CONTROLS <const> = {
    extra1 = "INPUT_GAME_MENU_TAB_LEFT_SECONDARY",
    extra2 = "INPUT_GAME_MENU_TAB_RIGHT_SECONDARY",
}

--- Gets the extra prompt on screen whose text is one of some texts.
---@param texts table<string, boolean>
---@return table? prompt { control, text, mode, enabled, visible, completed }
function TestSatchelExample:GetPromptByText(texts)
    for _, prompt in ipairs(self.mock.prompts) do
        if not prompt.deleted and prompt.mode and texts[self.mock.varText[prompt.text]] then
            return prompt
        end
    end

    return nil
end

--- Gets the extra prompt on screen in a slot.
---@param slot string "extra1" or "extra2".
---@return table? prompt
function TestSatchelExample:GetPromptIn(slot)
    local control = self.mock.u32(self.mock.joaat(SLOT_CONTROLS[slot]))
    for _, prompt in ipairs(self.mock.prompts) do
        if not prompt.deleted and prompt.mode and prompt.control == control then return prompt end
    end

    return nil
end

--- Gets the extra prompt on screen, as the stash's Take or Store.
---@return table? prompt
function TestSatchelExample:GetMovePrompt()
    return self:GetPromptByText({ Take = true, Store = true })
end

--- Gets the extra prompt on screen, as Favorite or Unfavorite.
---@return table? prompt
function TestSatchelExample:GetFavoritePrompt()
    return self:GetPromptByText({ Favorite = true, Unfavorite = true })
end

--- Completes an extra prompt for two frames, then lets it go.
---@param prompt table
function TestSatchelExample:Press(prompt)
    prompt.completed = true
    self.mock.ticks(2)
    prompt.completed = false
    self.mock.ticks(4)
end

--- Focuses an item of the open tab and presses its Take or Store.
---@param item string The item's database name.
function TestSatchelExample:Move(item)
    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem(item))
    local prompt = self:GetMovePrompt()
    lu.assertNotNil(prompt, item)
    self:Press(prompt)
end

--- Reads the count of an item's grid row on the open tab.
---@param item string The item's database name.
---@return integer? count
function TestSatchelExample:ReadCount(item)
    local index = self:FindItem(item)
    return index and SatchelMenu.ReadRow(self.mock, GRID, index, "count")
end

--- Adds items to an inventory as the example.
---@param inventory string
---@param list table[] The items.
function TestSatchelExample:AddItems(inventory, list)
    Fixture.CallApi(self.mock, "example-satchel", "NativeSatchel", function(api)
        for _, item in ipairs(list) do
            api.AddItem(item, inventory)
        end
    end)
    self.mock.ticks(4)
end

--- Counts the help notices posted.
---@return integer count
function TestSatchelExample:CountNotices()
    local count = 0
    for _, call in ipairs(self.mock.natives or {}) do
        if call.hash == 0x049D5C615BD38BAD then -- _UI_FEED_POST_HELP_TEXT
            count = count + 1
        end
    end

    return count
end

function TestSatchelExample:test_stash_item_shows_take()
    self:RunCommand("stash")

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_TENN_WHISKEY"))

    lu.assertEquals(self.mock.varText[self:GetMovePrompt().text], "Take")
end

function TestSatchelExample:test_stash_take_is_on_z()
    self:RunCommand("stash")

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_TENN_WHISKEY"))

    lu.assertEquals(self:GetMovePrompt().control, self.mock.u32(self.mock.joaat("INPUT_GAME_MENU_TAB_LEFT_SECONDARY")))
end

function TestSatchelExample:test_stash_command_puts_take_in_given_slot()
    self:RunCommand("stash", "extra2")

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_TENN_WHISKEY"))

    lu.assertEquals(self:GetMovePrompt().control, self.mock.u32(self.mock.joaat("INPUT_GAME_MENU_TAB_RIGHT_SECONDARY")))
end

function TestSatchelExample:test_take_in_other_slot_moves_one()
    self:RunCommand("stash", "extra2")

    self:Move("CONSUMABLE_TENN_WHISKEY")

    lu.assertEquals(self:ReadCount("CONSUMABLE_TENN_WHISKEY"), 1)
end

function TestSatchelExample:test_stash_command_ignores_unknown_slot()
    self:RunCommand("stash", "INPUT_GAME_MENU_OPTION")

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_TENN_WHISKEY"))

    lu.assertEquals(self:GetMovePrompt().control, self.mock.u32(self.mock.joaat("INPUT_GAME_MENU_TAB_LEFT_SECONDARY")))
end

function TestSatchelExample:test_take_moves_one_into_the_satchel()
    self:RunCommand("stash")

    self:Move("CONSUMABLE_TENN_WHISKEY")

    lu.assertEquals(self:ReadCount("CONSUMABLE_TENN_WHISKEY"), 1)
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "recent", self.categories))
    lu.assertEquals(self:ReadCount("CONSUMABLE_TENN_WHISKEY"), 2)
end

function TestSatchelExample:test_take_of_last_one_empties_its_slot()
    self:RunCommand("stash")

    self:Move("PROVISION_RABBIT_PELT_PRISTINE")

    lu.assertNil(self:FindItem("PROVISION_RABBIT_PELT_PRISTINE"))
end

function TestSatchelExample:test_store_moves_one_into_a_new_stash_slot()
    self:RunCommand("stash")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))

    self:Move("CONSUMABLE_PEACH")

    lu.assertEquals(self:ReadCount("CONSUMABLE_PEACH"), 1)
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_stash", self.categories))
    lu.assertEquals(self:ReadCount("CONSUMABLE_PEACH"), 1)
end

function TestSatchelExample:test_player_item_shows_store()
    self:RunCommand("stash")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))

    lu.assertEquals(self.mock.varText[self:GetMovePrompt().text], "Store")
end

function TestSatchelExample:test_satchel_without_stash_shows_no_store()
    self:OpenOn("provisions")

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))

    lu.assertNil(self:GetMovePrompt())
end

function TestSatchelExample:test_store_into_full_stash_is_refused()
    local extra = {}
    for index = 1, 7 do
        extra[index] = { id = "filler" .. index, count = 1, label = "Filler" }
    end
    self:AddItems("stash", extra)
    self:RunCommand("stash")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))
    local notices = self:CountNotices()

    self:Move("CONSUMABLE_PEACH")

    lu.assertEquals(self:ReadCount("CONSUMABLE_PEACH"), 2)
    lu.assertEquals(self:CountNotices(), notices + 1)
end

function TestSatchelExample:test_store_into_full_stash_adds_to_an_item_it_holds()
    local extra = {}
    for index = 1, 7 do
        extra[index] = { id = "filler" .. index, count = 1, label = "Filler" }
    end
    self:AddItems("stash", extra)
    self:RunCommand("stash")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))

    self:Move("CONSUMABLE_BREAD_CHUNK")

    lu.assertEquals(self:ReadCount("CONSUMABLE_BREAD_CHUNK"), 2)
end

function TestSatchelExample:test_take_past_carry_limit_is_refused()
    self:AddItems("stash", {
        { id = "tonic", count = 1, itemDatabase = "CONSUMABLE_SPECIAL_TONIC_CRAFTED" },
    })
    self:RunCommand("stash")
    local notices = self:CountNotices()

    self:Move("CONSUMABLE_SPECIAL_TONIC_CRAFTED")

    lu.assertEquals(self:ReadCount("CONSUMABLE_SPECIAL_TONIC_CRAFTED"), 1)
    lu.assertEquals(self:CountNotices(), notices + 1)
end

--- Opens a folder tile of the open tab, which fills the list.
---@param folder string The folder's id.
function TestSatchelExample:OpenFolder(folder)
    local tile = SatchelMenu.FindFolderRow(self.mock, self.game, folder)
    lu.assertNotNil(tile, folder)
    SatchelMenu.Focus(self.mock, self.game, GRID, tile)
    SatchelMenu.Select(self.mock, self.game, GRID, tile, "FOLDER_ITEM")
end

--- Focuses the row of an open folder's list whose label is a text.
---@param label string
function TestSatchelExample:FocusListRow(label)
    for index = 0, (SatchelMenu.GetSize(self.game, LIST) or 0) - 1 do
        if self.mock.text(SatchelMenu.ReadRow(self.mock, LIST, index, "label")) == label then
            SatchelMenu.Focus(self.mock, self.game, LIST, index)
            return
        end
    end

    lu.fail("No list row " .. label)
end

--- Counts the grid's item rows and folder tiles, leaving out empty and locked
--- slots.
---@return integer items
---@return integer folders
function TestSatchelExample:CountGrid()
    local items = 0
    local folders = 0
    for _, id in ipairs(SatchelMenu.GetGridIds(self.mock, self.game)) do
        id = tostring(id)
        if id:find("^folder:") then
            folders = folders + 1
        elseif id ~= "" and not id:find("^empty:") and not id:find("^locked:") then
            items = items + 1
        end
    end

    return items, folders
end

--- Opens the satchel with /satchel_example on Provisions and favorites the peach.
function TestSatchelExample:FavoritePeach()
    self:RunCommand()
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))
    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))
    self:Press(self:GetFavoritePrompt())
end

function TestSatchelExample:test_favorites_tab_is_second_with_fire_icon()
    self:RunCommand()

    lu.assertEquals(SatchelMenu.ReadRow(self.mock, TABS, 1, "IconTexture"), self.mock.joaat("satchel_nav_fire"))
end

function TestSatchelExample:test_stash_tab_has_loot_icon()
    self:RunCommand("stash")

    local last = SatchelMenu.GetSize(self.game, TABS) - 1
    lu.assertEquals(SatchelMenu.ReadRow(self.mock, TABS, last, "IconTexture"), self.mock.joaat("satchel_nav_loot"))
end

function TestSatchelExample:test_stash_empty_slot_shows_stash_description()
    self:RunCommand("stash")
    local slot = nil
    for index, id in ipairs(SatchelMenu.GetGridIds(self.mock, self.game)) do
        if not slot and tostring(id):find("^empty:") then
            slot = index - 1
        end
    end
    lu.assertNotNil(slot)

    SatchelMenu.Focus(self.mock, self.game, GRID, slot)

    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), "Holds what you leave behind.")
end

function TestSatchelExample:test_stash_locked_slot_shows_locked_text()
    self:RunCommand("stash")
    local slot = nil
    for index, id in ipairs(SatchelMenu.GetGridIds(self.mock, self.game)) do
        if not slot and tostring(id):find("^locked:") then
            slot = index - 1
        end
    end
    lu.assertNotNil(slot)

    SatchelMenu.Focus(self.mock, self.game, GRID, slot)

    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), "Buy more stash space to use this slot.")
end

function TestSatchelExample:test_favorites_tab_starts_empty_with_its_text()
    self:RunCommand()

    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_favorites", self.categories))

    lu.assertEquals(SatchelMenu.GetGridIds(self.mock, self.game), {})
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), "Mark items as favorites to find them here.")
end

function TestSatchelExample:test_plain_open_shows_favorite_on_x()
    self:RunCommand()
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))

    local prompt = self:GetPromptIn("extra2")
    lu.assertNotNil(prompt)
    lu.assertEquals(self.mock.varText[prompt.text], "Favorite")
    lu.assertNil(self:GetPromptIn("extra1"))
end

function TestSatchelExample:test_favorite_is_hold_and_store_a_press()
    self:RunCommand("stash")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))

    lu.assertEquals(self:GetFavoritePrompt().mode, "hold")
    lu.assertEquals(self:GetMovePrompt().mode, "press")
end

function TestSatchelExample:test_favorite_hold_does_nothing_until_it_completes()
    self:RunCommand()
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))
    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))
    local prompt = self:GetFavoritePrompt()

    prompt.progress = 0.5
    self.mock.ticks(4)

    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra2").text], "Favorite")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_favorites", self.categories))
    lu.assertEquals(SatchelMenu.GetGridIds(self.mock, self.game), {})
end

function TestSatchelExample:test_favorite_switches_label_to_unfavorite()
    self:FavoritePeach()

    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra2").text], "Unfavorite")
end

function TestSatchelExample:test_favorite_puts_item_in_favorites_tab_with_live_count()
    self:FavoritePeach()
    self:Use(self:FindItem("CONSUMABLE_PEACH"), "USABLE_ITEM")

    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_favorites", self.categories))

    lu.assertEquals(#SatchelMenu.GetGridIds(self.mock, self.game), 1)
    lu.assertEquals(self:ReadCount("CONSUMABLE_PEACH"), 1)
end

function TestSatchelExample:test_favorite_item_stays_in_its_own_tab()
    self:FavoritePeach()

    lu.assertNotNil(self:FindItem("CONSUMABLE_PEACH"))
end

function TestSatchelExample:test_favorite_folder_item_shows_on_its_own()
    self:RunCommand()
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_quest", self.categories))
    self:OpenFolder("example_keys")
    self:FocusListRow("Cabin Key")
    self:Press(self:GetFavoritePrompt())

    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_favorites", self.categories))

    lu.assertEquals({ self:CountGrid() }, { 1, 0 })
    -- The key has no picture of its own: its tile shows the Keys folder's
    lu.assertEquals(SatchelMenu.ReadRow(self.mock, GRID, 0, "ItemTexture"), self.mock.joaat("folder_kit_keychain"))
end

function TestSatchelExample:test_favorite_in_folder_is_on_z()
    self:RunCommand()
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_quest", self.categories))
    self:OpenFolder("example_keys")

    self:FocusListRow("Cabin Key")

    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra1").text], "Favorite")
    lu.assertNil(self:GetPromptIn("extra2"))
end

function TestSatchelExample:test_stash_folder_item_shows_store_only()
    self:RunCommand("stash")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_quest", self.categories))
    self:OpenFolder("example_keys")

    self:FocusListRow("Cabin Key")

    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra1").text], "Store")
    lu.assertNil(self:GetFavoritePrompt())
end

function TestSatchelExample:test_stash_extra2_folder_item_shows_favorite_only()
    self:RunCommand("stash", "extra2")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_quest", self.categories))
    self:OpenFolder("example_keys")

    self:FocusListRow("Cabin Key")

    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra1").text], "Favorite")
    lu.assertNil(self:GetMovePrompt())
end

function TestSatchelExample:test_unfavorite_in_favorites_tab_takes_item_out()
    self:FavoritePeach()
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_quest", self.categories))
    SatchelMenu.Focus(self.mock, self.game, GRID, SatchelMenu.FindRow(self.mock, self.game, GRID, "ItemTexture", self.mock.joaat("consumable_lock_breaker")))
    self:Press(self:GetFavoritePrompt())
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_favorites", self.categories))
    lu.assertEquals(#SatchelMenu.GetGridIds(self.mock, self.game), 2)

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))
    self:Press(self:GetFavoritePrompt())

    lu.assertNil(self:FindItem("CONSUMABLE_PEACH"))
    lu.assertEquals(#SatchelMenu.GetGridIds(self.mock, self.game), 1)
    -- The focus stays at its place, on the lockpick that moved up into it
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Name"), "Lockpick")
    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra2").text], "Unfavorite")
end

function TestSatchelExample:test_unfavorite_of_last_item_shows_empty_text()
    self:FavoritePeach()
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_favorites", self.categories))

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))
    self:Press(self:GetFavoritePrompt())

    lu.assertEquals(SatchelMenu.GetGridIds(self.mock, self.game), {})
    lu.assertEquals(SatchelMenu.ReadText(self.mock, "Selected.Description"), "Mark items as favorites to find them here.")
    lu.assertNil(self:GetFavoritePrompt())
end

function TestSatchelExample:test_stash_puts_favorite_in_slot_take_leaves_free()
    self:RunCommand("stash")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))

    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra1").text], "Store")
    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra2").text], "Favorite")
end

function TestSatchelExample:test_stash_extra2_moves_favorite_to_extra1()
    self:RunCommand("stash", "extra2")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))
    self:Press(self:GetPromptIn("extra1"))

    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra2").text], "Store")
    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra1").text], "Unfavorite")
    lu.assertEquals(self:ReadCount("CONSUMABLE_PEACH"), 2)
end

--- Opens /satchel_example foldertest on Recent and focuses the Keys folder's tile.
function TestSatchelExample:FocusTestFolder()
    self:RunCommand("foldertest")
    SatchelMenu.Focus(self.mock, self.game, GRID, SatchelMenu.FindFolderRow(self.mock, self.game, "example_keys"))
end

function TestSatchelExample:test_foldertest_puts_test_prompts_on_keys_tile()
    self:FocusTestFolder()

    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra1").text], "Test Z")
    lu.assertEquals(self.mock.varText[self:GetPromptIn("extra2").text], "Test X")
    lu.assertEquals(self:GetPromptIn("extra2").mode, "press")
end

function TestSatchelExample:test_foldertest_press_posts_notice()
    self:FocusTestFolder()
    local notices = self:CountNotices()

    self:Press(self:GetPromptIn("extra2"))

    lu.assertEquals(self:CountNotices(), notices + 1)
end

function TestSatchelExample:test_other_opens_take_test_prompts_off()
    self:FocusTestFolder()
    SatchelMenu.CloseByPlayer(self.mock, self.game)

    self:RunCommand()
    SatchelMenu.Focus(self.mock, self.game, GRID, SatchelMenu.FindFolderRow(self.mock, self.game, "example_keys"))

    lu.assertNil(self:GetPromptIn("extra1"))
    lu.assertNil(self:GetPromptIn("extra2"))
end

function TestSatchelExample:test_stash_items_show_no_favorite()
    self:RunCommand("stash")

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_TENN_WHISKEY"))

    lu.assertNil(self:GetFavoritePrompt())
end

function TestSatchelExample:test_shop_shows_no_favorite()
    self:RunCommand("shop")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "provisions", self.categories))

    SatchelMenu.Focus(self.mock, self.game, GRID, self:FindItem("CONSUMABLE_PEACH"))

    lu.assertNil(self:GetFavoritePrompt())
end

function TestSatchelExample:test_favorites_last_the_session_across_opens()
    self:FavoritePeach()
    SatchelMenu.CloseByPlayer(self.mock, self.game)

    self:RunCommand("stash", "extra2")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_favorites", self.categories))

    lu.assertNotNil(self:FindItem("CONSUMABLE_PEACH"))
end

--- Opens the stash on the Quest tab and stores the cabin key from the Keys folder.
function TestSatchelExample:StoreCabinKey()
    self:RunCommand("stash")
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_quest", self.categories))
    self:OpenFolder("example_keys")
    self:FocusListRow("Cabin Key")
    self:Press(self:GetMovePrompt())
end

function TestSatchelExample:test_storing_folder_item_brings_its_folder_into_stash()
    self:StoreCabinKey()

    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_stash", self.categories))

    -- The stash's 3 items, and the Keys folder in place of a loose key
    lu.assertEquals({ self:CountGrid() }, { 3, 1 })
    self:OpenFolder("example_keys")
    lu.assertEquals(SatchelMenu.GetSize(self.game, LIST), 1)
    self:FocusListRow("Cabin Key")
end

function TestSatchelExample:test_taking_folder_item_back_puts_it_in_players_folder()
    self:StoreCabinKey()
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_stash", self.categories))
    self:OpenFolder("example_keys")
    self:FocusListRow("Cabin Key")

    self:Press(self:GetMovePrompt())

    lu.assertEquals({ self:CountGrid() }, { 3, 0 })
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_quest", self.categories))
    self:OpenFolder("example_keys")
    lu.assertEquals(SatchelMenu.GetSize(self.game, LIST), 2)
end

function TestSatchelExample:test_taking_last_folder_item_leaves_folder_page()
    self:StoreCabinKey()
    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_stash", self.categories))
    self:OpenFolder("example_keys")
    self:FocusListRow("Cabin Key")

    self:Press(self:GetMovePrompt())

    local back = 0
    for _, transition in ipairs(self.mock.GetApp("satchel").transitions) do
        if transition == self.mock.u32(self.mock.joaat("check_folder_empty_flag")) then
            back = back + 1
        end
    end
    lu.assertEquals(back, 1)
    lu.assertTrue(SatchelMenu.Read(self.mock, "FolderEmpty"))
    lu.assertNotEquals(SatchelMenu.Read(self.mock, "Selected.Name"), 0)
end

function TestSatchelExample:test_folder_in_full_stash_takes_another_of_its_items()
    local extra = {}
    for index = 1, 6 do
        extra[index] = { id = "filler" .. index, count = 1, label = "Filler" }
    end
    self:AddItems("stash", extra)
    self:StoreCabinKey()
    self:FocusListRow("Cellar Key")

    self:Press(self:GetMovePrompt())

    lu.assertNotNil(SatchelMenu.GoToTabById(self.mock, "example_stash", self.categories))
    self:OpenFolder("example_keys")
    lu.assertEquals(SatchelMenu.GetSize(self.game, LIST), 2)
end

os.exit(lu.LuaUnit.run())
