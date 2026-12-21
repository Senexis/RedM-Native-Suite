-- Integration tests for native-hud's capitale counter, run against the mock
-- with two consumers: its text, its HUD context, its setters and another
-- resource's HUD replacing it

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hud = require("support.hud")

-- The capitale counter's HUD context
local CONTEXT <const> = "HUD_CTX_MP_OUTLAW_MISSIONS_MENU"

TestHudCapitale = {}

function TestHudCapitale:setUp()
    self.mock = Hud.Start()
    self.wallet = Hud.Call(self.mock, "hud-first", function(api)
        return api.Show({ capitale = "3/10" })
    end)
    self.mock.ticks(5)
end

function TestHudCapitale:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Reads the capitale counter's text at the datastore's root.
---@return string?
function TestHudCapitale:ReadText()
    return self.mock.get("@root.capitaleHudValue")
end

--- Calls body as hud-first, with the HUD.
---@param body function Gets the HUD and NativeHud.
---@return any ... What body returns.
function TestHudCapitale:CallWallet(body)
    return Hud.Call(self.mock, "hud-first", function(api)
        return body(self.wallet, api)
    end)
end

function TestHudCapitale:test_Show_writes_text()
    lu.assertEquals(self:ReadText(), "3/10")
end

function TestHudCapitale:test_Show_enables_hud_context()
    lu.assertTrue(Hud.IsContextOn(self.mock, CONTEXT))
end

function TestHudCapitale:test_Show_enters_no_layout_when_hud_has_only_capitale()
    lu.assertNil(Hud.GetEntered(self.mock))
end

function TestHudCapitale:test_SetCapitale_shows_number_as_text()
    self:CallWallet(function(wallet)
        wallet:SetCapitale(12)
    end)

    lu.assertEquals(self:ReadText(), "12")
end

function TestHudCapitale:test_SetCapitale_writes_field_in_place()
    self:CallWallet(function(wallet)
        wallet:SetCapitale(12)
    end)

    lu.assertEquals(self.mock.adds.capitaleHudValue, 1)
end

function TestHudCapitale:test_Set_takes_capitale_as_table()
    self:CallWallet(function(wallet)
        wallet:Set("capitale", { text = "5/20" })
    end)

    lu.assertEquals(self:ReadText(), "5/20")
end

function TestHudCapitale:test_GetCapitale_reads_text()
    local text = self:CallWallet(function(wallet)
        wallet:Set("capitale", { text = "5/20" })
        return wallet:GetCapitale().text
    end)

    lu.assertEquals(text, "5/20")
end

function TestHudCapitale:test_Update_warns_when_key_is_unknown()
    local from = #self.mock.log

    self:CallWallet(function(wallet)
        wallet:Update({ capitale = { value = 3 } })
    end)

    lu.assertTrue(Hud.HasLogged(self.mock, from, "value"))
end

function TestHudCapitale:test_Update_changes_nothing_when_key_is_unknown()
    self:CallWallet(function(wallet)
        wallet:Update({ capitale = { value = 3 } })
    end)

    lu.assertEquals(self:ReadText(), "3/10")
end

function TestHudCapitale:test_SetCapitale_nil_empties_text()
    self:CallWallet(function(wallet)
        wallet:SetCapitale(nil)
    end)

    lu.assertEquals(self:ReadText(), "")
end

function TestHudCapitale:test_SetCapitale_nil_disables_hud_context()
    self:CallWallet(function(wallet)
        wallet:SetCapitale(nil)
    end)

    lu.assertFalse(Hud.IsContextOn(self.mock, CONTEXT))
end

function TestHudCapitale:test_SetCapitale_shows_game_text_as_its_text()
    self:CallWallet(function(wallet, api)
        wallet:SetCapitale(nil)
        wallet:SetCapitale(api.GetGameText("PROVISION_CAPITALE"))
    end)

    lu.assertTrue(Hud.IsContextOn(self.mock, CONTEXT))
    lu.assertNotEquals(self:ReadText(), "")
end

--- Shows hud-second's HUD with only the corner over hud-first's.
function TestHudCapitale:ShowSecond()
    Hud.Call(self.mock, "hud-second", function(api)
        api.Show({ corner = { { label = "You", value = 1 } } })
    end)
    self.mock.ticks(5)
end

function TestHudCapitale:test_empties_text_when_another_resource_shows_hud()
    self:ShowSecond()

    lu.assertEquals(self:ReadText(), "")
end

function TestHudCapitale:test_disables_hud_context_when_another_resource_shows_hud()
    self:ShowSecond()

    lu.assertFalse(Hud.IsContextOn(self.mock, CONTEXT))
end

function TestHudCapitale:test_keeps_hud_own_context_for_corner_of_another_resource()
    self:ShowSecond()

    lu.assertTrue(Hud.IsContextOn(self.mock, "HUD_CTX_MP_INSTANCED_TOP_RIGHT_HUD"))
end

os.exit(lu.LuaUnit.run())
