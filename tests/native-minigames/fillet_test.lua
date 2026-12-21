-- Integration tests for native-minigames' fillet prop screen, run against the
-- mock with two consumer resources: opening it on a prop (its flow block, entry
-- point, state machine and container), the icons' keys, refusals, owners
-- stopping, a core restart and closing

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-minigames"
local API <const> = "resources/native-minigames/client/api.lua"

-- The prop screen's container, its flow block and its state machine
local ROOT <const> = "FiveFingerFillet"
local FLOW <const> = "minigames/fivefingerfillet_rt_flow"
local MACHINE <const> = -1151031648

-- The table HUD's flow block
local TABLE_FLOW <const> = "minigames/minigames_preloader_flow"

local PROP <const> = 1
local OTHER_PROP <const> = 2
local CRATE <const> = 3

--- Gets a name's hash as the mocks keep it: unsigned.
---@param Mock table The mock.
---@param value string|integer
---@return integer
local function toHash(Mock, value)
    if type(value) == "string" then
        value = Mock.joaat(value)
    end

    return value & 0xFFFFFFFF
end

--- Starts native-lib, native-minigames and the consumers "first" and "second",
--- with two fillet props and a crate in the world.
---@return table Mock
local function startMinigames()
    local Mock = Fixture.NewMock()
    local models = {
        [PROP] = "p_fivefingerfillet_rt",
        [OTHER_PROP] = "p_fivefingerfillet_rt",
        [CRATE] = "p_crate01x",
    }

    Mock.globals.DoesEntityExist = function(entity)
        return models[entity] ~= nil
    end
    Mock.globals.GetEntityModel = function(entity)
        return Mock.joaat(models[entity])
    end

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its NativeMinigames.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeMinigames.
---@return any ... What body returns.
local function callMinigames(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeMinigames", body)
end

--- Calls one of the core's exports as a consumer.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param name string The export.
---@param ... any Its arguments.
---@return any ... What it returns.
local function callCore(Mock, resource, name, ...)
    local arguments = { ... }
    local core = Mock.resources[resource].env.exports["native-minigames"]
    return Mock.run(resource, function()
        return core[name](core, table.unpack(arguments))
    end)
end

--- Creates a test class with a fresh mock, and a prop screen a consumer opens.
---@param open boolean Whether the screen is opened on PROP.
---@param owner string? The consumer that opens it; "first" when nil.
---@return table class
local function newClass(open, owner)
    local class = {}

    function class:setUp()
        self.mock = startMinigames()
        self.owner = owner or "first"
        if open then
            self.opened = callMinigames(self.mock, self.owner, function(api)
                return api.OpenFillet(PROP) ~= nil
            end)
            self.mock.ticks(2)
        end
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Reads a field of an icon.
    ---@param index integer The icon, from 1.
    ---@param name string The field.
    ---@return any
    function class:GetIconField(index, name)
        return self.mock.get(("%s.Icon%d.%s"):format(ROOT, index, name))
    end

    --- Calls body as the owner, with its open prop screen and NativeMinigames.
    ---@param body function Gets the screen and NativeMinigames.
    ---@return any ... What body returns.
    function class:CallOnScreen(body)
        return callMinigames(self.mock, self.owner, function(api)
            return body(api.GetFillet(), api)
        end)
    end

    --- Gets a flow block or state machine's state by its name or hash.
    ---@param kind string "flows" or "machines".
    ---@param name string|integer
    ---@return table?
    function class:GetMock(kind, name)
        return self.mock[kind][toHash(self.mock, name)]
    end

    --- Calls one of the core's exports as a consumer.
    ---@param name string The export.
    ---@param ... any Its arguments.
    ---@return any ... What it returns.
    function class:CallExport(name, ...)
        return callCore(self.mock, "first", name, ...)
    end

    return class
end

TestMinigamesFilletStart = newClass(false)

function TestMinigamesFilletStart:test_creates_no_container_before_screen_opens()
    lu.assertNil(self.mock.get(ROOT))
end

function TestMinigamesFilletStart:test_GetFillet_returns_nil_before_screen_opens()
    local screen = callMinigames(self.mock, "first", function(api)
        return api.GetFillet()
    end)

    lu.assertNil(screen)
end

function TestMinigamesFilletStart:test_GetOpenFillet_returns_nil_before_screen_opens()
    local open = callMinigames(self.mock, "first", function(api)
        return api.GetOpenFillet()
    end)

    lu.assertNil(open)
end

function TestMinigamesFilletStart:test_CloseFillet_returns_false_before_screen_opens()
    local closed = callMinigames(self.mock, "first", function(api)
        return api.CloseFillet()
    end)

    lu.assertFalse(closed)
end

function TestMinigamesFilletStart:test_Set_warns_and_refuses_after_close()
    local from = #self.mock.log
    local screen = callMinigames(self.mock, "first", function(api)
        return api.OpenFillet(PROP)
    end)
    callMinigames(self.mock, "first", function(api)
        api.CloseFillet()
    end)

    local ok = callMinigames(self.mock, "first", function()
        return screen:GetIcon(1):SetVisible(true)
    end)

    lu.assertFalse(ok)
    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "no fillet prop screen open")
