-- Reports: what players sent with the report command, open or closed, each with
-- its own menu to see who sent it and about whom, go where it was sent from,
-- claim it, answer the player, close it or delete it

local Admin <const> = ExampleAdminMenu.Admin
local Config <const> = ExampleAdminMenu.Config

--- Finds a report in the latest list by id.
---@param id integer The report's id.
---@return table? report
local function findReport(id)
    for _, report in ipairs(Admin.data.reports) do
        if report.id == id then return report end
    end
end

--- Counts the open reports.
---@return integer count
function Admin.CountOpenReports()
    local count = 0
    for _, report in ipairs(Admin.data.reports) do
        if report.open then
            count = count + 1
        end
    end

    return count
end

--- Gets what a report says, with who it is about when it names someone.
---@param report table The report.
---@return string description
local function getReportDescription(report)
    local message = Admin.EndSentence(report.message)
    if not report.targetName then
        return NativeShop.GetText("reports.description", {
            name = report.reporterName,
            message = message,
        })
    end

    return NativeShop.GetText("reports.descriptionAbout", {
        name = report.reporterName,
        target = report.targetName,
        message = message,
    })
end

--- Creates the row of a report, which opens its menu.
---@param report table The report.
---@param tab string "open" or "closed", the tab it is on.
---@return table row
local function createReportRow(report, tab)
    return {
        id = "report_" .. report.id,
        label = ("#%d %s"):format(report.id, report.reporterName),
        rightText = function()
            return Admin.FormatAgo(report.time, Admin.data.now)
        end,
        tabs = { tab },
        description = getReportDescription(report),
        tooltip = report.claimedBy and NativeShop.GetText("reports.claimedBy", { name = report.claimedBy }) or NativeShop.GetText("reports.report.notClaimedYet"),
        prompts = { select = NativeShop.GetText("reports.report.select") },
        onSelect = function()
            NativeShop.GoTo("admin_report", { context = { id = report.id } })
        end,
    }
end

--- Creates the disabled row that says why a tab has no reports.
---@param tab string "open" or "closed".
---@return table row
local function createEmptyTabRow(tab)
    return {
        id = "none_" .. tab,
        label = NativeShop.GetText("reports.none.label"),
        tabs = { tab },
        enabled = false,
        description = NativeShop.GetText("reports.playersSendReportsWith", {
            command = Config.commands.report,
        }),
        tooltip = tab == "open" and NativeShop.GetText("reports.none.nothingToHandle") or NativeShop.GetText("reports.none.noneClosedYet"),
    }
end

