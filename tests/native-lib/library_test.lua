-- Integration tests for loading native-lib into suite resources, run against
-- the mock: the global and names each resource gets, its modules, the version
-- check, the game's enums, the library's settings and the hidden wallet

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

-- The modules every resource's copy of the library has
local MODULES <const> = {
    "Util",
    "Enum",
    "DataView",
    "Enums",
    "Translations",
    "Text",
    "Watches",
    "Flow",
    "App",
    "UiEvents",
    "GameEvents",
    "Prompts",
    "Bind",
    "Format",
    "Interrupts",
    "Settings",
    "Server",
}

-- The text of the error a newer minimum version logs
local VERSION_ERROR <const> = "[NativeEmotes] Error: This resource needs native-lib 9.0.0"

TestLibraryLoading = {}

function TestLibraryLoading:setUp()
    self.mock = Lib.Start()
    self.lib = Lib.Get(self.mock, "native-emotes")
end

function TestLibraryLoading:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibraryLoading:test_defines_NativeLib_in_resource()
    lu.assertIsTable(self.lib)
end

function TestLibraryLoading:test_gives_each_resource_own_copy()
    local other = Lib.Get(self.mock, "native-hud")

    lu.assertNotIs(other, self.lib)
end

function TestLibraryLoading:test_defines_no_other_globals()
    local env = self.mock.resources["native-emotes"].env

    lu.assertNil(rawget(env, "Util"))
    lu.assertNil(rawget(env, "Bind"))
end

function TestLibraryLoading:test_names_log_after_resource()
    lu.assertEquals(self.lib.names.logName, "NativeEmotes")
end

function TestLibraryLoading:test_names_convar_prefix_after_resource()
    lu.assertEquals(self.lib.names.convarPrefix, "native_emotes")
end

function TestLibraryLoading:test_names_label_prefix_after_resource()
    lu.assertEquals(self.lib.names.labelPrefix, "NATIVE_EMOTES")
end

function TestLibraryLoading:test_GetConvarName_prefixes_setting()
    lu.assertEquals(self.lib.GetConvarName("debug"), "native_emotes_debug")
end

function TestLibraryLoading:test_VERSION_reads_manifest_version()
    lu.assertStrMatches(tostring(self.lib.VERSION), "%d+%.%d+%.%d+")
end

function TestLibraryLoading:test_loads_every_module()
    local missing = {}

    for _, module in ipairs(MODULES) do
        if type(self.lib[module]) ~= "table" then
            missing[#missing + 1] = module
        end
    end

    lu.assertEquals(missing, {})
end

function TestLibraryLoading:test_Require_returns_true_when_minimum_is_older()
    local met = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Require("0.9.0")
    end)

    lu.assertTrue(met)
end

function TestLibraryLoading:test_Require_returns_false_when_minimum_is_newer()
    local met = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Require("9.0.0")
    end)

    Fixture.TakeLogLines(self.mock, VERSION_ERROR)
    lu.assertFalse(met)
end

function TestLibraryLoading:test_Require_logs_one_error_when_minimum_is_newer()
    Lib.Call(self.mock, "native-emotes", function(lib)
        lib.Require("9.0.0")
    end)

    lu.assertEquals(Fixture.TakeLogLines(self.mock, VERSION_ERROR), 1)
end

TestLibraryEnums = {}

function TestLibraryEnums:setUp()
    self.mock = Lib.Start()
    self.Enums = Lib.Get(self.mock, "native-emotes").Enums
end

function TestLibraryEnums:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibraryEnums:test_Languages_GetCode_returns_code()
    local code = self.Enums.Languages:GetCode(self.Enums.Languages.FRENCH)

    lu.assertEquals(code, "fr")
end

function TestLibraryEnums:test_UiEventTypes_holds_game_hash()
    lu.assertEquals(self.Enums.UiEventTypes.ITEM_FOCUSED, 0x984750E7)
end

function TestLibraryEnums:test_UiEventTypes_GetName_returns_name_of_hash()
    lu.assertEquals(self.Enums.UiEventTypes:GetName(0xB841988C), "ITEM_SELECTED")
end

function TestLibraryEnums:test_Colors_holds_unsigned_hash_of_name()
    lu.assertEquals(self.Enums.Colors.COLOR_RED, self.mock.u32(self.mock.joaat("COLOR_RED")))