end

TestMinigamesFilletOpen = newClass(true)

function TestMinigamesFilletOpen:test_OpenFillet_returns_screen()
    lu.assertTrue(self.opened)
end

function TestMinigamesFilletOpen:test_OpenFillet_requests_flow_block_by_name_hash()
    lu.assertTrue(self:GetMock("flows", FLOW).requested)
end

function TestMinigamesFilletOpen:test_OpenFillet_enters_default_entry_point()
    lu.assertEquals(self:GetMock("flows", FLOW).entered, 0)
end

function TestMinigamesFilletOpen:test_OpenFillet_creates_state_machine_of_fillet_script()
    lu.assertNotNil(self:GetMock("machines", MACHINE))
end

function TestMinigamesFilletOpen:test_OpenFillet_leaves_table_hud_flow_alone()
    lu.assertNil(self:GetMock("flows", TABLE_FLOW))
end

function TestMinigamesFilletOpen:test_OpenFillet_writes_six_icons()
    for index = 1, 6 do
        lu.assertNotNil(self:GetIconField(index, "IconName"))
    end

    lu.assertNil(self:GetIconField(7, "IconName"))
end

function TestMinigamesFilletOpen:test_OpenFillet_writes_default_name_to_every_icon()
    for index = 1, 6 do
        lu.assertEquals(self:GetIconField(index, "IconName"), "INPUT_MINIGAME_FFF_A")
    end
end

function TestMinigamesFilletOpen:test_OpenFillet_hides_every_icon()
    for index = 1, 6 do
        lu.assertFalse(self:GetIconField(index, "IconVisible"))
    end
end

function TestMinigamesFilletOpen:test_OpenFillet_stops_every_icon_pulsing()
    for index = 1, 6 do
        lu.assertFalse(self:GetIconField(index, "IconPulsing"))
    end
end

function TestMinigamesFilletOpen:test_GetOpenFillet_gives_entity_and_owner()
    local open = callMinigames(self.mock, "second", function(api)
        return api.GetOpenFillet()
    end)

    lu.assertEquals(open, { entity = PROP, owner = "first" })
end

function TestMinigamesFilletOpen:test_GetEntity_gives_prop()
    local entity = self:CallOnScreen(function(screen)
        return screen:GetEntity()
    end)

    lu.assertEquals(entity, PROP)
end

function TestMinigamesFilletOpen:test_GetIcon_refuses_index_the_screen_does_not_have()
    local zero, seven, fraction = self:CallOnScreen(function(screen)
        return screen:GetIcon(0), screen:GetIcon(7), screen:GetIcon(1.5)
    end)

    lu.assertNil(zero)
    lu.assertNil(seven)
    lu.assertNil(fraction)
end

function TestMinigamesFilletOpen:test_GetIcon_gives_same_handle_each_time()
    local same = self:CallOnScreen(function(screen)
        return screen:GetIcon(2) == screen:GetIcon(2)
    end)

    lu.assertTrue(same)
end

function TestMinigamesFilletOpen:test_GetIndex_gives_icon_number()
    local index = self:CallOnScreen(function(screen)
        return screen:GetIcon(4):GetIndex()
    end)

    lu.assertEquals(index, 4)
