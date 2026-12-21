-- Integration tests for example-roles, run against the mock with native-roles:
-- its three roles, the XP, money and unlocks its server decides through
-- /roles_admin, claiming and buying through /roles, its saved states and
-- native-roles restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Support = require("support.roles")

local EXAMPLE <const> = "example-roles"
local FOLDER <const> = "resources/[examples]/example-roles/"

-- The example's shared files, which load before each side's own
local SHARED <const> = {
    FOLDER .. "namespace.lua",
    FOLDER .. "config.lua",
    FOLDER .. "shared/roles.lua",
}

--- Gets the shared files followed by a side's own.
---@param files string[]
---@return string[]
local function withShared(files)
    local all = table.move(SHARED, 1, #SHARED, 1, {})
    return table.move(files, 1, #files, #all + 1, all)
end

local Roles = Support.NewClass()

--- Starts native-lib, native-roles and example-roles with its server side.
---@return table roles The fixture.
local function startExample()
    local self = Support.Start(Roles)
    self.mock.globals.GetPlayerIdentifierByType = function(player)
        return "license:" .. tostring(player)
    end

    self.mock.startServer(
        EXAMPLE,
        withShared({
            "resources/native-lib/server/init.lua",
            "resources/native-roles/server/api.lua",
            FOLDER .. "server/main.lua",
        })
    )
    self:StartClient()
    return self
end

--- Starts the example's client side and runs ten frames.
function Roles:StartClient()
    self.mock.start(
        EXAMPLE,
        withShared({
            "resources/native-lib/client/init.lua",
            "resources/native-roles/client/api.lua",
            FOLDER .. "client/main.lua",
        })
    )
    self.mock.ticks(10)
end

--- Calls a NativeRoles function as the example.
---@param name string The function.
---@param ... any Its arguments.
---@return any ...
function Roles:Api(name, ...)
    local arguments = table.pack(...)
    return Fixture.CallApi(self.mock, EXAMPLE, "NativeRoles", function(api)
        return api[name](table.unpack(arguments, 1, arguments.n))
    end)
end

--- Calls a method of a handle as the example.
---@param handle table The handle.
---@param method string The method.
---@param ... any Its arguments.
---@return any ...
function Roles:Call(handle, method, ...)
    return self:CallAs(EXAMPLE, handle, method, ...)
end

--- Gets one of the example's roles.
---@param id string
---@return table? role
function Roles:Role(id)
    return self:Api("GetRole", id)
end

--- Runs /roles_admin from the server console on the mock's player, then ten
--- frames.
---@param ... string Its arguments.
function Roles:Admin(...)
    local arguments = { ... }
    arguments[#arguments + 1] = "@" .. self.mock.serverId
    Fixture.RunCommand(self.mock, "roles_admin", arguments, 10)
end

--- Runs /roles with arguments, then ten frames.
---@param ... string Its arguments.
function Roles:RunRoles(...)
    Fixture.RunCommand(self.mock, "roles", { ... }, 10)
end

--- Closes the app at once.
function Roles:CloseNow()
    self:Api("Close")
    self.mock.ticks(2)
end

--- Makes a test class whose tests start from a fresh fixture, with setup run
--- on it.
---@param setup function? Gets the fixture.
---@return table class
local function newClass(setup)
    local class = {}
    function class:setUp()
        self.roles = startExample()
        if setup then
            setup(self.roles)
        end
    end
    function class:tearDown()
        local mock = self.roles.mock
        -- The class outlives its tests: let the mock go
        self.roles = nil
        Fixture.AssertNoErrors(mock)
    end
    return class
end

-- ===================================================================
-- The example's roles
-- ===================================================================

TestExampleRolesStart = newClass()

function TestExampleRolesStart:test_adds_three_roles()
    lu.assertEquals(#self.roles:Api("GetRoles"), 3)
end

function TestExampleRolesStart:test_every_reward_and_kit_item_has_image()
    -- Arrange
    local missing = {}
    local checked = 0

    -- Act
    for _, role in ipairs(self.roles:Api("GetRoles")) do
        for number = 1, self.roles:Call(role, "Get", "rankCount") do
            local rank = self.roles:Call(role, "GetRank", number)
            if self.roles:Call(rank, "Get", "label") then
                checked = checked + 1
                if not self.roles:Call(rank, "Get", "image") then
                    missing[#missing + 1] = role.id .. " rank " .. number
                end
            end
        end
        for _, item in ipairs(self.roles:Call(role, "GetKitItems")) do
            checked = checked + 1
            if not self.roles:Call(item, "Get", "image") then
                missing[#missing + 1] = role.id .. " kit " .. item.id
            end
        end
    end

    -- Assert
    lu.assertTrue(checked > 0)
    lu.assertEquals(missing, {})
end

function TestExampleRolesStart:test_trader_is_open_and_new()
    local roles = self.roles
    local trader = roles:Role("trader")

    lu.assertFalse(roles:Call(trader, "GetLocked"))
    lu.assertTrue(roles:Call(trader, "GetNew"))
end

function TestExampleRolesStart:test_collector_is_locked_with_gold_price()
    local roles = self.roles
    local collector = roles:Role("collector")

    lu.assertTrue(roles:Call(collector, "GetLocked"))
    lu.assertEquals(roles:Call(collector, "GetUnlockPrice").gold, 15)
end

function TestExampleRolesStart:test_card_bar_is_next_rank_xp()
    local roles = self.roles
    local trader = roles:Role("trader")

    lu.assertEquals(roles:Call(trader, "GetProgressMax"), 1000)
    lu.assertEquals(roles:Call(trader, "GetProgress"), 0)
end

-- ===================================================================
-- XP
-- ===================================================================

TestExampleRolesXp = newClass(function(roles)
    roles:Admin("xp", "trader", "2500")
    roles.trader = roles:Role("trader")
end)

function TestExampleRolesXp:test_xp_sets_rank_and_bar()
    local roles = self.roles
    local trader = roles.trader

    lu.assertEquals(roles:Call(trader, "Get", "rank"), 2)
    lu.assertEquals(roles:Call(trader, "GetProgress"), 250)
    lu.assertEquals(roles:Call(trader, "GetProgressMax"), 1500)
end

function TestExampleRolesXp:test_reaching_rank_gives_its_reward()
    local roles = self.roles
    local rank = roles:Call(roles.trader, "GetRank", 1)

    lu.assertTrue(roles:Call(rank, "GetGiven"))
    lu.assertEquals(roles:Call(rank, "GetStatus"), "complete")
end

function TestExampleRolesXp:test_next_rank_is_current()
    local roles = self.roles
    local rank = roles:Call(roles.trader, "GetRank", 3)

    lu.assertEquals(roles:Call(rank, "GetStatus"), "current")
end

function TestExampleRolesXp:test_kit_item_unlocks_at_its_rank()
    local roles = self.roles
    local apple = roles:Call(roles.trader, "GetKitItem", "apple")

    lu.assertTrue(roles:Call(apple, "GetUnlocked"))
end

function TestExampleRolesXp:test_server_shows_rank_up_toast()
    local toast = self.roles.mock.toasts[#self.roles.mock.toasts]

    lu.assertEquals(toast.title, "Trader Rank Up")
    lu.assertEquals(toast.text, "Rank 2")
end

function TestExampleRolesXp:test_saves_states_in_kvp()
    local kvp = self.roles.mock.kvp["server:" .. EXAMPLE]

    lu.assertNotNil(kvp)
    lu.assertNotNil(kvp["example-roles:license:" .. self.roles.mock.serverId])
end

-- ===================================================================
-- A role's page
-- ===================================================================

TestExampleRolesPage = newClass(function(roles)
    roles:Admin("xp", "trader", "2500")
    roles.trader = roles:Role("trader")
    roles:RunRoles("trader")
end)

function TestExampleRolesPage:test_roles_command_opens_role_page()
    lu.assertTrue(self.roles:Api("IsOpen"))
    lu.assertEquals(self.roles:Page("roleGoogleName"), "Trader")
end

function TestExampleRolesPage:test_opening_role_page_takes_star_off()
    lu.assertFalse(self.roles:Call(self.roles.trader, "GetNew"))
end

function TestExampleRolesPage:test_claiming_through_server_owns_item()
    local roles = self.roles

    roles:Send("ITEM_SELECTED", "RP_UI_EVENT_KIT_INVENTORY_ITEM", Support.PAGE .. ".kit_item_1")
    roles.mock.ticks(10)

    lu.assertTrue(roles:Call(roles:Call(roles.trader, "GetKitItem", "apple"), "GetOwned"))
end

function TestExampleRolesPage:test_server_refusal_shows_as_tooltip()
    local roles = self.roles
    roles:Admin("money", "0", "0")

    roles:Send("ITEM_SELECTED", "RP_UI_EVENT_KIT_INVENTORY_ITEM", Support.PAGE .. ".kit_item_2")
    roles.mock.ticks(10)

    lu.assertEquals(roles:Root("tooltip_raw_text"), "You can't afford this.")
end

--- Focuses each card, rank or kit item and gives back the ones that leave the
--- tooltip (the footer) empty.
---@param roles table The fixture.
---@param path string The containers' path, with %d for their number.
---@return string[] empty
---@return integer focused How many were focused.
local function findEmptyFooters(roles, path)
    local empty = {}
    local focused = 0
    for index = 1, 40 do
        local container = path:format(index)
        local record = roles.mock.get(container)
        if type(record) == "table" then
            focused = focused + 1
            roles:Send("ITEM_FOCUSED", 0, container)
            if (roles:Root("tooltip_raw_text") or "") == "" then
                empty[#empty + 1] = container
            end
        end
    end

    return empty, focused
end

function TestExampleRolesPage:test_every_rank_shows_footer()
    local empty, focused = findEmptyFooters(self.roles, Support.PAGE .. ".rank_item_%d")

    lu.assertTrue(focused > 0)
    lu.assertEquals(empty, {})
end

function TestExampleRolesPage:test_every_kit_item_shows_footer()
    local empty, focused = findEmptyFooters(self.roles, Support.PAGE .. ".kit_item_%d")

    lu.assertTrue(focused > 0)
    lu.assertEquals(empty, {})
end

TestExampleRolesSelect = newClass(function(roles)
    roles:RunRoles()
end)

function TestExampleRolesSelect:test_every_role_card_shows_footer()
    local empty, focused = findEmptyFooters(self.roles, Support.SELECT .. ".role_card_%d")

    lu.assertTrue(focused > 0)
    lu.assertEquals(empty, {})
end

-- ===================================================================
-- Money and unlocking
-- ===================================================================

TestExampleRolesMoney = newClass(function(roles)
    roles.collector = roles:Role("collector")
    roles:Admin("money", "0", "0")
end)

function TestExampleRolesMoney:test_grays_out_unlock_wallet_cannot_pay()
    lu.assertFalse(self.roles:Call(self.roles.collector, "Get", "unlockEnabled"))
end

function TestExampleRolesMoney:test_refused_unlock_leaves_role_locked()
    local roles = self.roles
    roles:RunRoles()

    roles:Send("ITEM_SELECTED", "RP_UI_EVENT_ROLE_CARD_UNLOCK_ROLE", Support.SELECT .. ".role_card_2")
    roles.mock.ticks(10)

    lu.assertTrue(roles:Call(roles.collector, "GetLocked"))
end

function TestExampleRolesMoney:test_unlock_prompt_lights_once_wallet_can_pay()
    self.roles:Admin("money", "100", "20")

    lu.assertNil(self.roles:Call(self.roles.collector, "Get", "unlockEnabled"))
end

function TestExampleRolesMoney:test_unlocking_role_opens_it()
    local roles = self.roles

    roles:Admin("unlock", "collector")

    lu.assertFalse(roles:Call(roles.collector, "GetLocked"))
    lu.assertFalse(roles:Call(roles.collector, "GetUnlockPrice"))
end

function TestExampleRolesMoney:test_sets_own_text_once_every_rank_is_complete()
    local roles = self.roles

    roles:Admin("rank", "trader", "20")

    lu.assertEquals(roles:Call(roles:Role("trader"), "GetProgressText"), "Rank 20 Complete")
end

-- ===================================================================
-- native-roles restarting
-- ===================================================================

TestExampleRolesRestart = newClass(function(roles)
    roles:Admin("rank", "trader", "20")
    roles:RunRoles()
    roles.mock.stop("native-roles")
end)

--- Starts native-roles again with the app left running, as example-roles
--- runs on.
function TestExampleRolesRestart:Restart()
    local roles = self.roles
    roles.app.running = true
    Fixture.StartResource(roles.mock, "resources/native-roles")
    roles.mock.trigger("onClientResourceStart", "native-roles")
    roles.mock.ticks(10)
end

function TestExampleRolesRestart:test_stopping_native_roles_closes_app()
    lu.assertFalse(self.roles.app.running)
end

function TestExampleRolesRestart:test_starting_native_roles_closes_app_left_running()
    self:Restart()

    lu.assertFalse(self.roles.app.running)
end

function TestExampleRolesRestart:test_example_adds_roles_again()
    self:Restart()

    local roles = self.roles
    local trader = roles:Role("trader")
    lu.assertNotNil(trader)
    lu.assertEquals(roles:Call(trader, "Get", "rank"), 20)
end

os.exit(lu.LuaUnit.run())
