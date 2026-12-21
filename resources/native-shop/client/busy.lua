-- Busy menus and busy rows. A busy menu hides every prompt (a cancelable one shows
-- Back as Cancel), turns controls off and shows the busyspinner. A busy row hides
-- its prompts but Back while focused and shows its progress on the row. Busy rows
-- outlive the shop; busy menus end when the shop closes or hides

local Util <const> = NativeLib.Util
local Format <const> = NativeLib.Format
local Config <const> = NativeShop.Config
local Styles <const> = NativeShop.Styles

---@class BusyEntry
---@field serial integer Its token.
---@field owner string The resource that started it.
---@field scope string "menu" or "item".
---@field key string? The menu's full key.
---@field id any The item id: the row of a busy row, or the row pressed for a busy
--- menu.
---@field text any The spinner text.
---@field cancel any False, or the label Back shows to cancel it.
---@field spinner boolean Whether a busy row shows the spinner instead of its
--- progress.
---@field showDelayMs integer How long it waits before it shows: the spinner and
--- its grayed rows.
---@field grayed boolean Whether it was redrawn shown (prompts hidden, rows
--- grayed), once it lasted showDelayMs.
---@field value number? How far along it is, from 0 to max; nil until the first
--- value.
---@field valueText any? The text shown instead of the percentage.
---@field max number The value that means done.
---@field durationMs integer? How long it runs before it ends by itself.
---@field remaining boolean Whether a timed busy shows the time left instead of a
--- percentage.
---@field startedAt integer The game time it started.
---@field press boolean Whether a prompt press started it, so it ends when the
--- handler returns.
---@field callbacks boolean Whether its owner wants to hear when it is canceled or
--- done.
---@field suspended boolean Whether it is set aside while its handler waits for the
--- player.
---@field shown string? The text it last showed, to redraw it only when that
--- changes.
---@field options table The options it was started with, to start the same again on
--- Retry.

---@class Busy
---@field list table<integer, BusyEntry> Every busy, by serial.
---@field menus table<string, integer> The serial of each busy menu, by menu key.
---@field rows table<string, integer> The serial of each busy row, by menu key and
--- item id.
---@field serial integer The last serial handed out.
---@field OnChange fun(entry: BusyEntry) Redraws what a busy changes: a busy row's
--- row, tooltip and prompts, or a busy menu's prompts. Set by hooks.lua.
---@field OnNotify fun(entry: BusyEntry, what: string) Tells a busy's owner that it
--- was canceled, is done or ended ("cancel", "done" or "end"), for its onCancel and
--- onDone. Set by hooks.lua.
---@field OnCanceled fun(entry: BusyEntry) Shows "Canceled." on a canceled busy's
--- row, until the handler shows a result of its own. Set by hooks.lua.
---@field GetShownKey fun(): string? Gets the key of the menu on screen. Set by
--- hooks.lua.
local Busy = {
    list = {},
    menus = {},
    rows = {},
    serial = 0,
}
NativeShop.Busy = Busy

Busy.OnChange = function() end
Busy.OnNotify = function() end
Busy.OnCanceled = function() end
Busy.GetShownKey = function() end

--- Gets the text a busy shows when it sets none: Config.busy.text, else the game's
--- "Processing".
---@return table text A game text.
local function getDefaultText()
    if Config.busy.text ~= nil then return Util.GetGameText(Config.busy.text) end
    return Util.GetGameText("SHOP_PROCESSING")
end

--- Gets the key a busy row is kept under.
---@param key string The menu's full key.
---@param id any The item id.
---@return string
local function getRowKey(key, id)
    return key .. "\0" .. tostring(id)
end

--- Tells a busy's owner that it was canceled, is done or ended, when it wants to
--- hear.
---@param entry BusyEntry The busy.
---@param what string "cancel", "done" or "end".
local function notify(entry, what)
    if entry.callbacks then
        Busy.OnNotify(entry, what)
    end
end

--- Forgets a busy and redraws what it changed.
---@param entry BusyEntry The busy.
local function remove(entry)
    Busy.list[entry.serial] = nil
    if entry.scope == "menu" and Busy.menus[entry.key] == entry.serial then
        Busy.menus[entry.key] = nil
    elseif entry.scope == "item" then
        local rowKey = getRowKey(entry.key, entry.id)
        if Busy.rows[rowKey] == entry.serial then
            Busy.rows[rowKey] = nil
        end
    end

    Busy.OnChange(entry)
