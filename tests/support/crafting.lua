-- Helpers for the tests of the crafting menu: its fields and rows, its prompts
-- found by their controls, and the player's input as the UI and prompts send it

local lu = require("luaunit")

local CraftingMenu = {}

-- The control each of the menu's prompts is made on, by prompt
local CONTROLS <const> = {
    leave = "INPUT_GAME_MENU_CANCEL",
    craft = "INPUT_GAME_MENU_ACCEPT",
    filter = "INPUT_GAME_MENU_EXTRA_OPTION",
    variants = "INPUT_GAME_MENU_LEFT",
    effects = "INPUT_GAME_MENU_OPTION",
    quantity = "INPUT_GAME_MENU_LS",
}

local RECIPES <const> = "CraftingDatastore.recipes"

--- Reads a field of the crafting datastore.
---@param Mock table The mock.
---@param path string The path under CraftingDatastore.
---@return any
function CraftingMenu.Read(Mock, path)
    return Mock.get("CraftingDatastore." .. path)
end

--- Gets the recipe rows shown, in order, each as { path, handle, label }.
---@param Mock table The mock.
---@return table[] rows
function CraftingMenu.GetRows(Mock)
    local list = Mock.get(RECIPES)
    if type(list) ~= "table" then return {} end

    local names = {}
    for name, id in pairs(list.children) do
        names[id] = name
    end

    local rows = {}
    for index, item in ipairs(list.items) do
        local path = RECIPES .. "." .. names[item.entry]
        rows[index] = {
            path = path,
            handle = item.entry,
            label = Mock.text(Mock.get(path .. ".name")),
        }
    end

    return rows
end

--- Gets the labels of the rows shown, in order, joined by commas.
---@param Mock table The mock.
---@return string
function CraftingMenu.GetRowLabels(Mock)
    local labels = {}
    for index, row in ipairs(CraftingMenu.GetRows(Mock)) do
        labels[index] = tostring(row.label)
    end

    return table.concat(labels, ",")
end

--- Finds the row whose item has a label.
---@param Mock table The mock.
---@param label string
---@return integer? index
---@return table? row
function CraftingMenu.FindRow(Mock, label)
    for index, row in ipairs(CraftingMenu.GetRows(Mock)) do
        if row.label == label then return index, row end
    end

    return nil
end

--- Reads a field of the row whose item has a label.
---@param Mock table The mock.
---@param label string
---@param name string The field.
---@return any
function CraftingMenu.ReadRow(Mock, label, name)
    local _, row = CraftingMenu.FindRow(Mock, label)
    return row and Mock.get(row.path .. "." .. name)
end

--- Gets one of the menu's prompts as the mock keeps it: the newest one made on
--- its control and not deleted.
---@param Mock table The mock.
---@param name string leave, craft, filter, variants, effects or quantity.
---@return table? prompt visible, enabled, text, completed.
function CraftingMenu.GetPrompt(Mock, name)
    local control = Mock.u32(Mock.joaat(CONTROLS[name]))
    for id = #Mock.prompts, 1, -1 do
        local prompt = Mock.prompts[id]
        if prompt.control == control and not prompt.deleted then return prompt end
    end

    return nil
end

--- Gets the label one of the menu's prompts shows.
---@param Mock table The mock.
---@param name string The prompt.
---@return string? label
function CraftingMenu.GetPromptLabel(Mock, name)
    local prompt = CraftingMenu.GetPrompt(Mock, name)
    return prompt and Mock.varText[prompt.text]
end

--- Uses a prompt, as the player pressing its control.
---@param Mock table The mock.
---@param name string The prompt.
function CraftingMenu.Press(Mock, name)
    local prompt = CraftingMenu.GetPrompt(Mock, name)
    lu.assertNotNil(prompt, name .. " prompt exists")
    prompt.completed = true
    Mock.ticks(1)
    prompt.completed = false
    Mock.ticks(3)
end

--- Posts a UI event to the crafting channel, then runs three frames.
---@param Mock table The mock.
---@param event string
---@param options table? hash, datastore, intParam.
function CraftingMenu.Send(Mock, event, options)
    options = options or {}
    Mock.PostUiEvent("CRAFTING_MENU", {
        event = event,
        hash = options.hash,
        datastore = options.datastore,
        intParam = options.intParam,
    })
    Mock.ticks(3)
end

--- Focuses a recipe's row, as the UI does when the player moves to it.
---@param Mock table The mock.
---@param label string The label of the row's item.
function CraftingMenu.Focus(Mock, label)
    local index, row = CraftingMenu.FindRow(Mock, label)
    lu.assertNotNil(index, label .. " has a row")
    CraftingMenu.Send(Mock, "ITEM_FOCUSED", { datastore = row.handle, intParam = index - 1 })
end

--- Moves to a filter tab, as the UI does.
---@param Mock table The mock.
---@param index integer 1-based.
function CraftingMenu.GoToTab(Mock, index)
    Mock.set("CraftingDatastore.filterIndex", index - 1)
    CraftingMenu.Send(Mock, "TAB_PAGE_INCREMENT")
end

--- Gets the transitions the CRAFTING state machine was asked for.
---@param Mock table The mock.
---@return integer[] transitions Unsigned hashes; empty without the machine.
function CraftingMenu.GetTransitions(Mock)
    local machine = Mock.machines[Mock.u32(Mock.joaat("CRAFTING"))]
    return machine and machine.transitions or {}
end

--- Runs frames until the menu comes back after a craft, then two more.
---@param Mock table The mock.
function CraftingMenu.FinishCraft(Mock)
    local restore = Mock.u32(Mock.joaat("RESTORE_MENU"))
    local from = #CraftingMenu.GetTransitions(Mock)
    for _ = 1, 100 do
        Mock.tick()
        local transitions = CraftingMenu.GetTransitions(Mock)
        if #transitions > from and transitions[#transitions] == restore then
            break
        end
    end

    Mock.ticks(2)
end

return CraftingMenu
