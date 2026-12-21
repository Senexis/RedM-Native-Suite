-- Integration tests for native-shop's palette rows, run against the mock: the
-- palette scene's swatch strip, a palette row on another scene with locked
-- swatches and swatch prompts, and swatches generated when the menu opens

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestPaletteScene = {}

function TestPaletteScene:setUp()
    self.mock = Shop.Start()
    self.log = {}
    local swatches = {
        { "swatches", "red", name = "Red" },
        { "swatches", "blue", name = "Blue" },
        { "swatches", "gold", name = "Gold" },
    }
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "pal",
            title = "Colours",
            scene = "palette",
            items = {
                {
                    id = "a",
                    label = "Saddle",
                    palette = { value = 2, swatches = swatches },
                    onChange = function(event)
                        self.log.palette = { value = event.value, option = event.option }
                    end,
                },
                { id = "b", label = "Stirrups", palette = { value = 1, swatches = swatches } },
                { id = "c", label = "Plain" },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestPaletteScene:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Gets the name of the swatch the strip shows.
---@return string?
function TestPaletteScene:GetSwatchName()
    return self.mock.text(self.mock.get("GenericShop.ItemPaletteItemName"))
end

function TestPaletteScene:test_strip_shows_on_a_palette_row()
    lu.assertTrue(self.mock.get("GenericShop.uiPaletteVisible"))
end

function TestPaletteScene:test_strip_has_every_swatch()
    lu.assertEquals(#self.mock.get("GenericShop.ItemPaletteList").items, 3)
end

function TestPaletteScene:test_strip_starts_at_the_rows_value()
    lu.assertEquals(self.mock.get("GenericShop.currentPaletteIndex"), 1)
    lu.assertEquals(self:GetSwatchName(), "Blue")
end

function TestPaletteScene:test_Adjust_shows_for_the_palette()
    lu.assertEquals(self.mock.player.prompt("adjust").label, "Adjust")
end

function TestPaletteScene:test_writes_are_counted()
    lu.assertNotNil(self.mock.writes)
end

function TestPaletteScene:test_stepping_moves_the_strip()
    self.mock.player.palette(1)
    Shop.Settle(self.mock)

    lu.assertEquals(self.mock.get("GenericShop.currentPaletteIndex"), 2)
    lu.assertEquals(self:GetSwatchName(), "Gold")
end

function TestPaletteScene:test_stepping_runs_onChange_with_value_and_option()
    self.mock.player.palette(1)
    Shop.Settle(self.mock)

    lu.assertEquals(self.log.palette, { value = 3, option = "Gold" })
end

function TestPaletteScene:test_clicking_a_swatch_picks_it()
    self.mock.player.click(0)
    Shop.Settle(self.mock)

    lu.assertEquals(self.mock.get("GenericShop.currentPaletteIndex"), 0)
end

function TestPaletteScene:test_first_swatch_turns_the_left_arrow_off()
    self.mock.player.click(0)
    Shop.Settle(self.mock)

    lu.assertFalse(self.mock.get("GenericShop.Scene.SliderLeftArrowEnabled"))
end

function TestPaletteScene:test_next_row_shows_its_own_value()
    self.mock.player.down()
    Shop.Settle(self.mock)

    lu.assertEquals(self.mock.get("GenericShop.currentPaletteIndex"), 0)
end

function TestPaletteScene:test_strip_hides_on_a_plain_row()
    self.mock.player.focus(2)
    Shop.Settle(self.mock)

    lu.assertFalse(self.mock.get("GenericShop.uiPaletteVisible"))
end

TestPaletteRowOffScene = {}

-- The palette row's 0-based index, after a plain row
local PALETTE_ROW <const> = 1

function TestPaletteRowOffScene:setUp()
    self.mock = Shop.Start()
    self.log = {}
    local swatches = {
        { "swatches", "red", name = "Red" },
        { "swatches", "blue", name = "Blue", locked = true },
        { "swatches", "gold", name = "Gold", prompts = { select = "Buy gold" } },
    }
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "fix",
            title = "Fixes",
            scene = "description",
            items = {
                { id = "plain", label = "Plain" },
                {
                    id = "pal",
                    label = "Palette",
                    palette = { value = 1, swatches = swatches },
                    onChange = function(event)
                        self.log.change = event.value
                    end,
                    onSelect = function(event)
                        self.log.select = event.value
                    end,
                },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
    self.mock.player.down()
    Shop.Settle(self.mock)
end

function TestPaletteRowOffScene:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Steps the palette row as the player.
---@param delta integer
function TestPaletteRowOffScene:Adjust(delta)
    self.mock.player.adjust(delta)
    Shop.Settle(self.mock)
end

--- Selects the palette row as the player.
function TestPaletteRowOffScene:Select()
    self.mock.player.press("select")
    Shop.Settle(self.mock)
end

--- Checks whether the row's icon is a swatch's texture.
---@param name string
---@return boolean
function TestPaletteRowOffScene:IconIs(name)
    return Shop.IsHash(self.mock, self.mock.player.row(PALETTE_ROW).iconTexture, name)
end

function TestPaletteRowOffScene:test_Adjust_shows_for_the_palette()
    lu.assertEquals(self.mock.player.prompt("adjust").label, "Adjust")
end

function TestPaletteRowOffScene:test_row_icon_is_the_current_swatch()
    lu.assertTrue(self:IconIs("red"))
end

function TestPaletteRowOffScene:test_adjust_steps_the_palette()
    self:Adjust(1)

    lu.assertEquals(self.log.change, 2)
end

function TestPaletteRowOffScene:test_row_icon_follows_the_swatch()
    self:Adjust(1)

    lu.assertTrue(self:IconIs("blue"))
end

function TestPaletteRowOffScene:test_locked_swatch_greys_Select()
    self:Adjust(1)

    lu.assertFalse(self.mock.player.prompt("select").enabled)
end

function TestPaletteRowOffScene:test_locked_swatch_does_not_run_onSelect()
    self:Adjust(1)

    self:Select()

    lu.assertNil(self.log.select)
end

function TestPaletteRowOffScene:test_swatch_prompts_show()
    self:Adjust(1)
    self:Adjust(1)

    lu.assertEquals(self.mock.player.prompt("select").label, "Buy gold")
    lu.assertTrue(self.mock.player.prompt("select").enabled)
end

function TestPaletteRowOffScene:test_onSelect_gets_the_swatch()
    self:Adjust(1)
    self:Adjust(1)

    self:Select()

    lu.assertEquals(self.log.select, 3)
end

function TestPaletteRowOffScene:test_palettes_own_select_runs_Select_on_the_row()
    self:Adjust(1)
    self:Adjust(1)

    self.mock.player.paletteSelect(7)
    Shop.Settle(self.mock)

    lu.assertEquals(self.log.select, 3)
end

TestGeneratedSwatches = {}

function TestGeneratedSwatches:setUp()
    self.mock = Shop.Start()
    self.mock.swatches = {}
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "gen",
            title = "Generated",
            scene = "palette",
            swatches = "open",
            items = {
                {
                    id = "a",
                    label = "A",
                    palette = {
                        swatches = {
                            { generate = "ITEM_A", name = "A1" },
                            {
                                generate = "ITEM_B",
                                ped = "horse",
                                name = "A2",
                                equipped = true,
                                enabled = false,
                            },
                        },
                    },
                },
                {
                    id = "b",
                    label = "B",
                    palette = { swatches = { { generate = "ITEM_C", name = "B1" } } },
                },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestGeneratedSwatches:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Reads a field of a swatch of the strip.
---@param index integer 1-based.
---@param field string
---@return any
function TestGeneratedSwatches:GetEntry(index, field)
    return self.mock.get(("GenericShop.ItemPaletteEntries.paletteEntry_%d.%s"):format(index, field))
end

function TestGeneratedSwatches:test_first_swatch_is_generated_in_slot_0()
    lu.assertEquals(self.mock.swatches[0].hash, self.mock.joaat("ITEM_A"))
end

function TestGeneratedSwatches:test_horse_swatch_uses_the_horse_ped_type()
    lu.assertEquals(self.mock.swatches[1].ped, 3)
end

function TestGeneratedSwatches:test_other_rows_swatches_are_made_at_open()
    lu.assertEquals(self.mock.swatches[2].hash, self.mock.joaat("ITEM_C"))
end

function TestGeneratedSwatches:test_strip_uses_the_slots_texture()
    lu.assertTrue(Shop.IsHash(self.mock, self:GetEntry(1, "texture"), "slot00"))
end

function TestGeneratedSwatches:test_equipped_swatch_is_marked()
    lu.assertTrue(self:GetEntry(2, "equipped"))
end

function TestGeneratedSwatches:test_disabled_swatch_greys()
    lu.assertFalse(self:GetEntry(2, "itemEnabled"))
end

function TestGeneratedSwatches:test_swatches_are_enabled_by_default()
    lu.assertTrue(self:GetEntry(1, "itemEnabled"))
end

function TestGeneratedSwatches:test_row_icon_uses_the_swatch_dictionary()
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(0).iconTextureDict, "SwatchTxd"))
end

os.exit(lu.LuaUnit.run())
