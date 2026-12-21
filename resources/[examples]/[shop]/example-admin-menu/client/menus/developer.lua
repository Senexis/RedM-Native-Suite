-- Developer: positions in every format, on screen or in a list, spawning peds
-- and objects, the closest object, the interior and scenario you are in,
-- animations, hashes and the aim inspector

local Config <const> = ExampleAdminMenu.Config
local Admin <const> = ExampleAdminMenu.Admin

local FORMATS <const> = {
    {
        id = "xyz",
        label = "x, y, z",
        description = NativeShop.GetText("developer.xyz.description"),
    },
    {
        id = "vector2",
        label = "vector2",
        description = NativeShop.GetText("developer.vector2.description"),
    },
    {
        id = "vector3",
        label = "vector3",
        description = NativeShop.GetText("developer.vector3.description"),
    },
    {
        id = "vector4",
        label = "vector4",
        description = NativeShop.GetText("developer.vector4.description"),
    },
    {
        id = "heading",
        label = NativeShop.GetText("developer.heading.label"),
        description = NativeShop.GetText("developer.heading.description"),
    },
}

local RECORD_ACTIONS <const> = {
    {
        id = "add",
        label = NativeShop.GetText("developer.add.label"),
        description = NativeShop.GetText("developer.add.description"),
    },
    {
        id = "print",
        label = NativeShop.GetText("developer.print.label"),
        description = NativeShop.GetText("developer.print.description"),
    },
    {
        id = "clear",
        label = NativeShop.GetText("developer.clear.label"),
        description = NativeShop.GetText("developer.clear.description"),
    },
}

local OBJECT_ACTIONS <const> = {
    {
        id = "print",
        label = NativeShop.GetText("developer.print.label"),
        description = NativeShop.GetText("developer.printsTheModelAnd", {
            distance = NativeShop.FormatDistance(Config.objectRangeM),
        }),
    },
    {
        id = "delete",
        label = NativeShop.GetText("developer.delete.label"),
        description = NativeShop.GetText("developer.deletesTheObjectClosest", {
            distance = NativeShop.FormatDistance(Config.objectRangeM),
        }),
    },
}

-- What was typed last for each keyboard
local lastPed = "a_c_deer_01"
local lastObject = "p_chair05x"
local lastAnimation = "amb_rest@world_human_smoke_cigar@male_a@idle_a idle_a"
local lastHashName = "p_chair05x"

-- The interior and scenario the player is in, while Developer shows
Admin.state:Poll("where", function()
    return { interior = Admin.GetInterior(), scenario = Admin.GetScenario() }
end, 1000)

