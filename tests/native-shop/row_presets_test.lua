-- Integration tests for native-shop's row presets: keys a row takes from its
-- preset, presets of presets, own keys and prompts winning, unknown and
-- looping presets, preset handlers and presets in updates

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestShopRowPresets = {}

function TestShopRowPresets:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "hooks")
    env.changes = {}
    Mock.run("hooks", function()
        local api = env.NativeShop
        api.DefinePreset("switch", {
            options = { "Off", "On" },
            value = 1,
            tooltip = "Switch",
            prompts = { select = { label = "Flip" } },
            onChange = function(event)
                env.changes[#env.changes + 1] = event.item.id
            end,
        })
        api.DefinePreset("loud", {
            preset = "switch",
            tooltip = "Loud",
            prompts = { option = { label = "Info" } },
        })
        api.DefinePreset("loop", { preset = "loop" })
        env.menu = api.CreateMenu({
            id = "presets",
            items = {
                { id = "lamp", label = "Lamp", preset = "switch" },
                {
                    id = "horn",
                    label = "Horn",
                    preset = "loud",
                    value = 2,
                    prompts = { select = { label = "Honk" } },
                },
                { id = "odd", label = "Odd", preset = { "missing", "loop" } },
            },
        })
    end)
    self.mock = Mock
    self.env = env
end

function TestShopRowPresets:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Gets a key of a row of the preset menu.
---@param test table The test, with mock and env.
---@param id string The row's id.
---@param key string The key.
---@return any value
local function getKey(test, id, key)
    return test.mock.run("hooks", function()
        return test.env.menu:GetItem(id):Get(key)
    end)
end

function TestShopRowPresets:test_Row_takes_preset_keys()
    lu.assertEquals(getKey(self, "lamp", "tooltip"), "Switch")
    lu.assertEquals(getKey(self, "lamp", "value"), 1)
end

function TestShopRowPresets:test_Row_does_not_keep_preset_key()
    lu.assertNil(getKey(self, "lamp", "preset"))
end

function TestShopRowPresets:test_Preset_of_preset_wins_over_its_base()
    lu.assertEquals(getKey(self, "horn", "tooltip"), "Loud")
end

function TestShopRowPresets:test_Own_key_wins_over_preset()
    lu.assertEquals(getKey(self, "horn", "value"), 2)
end

function TestShopRowPresets:test_Own_prompt_wins_and_preset_prompts_merge()
    local prompts = getKey(self, "horn", "prompts")

    lu.assertEquals(prompts.select.label, "Honk")
    lu.assertEquals(prompts.option.label, "Info")
end

function TestShopRowPresets:test_Unknown_and_looping_presets_warn()
    lu.assertTrue(Shop.HasLog(self.mock, "Preset 'missing' is not defined"))
    lu.assertTrue(Shop.HasLog(self.mock, "Preset 'loop' names itself"))
end

function TestShopRowPresets:test_Preset_handler_runs_for_each_row()
    self.mock.run("hooks", function()
        self.env.menu:Open()
    end)
    self.mock.ticks(6)

    self.mock.player.adjust(1)
    self.mock.ticks(6)
    self.mock.player.down()
    self.mock.ticks(6)
    self.mock.player.adjust(1)
    self.mock.ticks(6)

    lu.assertEquals(table.concat(self.env.changes, ","), "lamp,horn")
end

function TestShopRowPresets:test_Preset_in_update_warns_and_changes_nothing()
    self.mock.run("hooks", function()
        self.env.menu:GetItem("lamp"):Update({ preset = "loud" })
    end)

    lu.assertTrue(Shop.HasLog(self.mock, "Presets only apply when an item is added"))
    lu.assertEquals(getKey(self, "lamp", "tooltip"), "Switch")
end

function TestShopRowPresets:test_Removed_preset_no_longer_applies()
    self.mock.run("hooks", function()
        self.env.NativeShop.DefinePreset("switch", nil)
        self.env.NativeShop.DefinePreset("loud", nil)
        self.env.NativeShop.DefinePreset("loop", nil)
        self.env.menu:AddItem({ id = "bulb", label = "Bulb", preset = "switch" })
    end)

    lu.assertNil(getKey(self, "bulb", "tooltip"))
    lu.assertTrue(Shop.HasLog(self.mock, "Preset 'switch' is not defined"))
end

os.exit(lu.LuaUnit.run())
