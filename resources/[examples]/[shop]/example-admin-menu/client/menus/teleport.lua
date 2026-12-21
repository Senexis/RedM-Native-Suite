-- Teleport: to the waypoint, to coordinates, back, to Guarma, to the towns and
-- to the places admins saved

local Config <const> = ExampleAdminMenu.Config
local Admin <const> = ExampleAdminMenu.Admin

--- Reads coordinates out of typed text, such as "340, 480, 12" or "340 480".
---@param text string What the player typed.
---@return table? position { x, y, z }, z nil when left out; nil when the text
--- holds no coordinates.
---@return string? problem Why the text was refused.
local function readCoordinates(text)
    local numbers = {}
    for number in text:gmatch("-?%d+%.?%d*") do
        numbers[#numbers + 1] = tonumber(number) + 0.0
    end

    if #numbers < 2 then return nil, NativeShop.GetText("teleport.typeCoordinatesSuchAs") end

    for _, number in ipairs(numbers) do
        if math.abs(number) > Config.teleportLimit then
            return nil, NativeShop.GetText("teleport.coordinatesGoFromTo", {
                limit = Config.teleportLimit,
            })
        end
    end

    return { x = numbers[1], y = numbers[2], z = numbers[3] }
end

NativeShop.CreateMenu({
    id = "admin_teleport",
    permission = "admin",
    title = NativeShop.GetText("teleport.adminTeleport.title"),
    subtitle = NativeShop.GetText("teleport.adminTeleport.subtitle"),
    scene = "description_no_price",
    parent = "admin",
    items = {
        {
            id = "waypoint",
            label = NativeShop.GetText("teleport.waypoint.label"),
            enabled = Admin.HasWaypoint,
            reason = NativeShop.GetText("teleport.waypointFirst"),
            description = NativeShop.GetText("teleport.waypoint.description"),
            tooltip = NativeShop.GetText("teleport.tooltip"),
            prompts = { select = NativeShop.GetText("teleport.waypoint.select") },
            onSelect = function()
                local waypoint = GetWaypointCoords()
                Admin.Teleport({ x = waypoint.x, y = waypoint.y })
                return true, NativeShop.GetText("teleport.waypoint.teleportedToYourWaypoint")
            end,
        },
        {
            id = "coordinates",
            label = NativeShop.GetText("teleport.coordinates.label"),
            description = NativeShop.GetText("teleport.coordinates.description"),
            tooltip = Admin.KEYBOARD_TOOLTIP,
            prompts = { select = NativeShop.GetText("teleport.waypoint.select") },
            onSelect = function()
                local text = Admin.AskText({
                    title = NativeShop.GetText("teleport.coordinates.coordinatesXY.title"),
                    description = NativeShop.GetText("teleport.coordinates.coordinatesXY.description"),
                })
                if not text then return end

                local position, problem = readCoordinates(text)
                if not position then return false, problem end

                Admin.Teleport(position)
                return true, NativeShop.GetText("teleport.teleportedTo", { text = text })
            end,
        },
        {
            id = "back",
            label = NativeShop.GetText("teleport.back.label"),
            description = NativeShop.GetText("teleport.back.description"),
            tooltip = NativeShop.GetText("teleport.back.tooltip"),
            prompts = { select = NativeShop.GetText("teleport.waypoint.select") },
            onSelect = function()
                if not Admin.lastPosition then
                    return false, NativeShop.GetText("teleport.back.youHaveNotTeleported")
                end

                Admin.Teleport(Admin.lastPosition)
                return true, NativeShop.GetText("teleport.back.backWhereYouWere")
            end,
        },
        {
            id = "guarma",
            label = NativeShop.GetText("teleport.guarma.label"),
            description = NativeShop.GetText("teleport.guarma.description"),
            tooltip = NativeShop.GetText("teleport.guarma.tooltip"),
            prompts = { select = NativeShop.GetText("teleport.guarma.select") },
            onSelect = function()
                local toGuarma = Admin.TravelGuarma()
                return true, toGuarma and NativeShop.GetText("teleport.guarma.welcomeToGuarma") or NativeShop.GetText("teleport.guarma.backOnTheMainland")
            end,
        },
        {
            id = "places",
            label = NativeShop.GetText("teleport.places.label"),
            number = #Config.places > 0 and #Config.places or nil,
            description = NativeShop.GetText("teleport.places.description"),
            tooltip = NativeShop.GetText("teleport.places.tooltip"),
            opens = "admin_places",
        },
        {
            id = "saved",
            label = NativeShop.GetText("teleport.saved.label"),
            number = function()
                return #Admin.data.places
            end,
            description = NativeShop.GetText("teleport.saved.description"),
            tooltip = NativeShop.GetText("teleport.saved.tooltip"),
            opens = "admin_saved_places",
        },
    },
})

NativeShop.CreateMenu({
    id = "admin_places",
    permission = "admin",
    title = NativeShop.GetText("teleport.adminPlaces.title"),
    subtitle = NativeShop.GetText("teleport.adminPlaces.subtitle"),
    scene = "description_no_price",
    parent = "admin_teleport",
    items = function()
        local rows = {}
        for index, place in ipairs(Config.places) do
            rows[index] = {
                id = "place_" .. index,
                label = place.label,
                description = NativeShop.GetText("teleport.teleportsYouToThe", {
                    x = NativeShop.FormatNumber(place.x, 0),
                    y = NativeShop.FormatNumber(place.y, 0),
                }),
                tooltip = NativeShop.GetText("teleport.place.tooltip"),
                prompts = { select = NativeShop.GetText("teleport.waypoint.select") },
                onSelect = function()
                    Admin.Teleport(place)
                    return true, NativeShop.GetText("teleport.welcomeTo", { label = place.label })
                end,
            }
        end

        return rows
    end,
})

NativeShop.CreateMenu({
    id = "admin_saved_places",
    permission = "admin",
    title = NativeShop.GetText("teleport.adminSavedPlaces.title"),
    subtitle = NativeShop.GetText("teleport.adminSavedPlaces.subtitle"),
    scene = "description_no_price",
    parent = "admin_teleport",
    items = function()
        local rows = {
            {
                id = "save",
                label = NativeShop.GetText("teleport.save.label"),
                description = NativeShop.GetText("teleport.save.description"),
                tooltip = Admin.KEYBOARD_TOOLTIP,
                prompts = { select = NativeShop.GetText("teleport.save.select") },
                onSelect = function()
                    local label = Admin.AskText({
                        title = NativeShop.GetText("teleport.save.placeName.title"),
                        maxLength = 40,
                    })
                    if not label then return end

                    local position = GetEntityCoords(PlayerPedId())
                    return Admin.Run("savePlace", label, {
                        x = position.x,
                        y = position.y,
                        z = position.z,
                    })
                end,
            },
        }

        for index, place in ipairs(NativeShop.ToPlain(Admin.data.places)) do
            rows[#rows + 1] = {
                id = "saved_" .. index,
                label = place.label,
                description = NativeShop.GetText(place.by and "teleport.teleportsYouToSaved" or "teleport.teleportsYouToSavedAdmin", {
                    position = ("%s, %s, %s"):format(NativeShop.ToString(NativeShop.FormatNumber(place.x, 0)), NativeShop.ToString(NativeShop.FormatNumber(place.y, 0)), NativeShop.ToString(NativeShop.FormatNumber(place.z, 0))),
                    name = place.by,
                }),
                tooltip = NativeShop.GetText("teleport.saved.tooltip2"),
                prompts = {
                    select = NativeShop.GetText("teleport.waypoint.select"),
                    option = NativeShop.GetText("teleport.saved.delete.label"),
                },
                onSelect = function()
                    Admin.Teleport(place)
                    return true, NativeShop.GetText("teleport.welcomeTo", { label = place.label })
                end,
                onOption = function()
                    local question = NativeShop.GetText("teleport.saved.confirmDelete", {
                        label = place.label,
                    })
                    if not NativeShop.Confirm(question, {
                        tooltip = NativeShop.GetText("teleport.saved.confirmDeleteTooltip"),
                        confirm = NativeShop.GetText("teleport.saved.delete.label"),
                        focus = "cancel",
                    }) then
                        return
                    end

                    return Admin.Run("deletePlace", index)
                end,
            }
        end

        return rows
    end,
})
