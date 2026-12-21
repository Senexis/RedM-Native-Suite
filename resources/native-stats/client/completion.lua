-- The story progress menu's Total Completion page (pause_completion_detail): a
-- big percentage, rows on the right and an info box with a checklist on the left,
-- all in the datastore's progress container. The game's story pause menu fills it;
-- here one resource sets it at a time, and the progress_menu app's story entry
-- shows it behind its Total Completion tile. A focused row shows its own info box

local Util <const> = NativeLib.Util
local Databinding <const> = NativeLib.Natives.Databinding
local Bind <const> = NativeLib.Bind
local App <const> = NativeLib.App
local Interrupts <const> = NativeLib.Interrupts
local UiEvents <const> = NativeLib.UiEvents
local UiEventTypes <const> = NativeLib.Enums.UiEventTypes
local Datastore <const> = NativeStats.Datastore

---@class Completion
local Completion = {}
NativeStats.Completion = Completion

local ROOT <const> = "progress"
local ROWS <const> = ROOT .. ".itemList"
local CHECKLIST <const> = ROOT .. ".checklist"

-- The app and entry that show the story progress pages, and the channel its rows
-- send their focus on
local APP <const> = "progress_menu"
local ENTRY <const> = "sp"
local CHANNEL <const> = "pause_menu"

-- The hash a row sends when the player moves onto it
local ROW_FOCUS <const> = Util.ToUnsigned(`PAUSE_UI_COMPLETION_PROGRESS_ITEM_FOCUS`)

-- The int a row's container holds with its place in the list, from 0
local ROW_INDEX_FIELD <const> = "completion_row_index"

-- The dictionary the game's script gives the info box's picture
local IMAGE_DICT <const> = "pausemenu_completion"

-- The screen puts the checklist and the info box in one grid cell, both at its
-- top. A blank first entry makes room: its box sits under the picture and its
-- empty lines push the real entries below the title
local SPACER <const> = ROOT .. ".checklistSpacer"
local SPACER_LABEL <const> = ("~n~"):rep(12) .. " "

-- The page set and the resource that set it
local page = nil
local owner = nil

-- The focused row, from 1, while the app runs
local focused = nil

-- The shape each list was last filled in, by list path
local shapes = {}

Bind.MarkList(ROWS)
Bind.MarkList(CHECKLIST)

--- Reads the percentage as it shows: a number becomes "45%".
---@param value any
---@return string
local function readPercent(value)
    if type(value) == "number" then
        return ("%d%%"):format(math.floor(Util.Clamp(value, 0, 100)))
    end
    return Datastore.ToRaw(value)
end

--- Gets the info box a row shows: the page's, with the row's own over it.
---@param row table? The focused row.
---@return table info
function Completion.GetInfo(row)
    local info = {
        title = page.title,
        description = page.description,
        image = page.image,
        checklist = page.checklist,
    }

    if type(row) == "table" and type(row.info) == "table" then
        for key, value in pairs(row.info) do
            info[key] = value
        end
    end

    return info
end

