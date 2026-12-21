-- While spectating, the target's health, stamina, dead eye, speed and status, and
-- the way to the other players

local Admin <const> = ExampleAdminMenu.Admin

--- Gets the server id of the player being spectated.
---@return integer? serverId
local function getTargetId()
    local target = Admin.GetSpectateTarget()
    return target and target.serverId
end

--- Gets the arguments that ask the server for the player after or before the
--- target.
---@param step integer 1 for the next player, -1 for the one before.
---@return fun(): table? getArgs
local function getNextArgs(step)
    return function()
        local serverId = getTargetId()
        return serverId and { serverId, step } or nil
    end
end

NativeShop.CreateMenu({
    id = "admin_spectate",
    permission = "admin",
    title = NativeShop.GetText("spectate.adminSpectate.title"),
    scene = "description_no_price",
    items = function()
        -- The stat rows of whoever is spectated, then the rows that step through the
        -- players
        local rows = Admin.GetStatRows(getTargetId, NativeShop.GetText("spectate.unknown"))
        for _, row in ipairs({
            {
                id = "previous",
                label = NativeShop.GetText("spectate.previous.label"),
                description = NativeShop.GetText("spectate.previous.description"),
                tooltip = NativeShop.GetText("spectate.previous.tooltip"),
                prompts = { select = NativeShop.GetText("spectate.previous.select") },
                serverAction = "spectateNext",
                serverArgs = getNextArgs(-1),
            },
            {
                id = "next",
                label = NativeShop.GetText("spectate.next.label"),
                description = NativeShop.GetText("spectate.next.description"),
                tooltip = NativeShop.GetText("spectate.previous.tooltip"),
                prompts = { select = NativeShop.GetText("spectate.next.select") },
                serverAction = "spectateNext",
                serverArgs = getNextArgs(1),
            },
            {
                id = "stop",
                label = NativeShop.GetText("spectate.stop.label"),
                description = NativeShop.GetText("spectate.stop.description"),
                tooltip = NativeShop.GetText("spectate.stop.tooltip"),
                prompts = { select = NativeShop.GetText("spectate.stop.select") },
                onSelect = NativeShop.GoBack,
            },
        }) do
            rows[#rows + 1] = row
        end

        return rows
    end,
    onEnter = function(event)
        local target = Admin.GetSpectateTarget()
        event.menu:SetSubtitle(target and target.name or NativeShop.GetText("spectate.adminSpectate.noOne"))
    end,
    onLeave = function()
        Admin.StopSpectating()
    end,
})

-- Stop spectating when the shop closes, as holding Back closes it from any menu
NativeShop.AddEventHandler("close", function(event)
    if event.reason ~= "hide" then
        Admin.StopSpectating()
    end
end)