--- Creates a row whose options pick what Select does. Without a prompt of its
--- own, Select is labeled with the option chosen.
---@param definition table The row: id, label, options, tooltip, prompt and run
--- (given the option's id; returns ok, text).
---@return table row
local function createActionsRow(definition)
    if not definition.prompt then
        for _, option in ipairs(definition.options) do
            option.prompts = { select = option.label }
        end
    end

    return {
        id = definition.id,
        label = definition.label,
        options = Admin.ToOptions(definition.options),
        remember = true,
        tooltip = definition.tooltip,
        prompts = definition.prompt and { select = definition.prompt } or nil,
        onSelect = function(event)
            local option = definition.options[event.value]
            return definition.run(option.id)
        end,
    }
end

NativeShop.CreateMenu({
    id = "admin_developer",
    permission = "admin",
    title = NativeShop.GetText("developer.adminDeveloper.title"),
    subtitle = NativeShop.GetText("developer.adminDeveloper.subtitle"),
    scene = "description_no_price",
    parent = "admin",
    items = {
        createActionsRow({
            id = "format",
            label = NativeShop.GetText("developer.format.label"),
            options = FORMATS,
            prompt = NativeShop.GetText("developer.print.label"),
            tooltip = Admin.PRINTED_TOOLTIP,
            run = function(format)
                local text = Admin.GetPositionText(format)
                print(text)
                return true, NativeShop.GetText("developer.printed", { text = text })
            end,
        }),
        {
            id = "coords",
            label = NativeShop.GetText("developer.coords.label"),
            description = NativeShop.GetText("developer.coords.description"),
            tooltip = NativeShop.GetText("developer.coords.tooltip"),
            toggle = true,
            store = Admin.state,
            bind = "overlays.coords",
            onChange = function(event)
                Admin.SetOverlay("coords", event.value)
            end,
        },
        createActionsRow({
            id = "record",
            label = NativeShop.GetText("developer.record.label"),
            options = RECORD_ACTIONS,
            tooltip = function()
                return NativeShop.GetText("developer.inTheList", { count = Admin.state.recorded })
            end,
            run = function(action)
                if action == "add" then
                    local count = Admin.RecordPosition()
                    return true, NativeShop.GetText("developer.addedInTheList", { count = count })
                end

                if action == "print" then
                    local count = Admin.PrintRecorded()
                    if count == 0 then
                        return false, NativeShop.GetText("developer.record.theListIsEmpty")
                    end

                    return true, NativeShop.GetText("developer.printedPositions", { count = count })
                end

                Admin.ClearRecorded()
                return true, NativeShop.GetText("developer.record.cleared")
            end,
        }),
        {
            id = "spawn_ped",
            label = NativeShop.GetText("developer.spawnPed.label"),
            description = NativeShop.GetText("developer.spawnPed.description"),
            tooltip = Admin.KEYBOARD_TOOLTIP,
            prompts = { select = NativeShop.GetText("developer.spawnPed.select") },
            onSelect = function()
                local model = Admin.AskText({
                    title = NativeShop.GetText("developer.spawnPed.pedModel.title"),
                    type = "filename",
                    default = lastPed,
                })
                if not model then return end

                lastPed = model
                local ok, problem = Admin.SpawnPed(model)
                return ok, ok and NativeShop.GetText("developer.spawned", {
                    model = model,
                }) or problem
            end,
        },
        {
            id = "spawn_object",
            label = NativeShop.GetText("developer.spawnObject.label"),
            description = NativeShop.GetText("developer.spawnObject.description"),
            tooltip = Admin.KEYBOARD_TOOLTIP,
            prompts = { select = NativeShop.GetText("developer.spawnPed.select") },
            onSelect = function()
                local model = Admin.AskText({
                    title = NativeShop.GetText("developer.spawnObject.objectModel.title"),
                    type = "filename",
                    default = lastObject,
                })
                if not model then return end

                lastObject = model
                local ok, problem = Admin.SpawnObject(model)
                return ok, ok and NativeShop.GetText("developer.spawned", {
                    model = model,
                }) or problem
            end,
        },
        createActionsRow({
            id = "object",
            label = NativeShop.GetText("developer.object.label"),
            options = OBJECT_ACTIONS,
            tooltip = NativeShop.GetText("developer.object.tooltip"),
            run = function(action)
                if action == "print" then return Admin.PrintClosestObject() end

                return Admin.DeleteClosestObject()
            end,
        }),
        {
            id = "interior",
            label = NativeShop.GetText("developer.interior.label"),
            rightText = function()
                local interior = Admin.state.where.interior
                return interior == 0 and NativeShop.GetText("developer.interior.outside") or tostring(interior)
            end,
            description = NativeShop.GetText("developer.interior.description"),
            tooltip = Admin.EVERY_SECOND_TOOLTIP,
            prompts = { select = NativeShop.GetText("developer.print.label") },
            onSelect = function()
                print(("Interior: %d"):format(Admin.GetInterior()))
                return true, Admin.PRINTED_TOOLTIP
            end,
        },
        {
            id = "scenario",
            label = NativeShop.GetText("developer.scenario.label"),
            rightText = function()
                local scenario = Admin.state.where.scenario
                return scenario and tostring(scenario) or NativeShop.GetText("developer.scenario.none")
            end,
            description = NativeShop.GetText("developer.scenario.description"),
            tooltip = Admin.EVERY_SECOND_TOOLTIP,
            prompts = { select = NativeShop.GetText("developer.print.label") },
            onSelect = function()
                local scenario = Admin.GetScenario()
                if not scenario then
                    return false, NativeShop.GetText("developer.scenario.youAreNotIn")
                end

                print(("Scenario: %d"):format(scenario))
                return true, Admin.PRINTED_TOOLTIP
            end,
        },
        {
            id = "animation",
            label = NativeShop.GetText("developer.animation.label"),
            description = NativeShop.GetText("developer.animation.description"),
            tooltip = Admin.KEYBOARD_TOOLTIP,
            prompts = { select = NativeShop.GetText("developer.animation.select") },
            onSelect = function()
                local text = Admin.AskText({
                    title = NativeShop.GetText("developer.animation.dictionaryName.title"),
                    default = lastAnimation,
                    maxLength = 200,
                })
                if not text then return end

                local dictionary, name = text:match("^%s*(%S+)%s+(%S+)%s*$")
                if not dictionary then
                    return false, NativeShop.GetText("developer.animation.typeTheDictionaryA")
                end

                lastAnimation = text
                local ok = Admin.PlayAnimation(dictionary, name)
                return ok, ok and NativeShop.GetText("developer.playing", { name = name }) or NativeShop.GetText("developer.didNotLoad", { dictionary = dictionary })
            end,
        },
        {
            id = "hash",
            label = NativeShop.GetText("developer.hash.label"),
            description = NativeShop.GetText("developer.hash.description"),
            tooltip = Admin.KEYBOARD_TOOLTIP,
            prompts = { select = NativeShop.GetText("developer.hash.select") },
            onSelect = function()
                local name = Admin.AskText({
                    title = NativeShop.GetText("developer.hash.nameToHash.title"),
                    type = "filename",
                    default = lastHashName,
                })
                if not name then return end

                lastHashName = name
                local hash = joaat(name)
                print(("%s: %d, 0x%08X"):format(name, hash, hash & 0xFFFFFFFF))
                return true, ("%d, 0x%08X"):format(hash, hash & 0xFFFFFFFF)
            end,
        },
        {
            id = "inspect",
            label = NativeShop.GetText("developer.inspect.label"),
            description = NativeShop.GetText("developer.showsTheModelAnd", {
                command = Config.commands.menu .. " inspect",
            }),
            tooltip = NativeShop.GetText("developer.inspect.tooltip"),
            prompts = { select = NativeShop.GetText("developer.inspect.select") },
            onSelect = function()
                NativeShop.Close()
                Admin.SetInspecting(true)
                NativeShop.Notify(Admin.GetInspectorTip(), 5000)
            end,
        },
    },
})