--- Writes the info box: title, description or checklist, and picture.
---@param info table title, description, image, checklist.
local function writeInfo(info)
    local dict, texture = Bind.ReadImage(info.image)
    if type(info.image) == "string" then
        dict = IMAGE_DICT
        texture = info.image
    end

    local checklist = type(info.checklist) == "table" and info.checklist or {}
    Bind.Set(ROOT .. ".label", "label", Bind.GetLabel(info.title))
    Bind.Set(ROOT .. ".nameText", "raw", Datastore.ToRaw(info.title))
    Bind.Set(ROOT .. ".description", "label", Bind.GetLabel(info.description))
    Bind.Set(ROOT .. ".descriptionText", "raw", Datastore.ToRaw(info.description))
    Bind.Set(ROOT .. ".descriptionVisible", "bool", #checklist == 0)
    Bind.Set(ROOT .. ".textureName", "raw", texture or "")
    Bind.Set(ROOT .. ".textureTxd", "hash", dict or IMAGE_DICT)

    local shape = {}
    if #checklist > 0 then
        Bind.Set(SPACER .. ".labelText", "label", Bind.GetLabel(SPACER_LABEL))
        Bind.Set(SPACER .. ".isComplete", "bool", false)
    end
    for index, item in ipairs(checklist) do
        local path = ("%s.checklistItem%d"):format(ROOT, index - 1)
        Bind.Set(path .. ".labelText", "label", Bind.GetLabel(item.label))
        Bind.Set(path .. ".isComplete", "bool", item.done == true)
        shape[index] = "c"
    end

    Datastore.FillList(shapes, CHECKLIST, table.concat(shape), function()
        if #checklist > 0 then
            Bind.Insert(CHECKLIST, SPACER, "itemEntry")
        end
        for index = 1, #checklist do
            Bind.Insert(CHECKLIST, ("%s.checklistItem%d"):format(ROOT, index - 1), "itemEntry")
        end
    end)
end

--- Writes the rows: groups ({ group }) and stats.
local function writeRows()
    local rows = type(page.rows) == "table" and page.rows or {}
    local shape = {}
    for index, row in ipairs(rows) do
        local path = ("%s.row%d"):format(ROOT, index - 1)
        Bind.Set(path .. "." .. ROW_INDEX_FIELD, "int", index - 1)
        if row.group ~= nil then
            Bind.Set(path .. ".label", "label", Bind.GetLabel(row.group))
            shape[index] = "g"
        else
            local dict, texture = Bind.ReadImage(row.image)
            Bind.Set(path .. ".label", "label", Bind.GetLabel(row.label))
            Bind.Set(path .. ".value", "raw", Datastore.ToRaw(row.value))
            Bind.Set(path .. ".isActive", "bool", row.active ~= false)
            Bind.Set(path .. ".isAccentColorActive", "bool", row.accent == true)
            Bind.Set(path .. ".textureName", "raw", texture or "")
            Bind.Set(path .. ".textureTxd", "raw", dict or "")
            Bind.Set(path .. ".textureVisible", "bool", texture ~= nil)
            shape[index] = "r"
        end
    end

    Datastore.FillList(shapes, ROWS, table.concat(shape), function()
        for index, row in ipairs(rows) do
            Bind.Insert(ROWS, ("%s.row%d"):format(ROOT, index - 1), row.group ~= nil and "itemEntryGroup" or "itemEntry")
        end
    end)
end

--- Writes the whole page: the percentage, the tooltip, the rows and the focused
--- row's info box.
local function write()
    Bind.RequestImages(page)
    Bind.Set(ROOT .. ".completionPercent", "raw", readPercent(page.percent))
    Bind.Set(ROOT .. ".tooltipText", "label", Bind.GetLabel(page.tooltip))
    writeRows()

    local rows = type(page.rows) == "table" and page.rows or {}
    writeInfo(Completion.GetInfo(rows[focused or 0]))
end

--- Sets the page for a resource, or clears it with nil.
---@param resource string The resource that sets it.
---@param value table? percent, title, description, image, tooltip, checklist,
--- rows.
---@return boolean ok False when value isn't a table or nil.
function Completion.Set(resource, value)
    if value ~= nil and type(value) ~= "table" then return false end

    page = value
    owner = value and resource or nil
    if page then
        write()
    end

    return true
end

--- Gets the page set.
---@return table? page
function Completion.Get()
    return page
end

--- Clears a stopped resource's page.
---@param resource string
function Completion.RemoveOf(resource)
    if owner == resource then
        Completion.Set(resource, nil)
    end
end

--- Answers a row's focus: its info box shows, and the completionFocus event tells
--- every resource the row's place in the page's rows and the row.
---@param event table As NativeLib.UiEvents reads it.
local function handle(event)
    if event.event ~= UiEventTypes.ITEM_FOCUSED or event.hash ~= ROW_FOCUS or not page then
        return
    end

    focused = Databinding.ReadDataIntFromParent(event.datastore, ROW_INDEX_FIELD) + 1
    local rows = type(page.rows) == "table" and page.rows or {}
    writeInfo(Completion.GetInfo(rows[focused]))
    TriggerEvent(NativeStats.NAME .. ":completionFocus", focused, rows[focused])
end

local startLoop = Util.CreateLoop("stats completion", function()
    return App.IsRunning(APP)
end, function()
    UiEvents.Drain(CHANNEL, handle)
end, 0)

--- Opens the progress_menu app on the story progress pages, whose Total
--- Completion tile shows the page. Call it from a thread.
---@return boolean ok
---@return string? reason "noPage", "disabled", "busy" or an interrupt's reason.
function Completion.Open()
    if not page then return false, "noPage" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason = Interrupts.GetReason(PlayerPedId(), Interrupts.GetEnabled())
    if reason then return false, reason end
    if not App.CanLaunch(APP, ENTRY) then return false, "busy" end

    focused = nil
    shapes = {}
    write()
    if not App.Launch(APP, ENTRY) then return false, "busy" end

    startLoop()
    return true
end

--- Closes the app.
function Completion.Close()
    if App.IsRunning(APP) then
        App.Close(APP)
    end
end
