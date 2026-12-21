-- The world every player shares (weather, time of day and wind, kept the same
-- on every client, joiners included) and the server's resources

local AdminServer <const> = ExampleAdminMenu.AdminServer
local Config <const> = ExampleAdminMenu.Config

local registerRead <const> = AdminServer.RegisterRead
local registerAction <const> = AdminServer.RegisterAction

-- The world admins set: nil fields follow the game's own cycle
-- weather: a weather type name; hour: 0 to 23; frozen: whether the clock stands
-- still; wind: a speed in meters a second
local world = { weather = nil, hour = nil, frozen = false, wind = nil }

-- The weather types a client may set
local WEATHERS <const> = {
    SUNNY = true,
    CLOUDS = true,
    OVERCAST = true,
    OVERCASTDARK = true,
    FOG = true,
    MISTY = true,
    HIGHPRESSURE = true,
    DRIZZLE = true,
    SHOWER = true,
    RAIN = true,
    THUNDER = true,
    THUNDERSTORM = true,
    HAIL = true,
    SNOWLIGHT = true,
    SNOW = true,
    BLIZZARD = true,
    GROUNDBLIZZARD = true,
    WHITEOUT = true,
    SLEET = true,
    SANDSTORM = true,
    HURRICANE = true,
}

-- Any player asks for the world when they join, so they see what admins set
NativeShop.RegisterCallback("world", function()
    return true, world
end, { rateLimit = { count = 5, perMs = 10000 } })

-- Sets the weather, the hour, whether the clock stands still or the wind, for
-- everyone; "natural" gives one back to the game
registerAction("setWorld", function(_, field, value)
    if field == "weather" then
        if value ~= "natural" and not WEATHERS[value] then return false end
        world.weather = value ~= "natural" and value or nil
    elseif field == "hour" then
        if value ~= "natural" and (type(value) ~= "number" or value < 0 or value > 23) then
            return false
        end
        world.hour = value ~= "natural" and math.floor(value) or nil
    elseif field == "frozen" then
        world.frozen = value == true
    elseif field == "wind" then
        if value ~= "natural" and (type(value) ~= "number" or value < 0 or value > 50) then
            return false
        end
        world.wind = value ~= "natural" and value + 0.0 or nil
    else
        return false
    end

    TriggerClientEvent(ExampleAdminMenu.NAME .. ":world", -1, world, field)
    return true
end)

--- Checks whether a resource is one the menu never stops.
---@param name string The resource's name.
---@return boolean
local function isProtected(name)
    for _, protected in ipairs(Config.protectedResources) do
        if protected == name then return true end
    end

    return false
end

--- Gets every resource the server knows, sorted by name.
---@return table[] resources { name, state, description, protected }; description
--- is "" when the resource's manifest has none.
local function getResources()
    local resources = {}
    for index = 0, GetNumResources() - 1 do
        local name = GetResourceByFindIndex(index)
        if name and name ~= "_cfx_internal" then
            resources[#resources + 1] = {
                name = name,
                state = GetResourceState(name),
                description = GetResourceMetadata(name, "description", 0) or "",
                protected = isProtected(name),
            }
        end
    end

    table.sort(resources, function(first, second)
        return first.name:lower() < second.name:lower()
    end)

    return resources
end

registerRead("resources", function()
    return true, { resources = getResources() }
end)

-- Starts, stops or restarts a resource
registerAction("resource", function(_, name, action)
    if type(name) ~= "string" or GetResourceState(name) == "missing" then return false end
    if action ~= "start" and action ~= "stop" and action ~= "restart" then return false end
    if action ~= "start" and isProtected(name) then
        return false, NativeShop.GetText("server.tooltip2")
    end

    if action ~= "start" then
        StopResource(name)
    end

    if action ~= "stop" then
        StartResource(name)
    end

    return true, NativeShop.GetText("server.resourceResults." .. action, { name = name }), {
        resources = getResources(),
    }
end)

registerRead("places", function()
    return true, { places = AdminServer.data.places }
end)

-- Saves a place every admin can teleport to
registerAction("savePlace", function(admin, label, position)
    if type(label) ~= "string" or label == "" or type(position) ~= "table" then return false end

    local x = tonumber(position.x)
    local y = tonumber(position.y)
    local z = tonumber(position.z)
    if not x or not y or not z then return false end

    local places = AdminServer.data.places
    places[#places + 1] = {
        label = label:sub(1, 40),
        x = x,
        y = y,
        z = z,
        by = AdminServer.GetName(admin),
    }
    AdminServer.Save()
    return true, NativeShop.GetText("teleport.saved.label2", {
        label = label:sub(1, 40),
    }), {
        places = places,
    }
end)

registerAction("deletePlace", function(_, index)
    local places = AdminServer.data.places
    if type(index) ~= "number" or not places[index] then return false end

    table.remove(places, index)
    AdminServer.Save()
    return true, NativeShop.GetText("teleport.saved.deleted"), { places = places }
end)