end

TestMinigamesFilletKeys = newClass(true)

function TestMinigamesFilletKeys:test_SetName_writes_input_name()
    self:CallOnScreen(function(screen)
        screen:GetIcon(3):SetName("INPUT_MINIGAME_FFF_Y")
    end)

    lu.assertEquals(self:GetIconField(3, "IconName"), "INPUT_MINIGAME_FFF_Y")
end

function TestMinigamesFilletKeys:test_SetName_leaves_other_icons_alone()
    self:CallOnScreen(function(screen)
        screen:GetIcon(3):SetName("INPUT_MINIGAME_FFF_Y")
    end)

    lu.assertEquals(self:GetIconField(2, "IconName"), "INPUT_MINIGAME_FFF_A")
end

function TestMinigamesFilletKeys:test_SetName_takes_the_zoom_input()
    self:CallOnScreen(function(screen)
        screen:GetIcon(1):SetName("INPUT_MINIGAME_FFF_ZOOM")
    end)

    lu.assertEquals(self:GetIconField(1, "IconName"), "INPUT_MINIGAME_FFF_ZOOM")
end

function TestMinigamesFilletKeys:test_SetVisible_writes_visible()
    self:CallOnScreen(function(screen)
        screen:GetIcon(1):SetVisible(true)
    end)

    lu.assertTrue(self:GetIconField(1, "IconVisible"))
end

function TestMinigamesFilletKeys:test_SetPulsing_writes_pulsing()
    self:CallOnScreen(function(screen)
        screen:GetIcon(6):SetPulsing(true)
    end)

    lu.assertTrue(self:GetIconField(6, "IconPulsing"))
end

function TestMinigamesFilletKeys:test_Set_takes_key_and_value()
    self:CallOnScreen(function(screen)
        screen:GetIcon(2):Set("visible", true)
    end)

    lu.assertTrue(self:GetIconField(2, "IconVisible"))
end

function TestMinigamesFilletKeys:test_Set_takes_table_of_keys()
    self:CallOnScreen(function(screen)
        screen:GetIcon(2):Set({ name = "INPUT_MINIGAME_FFF_B", pulsing = true })
    end)

    lu.assertEquals(self:GetIconField(2, "IconName"), "INPUT_MINIGAME_FFF_B")
    lu.assertTrue(self:GetIconField(2, "IconPulsing"))
end

function TestMinigamesFilletKeys:test_Update_writes_every_key()
    self:CallOnScreen(function(screen)
        screen:GetIcon(5):Update({ name = "INPUT_MINIGAME_FFF_X", visible = true, pulsing = true })
    end)

    lu.assertEquals(self:GetIconField(5, "IconName"), "INPUT_MINIGAME_FFF_X")
    lu.assertTrue(self:GetIconField(5, "IconVisible"))
    lu.assertTrue(self:GetIconField(5, "IconPulsing"))
end

function TestMinigamesFilletKeys:test_Update_clears_key_given_unset()
    self:CallOnScreen(function(screen, api)
        local icon = screen:GetIcon(1)
        icon:Update({ visible = true, name = "INPUT_MINIGAME_FFF_Y" })
        icon:Update({ visible = api.unset, name = api.unset })
    end)

    lu.assertFalse(self:GetIconField(1, "IconVisible"))
    lu.assertEquals(self:GetIconField(1, "IconName"), "INPUT_MINIGAME_FFF_A")
end

function TestMinigamesFilletKeys:test_Set_nil_gives_key_back_to_default()
    self:CallOnScreen(function(screen)
        local icon = screen:GetIcon(1)
        icon:SetVisible(true)
        icon:SetVisible(nil)
    end)

    lu.assertFalse(self:GetIconField(1, "IconVisible"))
end

function TestMinigamesFilletKeys:test_Get_gives_key_as_it_shows()
    local visible, name, pulsing = self:CallOnScreen(function(screen)
        local icon = screen:GetIcon(4)
        icon:SetVisible(true)
        return icon:GetVisible(), icon:GetName(), icon:Get("pulsing")
    end)

    lu.assertTrue(visible)
    lu.assertEquals(name, "INPUT_MINIGAME_FFF_A")
    lu.assertFalse(pulsing)