end

--- Settles what a press does while its handler runs, from the pressed prompt's busy
--- key, then the row's, the menu's and Config.busy.scope.
---@param menu table The menu.
---@param item table? The pressed row's item.
---@param prompt table? The pressed prompt's state, with its busy key.
---@return table? options The options to start the press's busy with; nil when
--- nothing is busy.
function Busy.Resolve(menu, item, prompt)
    local value = prompt and prompt.busy
    if value == nil and item then
        value = item.values.busy
    end

    if value == nil then
        value = menu.values.busy
    end

    if value == nil then
        value = Config.busy.scope
    end

    if value == false then return nil end

    local options = type(value) == "table" and Util.Copy(value) or { scope = value }
    if options.scope ~= "item" then
        options.scope = "menu"
    end

    -- A busy row needs a row; a press elsewhere makes the menu busy instead
    if options.scope == "item" and not item then
        options.scope = "menu"
    end

    options.key = menu.key
    options.id = item and item.id
    options.press = true
    return options
end

--- Starts a busy menu or a busy row. One the menu or the row already has ends, and
--- its handle reads as ended.
---@param owner string The resource that starts it.
---@param options table { scope, key, id, text, cancel, spinner, showDelayMs, max,
--- durationMs, remaining, press, callbacks }.
---@return integer serial The token the other calls take.
function Busy.Start(owner, options)
    local scope = options.scope == "item" and "item" or "menu"
    local previous
    if scope == "menu" and options.key then
        previous = Busy.list[Busy.menus[options.key]]
    elseif scope == "item" then
        previous = Busy.list[Busy.rows[getRowKey(options.key, options.id)]]
    end

    if previous then
        Busy.list[previous.serial] = nil
        notify(previous, "end")
    end

    local cancel = options.cancel
    if cancel == true then
        cancel = Util.GetGameText("IB_CANCEL")
    elseif not Util.IsText(cancel) then
        cancel = false
    end

    local max = tonumber(options.max)
    local durationMs = tonumber(options.durationMs)
    local showDelayMs = tonumber(options.showDelayMs) or tonumber(Config.busy.showDelayMs) or 0
    Busy.serial = Busy.serial + 1
    local entry = {
        serial = Busy.serial,
        owner = owner,
        scope = scope,
        key = options.key,
        id = options.id,
        text = Util.IsText(options.text) and options.text or getDefaultText(),
        cancel = cancel,
        spinner = options.spinner == true,
        showDelayMs = math.max(showDelayMs, 0),
        grayed = false,
        max = max and max > 0 and max or 1,
        durationMs = durationMs and durationMs > 0 and math.floor(durationMs) or nil,
        remaining = options.remaining == true,
        startedAt = GetGameTimer(),
        press = options.press == true,
        callbacks = options.callbacks == true,
        suspended = false,
        options = Util.Copy(options),
    }

    Busy.list[entry.serial] = entry
    if scope == "menu" and entry.key then
        Busy.menus[entry.key] = entry.serial
    elseif scope == "item" then
        Busy.rows[getRowKey(entry.key, entry.id)] = entry.serial
    end

    -- End a timed busy once its time is up, even while the shop is closed
    if entry.durationMs then
        CreateThread(function()
            Wait(entry.durationMs)
            if Busy.list[entry.serial] == entry then
                notify(entry, "done")
                remove(entry)
            end
        end)
    end

    Busy.OnChange(entry)
    return entry.serial
end

--- Gets the options a busy was started with, to start the same again on Retry.
---@param serial integer? The busy's token.
---@return table? options
function Busy.GetOptions(serial)
    local entry = Busy.list[serial]
    return entry and Util.Copy(entry.options)
end

--- Sets how far along a busy is, and the text it shows instead of the percentage.
---@param serial integer The busy's token.
---@param value number? From 0 to the busy's max; nil shows only its text.
---@param text any? The text to show instead of the percentage, such as "3 of 8".
function Busy.Set(serial, value, text)
    local entry = Busy.list[serial]
    if not entry then return end

    value = tonumber(value)
    entry.value = value and Util.Clamp(value, 0, entry.max) or nil
    entry.valueText = Util.IsText(text) and text or nil
    Busy.OnChange(entry)
