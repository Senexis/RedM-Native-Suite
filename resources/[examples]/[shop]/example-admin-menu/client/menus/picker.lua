-- Picking a weapon, horse or vehicle from the lists in client/models.lua: a
-- menu of groups (such as Revolvers or Arabian) with a search over every model,
-- one of the models in a group, and a row to type any other name

local Admin <const> = ExampleAdminMenu.Admin

-- What was typed last on each list's keyboard, by list id
local lastTyped = {}

-- Each list: its title, what its search calls the models, the models from
-- client/models.lua, the Select prompt, the keyboard's title and first text, and
-- what picking a model does
-- pick gets the model's name, its label and the context the picker opened with,
-- and gives back whether it worked and what to show
local PICKERS <const> = {
    weapons = {
        title = NativeShop.GetText("picker.weapons.title"),
        searchName = NativeShop.GetText("picker.weapons.searchName"),
        groups = Admin.WEAPONS,
        prompt = NativeShop.GetText("picker.weapons.prompt"),
        typeTitle = NativeShop.GetText("picker.weapon.typeTitle"),
        typeDefault = "WEAPON_REVOLVER_CATTLEMAN",
        typeDescription = NativeShop.GetText("picker.weapon.typeDescription"),
        pick = function(model, label, context)
            return Admin.RunWeapons(context, "give", model, label)
        end,
    },
    horses = {
        title = NativeShop.GetText("picker.horses.title"),
        searchName = NativeShop.GetText("picker.horses.searchName"),
        groups = Admin.HORSES,
        prompt = NativeShop.GetText("picker.horses.prompt"),
        typeTitle = NativeShop.GetText("picker.horse.typeTitle"),
        typeDefault = "a_c_horse_arabian_white",
        typeDescription = NativeShop.GetText("picker.horse.typeDescription"),
        pick = function(model, label)
            local ok, problem = Admin.Spawn(model)
            return ok, ok and NativeShop.GetText("picker.spawned", { label = label }) or problem
        end,
    },
    vehicles = {
        title = NativeShop.GetText("picker.vehicles.title"),
        searchName = NativeShop.GetText("picker.vehicles.searchName"),
        groups = Admin.VEHICLES,
        prompt = NativeShop.GetText("picker.horses.prompt"),
        typeTitle = NativeShop.GetText("picker.vehicle.typeTitle"),
        typeDefault = "wagon02x",
        typeDescription = NativeShop.GetText("picker.vehicle.typeDescription"),
        pick = function(model, label)
            local ok, problem = Admin.Spawn(model)
            return ok, ok and NativeShop.GetText("picker.spawned", { label = label }) or problem
        end,
    },
}

--- Opens a list to pick from.
---@param list string "weapons", "horses" or "vehicles".
---@param target table? The context picking hands on, such as the weapon's player.
function Admin.OpenPicker(list, target)
    NativeShop.GoTo("admin_pick_groups", { context = { list = list, target = target or {} } })
end

--- Counts the models in a list.
---@param groups table[] The list's groups.
---@return integer count
local function countModels(groups)
    local count = 0
    for _, group in ipairs(groups) do
        count = count + #group.models
    end

    return count
end

--- Creates the row of one model, which picks it.
---@param picker table The list, from PICKERS.
---@param context table The picker's context.
---@param id string The row's id.
---@param model string The model's name.
---@param label string What the menu calls it.
---@param group string? The group's label, shown on the right in search results.
---@return table row
local function createModelRow(picker, context, id, model, label, group)
    return {
        id = id,
        label = label,
        search = { model, group },
        rightText = group,
        description = NativeShop.GetText("picker.itsModelNameIs", { model = model }),
        tooltip = NativeShop.GetText("picker.tooltip"),
        prompts = { select = picker.prompt },
        onSelect = function()
            return picker.pick(model, label, context.target)
        end,
    }
end

--- Gets the rows of every model in a list, for its search to filter by label or
--- model name.
---@param picker table The list, from PICKERS.
---@param context table The picker's context.
---@return table[] rows
local function getModelRows(picker, context)
    local rows = {}
    for groupIndex, group in ipairs(picker.groups) do
        for index, entry in ipairs(group.models) do
            rows[#rows + 1] = createModelRow(picker, context, ("found_%d_%d"):format(groupIndex, index), entry[1], entry[2], group.label)
        end
    end

    return rows
end

NativeShop.CreateMenu({
    id = "admin_pick_groups",
    permission = "admin",
    title = NativeShop.GetText("picker.adminPickGroups.title"),
    scene = "description_no_price",
    search = true,
    items = function(event)
        local context = event.context or {}
        local picker = PICKERS[context.list]
        if not picker then return {} end

        -- Every model while searching, for the search to filter, else one row per group,
        -- which opens its models
        local rows = event.search and getModelRows(picker, context) or {}
        for index, group in ipairs(event.search and {} or picker.groups) do
            rows[#rows + 1] = {
                id = "group_" .. index,
                label = group.label,
                number = #group.models,
                description = NativeShop.GetText("picker.thereAreToPick", {
                    count = #group.models,
                }),
                tooltip = NativeShop.GetText("picker.group.tooltip"),
                onSelect = function()
                    NativeShop.GoTo("admin_pick_models", {
                        context = { list = context.list, group = index, target = context.target },
                    })
                end,
            }
        end

        -- Then the row to type any other name
        rows[#rows + 1] = {
            id = "type",
            label = NativeShop.GetText("picker.type.label"),
            search = false,
            description = picker.typeDescription,
            tooltip = Admin.KEYBOARD_TOOLTIP,
            prompts = { select = picker.prompt },
            onSelect = function()
                local model = Admin.AskText({
                    title = picker.typeTitle,
                    type = "filename",
                    default = lastTyped[context.list] or picker.typeDefault,
                })
                if not model then return end

                lastTyped[context.list] = model
                return picker.pick(model, model, context.target)
            end,
        }

        return rows
    end,
    onEnter = function(event)
        local context = event.context or {}
        local picker = PICKERS[context.list]
        if not picker then return end

        event.menu:Update({ title = picker.title, search = { name = picker.searchName } })
        event.menu:SetSubtitle(NativeShop.GetText("picker.toPickFrom", {
            count = countModels(picker.groups),
        }))
    end,
})

NativeShop.CreateMenu({
    id = "admin_pick_models",
    permission = "admin",
    title = NativeShop.GetText("picker.adminPickGroups.title"),
    scene = "description_no_price",
    parent = "admin_pick_groups",
    items = function(event)
        local context = event.context or {}
        local picker = PICKERS[context.list]
        local group = picker and picker.groups[context.group]
        if not group then return {} end

        local rows = {}
        for index, entry in ipairs(group.models) do
            rows[index] = createModelRow(picker, context, "model_" .. index, entry[1], entry[2])
        end

        return rows
    end,
    onEnter = function(event)
        local context = event.context or {}
        local picker = PICKERS[context.list]
        local group = picker and picker.groups[context.group]
        if not group then return end

        event.menu:Set("title", picker.title)
        event.menu:SetSubtitle(group.label)
    end,
})