end

function TestMinigamesFilletKeys:test_Get_reads_key_another_resource_set()
    self:CallOnScreen(function(screen)
        screen:GetIcon(4):SetName("INPUT_MINIGAME_FFF_B")
    end)

    local name = self:CallExport("GetFilletKey", 4, "name")

    lu.assertEquals(name, "INPUT_MINIGAME_FFF_B")
end

function TestMinigamesFilletKeys:test_Get_gives_nil_for_unknown_key_or_icon()
    lu.assertNil(self:CallExport("GetFilletKey", 1, "color"))
    lu.assertNil(self:CallExport("GetFilletKey", 7, "name"))
end

function TestMinigamesFilletKeys:test_Set_refuses_name_that_is_not_a_string()
    local ok = self:CallOnScreen(function(screen)
        return screen:GetIcon(1):SetName(5)
    end)

    lu.assertFalse(ok)
    lu.assertEquals(self:GetIconField(1, "IconName"), "INPUT_MINIGAME_FFF_A")
end

function TestMinigamesFilletKeys:test_Set_refuses_empty_name()
    local ok = self:CallOnScreen(function(screen)
        return screen:GetIcon(1):SetName("")
    end)

    lu.assertFalse(ok)
end

function TestMinigamesFilletKeys:test_Set_refuses_visible_that_is_not_boolean()
    local ok = self:CallOnScreen(function(screen)
        return screen:GetIcon(1):SetVisible("yes")
    end)

    lu.assertFalse(ok)
end

function TestMinigamesFilletKeys:test_Set_refuses_pulsing_that_is_not_boolean()
    local ok = self:CallOnScreen(function(screen)
        return screen:GetIcon(1):SetPulsing(1)
    end)

    lu.assertFalse(ok)
end

function TestMinigamesFilletKeys:test_Set_refuses_unknown_key()
    local ok = self:CallOnScreen(function(screen)
        return screen:GetIcon(1):Set("color", "red")
    end)

    lu.assertFalse(ok)
end

function TestMinigamesFilletKeys:test_Set_warns_when_value_is_refused()
    local from = #self.mock.log

    self:CallOnScreen(function(screen)
        screen:GetIcon(1):SetVisible("yes")
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "A value was refused")
end

function TestMinigamesFilletKeys:test_Set_refuses_icon_the_core_does_not_have()
    local ok, problem = self:CallExport("SetFilletKey", 7, "visible", true)

    lu.assertFalse(ok)
    lu.assertStrContains(problem, "from 1 to 6")
end

function TestMinigamesFilletKeys:test_Set_refuses_another_resource()
    local ok, problem = callCore(self.mock, "second", "SetFilletKey", 1, "visible", true)

    lu.assertFalse(ok)
    lu.assertStrContains(problem, "'first'")
    lu.assertFalse(self:GetIconField(1, "IconVisible"))
end

TestMinigamesFilletOpenRefusals = newClass(true)

--- Opens the prop screen as a consumer.
---@param resource string "first" or "second".
---@param entity any The prop.
---@return table? screen
function TestMinigamesFilletOpenRefusals:Open(resource, entity)
    return callMinigames(self.mock, resource, function(api)
        return api.OpenFillet(entity)
    end)
end

function TestMinigamesFilletOpenRefusals:test_OpenFillet_refuses_entity_that_does_not_exist()
    lu.assertNil(self:Open("first", 99))
end

function TestMinigamesFilletOpenRefusals:test_OpenFillet_refuses_entity_that_is_not_a_number()
    lu.assertNil(self:Open("first", "prop"))
end

function TestMinigamesFilletOpenRefusals:test_OpenFillet_refuses_entity_of_another_model()
    lu.assertNil(self:Open("first", CRATE))
end

function TestMinigamesFilletOpenRefusals:test_OpenFillet_warns_with_problem_when_refused()
    local from = #self.mock.log

    self:Open("first", CRATE)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "isn't a p_fivefingerfillet_rt")
end

