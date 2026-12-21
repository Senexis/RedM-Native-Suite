-- Integration tests for native-shop's permissions, run against the mock: rows,
-- prompts and menus that need a permission gray out with its reason, and come
-- back live once it is allowed

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- The reason the game gives when none is set
local DEFAULT_REASON <const> = "MPC_ACTION_NOT_AVAILABLE"

TestShopPermissions = {}

function TestShopPermissions:setUp()
    self.mock = ShopTest.Start()
    local events = {}
    local ran = {}
    self.events = events
    self.ran = ran
    self.menu = ShopTest.Call(self.mock, function(shop)
        shop.AddEventHandler("permission", function(event)
            events[#events + 1] = ("%s=%s"):format(event.permission, tostring(event.allowed))
        end)
        shop.SetPermission("edit", { allowed = false, reason = "Needs edit" })
        shop.SetPermission("staff", { ace = "shop.staff" })
        shop.CreateMenu({
            id = "locked",
            title = "Locked",
            permission = "staff",
            items = { { id = "inside", label = "Inside", tooltip = "Inside tip" } },
        })
        local menu = shop.CreateMenu({
            id = "permitted",
            title = "Permitted",
            scene = "description",
            items = {
                {
                    id = "row",
                    label = "Row",
                    tooltip = "Row tip",
                    permission = "edit",
                    options = { "One", "Two" },
                    prompts = { info = "Info" },
                    onSelect = function()
                        ran.row = true
                    end,
                    onInfo = function()
                        ran.info = true
                    end,
                },
                {
                    id = "prompt",
                    label = "Prompt",
                    tooltip = "Prompt tip",
                    prompts = {
                        select = { label = "Change", permission = "edit" },
                        option = "Look",
                    },
                    onSelect = function()
                        ran.prompt = true
                    end,
                    onOption = function()
                        ran.option = true
                    end,
                },
                { id = "opens", label = "Opens", tooltip = "Opens tip", opens = "locked" },
                { id = "free", label = "Free", tooltip = "Free tip" },
            },
        })
        menu:Open({ focus = "row" })
        return menu
    end)
    ShopTest.Settle(self.mock)
end

function TestShopPermissions:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Focuses a row of the menu by id.
---@param id string
function TestShopPermissions:Focus(id)
    local menu = self.menu
    ShopTest.Call(self.mock, function()
        menu:Focus(id)
    end)
    ShopTest.Settle(self.mock)
end

--- Allows both permissions: the server grants the ace and edit is allowed.
function TestShopPermissions:AllowAll()
    self.mock.aces["shop.staff"] = true
    ShopTest.Call(self.mock, function(shop)
        shop.SetPermission("edit", { allowed = true })
        shop.CheckPermissions()
    end)
    ShopTest.Settle(self.mock)
end

function TestShopPermissions:test_IsAllowed_returns_false_when_server_denies_ace()
    local allowed = ShopTest.Call(self.mock, function(shop)
        return shop.IsAllowed("staff")
    end)

    lu.assertFalse(allowed)
end

function TestShopPermissions:test_row_grays_out_when_its_permission_is_denied()
    lu.assertFalse(self.mock.player.row(0).itemEnabled)
end

function TestShopPermissions:test_row_tooltip_shows_reason_in_red_when_denied()
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Needs edit")
end

function TestShopPermissions:test_denied_row_grays_out_Select()
    lu.assertFalse(ShopTest.IsPromptEnabled(self.mock, "select"))
end

function TestShopPermissions:test_denied_row_grays_out_Info()
    lu.assertFalse(ShopTest.IsPromptEnabled(self.mock, "info"))
end

function TestShopPermissions:test_denied_row_keeps_Back_enabled()
    lu.assertTrue(ShopTest.IsPromptEnabled(self.mock, "back"))
end

function TestShopPermissions:test_denied_row_runs_no_handler_on_Select_or_Info()
    self.mock.player.press("select")
    self.mock.player.press("info")
    ShopTest.Settle(self.mock)

    lu.assertEquals(self.ran, {})
end

function TestShopPermissions:test_denied_row_keeps_value_on_left_and_right()
    self.mock.player.adjust(1)
    ShopTest.Settle(self.mock)

    local menu = self.menu
    local value = ShopTest.Call(self.mock, function()
        return menu:GetItem("row"):Get("value")
    end)
    lu.assertNil(value)
end

function TestShopPermissions:test_row_stays_enabled_when_only_a_prompt_is_denied()
    self:Focus("prompt")

    lu.assertTrue(self.mock.player.row(1).itemEnabled)
end

function TestShopPermissions:test_row_tooltip_shows_reason_when_a_prompt_is_denied()
    self:Focus("prompt")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Needs edit")
end

function TestShopPermissions:test_denied_prompt_grays_out_alone()
    self:Focus("prompt")

    lu.assertFalse(ShopTest.IsPromptEnabled(self.mock, "select"))
    lu.assertTrue(ShopTest.IsPromptEnabled(self.mock, "option"))
end

function TestShopPermissions:test_denied_prompt_does_nothing_while_other_prompts_run()
    self:Focus("prompt")

    self.mock.player.press("select")
    self.mock.player.press("option")
    ShopTest.Settle(self.mock)

    lu.assertNil(self.ran.prompt)
    lu.assertTrue(self.ran.option)
end

function TestShopPermissions:test_row_opening_denied_menu_grays_out()
    self:Focus("opens")

    lu.assertFalse(self.mock.player.row(2).itemEnabled)
end

function TestShopPermissions:test_row_opening_denied_menu_shows_default_reason()
    self:Focus("opens")

    local expected = "~COLOR_RED~" .. self.mock.globals.GetStringFromHashKey(DEFAULT_REASON)
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), expected)
end

function TestShopPermissions:test_row_needing_nothing_stays_enabled()
    lu.assertTrue(self.mock.player.row(3).itemEnabled)
end

function TestShopPermissions:test_allowing_brings_denied_row_back_live()
    self:AllowAll()

    lu.assertTrue(self.mock.player.row(0).itemEnabled)
end

function TestShopPermissions:test_allowing_brings_row_opening_menu_back_with_own_tooltip()
    self:Focus("opens")

    self:AllowAll()

    lu.assertTrue(self.mock.player.row(2).itemEnabled)
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Opens tip")
end

function TestShopPermissions:test_allowing_fires_permission_event_for_each_change()
    self:AllowAll()

    local changes = table.concat(self.events, ",")
    lu.assertStrContains(changes, "edit=true")
    lu.assertStrContains(changes, "staff=true")
end

function TestShopPermissions:test_denied_menu_grays_out_its_rows_with_its_reason()
    ShopTest.Call(self.mock, function(shop)
        shop.SetPermission("staff", { reason = "Staff only" })
        shop.CheckPermissions()
        shop.Close()
    end)
    ShopTest.Settle(self.mock, 2)

    ShopTest.Call(self.mock, function(shop)
        shop.GetMenu("locked"):Open()
    end)
    ShopTest.Settle(self.mock)

    lu.assertFalse(self.mock.player.row(0).itemEnabled)
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Staff only")
end

function TestShopPermissions:test_IsAllowed_denies_and_warns_when_permission_is_unknown()
    local allowed = ShopTest.Call(self.mock, function(shop)
        return shop.IsAllowed("missing")
    end)

    lu.assertFalse(allowed)
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "used before it is set"), 1)
end

os.exit(lu.LuaUnit.run())