end

--- Sets the spinner text of a busy.
---@param serial integer The busy's token.
---@param text any The text; nil goes back to the default.
function Busy.SetText(serial, text)
    local entry = Busy.list[serial]
    if not entry then return end

    entry.text = Util.IsText(text) and text or getDefaultText()
    Busy.OnChange(entry)
end

--- Checks whether a busy still runs.
---@param serial integer The busy's token.
---@return boolean
function Busy.IsActive(serial)
    return Busy.list[serial] ~= nil
end

--- Checks whether a busy was canceled. One that has ended reads as canceled too, so
--- a loop that checks it stops.
---@param serial integer The busy's token.
---@return boolean
function Busy.IsCanceled(serial)
    return Busy.list[serial] == nil
end

--- Ends a busy now.
---@param serial integer The busy's token.
function Busy.Finish(serial)
    local entry = Busy.list[serial]
    if not entry then return end

    notify(entry, "end")
    remove(entry)
end

--- Ends a press's busy once its handler returns. A busy script started on the row
--- or menu since has taken its place and keeps running.
---@param serial integer The busy's token.
function Busy.FinishPress(serial)
    local entry = Busy.list[serial]
    if entry and entry.press then
        Busy.Finish(serial)
    end
end

--- Forgets a busy that ended before anything could show it, without redrawing.
---@param serial integer The busy's token.
function Busy.Discard(serial)
    local entry = Busy.list[serial]
    if not entry then return end

    Busy.list[serial] = nil
    if entry.scope == "menu" and Busy.menus[entry.key] == serial then
        Busy.menus[entry.key] = nil
    end
end

--- Cancels a busy as the player pressed Cancel: it ends now, its owner's onCancel
--- runs, and the row shows "Canceled." until the handler shows a result of its own.
---@param entry BusyEntry The busy.
function Busy.Cancel(entry)
    if Busy.list[entry.serial] ~= entry or not entry.cancel then return end

    Util.Trace(("The player canceled the busy %s of menu '%s'."):format(entry.scope, tostring(entry.key)))
    notify(entry, "cancel")
    remove(entry)
    Busy.OnCanceled(entry)
end

--- Gets the busy of a menu, unless it is set aside while its handler waits for the
--- player.
---@param key string? The menu's full key.
---@return BusyEntry? entry
function Busy.GetMenu(key)
    local entry = key and Busy.list[Busy.menus[key]]
    if entry and not entry.suspended then return entry end
end

--- Gets the busy of a row.
---@param menu table? The menu.
---@param item table? The row's item.
---@return BusyEntry? entry
function Busy.GetRow(menu, item)
    if not menu or not item then return nil end
    return Busy.list[Busy.rows[getRowKey(menu.key, item.id)]]
end

--- Checks whether the menu on screen is busy.
---@return boolean
function Busy.IsShownMenuBusy()
    return Busy.GetMenu(Busy.GetShownKey()) ~= nil
end

--- Checks whether a menu is busy.
---@param key string The menu's full key.
---@return boolean
function Busy.IsMenuBusy(key)
    return Busy.GetMenu(key) ~= nil
end

--- Checks whether a row is busy.
---@param key string The menu's full key.
---@param id any The item id.
---@return boolean
function Busy.IsRowBusy(key, id)
    return Busy.list[Busy.rows[getRowKey(key, id)]] ~= nil
end

--- Gets how far along a busy is, from 0 to 1: its timer's share for a timed busy,
--- else its value.
---@param entry BusyEntry The busy.
---@return number? fraction Nil until it has a value.
function Busy.GetFraction(entry)
    if entry.durationMs then
        return Util.Clamp((GetGameTimer() - entry.startedAt) / entry.durationMs, 0, 1)
    end

    if entry.value ~= nil then return entry.value / entry.max end
end

