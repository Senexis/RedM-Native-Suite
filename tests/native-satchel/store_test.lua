-- Integration tests for native-satchel's items, tabs and folders as a consumer
-- resource gives them, run against the mock with example-satchel: refused keys,
-- counts, unset, every setter form on item, tab and folder handles, and a
-- resource stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")

local API <const> = "resources/native-satchel/client/api.lua"

-- The consumer's rope, by a number id
local ROPE <const> = 1

--- Calls body as "other", with its NativeSatchel.
---@param Mock table The mock.
---@param body function Gets NativeSatchel.
---@return any ... What body returns.
local function callOther(Mock, body)
    return Fixture.CallApi(Mock, "other", "NativeSatchel", body)
end

TestSatchelStore = {}

function TestSatchelStore:setUp()
    self.mock = Fixture.NewMock()
    require("mocks.satchel").Install(self.mock)
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-satchel")
    Fixture.StartResource(self.mock, "resources/[examples]/example-satchel")
    self.mock.start("other", { API })
    self.mock.ticks(2)
    self.from = #self.mock.log
    callOther(self.mock, function(api)
        return api.AddItem({ id = ROPE, count = 2, label = "Rope", order = "first", nope = true })
    end)
end

function TestSatchelStore:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Gets the rope as native-satchel keeps it, through its GetItem export.
---@return table? item
function TestSatchelStore:GetRope()
    local exports = self.mock.resources.other.env.exports
    return self.mock.run("other", function()
        return exports["native-satchel"]:GetItem(ROPE)
    end)
end

--- Calls body as "other" with the rope's handle.
---@param body function Gets the handle.
---@return any ... What body returns.
function TestSatchelStore:OnRope(body)
    return callOther(self.mock, function(api)
        return body(api.GetItemHandle(ROPE))
    end)
end

function TestSatchelStore:test_AddItem_warns_about_key_of_wrong_kind()
    lu.assertStrContains(Fixture.GetLogSince(self.mock, self.from), "wrong kind")
end

function TestSatchelStore:test_AddItem_takes_number_id()
    lu.assertEquals(self:GetRope().label, "Rope")
end

function TestSatchelStore:test_ChangeCount_never_goes_below_zero()
    local count = callOther(self.mock, function(api)
        return api.ChangeCount(ROPE, -5)
    end)

    lu.assertEquals(count, 0)
end

function TestSatchelStore:test_UpdateItem_unset_clears_key()
    callOther(self.mock, function(api)
        return api.UpdateItem(ROPE, { label = api.unset, count = 4 })
    end)

    lu.assertNil(self:GetRope().label)
    lu.assertEquals(self:GetRope().count, 4)
end

function TestSatchelStore:test_item_takes_color_of_its_own()
    callOther(self.mock, function(api)
        return api.UpdateItem(ROPE, { color = "COLOR_RED" })
    end)

    lu.assertEquals(self:GetRope().color, "COLOR_RED")
end

function TestSatchelStore:test_AddCategory_refuses_another_resource_tab_id()
    local ok = callOther(self.mock, function(api)
        return api.AddCategory({ id = "example_quest", title = "Mine" })
    end)

    lu.assertFalse(ok)
end

function TestSatchelStore:test_GetItemHandle_gives_item_handle()
    local id = self:OnRope(function(rope)
        return rope and rope.id
    end)

    lu.assertEquals(id, ROPE)
end

function TestSatchelStore:test_item_Set_key_sets_key()
    self:OnRope(function(rope)
        return rope:SetLabel("Lasso")
    end)

    lu.assertEquals(self:GetRope().label, "Lasso")
end

function TestSatchelStore:test_item_Set_table_sets_keys()
    self:OnRope(function(rope)
        return rope:Set({ color = "COLOR_BLUE", tip = "Strong" })
    end)

    lu.assertEquals(self:GetRope().color, "COLOR_BLUE")
    lu.assertEquals(self:GetRope().tip, "Strong")
end

function TestSatchelStore:test_item_SetCount_sets_count()
    self:OnRope(function(rope)
        return rope:SetCount(6)
    end)

    lu.assertEquals(self:GetRope().count, 6)
end

function TestSatchelStore:test_item_Set_key_nil_clears_key()
    self:OnRope(function(rope)
        rope:Set({ tip = "Strong" })
        return rope:Set("tip", nil)
    end)

    lu.assertNil(self:GetRope().tip)
end

function TestSatchelStore:test_item_Get_key_reads_key_back()
    local label = self:OnRope(function(rope)
        rope:SetLabel("Lasso")
        return rope:GetLabel()
    end)

    lu.assertEquals(label, "Lasso")
end

function TestSatchelStore:test_item_ChangeCount_adds_to_count()
    local count = self:OnRope(function(rope)
        rope:SetCount(6)
        return rope:ChangeCount(-1)
    end)

    lu.assertEquals(count, 5)
end

function TestSatchelStore:test_AddCategory_gives_tab_handle()
    local id = callOther(self.mock, function(api)
        local tab = api.AddCategory({ id = "other_tab", title = "Mine" })
        return type(tab) == "table" and tab.id
    end)

    lu.assertEquals(id, "other_tab")
end

function TestSatchelStore:test_tab_Set_key_and_Get_key_round_trip()
    local title = callOther(self.mock, function(api)
        local tab = api.AddCategory({ id = "other_tab", title = "Mine" })
        tab:SetTitle("Ours")
        return tab:GetTitle()
    end)

    lu.assertEquals(title, "Ours")
end

function TestSatchelStore:test_AddFolder_gives_folder_handle()
    local id = callOther(self.mock, function(api)
        api.AddCategory({ id = "other_tab", title = "Mine" })
        local folder = api.AddFolder({ id = "other_folder", category = "other_tab", label = "Box" })
        return type(folder) == "table" and folder.id
    end)

    lu.assertEquals(id, "other_folder")
end

function TestSatchelStore:test_folder_Set_table_and_Get_key_round_trip()
    local label = callOther(self.mock, function(api)
        api.AddCategory({ id = "other_tab", title = "Mine" })
        local folder = api.AddFolder({ id = "other_folder", category = "other_tab", label = "Box" })
        folder:Set({ label = "Crate" })
        return folder:Get("label")
    end)

    lu.assertEquals(label, "Crate")
end

function TestSatchelStore:test_removed_tab_has_no_handle()
    local tab = callOther(self.mock, function(api)
        local added = api.AddCategory({ id = "other_tab", title = "Mine" })
        local folder = api.AddFolder({ id = "other_folder", category = "other_tab", label = "Box" })
        folder:Remove()
        added:Remove()
        return api.GetCategoryHandle("other_tab")
    end)

    lu.assertNil(tab)
end

function TestSatchelStore:test_resource_that_stops_takes_its_items()
    self.mock.stop("other")
    self.mock.start("other", { API })

    lu.assertNil(self:GetRope())
end

os.exit(lu.LuaUnit.run())