function TestMinigamesFilletOpenRefusals:test_OpenFillet_keeps_open_screen_when_refused()
    self:Open("first", CRATE)

    lu.assertNotNil(self:GetMock("machines", MACHINE))
    lu.assertEquals(self.mock.get(ROOT .. ".Icon1.IconName"), "INPUT_MINIGAME_FFF_A")
end

function TestMinigamesFilletOpenRefusals:test_OpenFillet_refuses_when_another_resource_has_screen()
    lu.assertNil(self:Open("second", OTHER_PROP))
end

function TestMinigamesFilletOpenRefusals:test_OpenFillet_replaces_screen_of_same_resource()
    local screen = self:Open("first", OTHER_PROP)

    lu.assertNotNil(screen)
    lu.assertEquals(self.mock.get(ROOT .. ".Icon1.IconVisible"), false)
    lu.assertEquals(
        callMinigames(self.mock, "first", function(api)
            return api.GetOpenFillet().entity
        end),
        OTHER_PROP
    )
end

function TestMinigamesFilletOpenRefusals:test_OpenFillet_gives_defaults_back_when_reopened()
    callMinigames(self.mock, "first", function(api)
        api.GetFillet():GetIcon(1):SetName("INPUT_MINIGAME_FFF_B")
    end)

    self:Open("first", OTHER_PROP)
    self.mock.ticks(2)

    lu.assertEquals(self.mock.get(ROOT .. ".Icon1.IconName"), "INPUT_MINIGAME_FFF_A")
end

function TestMinigamesFilletOpenRefusals:test_OpenFillet_warns_when_core_is_stopped()
    self.mock.stop("native-minigames")
    local from = #self.mock.log

    lu.assertNil(self:Open("second", OTHER_PROP))
    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "native-minigames isn't running")
end

TestMinigamesFilletClose = newClass(true)

--- Closes the prop screen through its handle.
---@return boolean closed
function TestMinigamesFilletClose:Close()
    return self:CallOnScreen(function(screen)
        return screen:Close()
    end)
end

function TestMinigamesFilletClose:test_Close_returns_true()
    lu.assertTrue(self:Close())
end

function TestMinigamesFilletClose:test_Close_removes_container()
    self:Close()

    lu.assertNil(self.mock.get(ROOT))
end

function TestMinigamesFilletClose:test_Close_destroys_state_machine()
    self:Close()

    lu.assertNil(self:GetMock("machines", MACHINE))
end

function TestMinigamesFilletClose:test_Close_releases_flow_block()
    self:Close()
    self.mock.ticks(2)

    lu.assertTrue(self:GetMock("flows", FLOW).released)
end

function TestMinigamesFilletClose:test_Close_forgets_screen()
    self:Close()

    lu.assertNil(self:CallOnScreen(function(_, api)
        return api.GetFillet()
    end))
end

function TestMinigamesFilletClose:test_CloseFillet_returns_false_the_second_time()
    self:Close()

    lu.assertFalse(self:CallOnScreen(function(_, api)
        return api.CloseFillet()
    end))
end

function TestMinigamesFilletClose:test_CloseFillet_refuses_another_resource()
    local closed = callMinigames(self.mock, "second", function(api)
        return api.CloseFillet()
    end)

    lu.assertFalse(closed)
    lu.assertNotNil(self:GetMock("machines", MACHINE))
end

function TestMinigamesFilletClose:test_CloseFillet_does_not_reach_core_of_other_resource()
    lu.assertFalse(callCore(self.mock, "second", "CloseFillet"))
end

function TestMinigamesFilletClose:test_reopens_after_close()
    self:Close()
    self.mock.ticks(2)

    local screen = callMinigames(self.mock, "second", function(api)
        return api.OpenFillet(PROP)
    end)
    self.mock.ticks(2)

    lu.assertNotNil(screen)
    lu.assertNotNil(self:GetMock("machines", MACHINE))
end

TestMinigamesFilletLifetime = newClass(true)

local openFillet = TestMinigamesFilletLifetime.setUp

function TestMinigamesFilletLifetime:setUp()
    openFillet(self)
    self:CallOnScreen(function(screen)
        screen:GetIcon(2):Update({ name = "INPUT_MINIGAME_FFF_Y", visible = true, pulsing = true })
    end)
end

--- Starts native-minigames again after it stopped.
function TestMinigamesFilletLifetime:StartCore()
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)
end