--- Gets the progress a busy shows: the text set with its value, the time left of a
--- timed busy with remaining, else the percentage.
---@param entry BusyEntry The busy.
---@return string? text Nil until it has a value.
function Busy.GetProgressText(entry)
    if entry.valueText ~= nil then return Util.GetTextString(entry.valueText) end

    if entry.durationMs and entry.remaining then
        local remainingMs = entry.durationMs - (GetGameTimer() - entry.startedAt)
        return Format.Duration(math.max(math.ceil(remainingMs / 1000), 1))
    end

    local fraction = Busy.GetFraction(entry)
    if fraction then return Format.Percent(fraction) end
end

--- Gets the text the spinner shows for a busy: its text, then its progress.
---@param entry BusyEntry The busy.
---@return string text
function Busy.GetSpinnerText(entry)
    local text = Util.GetTextString(entry.text)
    local progress = Busy.GetProgressText(entry)
    if progress then
        text = text .. " " .. progress
    end

    return text
end

--- Gets the busy that drives the spinner: the menu on screen's, else the focused
--- row's when it shows the spinner or has no progress yet to show on the row.
---@param menu table? The menu on screen.
---@param item table? The focused row's item.
---@return BusyEntry? entry
function Busy.GetSpinnerEntry(menu, item)
    if not menu then return nil end

    local entry = Busy.GetMenu(menu.key)
    if entry then return entry end

    entry = Busy.GetRow(menu, item)
    if entry and (entry.spinner or not Busy.GetProgressText(entry)) then return entry end
end

--- Checks whether a row style has a key, such as the right text where a busy row
--- shows its progress (a style without one shows it as the tooltip).
---@param style string The row style's name.
---@param name string The style key, such as "rightText" or "progress".
---@return boolean
function Busy.HasStyleKey(style, name)
    for _, key in ipairs(Styles.Get(style).keys) do
        if key.name == name then return true end
    end

    return false
end

--- Checks whether a busy has lasted its showDelayMs, so it shows: its spinner and
--- grayed rows.
---@param entry BusyEntry The busy.
---@return boolean
function Busy.IsShown(entry)
    return GetGameTimer() - entry.startedAt >= entry.showDelayMs
end

--- Redraws busies once they have lasted their showDelayMs, to gray out their rows,
--- and the timed busy rows and the busy menu of the menu on screen when their text
--- changes. Called every frame by render.lua.
---@param menu table? The menu on screen.
function Busy.RunFrame(menu)
    if not menu then return end

    for _, entry in pairs(Busy.list) do
        -- Hide its prompts and gray out its rows once it has lasted showDelayMs
        if not entry.grayed and Busy.IsShown(entry) then
            entry.grayed = true
            Busy.OnChange(entry)
        end

        if entry.key == menu.key and entry.durationMs then
            local text = Busy.GetSpinnerText(entry)
            if text ~= entry.shown then
                entry.shown = text
                Busy.OnChange(entry)
            end
        end
    end
end

--- Sets the busy menus aside while a handler waits for the player, as for a pick or
--- a Confirm. Busy.Restore puts back the ones that have not ended by then.
---@return integer[] serials The busy menus set aside, to pass to Busy.Restore.
function Busy.Suspend()
    local serials = {}
    for _, serial in pairs(Busy.menus) do
        local entry = Busy.list[serial]
        if entry and not entry.suspended then
            entry.suspended = true
            serials[#serials + 1] = serial
            Busy.OnChange(entry)
        end
    end

    return serials
end

--- Puts busy menus that Busy.Suspend set aside back, unless they ended meanwhile.
---@param serials integer[] What Busy.Suspend returned.
function Busy.Restore(serials)
    for _, serial in ipairs(serials) do
        local entry = Busy.list[serial]
        if entry then
            entry.suspended = false
            Busy.OnChange(entry)
        end
    end
end

--- Ends every busy menu once the shop closes or hides. Their handlers keep running
--- but lock nothing, and busy rows stay.
function Busy.OnClosed()
    for serial, entry in pairs(Busy.list) do
        if entry.scope == "menu" then
            Busy.list[serial] = nil
            notify(entry, "end")
        end
    end

    Busy.menus = {}
end

-- A resource that stops never ends its busies, so we end them
AddEventHandler("onResourceStop", function(name)
    for _, entry in pairs(Busy.list) do
        if entry.owner == name then
            remove(entry)
        end
    end
end)
