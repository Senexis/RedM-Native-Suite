-- World: the weather, the time of day and the wind for everyone, clearing the
-- area, and blips and names that show where every player is

local Admin <const> = ExampleAdminMenu.Admin
local Config <const> = ExampleAdminMenu.Config

-- The weathers, the game's own cycle first
local WEATHERS <const> = {
    {
        id = "natural",
        label = NativeShop.GetText("world.natural.label"),
        description = NativeShop.GetText("world.natural.description"),
    },
    {
        id = "SUNNY",
        label = NativeShop.GetText("world.sunny.label"),
        description = NativeShop.GetText("world.sunny.description"),
    },
    {
        id = "CLOUDS",
        label = NativeShop.GetText("world.clouds.label"),
        description = NativeShop.GetText("world.clouds.description"),
    },
    {
        id = "OVERCAST",
        label = NativeShop.GetText("world.overcast.label"),
        description = NativeShop.GetText("world.overcast.description"),
    },
    {
        id = "OVERCASTDARK",
        label = NativeShop.GetText("world.overcastdark.label"),
        description = NativeShop.GetText("world.overcastdark.description"),
    },
    {
        id = "HIGHPRESSURE",
        label = NativeShop.GetText("world.highpressure.label"),
        description = NativeShop.GetText("world.highpressure.description"),
    },
    {
        id = "FOG",
        label = NativeShop.GetText("world.fog.label"),
        description = NativeShop.GetText("world.fog.description"),
    },
    {
        id = "MISTY",
        label = NativeShop.GetText("world.misty.label"),
        description = NativeShop.GetText("world.misty.description"),
    },
    {
        id = "DRIZZLE",
        label = NativeShop.GetText("world.drizzle.label"),
        description = NativeShop.GetText("world.drizzle.description"),
    },
    {
        id = "SHOWER",
        label = NativeShop.GetText("world.shower.label"),
        description = NativeShop.GetText("world.shower.description"),
    },
    {
        id = "RAIN",
        label = NativeShop.GetText("world.rain.label"),
        description = NativeShop.GetText("world.rain.description"),
    },
    {
        id = "THUNDER",
        label = NativeShop.GetText("world.thunder.label"),
        description = NativeShop.GetText("world.thunder.description"),
    },
    {
        id = "THUNDERSTORM",
        label = NativeShop.GetText("world.thunderstorm.label"),
        description = NativeShop.GetText("world.thunderstorm.description"),
    },
    {
        id = "HURRICANE",
        label = NativeShop.GetText("world.hurricane.label"),
        description = NativeShop.GetText("world.hurricane.description"),
    },
    { id = "HAIL", label = NativeShop.GetText("world.hail.label"), description = "Hailstones." },
    {
        id = "SLEET",
        label = NativeShop.GetText("world.sleet.label"),
        description = NativeShop.GetText("world.sleet.description"),
    },
    {
        id = "SNOWLIGHT",
        label = NativeShop.GetText("world.snowlight.label"),
        description = NativeShop.GetText("world.snowlight.description"),
    },
    {
        id = "SNOW",
        label = NativeShop.GetText("world.snow.label"),
        description = NativeShop.GetText("world.snow.description"),
    },
    {
        id = "BLIZZARD",
        label = NativeShop.GetText("world.blizzard.label"),
        description = NativeShop.GetText("world.blizzard.description"),
    },
    {
        id = "GROUNDBLIZZARD",
        label = NativeShop.GetText("world.groundblizzard.label"),
        description = NativeShop.GetText("world.groundblizzard.description"),
    },
    {
        id = "WHITEOUT",
        label = NativeShop.GetText("world.whiteout.label"),
        description = NativeShop.GetText("world.whiteout.description"),
    },
    {
        id = "SANDSTORM",
        label = NativeShop.GetText("world.sandstorm.label"),
        description = NativeShop.GetText("world.sandstorm.description"),
    },
}

-- The hours of the day, the game's own clock first
local HOURS <const> = {
    {
        id = "natural",
        label = NativeShop.GetText("world.natural.label"),
        description = NativeShop.GetText("world.natural.description2"),
    },
}
for hour = 0, 23 do
    local label = NativeShop.FormatTime(hour, 0)
    HOURS[#HOURS + 1] = {
        id = hour,
        label = label,
        description = NativeShop.GetText("world.setsTheTimeTo", { label = label }),
    }
end

-- The winds, the game's own first, in meters a second
local WINDS <const> = {
    {
        id = "natural",
        label = NativeShop.GetText("world.natural.label"),
        description = NativeShop.GetText("world.natural.description3"),
    },
    {
        id = 0,
        label = NativeShop.GetText("world.calm.label"),
        description = NativeShop.GetText("world.calm.description"),
    },
    {
        id = 3,
        label = NativeShop.GetText("world.breeze.label"),
        description = NativeShop.GetText("world.breeze.description"),
    },
    {
        id = 8,
        label = NativeShop.GetText("world.windy.label"),
        description = NativeShop.GetText("world.windy.description"),
    },
    {
        id = 15,
        label = NativeShop.GetText("world.gale.label"),
        description = NativeShop.GetText("world.gale.description"),
    },
}

