-- Integration tests for example-moonshiner, run against the mock with
-- native-shop: buying mash, the batch running, picking a flavor and selling to
-- a buyer

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")

-- The running test's mock and the examples' world
local Mock, World

-- Frames of 16 ms that the 20 s batch takes
local BATCH_FRAMES <const> = 1400

TestMoonshiner = {}

function TestMoonshiner:setUp()
    World = Examples.Start({ "example-moonshiner" })
    Mock = World.Mock
    self.mock = Mock
    World.Open("moonshiner")
end

function TestMoonshiner:tearDown()
    World.Close("example-moonshiner")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Focuses a row and opens it.
---@param row integer
local function openRow(row)
    World.Focus(row)
    World.Press("select")
    Mock.ticks(6)
end

--- Opens the mash menu and focuses the first mash.
local function focusMash()
    openRow(0)
    World.Focus(0)
end

--- Buys the first mash and lets the batch finish.
local function brewBatch()
    focusMash()
    World.Press("select")
    Mock.ticks(10)
    Mock.ticks(BATCH_FRAMES)
end

--- Brews a batch, flavors it with the first recipe and opens the buyers.
local function openBuyers()
    brewBatch()
    openRow(1)
    World.Focus(0)
    World.Press("select")
    Mock.ticks(10)
    openRow(2)
end

--- Brews, flavors and sells the batch to Nate.
local function sellToNate()
    openBuyers()
    World.Focus(1)
    World.Press("select")
    Mock.ticks(6)
end

function TestMoonshiner.test_mash_shows_time_and_bottles()
    focusMash()

    lu.assertEquals(Mock.player.row(0).itemDescriptionRaw, "20 s to make 4 bottles")
    lu.assertEquals(World.GetTooltip(), "Ready in 20 s")
end

function TestMoonshiner.test_buying_mash_goes_back_and_shows_still()
    focusMash()

    World.Press("select")
    Mock.ticks(10)

    lu.assertEquals(Mock.player.title(), "MOONSHINER")
    lu.assertEquals(Mock.shopApp.size, 3)
    lu.assertStrMatches(tostring(Mock.player.row(0).itemDescriptionRaw), "Weak Moonshine: %d+%%")
end

function TestMoonshiner.test_batch_fills_bottles_when_done()
    brewBatch()

    lu.assertEquals(Mock.player.row(2).itemDescriptionRaw, "4/20 Bottles")
end

function TestMoonshiner.test_recipe_missing_ingredient_grays_out_use()
    brewBatch()
    openRow(1)

    World.Focus(1)

    lu.assertFalse(Mock.player.prompt("select").enabled)
end

function TestMoonshiner.test_flavor_shows_image_and_cannot_change_before_selling()
    brewBatch()
    openRow(1)
    World.Focus(0)
    World.Press("select")
    Mock.ticks(10)

    World.Focus(1)

    local texture = Mock.player.row(1).texture
    local name = "moonshiner_workbench_flavoring_quality_02"
    lu.assertEvalToTrue(texture == Mock.joaat(name) or texture == name, "flavor row image " .. tostring(texture))
    lu.assertNil(Mock.player.prompt("select"))
end

function TestMoonshiner.test_buyer_offers_price_for_batch()
    openBuyers()

    World.Focus(1)

    lu.assertTrue(Mock.player.prompt("select").enabled)
    local text = World.GetPriceText()
    lu.assertEvalToTrue(text == nil or text == "", "Nate's price reads " .. tostring(text))
    lu.assertEquals(World.GetCents(), 7000)
end

function TestMoonshiner.test_selling_empties_batch()
    sellToNate()

    lu.assertEquals(World.GetTooltip(), "Sold 4 bottles for $70.00")
    lu.assertFalse(Mock.player.prompt("select").enabled)
    lu.assertFalse(World.IsPriceShown())
end

function TestMoonshiner.test_selling_resets_flavor()
    sellToNate()

    Mock.player.back()
    Mock.ticks(8)
    World.Focus(1)

    lu.assertEquals(Mock.player.row(1).itemDescriptionRaw, "Unflavored")
    lu.assertEquals(World.GetPromptLabel("select"), "Recipes")
end

os.exit(lu.LuaUnit.run())
