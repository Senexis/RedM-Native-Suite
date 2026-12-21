-- Reports from players to the admins, and messages between admins. Any player
-- may report; the reports last until the server restarts

local AdminServer <const> = ExampleAdminMenu.AdminServer
local Config <const> = ExampleAdminMenu.Config

local registerRead <const> = AdminServer.RegisterRead
local registerAction <const> = AdminServer.RegisterAction

-- Every report this session, by id
local reports = {}

--- Gets a report as the menu shows it.
---@param report table The report.
---@return table view
local function getView(report)
    return {
        id = report.id,
        reporterId = AdminServer.IsOnline(report.reporterId) and report.reporterId or nil,
        reporterKey = report.reporterKey,
        reporterName = report.reporterName,
        targetId = report.targetId and AdminServer.IsOnline(report.targetId) and report.targetId or nil,
        targetKey = report.targetKey,
        targetName = report.targetName,
        message = report.message,
        position = report.position,
        time = report.time,
        open = report.open,
        claimedBy = report.claimedBy,
        replies = #report.replies,
    }
end

--- Gets the reports as the menu's store keeps them, newest first.
---@return table patch { reports, now }
local function getReportsPatch()
    local list = {}
    for _, report in pairs(reports) do
        list[#list + 1] = getView(report)
    end

    table.sort(list, function(first, second)
        return first.id > second.id
    end)

    return { reports = list, now = os.time() }
end

-- A player reports something, about another player or not. Any player may, once
-- every Config.reportCooldownSeconds; the core refuses a report sent sooner
NativeShop.RegisterCallback("report", function(player, message, target)
    if type(message) ~= "string" or message == "" then return false end

    -- Keep the report, with who it is about when they are on
    target = AdminServer.IsOnline(target) and target ~= player and target or nil
    local report = {
        id = AdminServer.NextId(),
        reporterId = player,
        reporterKey = AdminServer.GetPlayerKey(player),
        reporterName = AdminServer.GetName(player),
        targetId = target,
        targetKey = target and AdminServer.GetPlayerKey(target),
        targetName = target and AdminServer.GetName(target),
        message = message:sub(1, 200),
        position = AdminServer.GetPosition(player),
        time = os.time(),
        open = true,
        replies = {},
    }
    reports[report.id] = report

    AdminServer.TriggerAdmins(
        ExampleAdminMenu.NAME .. ":notice",
        NativeShop.GetText("server.newReport", {
            number = report.id,
            name = report.reporterName,
        })
    )
    return true, NativeShop.GetText("server.reportSent", { number = report.id })
end, {
    rateLimit = { count = 1, perMs = Config.reportCooldownSeconds * 1000 },
    audit = AdminServer.Audit,
})

registerRead("reports", function()
    return true, getReportsPatch()
end)

-- Claims a report for the admin, or lets it go again
registerAction("claimReport", function(admin, id)
    local report = reports[id]
    if not report then return false, NativeShop.GetText("reports.gone.tooltip") end

    local name = AdminServer.GetName(admin)
    report.claimedBy = report.claimedBy ~= name and name or nil
    return true, nil, getReportsPatch()
end)

-- Answers the player who reported, on their screen
registerAction("replyReport", function(admin, id, text)
    local report = reports[id]
    if not report then return false, NativeShop.GetText("reports.gone.tooltip") end
    if type(text) ~= "string" or text == "" then return false end
    if not AdminServer.IsOnline(report.reporterId) then
        return false, NativeShop.GetText("reports.reply.theyAreNotOn")
    end

    report.replies[#report.replies + 1] = {
        admin = AdminServer.GetName(admin),
        text = text:sub(1, 200),
    }
    TriggerClientEvent(ExampleAdminMenu.NAME .. ":message", report.reporterId, NativeShop.GetText("server.onReport", { admin = AdminServer.GetName(admin), number = report.id }), text:sub(1, 200))
    return true, NativeShop.GetText("reports.reply.sent"), getReportsPatch()
end)

-- Closes a report, or opens it again; the player is told when it closes
registerAction("closeReport", function(admin, id)
    local report = reports[id]
    if not report then return false, NativeShop.GetText("reports.gone.tooltip") end

    report.open = not report.open
    if not report.open and AdminServer.IsOnline(report.reporterId) then
        TriggerClientEvent(ExampleAdminMenu.NAME .. ":notice", report.reporterId, NativeShop.GetText("server.closedYourReport", { admin = AdminServer.GetName(admin), number = report.id }))
    end

    return true, nil, getReportsPatch()
end)

registerAction("deleteReport", function(_, id)
    if not reports[id] then return false, NativeShop.GetText("reports.gone.tooltip") end

    reports[id] = nil
    return true, NativeShop.GetText("reports.delete.deleted"), getReportsPatch()
end)

-- A message to every admin on the server
registerAction("staff", function(admin, text)
    if type(text) ~= "string" or text == "" then return false end

    AdminServer.TriggerAdmins(ExampleAdminMenu.NAME .. ":staff", AdminServer.GetName(admin), text:sub(1, 200))
    return true, NativeShop.GetText("server.staff.sent")
end)
