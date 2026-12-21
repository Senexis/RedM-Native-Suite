-- Integration tests for example-catalog, run against the mock with
-- native-shop and native-catalog: /catalog_example reads a first word that
-- names a way of opening as the mode and the next word as the section, and any
-- other first word as the section; the Prices section's Mail Order item has a
-- mailbox line and a ranked price

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")

-- The running test's mock and the examples' world
local Mock, World

-- The options the catalog's Open export got last
local opened

TestCatalogExample = {}

function TestCatalogExample:setUp()
    World = Examples.Start({ "example-catalog" })
    Mock = World.Mock
    self.mock = Mock
    opened = nil
    Mock.globals.GetOffsetFromEntityInWorldCoords = function()
        return { x = 0.0, y = 0.8, z = 0.0 }
    end

    Mock.resources["native-catalog"].exports.Open = function(_, options)
        opened = options or {}
        return { ok = true }
    end
end

function TestCatalogExample:tearDown()
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
    opened = nil
end

--- Runs /catalog_example with arguments and lets it settle.
---@param arguments string[]
local function runCommand(arguments)
    Mock.run("example-catalog", Mock.commands.catalog_example.handler, 0, arguments)
    Mock.ticks(2)
end

function TestCatalogExample.test_opens_catalog_when_no_words()
    runCommand({})

    lu.assertNotNil(opened)
    lu.assertNil(opened.mode)
    lu.assertNil(opened.section)
end

function TestCatalogExample.test_reads_mode_when_first_word_is_a_mode()
    runCommand({ "counter" })

    lu.assertNotNil(opened)
    lu.assertEquals(opened.mode, "counter")
    lu.assertNil(opened.section)
end

function TestCatalogExample.test_reads_section_after_mode()
    runCommand({ "counter", "weapons" })

    lu.assertNotNil(opened)
    lu.assertEquals(opened.mode, "counter")
    lu.assertEquals(opened.section, "weapons")
end

function TestCatalogExample.test_reads_section_when_first_word_is_no_mode()
    runCommand({ "weapons" })

    lu.assertNotNil(opened)
    lu.assertNil(opened.mode)
    lu.assertEquals(opened.section, "weapons")
end

--- Reads one key of an item of the example's catalog.
---@param id string The item's id.
---@param key string
---@return any
local function readItem(id, key)
    return Fixture.CallApi(Mock, "example-catalog", "NativeCatalog", function(api)
        return api.Get("catalog"):GetItem(id):Get(key)
    end)
end

function TestCatalogExample.test_mail_order_item_has_mailbox_line()
    lu.assertEquals(readItem("mail", "mail"), "1 in the mailbox")
end

function TestCatalogExample.test_mail_order_item_price_has_rank()
    lu.assertEquals(readItem("mail", "price").rank, 5)
end

os.exit(lu.LuaUnit.run())