-- What Clear Area clears: each row's id, label, description and the game's pools
-- it empties
local CLEARS <const> = {
    {
        id = "peds",
        label = NativeShop.GetText("world.peds.label"),
        description = NativeShop.GetText("world.peds.description"),
        pools = { "CPed" },
    },
    {
        id = "vehicles",
        label = NativeShop.GetText("world.vehicles.label"),
        description = NativeShop.GetText("world.vehicles.description"),
        pools = { "CVehicle" },
    },
    {
        id = "objects",
        label = NativeShop.GetText("world.objects.label"),
        description = NativeShop.GetText("world.objects.description"),
        pools = { "CObject" },
    },
    {
        id = "all",
        label = NativeShop.GetText("world.all.label"),
        description = NativeShop.GetText("world.all.description"),
        pools = { "CPed", "CVehicle", "CObject" },
    },
}

--- Gets the label of the option that matches a world value, or Natural.
---@param options table[] The options.
---@param value any The value.
---@return any label
local function getNowLabel(options, value)
    for _, option in ipairs(options) do
        if option.id == value then return option.label end
    end

    return NativeShop.GetText("world.natural.label")
end

--- Creates an options row that sets a world field for everyone: the admin steps to
--- an option and applies it with Select.
---@param id string The row's id and the world field.
---@param label any The row's label.
---@param options table[] The options, each { id, label, description }.
---@return table row
local function createWorldRow(id, label, options)
    return {
        id = "world_" .. id,
        label = label,
        options = Admin.ToOptions(options),
        remember = true,
        prompts = { select = NativeShop.GetText("world.world.prompt") },
        tooltip = function()
            return NativeShop.GetText("world.now", {
                value = getNowLabel(options, Admin.state.world[id]),
            })
        end,
        onSelect = function(event)
            local option = options[event.value]
            return Admin.Run("setWorld", id, option.id)
        end,
    }
end

NativeShop.CreateMenu({
    id = "admin_world",
    permission = "admin",
    title = NativeShop.GetText("world.adminWorld.title"),
    subtitle = NativeShop.GetText("world.adminWorld.subtitle"),
    scene = "description_no_price",
    parent = "admin",
    items = {
        createWorldRow("weather", NativeShop.GetText("world.adminWorld.weather"), WEATHERS),
        createWorldRow("hour", NativeShop.GetText("world.adminWorld.time"), HOURS),
        {
            id = "frozen",
            label = NativeShop.GetText("world.frozen.label"),
            description = NativeShop.GetText("world.frozen.description"),
            tooltip = NativeShop.GetText("world.frozen.tooltip"),
            toggle = true,
            store = Admin.state,
            bind = "world.frozen",
            onChange = function(event)
                local ok, text = Admin.Run("setWorld", "frozen", event.value)
                if not ok then
                    Admin.state.world.frozen = event.previous
                end

                return ok, text
            end,
        },
        createWorldRow("wind", NativeShop.GetText("world.adminWorld.wind"), WINDS),
        {
            id = "clear_area",
            label = NativeShop.GetText("world.clearArea.label"),
            description = NativeShop.GetText("world.clearArea.description"),
            tooltip = NativeShop.GetText("world.clearArea.tooltip"),
            opens = "admin_clear",
        },
        {
            id = "blips",
            label = NativeShop.GetText("world.blips.label"),
            description = NativeShop.GetText("world.blips.description"),
            tooltip = NativeShop.GetText("world.blips.tooltip"),
            toggle = true,
            store = Admin.state,
            bind = "overlays.blips",
            onChange = function(event)
                Admin.SetOverlay("blips", event.value)
            end,
        },
        {
            id = "names",
            label = NativeShop.GetText("world.names.label"),
            description = NativeShop.GetText("world.showsTheServerId", {
                distance = NativeShop.FormatDistance(Config.namesRangeM),
            }),
            tooltip = NativeShop.GetText("world.blips.tooltip"),
            toggle = true,
            store = Admin.state,
            bind = "overlays.names",
            onChange = function(event)
                Admin.SetOverlay("names", event.value)
            end,
        },
    },
})

NativeShop.CreateMenu({
    id = "admin_clear",
    permission = "admin",
    title = NativeShop.GetText("world.adminClear.title"),
    subtitle = NativeShop.GetText("world.adminClear.subtitle"),
    scene = "description_no_price",
    parent = "admin_world",
    items = function()
        -- The range first, then one row per kind of thing to clear
        local rows = {
            {
                id = "clear_range",
                label = NativeShop.GetText("world.clearRange.label"),
                range = {
                    min = Config.clearRangeM.min,
                    max = Config.clearRangeM.max,
                    step = Config.clearRangeM.step,
                    format = "distance",
                },
                default = Config.clearRangeM.min,
                remember = true,
                description = NativeShop.GetText("world.clearRange.description"),
                tooltip = NativeShop.GetText("world.clearRange.tooltip"),
            },
        }
        for _, clear in ipairs(CLEARS) do
            rows[#rows + 1] = {
                id = clear.id,
                label = clear.label,
                description = clear.description,
                tooltip = NativeShop.GetText("world.adminClear.tooltip"),
                prompts = {
                    select = {
                        label = NativeShop.GetText("world.adminClear.clear.label"),
                        hold = true,
                    },
                },
                onSelect = function(event)
                    local meters = event.menu:GetItem("clear_range"):Get("value")
                    local count = Admin.ClearArea(meters + 0.0, clear.pools)
                    return true, NativeShop.GetText("world.removedWithinM", {
                        count = count,
                        distance = NativeShop.FormatDistance(meters),
                    })
                end,
            }
        end

        return rows
    end,
})
