-- Integration tests for native-lib's Settings in suite resources, run against
-- the mock: the player's settings, kept per resource

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

TestLibrarySettings = {}

function TestLibrarySettings:setUp()
    self.mock = Lib.Start()
end

function TestLibrarySettings:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as a resource, with its Settings.
---@param resource string
---@param body function Gets Settings.
---@return any ... What body returns.
function TestLibrarySettings:CallSettings(resource, body)
    return Lib.Call(self.mock, resource, function(lib)
        return body(lib.Settings)
    end)
end

function TestLibrarySettings:test_Get_returns_default_when_unset()
    local layout = self:CallSettings("native-emotes", function(Settings)
        return Settings.Get("layout", "wheel")
    end)

    lu.assertEquals(layout, "wheel")
end

function TestLibrarySettings:test_Set_returns_true()
    local set = self:CallSettings("native-emotes", function(Settings)
        return Settings.Set("layout", "list")
    end)

    lu.assertTrue(set)
end

function TestLibrarySettings:test_Get_returns_value_set()
    local layout = self:CallSettings("native-emotes", function(Settings)
        Settings.Set("layout", "list")
        return Settings.Get("layout", "wheel")
    end)

    lu.assertEquals(layout, "list")
end

function TestLibrarySettings:test_Set_runs_OnChange_with_name_and_value()
    local changed

    self:CallSettings("native-emotes", function(Settings)
        Settings.OnChange = function(name, value)
            changed = { name, value }
        end
        Settings.Set("layout", "list")
    end)

    lu.assertEquals(changed, { "layout", "list" })
end

function TestLibrarySettings:test_Set_leaves_other_resources_settings()
    self:CallSettings("native-emotes", function(Settings)
        Settings.Set("layout", "list")
    end)

    local layout = self:CallSettings("native-hud", function(Settings)
        return Settings.Get("layout", "none")
    end)

    lu.assertEquals(layout, "none")
end

os.exit(lu.LuaUnit.run())