end

function TestLibraryEnums:test_AppLaunchResults_holds_game_value()
    lu.assertEquals(self.Enums.AppLaunchResults.APP_LAUNCH_BLOCKED, 1)
end

TestLibrarySettingDefaults = {}

function TestLibrarySettingDefaults:setUp()
    self.mock = Fixture.NewMock()
    Fixture.StartLibrary(self.mock)
    Lib.StartConsumer(self.mock, "default-settings", "NativeLib.Configure({ config = {} })")
    self.lib = Lib.Get(self.mock, "default-settings")
end

function TestLibrarySettingDefaults:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibrarySettingDefaults:test_GetWatchIntervalMs_returns_default_when_unset()
    lu.assertEquals(self.lib.GetWatchIntervalMs(), 50)
end

function TestLibrarySettingDefaults:test_GetLaunchWaitMs_returns_default_when_unset()
    lu.assertEquals(self.lib.GetLaunchWaitMs(), 3000)
end

function TestLibrarySettingDefaults:test_GetUnit_returns_nil_so_units_follow_game()
    lu.assertNil(self.lib.GetUnit("weight"))
end

function TestLibrarySettingDefaults:test_GetEnabled_turns_no_check_on_when_unset()
    local combat = Lib.Call(self.mock, "default-settings", function(lib)
        return lib.Interrupts.GetEnabled().combat
    end)

    lu.assertFalse(combat)
end

TestLibrarySettingPresets = {}

-- A resource that picks the menu preset and changes settings over it
local MENU_SETTINGS <const> = [[
NativeLib.SetInterrupts("menu", { mounted = true })
NativeLib.SetInterrupt("melee", "open")
NativeLib.SetWatchIntervalMs(25)
NativeLib.SetUnit("weight", true)
NativeLib.Configure({ config = {} })
]]

function TestLibrarySettingPresets:setUp()
    self.mock = Fixture.NewMock()
    Fixture.StartLibrary(self.mock)
    Lib.StartConsumer(self.mock, "menu-settings", MENU_SETTINGS)
    self.lib = Lib.Get(self.mock, "menu-settings")
end

function TestLibrarySettingPresets:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Gets the checks the resource has on.
---@return table enabled
function TestLibrarySettingPresets:GetEnabled()
    return Lib.Call(self.mock, "menu-settings", function(lib)
        return lib.Interrupts.GetEnabled()
    end)
end

function TestLibrarySettingPresets:test_preset_turns_its_check_on()
    lu.assertTrue(self:GetEnabled().combat)
end

function TestLibrarySettingPresets:test_preset_gives_its_check_mode()
    lu.assertEquals(self:GetEnabled().inspecting, "open")
end

function TestLibrarySettingPresets:test_SetInterrupts_changes_check_over_preset()
    lu.assertTrue(self:GetEnabled().mounted)
end

function TestLibrarySettingPresets:test_SetInterrupt_changes_check_afterward()
    lu.assertEquals(self:GetEnabled().melee, "open")
end

function TestLibrarySettingPresets:test_preset_leaves_other_checks_off()
    lu.assertFalse(self:GetEnabled().cover)
end

function TestLibrarySettingPresets:test_SetWatchIntervalMs_changes_setting()
    lu.assertEquals(self.lib.GetWatchIntervalMs(), 25)
end

function TestLibrarySettingPresets:test_SetUnit_sets_units()
    lu.assertTrue(self.lib.GetUnit("weight"))
end

function TestLibrarySettingPresets:test_GetInterrupts_returns_copy()
    local copy = self.lib.GetInterrupts()

    copy.combat = false

    lu.assertTrue(self.lib.GetInterrupts().combat)
end

TestLibrarySettingTypos = {}

-- A resource that gives an unknown preset, check, mode, value and units
local TYPO_SETTINGS <const> = [[
NativeLib.SetInterrupts("menus", { combta = true })
NativeLib.SetInterrupt("combat", "sometimes")
NativeLib.SetWatchIntervalMs("fast")
NativeLib.SetUnit("speed", true)
NativeLib.Configure({ config = {} })
]]