--- Gets the Reports menu's rows: one per report, on the Open or the Closed tab.
---@return table[] rows
local function getReportsRows()
    local rows = {}
    local found = { open = false, closed = false }
    for _, report in ipairs(Admin.data.reports) do
        local tab = report.open and "open" or "closed"
        found[tab] = true
        rows[#rows + 1] = createReportRow(report, tab)
    end

    -- Say why there are no reports on a tab
    for _, tab in ipairs({ "open", "closed" }) do
        if not found[tab] then
            rows[#rows + 1] = createEmptyTabRow(tab)
        end
    end

    return rows
end

NativeShop.CreateMenu({
    id = "admin_reports",
    permission = "admin",
    title = NativeShop.GetText("reports.adminReports.title"),
    subtitle = NativeShop.GetText("reports.adminReports.subtitle"),
    scene = "description",
    parent = "admin",
    tabs = {
        { id = "open", label = NativeShop.GetText("reports.open.label") },
        { id = "closed", label = NativeShop.GetText("reports.closed.label") },
    },
    items = getReportsRows,
})

--- Creates the row of a player a report names, which opens their menu.
---@param id string The row's id.
---@param label string The row's label.
---@param serverId integer? Their server id, when they are on.
---@param key string? Their key.
---@param name string? Their name.
---@param description string The row's description.
---@return table row
local function createPersonRow(id, label, serverId, key, name, description)
    return {
        id = id,
        label = label,
        rightText = name and (serverId and ("[%d] %s"):format(serverId, name) or name) or NativeShop.GetText("reports.noOne"),
        enabled = key ~= nil,
        description = description,
        tooltip = key and (serverId and NativeShop.GetText("reports.onTheServer") or NativeShop.GetText("reports.notOnTheServer")) or NativeShop.GetText("reports.theReportIsNot"),
        prompts = { select = NativeShop.GetText("reports.report.select") },
        onSelect = function()
            Admin.OpenPlayer({ serverId = serverId, key = key, name = name })
        end,
    }
end

--- Creates the row that says a report is gone, for a menu opened on one that was
--- deleted meanwhile.
---@return table row
local function createGoneRow()
    return {
        id = "gone",
        label = NativeShop.GetText("reports.gone.label"),
        enabled = false,
        description = NativeShop.GetText("reports.gone.description"),
        tooltip = NativeShop.GetText("reports.gone.tooltip"),
    }
end

--- Creates the row that claims a report, or releases it when the player has it.
---@param report table The report.
---@return table row
local function createClaimRow(report)
    return {
        id = "claim",
        label = NativeShop.GetText("reports.claim.label"),
        rightText = report.claimedBy or NativeShop.GetText("reports.noOne"),
        description = NativeShop.GetText("reports.claim.description"),
        tooltip = NativeShop.GetText("reports.claim.tooltip"),
        prompts = {
            select = report.claimedBy == GetPlayerName(PlayerId()) and NativeShop.GetText("reports.claim.release") or NativeShop.GetText("reports.claim.label"),
        },
        onSelect = function()
            return Admin.Run("claimReport", report.id)
        end,
    }
end

--- Creates the row that answers the player who sent a report.
---@param report table The report.
---@return table row
local function createReplyRow(report)
    return {
        id = "reply",
        label = NativeShop.GetText("reports.reply.label"),
        number = report.replies > 0 and report.replies or nil,
        enabled = report.reporterId ~= nil,
        description = NativeShop.GetText("reports.reply.description"),
        tooltip = report.reporterId and Admin.KEYBOARD_TOOLTIP or NativeShop.GetText("reports.reply.theyAreNotOn"),
        prompts = { select = NativeShop.GetText("reports.reply.label") },
        onSelect = function()
            local text = Admin.AskText({
                title = NativeShop.GetText("reports.replyTo", {
                    name = report.reporterName,
                }),
                maxLength = 200,
            })
            if not text then return end

            return Admin.Run("replyReport", report.id, text)
        end,
    }
end

--- Creates the row that closes an open report or reopens a closed one.
---@param report table The report.
---@return table row
local function createCloseRow(report)
    local label = report.open and NativeShop.GetText("reports.close.close") or NativeShop.GetText("reports.close.reopen")
    return {
        id = "close",
        label = label,
        description = report.open and NativeShop.GetText("reports.close.movesItToThe") or NativeShop.GetText("reports.close.movesItBackTo"),
        tooltip = NativeShop.GetText("reports.close.tooltip"),
        prompts = { select = label },
        onSelect = function()
            return Admin.Run("closeReport", report.id)
        end,
    }
end

--- Asks for confirmation, then deletes a report and goes back to the list.
---@param report table The report.
---@return boolean? ok False with a text when the server refuses.
---@return any text
local function deleteReport(report)
    local question = NativeShop.GetText("reports.delete.confirm", {
        number = report.id,
    })
    local confirmed = NativeShop.Confirm(question, {
        tooltip = NativeShop.GetText("reports.delete.confirmTooltip"),
        confirm = NativeShop.GetText("reports.delete.label"),
        focus = "cancel",
    })
    if not confirmed then return end

    local ok, text = Admin.Run("deleteReport", report.id)
    if not ok then return false, text end

    NativeShop.GoBack()
end

--- Creates the row that deletes a report.
---@param report table The report.
---@return table row
local function createDeleteRow(report)
    return {
        id = "delete",
        label = NativeShop.GetText("reports.delete.label"),
        description = NativeShop.GetText("reports.delete.description"),
        tooltip = NativeShop.GetText("reports.delete.tooltip"),
        prompts = { select = NativeShop.GetText("reports.delete.label") },
        onSelect = function()
            return deleteReport(report)
        end,
    }
end

--- Gets the rows of one report's menu.
---@param report table The report.
---@return table[] rows
local function getReportRows(report)
    return {
        {
            id = "message",
            label = NativeShop.GetText("reports.message.label"),
            rightText = function()
                return Admin.FormatAgo(report.time, Admin.data.now)
            end,
            description = Admin.EndSentence(report.message),
            tooltip = NativeShop.GetText("reports.message.tooltip"),
        },
        createPersonRow("reporter", NativeShop.GetText("reports.adminReport.reporter"), report.reporterId, report.reporterKey, report.reporterName, NativeShop.GetText("reports.adminReport.opensTheMenuOf")),
        createPersonRow("target", NativeShop.GetText("reports.adminReport.reportedPlayer"), report.targetId, report.targetKey, report.targetName, NativeShop.GetText("reports.adminReport.opensTheMenuOf2")),
        {
            id = "go_there",
            label = NativeShop.GetText("reports.goThere.label"),
            description = NativeShop.GetText("reports.goThere.description"),
            tooltip = NativeShop.GetText("reports.goThere.tooltip"),
            prompts = { select = NativeShop.GetText("reports.goThere.select") },
            onSelect = function()
                Admin.Teleport(report.position)
            end,
        },
        createClaimRow(report),
        createReplyRow(report),
        createCloseRow(report),
        createDeleteRow(report),
    }
end

NativeShop.CreateMenu({
    id = "admin_report",
    permission = "admin",
    title = NativeShop.GetText("reports.adminReport.title"),
    scene = "description_no_price",
    parent = "admin_reports",
    items = function(event)
        local report = findReport((event.context or {}).id)
        if not report then return { createGoneRow() } end

        return getReportRows(report)
    end,
    onEnter = function(event)
        event.menu:SetSubtitle(NativeShop.GetText("reports.report.label", {
            number = (event.context or {}).id or 0,
        }))
    end,
})
