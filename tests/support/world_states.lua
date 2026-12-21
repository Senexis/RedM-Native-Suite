-- Helpers for the tests of example-world-states, on a world from
-- tests/support/examples.lua: its namespaces, finding rows by label, the
-- confirm dialog, searches and the server's changes

local lu = require("luaunit")
local Examples = require("support.examples")

local WorldStates = {}

local RESOURCE <const> = "example-world-states"

--- Starts example-world-states in a fresh world and lets the defaults apply,
--- a few calls a frame once the server answers.
---@return table world
function WorldStates.Start()
    local world = Examples.Start({ RESOURCE })
    world.Mock.ticks(400)
    return world
end

--- Gets the example's namespace, ExampleWorldStates.
---@param world table
---@return table
function WorldStates.Get(world)
    return world.environments[RESOURCE].ExampleWorldStates
end

--- Gets the example's copy of the NativeShop API.
---@param world table
---@return table
function WorldStates.GetShop(world)
    return world.environments[RESOURCE].NativeShop
end

--- Gets an entry by its id.
---@param world table
---@param id string
---@return table entry
function WorldStates.GetEntry(world, id)
    return WorldStates.Get(world).States.byId[id]
end

--- Gets the values the server changed from the defaults, as it sent them to
--- the client.
---@param world table
---@return table
function WorldStates.GetOverrides(world)
    return WorldStates.Get(world).Effects.GetOverrides()
end

--- Has the server change an entry, as another admin would.
---@param world table
---@param id string
---@param value any
function WorldStates.ServerSet(world, id, value)
    world.Mock.spawn(RESOURCE, function()
        WorldStates.GetShop(world).Request("set", id, value)
    end)
    world.Mock.ticks(10)
end

--- Gets the first map piece an entry's effects load or remove, and whether
--- they load it.
---@param effects table
---@return integer? hash
---@return boolean? on
function WorldStates.GetFirstIpl(effects)
    local hash = next(effects.ipls or {})
    return hash, hash and effects.ipls[hash]
end

--- Gets the text a value row's stepper shows.
---@param world table
---@param row integer The row, from 0.
---@return string?
function WorldStates.GetStepperText(world, row)
    local fields = world.Mock.player.row(row)
    return fields and fields.uiItemStepperText and world.Mock.text(fields.uiItemStepperText)
end

--- Gets the description on screen.
---@param world table
---@return string
function WorldStates.GetDescription(world)
    return tostring(world.Mock.text(world.Get("Scene.ItemDescription.Text")))
end

--- Focuses the row with a label in the menu on screen, failing when there is
--- none. Rows out of view aren't drawn, so it also looks in the menu's items.
---@param world table
---@param label string
---@return integer row The row, from 0.
function WorldStates.FocusLabel(world, label)
    local Mock = world.Mock
    for row = 0, (Mock.shopApp.size or 0) - 1 do
        if Mock.player.rowLabel(row) == label then
            world.Focus(row)
            return row
        end
    end

    local labels = {}
    Mock.run(RESOURCE, function()
        local shop = WorldStates.GetShop(world)
        local menu = shop.GetCurrent()
        for index, item in ipairs(menu and menu:GetItems() or {}) do
            labels[index] = shop.ToString(item:Get("label"))
        end
    end)
    -- The Search row the menu shows on top is not one of its items
    local offset = Mock.player.rowLabel(0) == "Search" and #labels < (Mock.shopApp.size or 0) and 1 or 0
    for index, itemLabel in ipairs(labels) do
        if itemLabel == label then
            world.Focus(index - 1 + offset)
            return index - 1 + offset
        end
    end

    lu.fail(("No row %s in %s"):format(label, tostring(Mock.player.title())))
end

--- Opens the row with a label and lets the menu it opens settle.
---@param world table
---@param label string
function WorldStates.OpenLabel(world, label)
    WorldStates.FocusLabel(world, label)
    world.Press("select")
    world.Mock.ticks(6)
end

--- Says Yes to the dialog a Switch or Reset All asks first, failing unless
--- it starts on No.
---@param world table
function WorldStates.Confirm(world)
    local Mock = world.Mock
    Mock.ticks(10)
    lu.assertEquals(Mock.player.rowLabel(0), "Yes")
    lu.assertEquals(Mock.shopApp.focus, 1)
    Mock.player.focus(0)
    Mock.ticks(4)
    world.Press("select")
    Mock.ticks(10)
end

--- Switches to a mode's row on the main menu, says Yes and waits until the
--- world matches the values.
---@param world table
---@param label string "Story Start", "Endless Summer" or "Online Defaults".
function WorldStates.Switch(world, label)
    WorldStates.FocusLabel(world, label)
    world.Press("option")
    WorldStates.Confirm(world)
    WorldStates.WaitApplied(world)
end

--- Waits until the world matches the values.
---@param world table
function WorldStates.WaitApplied(world)
    for _ = 1, 400 do
        world.Mock.ticks(10)
        if WorldStates.Get(world).Effects.GetPending() == 0 then return end
    end
end

--- Opens Search from the main menu and searches for a text.
---@param world table
---@param text string
function WorldStates.Search(world, text)
    WorldStates.OpenLabel(world, "Search")
    world.keyboard.text = text
    world.Focus(0)
    world.Press("select")
    world.Mock.ticks(30)
end

--- Gives or takes the worldstates ace and has the shop check it again.
---@param world table
---@param allowed boolean
function WorldStates.SetAce(world, allowed)
    world.Mock.aces.worldstates = allowed
    world.Mock.run(RESOURCE, function()
        WorldStates.GetShop(world).CheckPermissions()
    end)
    world.Mock.ticks(4)
end

--- Gets the right text of a row of the menu on screen from its items, as rows
--- out of view aren't drawn.
---@param world table
---@param label string
---@return string?
function WorldStates.GetItemRightText(world, label)
    local text
    world.Mock.run(RESOURCE, function()
        local shop = WorldStates.GetShop(world)
        for _, item in ipairs(shop.GetCurrent():GetItems()) do
            if shop.ToString(item:Get("label")) == label then
                text = shop.ToString(item:Get("rightText"))
            end
        end
    end)

    return text
end

return WorldStates