function TestMinigamesFilletLifetime:test_removes_container_when_core_stops()
    self.mock.stop("native-minigames")

    lu.assertNil(self.mock.get(ROOT))
end

function TestMinigamesFilletLifetime:test_removes_state_machine_when_core_stops()
    self.mock.stop("native-minigames")

    lu.assertNil(self:GetMock("machines", MACHINE))
end

function TestMinigamesFilletLifetime:test_shows_screen_again_when_core_restarts()
    self.mock.stop("native-minigames")

    self:StartCore()

    lu.assertNotNil(self:GetMock("machines", MACHINE))
end

function TestMinigamesFilletLifetime:test_writes_every_key_again_when_core_restarts()
    self.mock.stop("native-minigames")

    self:StartCore()

    lu.assertEquals(self:GetIconField(2, "IconName"), "INPUT_MINIGAME_FFF_Y")
    lu.assertTrue(self:GetIconField(2, "IconVisible"))
    lu.assertTrue(self:GetIconField(2, "IconPulsing"))
    lu.assertFalse(self:GetIconField(1, "IconVisible"))
end

function TestMinigamesFilletLifetime:test_keeps_handles_working_when_core_restarts()
    self.mock.stop("native-minigames")
    self:StartCore()

    self:CallOnScreen(function(screen)
        screen:GetIcon(3):SetVisible(true)
    end)

    lu.assertTrue(self:GetIconField(3, "IconVisible"))
end

function TestMinigamesFilletLifetime:test_removes_container_when_owner_stops()
    self.mock.stop("first")

    lu.assertNil(self.mock.get(ROOT))
end

function TestMinigamesFilletLifetime:test_releases_flow_block_when_owner_stops()
    self.mock.stop("first")
    self.mock.ticks(2)

    lu.assertTrue(self:GetMock("flows", FLOW).released)
end

function TestMinigamesFilletLifetime:test_keeps_screen_when_other_resource_stops()
    self.mock.stop("second")

    lu.assertNotNil(self:GetMock("machines", MACHINE))
end

function TestMinigamesFilletLifetime:test_holds_values_while_core_is_stopped()
    self.mock.stop("native-minigames")

    local ok = self:CallOnScreen(function(screen)
        return screen:GetIcon(4):SetVisible(true)
    end)
    self:StartCore()

    lu.assertTrue(ok)
    lu.assertTrue(self:GetIconField(4, "IconVisible"))
end

TestMinigamesFilletWithTable = newClass(true)

function TestMinigamesFilletWithTable:test_shows_beside_table_hud()
    callMinigames(self.mock, "first", function(api)
        api.Open("fillet")
    end)
    self.mock.ticks(2)

    lu.assertNotNil(self:GetMock("machines", MACHINE))
    lu.assertNotNil(self:GetMock("machines", -1399811580))
end

function TestMinigamesFilletWithTable:test_closing_table_keeps_screen()
    callMinigames(self.mock, "first", function(api)
        api.Open("fillet")
    end)
    self.mock.ticks(2)

    callMinigames(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(2)

    lu.assertNotNil(self:GetMock("machines", MACHINE))
    lu.assertEquals(self.mock.get(ROOT .. ".Icon1.IconName"), "INPUT_MINIGAME_FFF_A")
end

TestMinigamesFilletCommand = newClass(true)

function TestMinigamesFilletCommand:test_native_minigames_prints_open_screen()
    local from = #self.mock.log

    Fixture.RunCommand(self.mock, "native_minigames", {}, 0)

    local text = Fixture.GetLogSince(self.mock, from)
    lu.assertStrContains(text, "The open fillet prop screen")
    lu.assertStrContains(text, "first")
end

TestMinigamesFilletNoScreenCommand = newClass(false)

function TestMinigamesFilletNoScreenCommand:test_native_minigames_prints_no_screen_when_none_open()
    local from = #self.mock.log

    Fixture.RunCommand(self.mock, "native_minigames", {}, 0)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "No minigame table is open")
    lu.assertNil(Fixture.GetLogSince(self.mock, from):find("fillet prop screen", 1, true))
end

os.exit(lu.LuaUnit.run())