function TestLibrarySettingTypos:setUp()
    self.mock = Fixture.NewMock()
    Fixture.StartLibrary(self.mock)
    Lib.StartConsumer(self.mock, "typo-settings", TYPO_SETTINGS)
    self.lib = Lib.Get(self.mock, "typo-settings")
end

function TestLibrarySettingTypos:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibrarySettingTypos:test_warns_about_each_unknown_setting()
    lu.assertEquals(Lib.CountLog(self.mock, "NativeLib.Set"), 5)
end

function TestLibrarySettingTypos:test_keeps_default_when_value_is_wrong()
    lu.assertEquals(self.lib.GetWatchIntervalMs(), 50)
end

function TestLibrarySettingTypos:test_turns_no_check_on_when_preset_is_unknown()
    local combat = Lib.Call(self.mock, "typo-settings", function(lib)
        return lib.Interrupts.GetEnabled().combat
    end)

    lu.assertFalse(combat)
end

TestLibraryWallet = {}

-- A resource that hides the wallet
local HIDES_WALLET <const> = "NativeLib.SetWalletHidden(true)\nNativeLib.Configure({ config = {} })"

function TestLibraryWallet:setUp()
    self.mock = Fixture.NewMock()
    Fixture.StartLibrary(self.mock)
    self.context = self.mock.u32(self.mock.joaat("HUD_CTX_IN_GUARMA_AND_BROKE"))
end

function TestLibraryWallet:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Checks whether the context that hides the wallet is on.
---@return boolean
function TestLibraryWallet:IsHidden()
    return self.mock.hudContexts[self.context] == true
end

function TestLibraryWallet:test_GetWalletHidden_returns_false_by_default()
    local env = Lib.StartConsumer(self.mock, "wallet-shown", "NativeLib.Configure({ config = {} })")

    lu.assertFalse(env.NativeLib.GetWalletHidden())
end

function TestLibraryWallet:test_leaves_context_off_by_default()
    Lib.StartConsumer(self.mock, "wallet-shown", "NativeLib.Configure({ config = {} })")

    lu.assertFalse(self:IsHidden())
end

function TestLibraryWallet:test_GetWalletHidden_returns_resource_setting()
    local env = Lib.StartConsumer(self.mock, "wallet-first", HIDES_WALLET)

    lu.assertTrue(env.NativeLib.GetWalletHidden())
end

function TestLibraryWallet:test_SetWalletHidden_enables_context()
    Lib.StartConsumer(self.mock, "wallet-first", HIDES_WALLET)

    lu.assertTrue(self:IsHidden())
end

function TestLibraryWallet:test_keeps_context_while_another_resource_hides_wallet()
    Lib.StartConsumer(self.mock, "wallet-first", HIDES_WALLET)
    Lib.StartConsumer(self.mock, "wallet-second", HIDES_WALLET)

    self.mock.stop("wallet-first")

    lu.assertTrue(self:IsHidden())
end

function TestLibraryWallet:test_disables_context_once_no_resource_hides_wallet()
    Lib.StartConsumer(self.mock, "wallet-first", HIDES_WALLET)
    Lib.StartConsumer(self.mock, "wallet-second", HIDES_WALLET)
    self.mock.stop("wallet-first")

    Lib.Call(self.mock, "wallet-second", function(lib)
        lib.SetWalletHidden(false)
    end)

    lu.assertFalse(self:IsHidden())
end

function TestLibraryWallet:test_SetWalletHidden_warns_when_value_is_not_boolean()
    Lib.StartConsumer(self.mock, "wallet-typo", "NativeLib.SetWalletHidden(1)\nNativeLib.Configure({ config = {} })")

    lu.assertEquals(Lib.CountLog(self.mock, "NativeLib.SetWalletHidden"), 1)
end

function TestLibraryWallet:test_SetWalletHidden_changes_nothing_when_value_is_not_boolean()
    Lib.StartConsumer(self.mock, "wallet-typo", "NativeLib.SetWalletHidden(1)\nNativeLib.Configure({ config = {} })")

    lu.assertFalse(self:IsHidden())
end

function TestLibraryWallet:test_disables_context_when_native_lib_stops()
    Lib.StartConsumer(self.mock, "wallet-first", HIDES_WALLET)

    self.mock.stop("native-lib")

    lu.assertFalse(self:IsHidden())
end

os.exit(lu.LuaUnit.run())
