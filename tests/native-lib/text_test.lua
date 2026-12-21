-- Integration tests for native-lib's texts in suite resources, run against
-- the mock: the library's own texts, the language picked for every resource
-- and the game's text blocks

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

-- The English text of interrupts.now
local NOW_TEXT <const> = "You can't use this right now."

--- Reads native-lib's interrupts.now text as a resource.
---@param Mock table The mock.
---@param resource string The resource's name.
---@return string text
local function readNowText(Mock, resource)
    return Lib.Call(Mock, resource, function(lib)
        return lib.Text.ToString(lib.Text.GetText("interrupts.now", nil, "native-lib"))
    end)
end

TestLibraryText = {}

function TestLibraryText:setUp()
    self.mock = Lib.Start()
end

function TestLibraryText:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibraryText:test_CreateLabelVarString_makes_a_var_string_of_the_label()
    local varString = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Text.CreateLabelVarString("POST_OFFICE_HEADER")
    end)

    lu.assertEquals(self.mock.varText[varString], "POST_OFFICE_HEADER")
end

--- Picks a language as native-emotes.
---@param language string? The language's code; the game's when nil.
---@return boolean picked
function TestLibraryText:SetLanguage(language)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Translations.SetLanguage(language)
    end)
end

function TestLibraryText:test_GetText_reads_library_text_in_english()
    lu.assertEquals(readNowText(self.mock, "native-emotes"), NOW_TEXT)
end

function TestLibraryText:test_FillNumbered_fills_numbered_places()
    local text = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Text.FillNumbered("~1~ of ~2~", 3, 5)
    end)

    lu.assertEquals(text, "3 of 5")
end

function TestLibraryText:test_ToErrorText_colors_text_red()
    local text = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Text.ToErrorText("No")
    end)

    lu.assertEquals(text, "~COLOR_RED~No")
end

function TestLibraryText:test_SetLanguage_returns_true_when_language_exists()
    lu.assertTrue(self:SetLanguage("fr"))
end

function TestLibraryText:test_SetLanguage_keeps_pick_in_native_lib_storage()
    self:SetLanguage("fr")

    lu.assertEquals(self.mock.kvp["native-lib"].language, "fr")
end

function TestLibraryText:test_SetLanguage_changes_language_of_other_resources()
    self:SetLanguage("fr")

    local text = readNowText(self.mock, "native-hud")

    lu.assertNotEquals(text, NOW_TEXT)
    lu.assertNotEquals(text, "interrupts.now")
end

function TestLibraryText:test_SetLanguage_returns_to_game_language_when_nil()
    self:SetLanguage("fr")

    self:SetLanguage(nil)

    lu.assertEquals(readNowText(self.mock, "native-emotes"), NOW_TEXT)
end

TestLibraryTextBlocks = {}

function TestLibraryTextBlocks:setUp()
    self.mock = Lib.Start()
    self.requested = {}
    self.mock.globals.TextBlockRequest = function(block)
        self.requested[#self.requested + 1] = block
    end
    self.mock.globals.TextBlockIsLoaded = function(block)
        return block ~= "missing"
    end
end

function TestLibraryTextBlocks:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Loads text blocks in a thread of native-emotes, then runs frames.
---@param blocks string[]
---@param timeoutMs integer
---@return boolean? loaded nil while the thread waits.
function TestLibraryTextBlocks:LoadBlocks(blocks, timeoutMs)
    local loaded
    self.mock.spawn("native-emotes", function()
        loaded = Lib.Get(self.mock, "native-emotes").Text.LoadBlocks(blocks, timeoutMs)
    end)
    self.mock.ticks(20)
    return loaded
end

function TestLibraryTextBlocks:test_AreBlocksLoaded_returns_false_when_one_is_missing()
    local loaded = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Text.AreBlocksLoaded({ "shop", "missing" })
    end)

    lu.assertFalse(loaded)
end

function TestLibraryTextBlocks:test_LoadBlocks_requests_each_block()
    self:LoadBlocks({ "shop", "satch" }, 100)

    lu.assertEquals(self.requested, { "shop", "satch" })
end

function TestLibraryTextBlocks:test_LoadBlocks_returns_true_when_blocks_load()
    lu.assertTrue(self:LoadBlocks({ "shop", "satch" }, 100))
end

function TestLibraryTextBlocks:test_LoadBlocks_returns_false_when_block_never_loads()
    lu.assertFalse(self:LoadBlocks({ "missing" }, 50))
end

os.exit(lu.LuaUnit.run())
