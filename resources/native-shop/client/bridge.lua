-- The core's side of the API, with one export for each call api.lua makes
-- We call back into each consumer through the one dispatcher it registers, and the
-- owner of a call is the resource that invoked it
-- Handler functions never cross resources, so api.lua replaces them with handler
-- slots (strings) and runs them itself when we name a slot

local Util <const> = NativeLib.Util
local Translations <const> = NativeLib.Translations
local Format <const> = NativeLib.Format
local Busy <const> = NativeShop.Busy
local Values <const> = NativeShop.Values
local State <const> = NativeShop.State
local Nav <const> = NativeShop.Nav
local Render <const> = NativeShop.Render
local Builds <const> = NativeShop.Builds
local Choices <const> = NativeShop.Choices
local Filter <const> = NativeShop.Filter
local Sort <const> = NativeShop.Sort
local Input <const> = NativeShop.Input
local Card <const> = NativeShop.Card
local Keyboard <const> = NativeShop.Keyboard
local ShopLayout <const> = NativeShop.ShopLayout
local HashNames <const> = NativeShop.HashNames
local Permissions <const> = NativeShop.Permissions
local PlayerSettings <const> = NativeShop.PlayerSettings
local Interrupts <const> = NativeShop.Interrupts
local Guards <const> = NativeShop.Guards
local Search <const> = NativeShop.Search
local Results <const> = NativeShop.Results
local Keys <const> = NativeShop.Keys
local Cooldowns <const> = NativeShop.Cooldowns
local Picks <const> = NativeShop.Picks
local Toast <const> = NativeShop.Toast
local Launcher <const> = NativeShop.Launcher
local ItemDatabase <const> = NativeShop.ItemDatabase

---@class Bridge
---@field builds table<integer, string> The key of the menu each waiting items
--- builder builds, by build number.
---@field serial integer The last build number handed out.
---@field runs table<integer, table> Each row handler that has not returned yet, by
--- run number: { owner, slot, menu, item, event, busy, change, prompt }, kept to
--- roll a change back and to retry.
---@field runSerial integer The last run number handed out.
local Bridge = {
    builds = {},
    serial = 0,
    runs = {},
    runSerial = 0,
}
NativeShop.Bridge = Bridge

-- The events a "before" handler can cancel
Bridge.CANCELABLE = { open = true, prompt = true, change = true }

-- Each consumer's dispatcher, which events it listens to, and who called an
-- export: the library's, as every suite resource has them
local Consumers <const> = NativeLib.Consumers
local getCaller <const> = Consumers.GetCaller
local callDispatcher <const> = Consumers.Call

--- Runs a handler in the owner's resource, in a thread of its own there. A handler
--- of a row is numbered as a run, which the consumer finishes with what it returned
--- (Bridge.FinishRun).
---@param owner string The consumer's resource name.
---@param slot string The handler slot.
---@param event table The event passed to the handler.
---@param busy integer? The token of the press's busy (busy.lua), which the
--- consumer finishes when the handler returns.
---@param change table? For a value row's onChange: { value, previous } as the row
--- keeps them, to roll the value back when the handler refuses it.
---@param prompt string? The prompt whose press runs it, which turns into Retry
--- when a server call of the handler fails; Select for changes and anything else.
function Bridge.RunHandler(owner, slot, event, busy, change, prompt)
    local run
    if event.menu and event.item ~= nil then
        Bridge.runSerial = Bridge.runSerial + 1
        run = Bridge.runSerial
        Bridge.runs[run] = {
            owner = owner,
            slot = slot,
            menu = event.menu,
            item = event.item,
            event = Util.Copy(event),
            busy = Busy.GetOptions(busy),
            change = change,
            prompt = prompt or "select",
        }
    end

    local started = callDispatcher(owner, {
        call = "handler",
        slot = slot,
        event = event,
        busy = busy,
        run = run,
    })
    if not started and run then
        Bridge.runs[run] = nil
    end

    if busy and not started then
        Busy.FinishPress(busy)
    end
end

--- Runs a row's handler again with the event it ran with, as Retry is pressed after
--- a server call failed. A rolled back change is made again, with onChange and
--- "change" (Values.Redo).
---@param menu table The menu.
---@param item table The row's item.
---@param retry table The run that failed: { owner, slot, event, busy, change,
--- prompt }.
function Bridge.Retry(menu, item, retry)
    if retry.change then
        Values.Redo(menu, item, retry.change, retry.event)
        return
    end

    Bridge.RunHandler(retry.owner, retry.slot, Util.Copy(retry.event), retry.busy and Busy.Start(retry.owner, retry.busy) or nil, retry.change, retry.prompt)
end

--- Tells a busy's owner that the busy was canceled, is done or ended, so its
--- onCancel or onDone runs there.
---@param owner string The consumer's resource name.
---@param serial integer The busy's token.
---@param what string "cancel", "done" or "end".
function Bridge.NotifyBusy(owner, serial, what)
    callDispatcher(owner, { call = "busy", serial = serial, what = what })
end

--- Runs a tick handler. The consumer skips it while the previous tick of the same
--- slot still runs.
---@param owner string The consumer's resource name.
---@param slot string The handler slot.
---@param event table The event passed to the handler.
function Bridge.RunTick(owner, slot, event)
    callDispatcher(owner, { call = "tick", slot = slot, event = event })
end

-- The events a consumer always gets for its own menus, whether it listens to them
-- or not: its API follows the menus on screen and the changes of bound rows with
-- them
local ALWAYS_SENT <const> = { enter = true, leave = true, change = true }

--- Forgets the row handlers of a resource that have not returned, as when it stops
--- or registers again.
---@param resource string The resource.
function Bridge.ForgetRuns(resource)
    for run, entry in pairs(Bridge.runs) do
        if entry.owner == resource then
            Bridge.runs[run] = nil
        end
    end
end

--- Sends a named event to a consumer, and to every resource listening to all menus.
---@param owner string The consumer's resource name.
---@param name string The event's name, such as "close".
---@param event table The event.
function Bridge.Emit(owner, name, event)
    Consumers.Emit(owner, name, event, ALWAYS_SENT[name])
end

--- Runs an event's "before" handlers, the owner's first, then those of resources
--- listening to all menus. Any of them can cancel the event.
---@param owner string The consumer's resource name.
---@param name string The event's name: one of Bridge.CANCELABLE.
---@param event table The event.
---@return boolean allowed False when a handler canceled the event.
function Bridge.Check(owner, name, event)
    return Consumers.Check(owner, name, event, Util.GetWhere(event.menu, event.item))
end

--- Stores the items a menu's builder returned, in place of the ones it had.
---@param menu table The menu.
---@param itemDefinitions any What the builder returned, copied by its resource.
local function takeItems(menu, itemDefinitions)
    if type(itemDefinitions) ~= "table" then
        Util.Warn("The items builder did not return a list. Showing no items.", Util.GetWhere(menu.key, nil, "items"))
        itemDefinitions = {}
    end

    local builder = menu.builder
    State.SetItemList(menu, itemDefinitions, true)
    menu.builder = builder

    for _, item in ipairs(menu.items) do
        State.LintItem(menu, item)
    end

    -- Keep the rows for the menu's cache or prefetch (builds.lua)
    menu.builtAt = GetGameTimer()
    menu.builtInput = menu.buildInput
    menu.prefetched = menu.buildPrefetch
    menu.buildInput = nil
    menu.buildPrefetch = nil

    -- Rewrite the rows on screen that open the menu, which may count its rows
    if Nav.GetCurrentKey() ~= menu.key then
        Render.Mark(menu, nil, { shape = true })
    end
end

--- Runs a menu's items builder and stores what it returns. A builder that waits
--- returns later: the menu is loading (menu.loading) until Bridge.FinishBuild takes
--- its items, and lists its Loading row meanwhile.
---@param menu table The menu to build.
---@param context any Passed to the builder.
---@param prefetch boolean? Whether the build is a prefetch, for a row that opens
--- the menu.
---@return boolean ok False when the builder raised an error or its resource did
--- not answer; the menu then keeps the items it had.
function Bridge.Build(menu, context, prefetch)
    -- Number the build, so a builder that returns after a newer build started is
    -- ignored
    Bridge.CancelBuild(menu)
    Bridge.serial = Bridge.serial + 1
    local token = Bridge.serial
    menu.building = token
    menu.buildFailed = nil

    -- Note what it is built with, and drop the rows kept from before (builds.lua)
    Builds.Drop(menu)
    menu.buildInput = Builds.GetInput(menu, context)
    menu.buildPrefetch = prefetch or nil

    -- Time the builder up to its first Wait, the part that holds up the game
    local startMs = Util.GetClockMs()
    local itemDefinitions = callDispatcher(menu.owner, {
        call = "build",
        slot = menu.builder,
        token = token,
        event = {
            menu = menu.key,
            context = context,
            search = menu.searchText,
            filter = Filter.GetChoice(menu) and Choices.GetId(Filter.GetChoice(menu)),
            sort = Sort.GetOrder(menu) and Util.Copy(Sort.GetOrder(menu)) or nil,
        },
    })
    local elapsedMs = Util.GetClockMs() - startMs
    if elapsedMs > NativeLib.GetSlowWarningMs() then
        Util.WarnIfSlow(menu.owner, "An items builder", elapsedMs, Util.GetWhere(menu.key, nil, "items"))
    end

    -- Show the Loading row until a builder that waits returns
    if itemDefinitions == "loading" and menu.building == token then
        menu.loading = true
        Bridge.builds[token] = menu.key
        Util.Trace(("The items builder of menu '%s' waits. Showing Loading."):format(menu.key))
        return true
    end

    menu.building = nil
    if itemDefinitions == nil then return false end

    takeItems(menu, itemDefinitions)
    return true
end

--- Runs a menu's close condition (closeWhen) in its owner's resource. Close
--- conditions must not Wait.
---@param menu table The menu.
---@param context any The context the menu was gone to with.
---@return any reason True or a reason name when the shop should close, nil when
--- not or the condition failed.
---@return any text What the player is told, nil for nothing.
function Bridge.CheckCloseCondition(menu, context)
    local result = callDispatcher(menu.owner, {
        call = "check",
        slot = menu.values.closeWhen,
        event = { menu = menu.key, context = context },
    })
    if type(result) ~= "table" or not result.reason then return nil end
    if result.reason == true or type(result.reason) ~= "string" then
        return "condition", result.text
    end
    return result.reason, result.text
end

--- Runs a menu's guard (canEnter or canLeave) in its owner's resource.
---@param menu table The menu.
---@param slot string The guard's handler slot.
---@param event table The event the guard gets.
---@param token integer The guard's token, for a guard that waits to answer with
--- (FinishGuard).
---@return any answer { ok, reason } when the guard returned at once, "waiting"
--- when it waits, nil when it failed or its resource did not answer.
function Bridge.RunGuard(menu, slot, event, token)
    return callDispatcher(menu.owner, {
        call = "guard",
        slot = slot,
        token = token,
        event = event,
    })
end

--- Takes the items of a builder that waited, once its resource calls the export.
--- Ignores builds that a newer one replaced or that the player left.
---@param owner string The resource that answers.
---@param token integer The build's number, from the "build" call.
---@param itemDefinitions table|false The copied items, or false when the builder
--- raised an error.
function Bridge.FinishBuild(owner, token, itemDefinitions)
    local menu = State.GetMenu(Bridge.builds[token])
    Bridge.builds[token] = nil
    if not menu or menu.building ~= token or menu.owner ~= owner then return end

    menu.building = nil
    if itemDefinitions == false or itemDefinitions == nil then
        menu.loading = nil
        menu.buildFailed = true
        Render.OnBuildFailed(menu)
        return
    end

    takeItems(menu, itemDefinitions)
    CreateThread(function()
        Nav.LoadImages(menu)
        if menu.building or not menu.loading then return end

        menu.loading = nil
        Util.Trace(("The items builder of menu '%s' returned. Showing its items."):format(menu.key))
        Render.OnBuilt(menu)
    end)
end

--- Stops waiting for a menu's builder, as the player leaves the menu: what it
--- returns later is ignored, and the menu builds again when it is entered.
---@param menu table The menu.
function Bridge.CancelBuild(menu)
    if menu.building then
        Bridge.builds[menu.building] = nil
    end

    menu.building = nil
    menu.loading = nil
    menu.buildInput = nil
    menu.buildPrefetch = nil
end

--- Asks a row's validate function whether to keep what the player typed on an input
--- row. A function that waits answers later, through Values.FinishValidate.
---@param owner string The consumer's resource name.
---@param slot string The validate function's handler slot.
---@param token integer The validation's token, which a later answer carries.
---@param event table The row's event, with value (the text typed).
---@return table|string|nil answer { ok, reason } when the function returned
--- without waiting, "waiting" when it waits, nil when it raised an error or its
--- resource did not answer.
function Bridge.Validate(owner, slot, token, event)
    return callDispatcher(owner, {
        call = "validate",
        slot = slot,
        token = token,
        event = event,
    })
end

--- Gets what a lazy list's count and item functions get besides the index: the
--- menu, its context, and what it is searched, filtered and sorted by.
---@param menu table The lazy menu.
---@param context any? The context it is counted for, as it opens; else its context
--- when it shows.
---@return table event
function Bridge.GetLazyEvent(menu, context)
    local session = Nav.session
    local current = session and session.current
    if context == nil and current and current.key == menu.key then
        context = current.context
    end

    local choice = Filter.IsShown(menu) and Filter.GetChoice(menu) or nil
    local order = Sort.IsShown(menu) and Sort.GetOrder(menu) or nil
    return {
        menu = menu.key,
        context = context,
        search = menu.searchText,
        filter = choice and Choices.GetId(choice),
        sort = order and Util.Copy(order) or nil,
    }
end

--- Asks a lazy list's count function how many items it has under its search, filter
--- and sort.
---@param menu table The lazy menu, whose count is a handler slot.
---@param event table What it is counted for (Bridge.GetLazyEvent).
---@return integer count 0 when the function failed or returned no number.
function Bridge.CountLazy(menu, event)
    local startMs = Util.GetClockMs()
    local count = callDispatcher(menu.owner, {
        call = "count",
        slot = menu.values.count,
        event = event,
    })
    local elapsedMs = Util.GetClockMs() - startMs
    if elapsedMs > NativeLib.GetSlowWarningMs() then
        Util.WarnIfSlow(menu.owner, "A lazy list's count function", elapsedMs, Util.GetWhere(menu.key, nil, "count"))
    end

    if type(count) ~= "number" or count ~= count then return 0 end
    return math.max(0, math.floor(count))
end

--- Builds one item of a lazy list.
---@param menu table The lazy menu.
---@param index integer The item's position, 1-based.
---@return table? item Nil when the builder returned no table.
function Bridge.BuildLazyItem(menu, index)
    local startMs = Util.GetClockMs()
    local itemDefinition = callDispatcher(menu.owner, {
        call = "lazy",
        slot = menu.values.item,
        menu = menu.key,
        index = index,
        event = Bridge.GetLazyEvent(menu),
    })
    local elapsedMs = Util.GetClockMs() - startMs
    if elapsedMs > NativeLib.GetSlowWarningMs() then
        Util.WarnIfSlow(menu.owner, "A lazy list's item builder", elapsedMs, Util.GetWhere(menu.key, nil, "item"))
    end
    if type(itemDefinition) ~= "table" then return nil end

    local item = State.CreateItem(menu, itemDefinition, "@" .. index, true)
    item.lazyIndex = index
    State.LintItem(menu, item)

    return item
end

-- ===================================================================
-- Exports
-- ===================================================================

--- Gets the menu with a key, warning when there is none.
---@param key string The menu's full key.
---@return table? menu
local function getMenu(key)
    local menu = State.GetMenu(key)
    if not menu then
        Util.Warn(("Menu '%s' does not exist. Ignoring the call."):format(tostring(key)))
    end

    return menu
end

--- Gets an item of a menu, warning when the menu or the item does not exist.
---@param key string The menu's full key.
---@param id any The item's id.
---@return table? item
---@return table? menu
local function getItem(key, id)
    local menu = getMenu(key)
    if not menu then return nil end

    local item = menu.byId[id]
    if not item then
        Util.Warn(("Item '%s' does not exist. Ignoring the call."):format(tostring(id)), Util.GetWhere(key))
    end

    return item, menu
end

--- Gets a menu and, when an id is given, its item, warning when either does not
--- exist.
---@param key string The menu's full key.
---@param id any? The item's id. Nil for the menu alone.
---@return table? menu
---@return table? item
---@return boolean found False when the menu, or the item an id names, does not
--- exist.
local function getMenuAndItem(key, id)
    local menu = getMenu(key)
    if not menu then return nil, nil, false end
    if id == nil then return menu, nil, true end

    local item = getItem(key, id)
    return menu, item, item ~= nil
end

-- Exports that pass their arguments straight on
for name, handler in pairs({
    FinishHandler = Busy.FinishPress,
    SetBusy = Busy.Set,
    SetBusyText = Busy.SetText,
    IsBusyActive = Busy.IsActive,
    IsBusyCanceled = Busy.IsCanceled,
    FinishBusy = Busy.Finish,
    IsMenuBusy = Busy.IsMenuBusy,
    IsRowBusy = Busy.IsRowBusy,
    RemoveMenu = State.Remove,
    GetMenu = State.GetMenuValue,
    GetItem = State.GetItemValue,
    RemoveItem = State.RemoveItem,
    MoveItem = State.MoveItem,
    GetItemIds = State.GetItemIds,
    GoHome = Nav.GoHome,
    Hide = Nav.Hide,
    IsOpen = Nav.IsOpen,
    AllowWalking = Input.AllowWalking,
    SetOrbitCamera = Input.SetOrbitCamera,
    SetHoldToClose = Input.SetHoldToClose,
    CloseCard = Card.Close,
    IsKeyboardShown = Keyboard.IsShown,
    IsBusy = Busy.IsShownMenuBusy,
    GetShopLayout = ShopLayout.Get,
    GetHashName = HashNames.GetName,
    GetHashNames = HashNames.GetNames,
    GetFlagNames = HashNames.GetFlagNames,
    IsShopLayoutShown = ShopLayout.IsShown,
}) do
    Consumers.AddExport(name, handler)
end

Consumers.AddExport("SetPermission", function(name, definition)
    return Permissions.Set(getCaller(), name, definition)
end)
Consumers.AddExport("IsAllowed", function(name)
    return Permissions.IsAllowed(State.GetKey(getCaller(), name))
end)
Consumers.AddExport("CheckPermissions", Permissions.Check)

--- Writes what is open again after the language or a unit changed: the items
--- builders run again, and the texts are redrawn in place.
local function redrawTexts()
    Builds.DropAll()
    Render.RedrawTexts()
end

Consumers.AddExport("GetLanguage", Translations.GetLanguage)
Consumers.AddExport("GetTranslations", function(resource)
    return Translations.GetTexts(resource or getCaller())
end)
Consumers.AddExport("PickText", function(resource, key, values)
    return Translations.Pick(Translations.GetTexts(resource or getCaller()), key, values)
end)
Consumers.AddExport("GetTextString", Util.GetTextString)
Consumers.AddExport("SetLanguage", function(language)
    if language ~= nil and type(language) ~= "string" then return false end
    if not Translations.SetLanguage(language) then
        Util.Warn("NativeShop.SetLanguage needs a language code the game has. Keeping the language.", {
            { "Language", tostring(language) },
        })
        return false
    end

    -- Tell every resource, then write what is open again in the new language, in place
    language = Translations.GetLanguage()
    Util.Trace("The language changed:", { { "Language", language } })
    TriggerEvent(NativeShop.NAME .. ":language", language)

    redrawTexts()
    return true
end)

Consumers.AddExport("GetUnits", function(setting)
    if not Format.IsSetting(setting) then return nil end
    return Format.GetSetting(setting)
end)
Consumers.AddExport("SetUnits", function(setting, metric)
    if not Format.IsSetting(setting) or (metric ~= nil and type(metric) ~= "boolean") then
        Util.Warn('NativeShop.SetUnits needs "measurements", "weight", "temperature" or "clock", and true, false or nil. Keeping the units.', {
            { "Setting", tostring(setting) },
            { "Value", tostring(metric) },
        })
        return false
    end

    -- Tell every resource, then write what is open again in the new units, in place
    Format.SetSetting(setting, metric)
    metric = Format.GetSetting(setting)
    Util.Trace("A units setting changed:", {
        { "Setting", setting },
        { "Metric", tostring(metric) },
    })
    TriggerEvent(NativeShop.NAME .. ":units", setting, metric)

    redrawTexts()
    return true
end)

Consumers.AddExport("AddSettings", function(key, row)
    PlayerSettings.AddGroup(getCaller(), key, row)
end)
Consumers.AddExport("RemoveSettings", function(key)
    PlayerSettings.RemoveGroup(getCaller(), key)
end)

Consumers.AddExport("Disable", function(text)
    Interrupts.Disable(getCaller(), text)
end)
Consumers.AddExport("Enable", function()
    Interrupts.Enable(getCaller())
end)
Consumers.AddExport("IsDisabled", Interrupts.IsDisabled)

Consumers.AddExport("FinishBuild", function(token, itemDefinitions)
    Bridge.FinishBuild(getCaller(), token, itemDefinitions)
end)
Consumers.AddExport("FinishValidate", function(token, ok, reason)
    Values.FinishValidate(getCaller(), token, ok, reason)
end)
Consumers.AddExport("FinishGuard", function(token, ok, reason)
    Guards.Finish(getCaller(), token, ok, reason)
end)

Consumers.AddExport("Register", function(dispatcher)
    local caller = getCaller()
    Consumers.Register(caller, dispatcher)
    Consumers.ForgetListening(caller)
    Bridge.ForgetRuns(caller)
    return true
end)
Consumers.AddExport("SetListening", function(name, phase, all, on)
    if type(name) ~= "string" or (phase ~= "before" and phase ~= "after") then return false end
    if phase == "before" and not Bridge.CANCELABLE[name] then return false end

    Consumers.SetListening(getCaller(), name, phase, all == true, on == true)
    return true
end)
Consumers.AddExport("WarnIfSlow", function(what, elapsedMs, details)
    if type(what) == "string" and type(elapsedMs) == "number" then
        Util.WarnIfSlow(getCaller(), what, elapsedMs, type(details) == "table" and details or nil)
    end
end)

Consumers.AddExport("ScoreSearch", function(text, entries)
    if type(entries) ~= "table" then return {} end
    return Search.ScoreAll(type(text) == "string" and text or nil, entries)
end)

Consumers.AddExport("Define", function(definition)
    if type(definition) ~= "table" or type(definition.id) ~= "string" then
        Util.Warn("A menu definition must be a table with an id. Ignoring it.")
        return nil
    end

    return State.Define(getCaller(), definition)
end)

Consumers.AddExport("HasMenu", function(key)
    return State.GetMenu(key) ~= nil
end)
Consumers.AddExport("UpdateMenu", function(key, patch, merge)
    if getMenu(key) and type(patch) == "table" then
        State.UpdateMenu(key, patch, merge)
    end
end)

Consumers.AddExport("UpdateItem", function(key, id, patch, merge)
    if getMenu(key) and type(patch) == "table" then
        State.UpdateItem(key, id, patch, merge)
    end
end)
Consumers.AddExport("UpdateItems", function(key, patches, merge)
    if getMenu(key) and type(patches) == "table" then
        State.UpdateItems(key, patches, merge)
    end
end)
Consumers.AddExport("HasItem", function(key, id)
    local menu = State.GetMenu(key)
    return menu ~= nil and menu.byId[id] ~= nil
end)
Consumers.AddExport("SetItems", function(key, itemDefinitions)
    if getMenu(key) then
        State.SetItems(key, itemDefinitions or {})
    end
end)
Consumers.AddExport("AddItem", function(key, itemDefinition, position, max)
    if getMenu(key) and type(itemDefinition) == "table" then
        return State.AddItem(key, itemDefinition, position, max)
    end
end)
Consumers.AddExport("OrderItems", function(key, ids)
    if getMenu(key) and type(ids) == "table" then
        State.OrderItems(key, ids)
    end
end)

Consumers.AddExport("Focus", function(key, ref)
    local menu = getMenu(key)
    if menu then
        Render.MoveFocusTo(menu, ref)
    end
end)
Consumers.AddExport("Refresh", function(key)
    local menu = getMenu(key)
    if menu then
        Render.Refresh(menu)
    end
end)
--- Shows a result on a row, with the error sound when it failed and the menu is on
--- screen.
---@param menu table The menu.
---@param id any The item id.
---@param ok boolean Whether it worked.
---@param text any? The text; one that is not a text shows the default one, with a
--- warning.
---@param retry table? For a server call that failed: the run that Retry runs
--- again.
---@return boolean shown
local function showResult(menu, id, ok, text, retry)
    if text ~= nil and not Util.IsText(text) then
        Util.Warn("A row result's text must be a text. Showing the default one.", Util.GetWhere(menu.key, id))
        text = nil
    end

    local shown = id ~= nil and Results.Show(menu, id, ok == true, text, retry)
    if not ok and Nav.GetCurrentKey() == menu.key then
        Util.PlaySound("NAV_ERROR")
    end

    return shown
end

Consumers.AddExport("ShowResult", function(key, id, ok, text)
    local menu = getMenu(key)
    if not menu then return false end

    if ok == nil then
        Results.Clear(menu, id)
        return true
    end

    return showResult(menu, id, ok, text)
end)

--- Takes what a row's handler returned: shows it on the row, rolls a change back
--- when the handler refused it or failed, and offers Retry when it was a server
--- call that failed.
---@param owner string The resource that answers.
---@param run integer The run's number, from the "handler" call.
---@param ok boolean Whether the handler ran without an error.
---@param result any What it returned first.
---@param text any What it returned second.
---@param canRetry boolean Whether that is the reason of a server call that failed
--- or timed out.
function Bridge.FinishRun(owner, run, ok, result, text, canRetry)
    local entry = Bridge.runs[run]
    if not entry or entry.owner ~= owner then return end

    Bridge.runs[run] = nil
    local menu = State.GetMenu(entry.menu)
    if not menu then return end

    -- Put a refused or failed change back, unless the player changed the row again
    -- meanwhile: then the newer change goes back to what this one started from, if it
    -- is refused too
    local refused = not ok or result == false
    local item = menu.byId[entry.item]
    if refused and entry.change and item and not Values.RollBack(menu, item, entry.change, entry.event) then
        for _, other in pairs(Bridge.runs) do
            if other.change and other.menu == entry.menu and other.item == entry.item and other.change.previous == entry.change.value then
                other.change.previous = entry.change.previous
            end
        end

        Values.Rebase(menu, item, entry.change)
    end

    if not ok then
        showResult(menu, entry.item, false)
    elseif result == false then
        showResult(menu, entry.item, false, text, canRetry and entry or nil)
    elseif result == true and text ~= nil then
        showResult(menu, entry.item, true, text)
    end
end

Consumers.AddExport("FinishRun", function(run, ok, result, text, canRetry)
    Bridge.FinishRun(getCaller(), run, ok == true, result, text, canRetry == true)
end)
Consumers.AddExport("StartBusy", function(key, id, options)
    local _, _, found = getMenuAndItem(key, id)
    if not found then return nil end

    options = type(options) == "table" and options or {}
    options.scope = id ~= nil and "item" or "menu"
    options.key = key
    options.id = id
    options.press = false
    return Busy.Start(getCaller(), options)
end)
Consumers.AddExport("GetSearchText", function(key)
    local menu = getMenu(key)
    return menu and menu.searchText
end)
Consumers.AddExport("SetSearchText", function(key, text)
    local menu = getMenu(key)
    if menu then
        Search.Set(menu, text)
    end
end)
Consumers.AddExport("GetSortOrder", function(key)
    local menu = getMenu(key)
    local order = menu and Sort.GetOrder(menu)
    if order then return order.id, order.descending end
end)
Consumers.AddExport("SetSortOrder", function(key, id, descending)
    local menu = getMenu(key)
    if menu then
        Sort.Set(menu, id, descending)
    end
end)
Consumers.AddExport("GetFilterChoice", function(key)
    local menu = getMenu(key)
    local choice = menu and Filter.GetChoice(menu)
    if choice then return Choices.GetId(choice) end
end)
Consumers.AddExport("SetFilterChoice", function(key, id)
    local menu = getMenu(key)
    if menu then
        Filter.Set(menu, id)
    end
end)
Consumers.AddExport("SetView", function(key, id, group, view)
    local menu, item, found = getMenuAndItem(key, id)
    if not found then return end

    local previous, new = State.SetView(menu, item, group, view)
    if new then
        Render.ApplyViewChange(menu, item, group, previous, new)
    end
end)
Consumers.AddExport("ToggleView", function(key, id, group)
    local menu, item, found = getMenuAndItem(key, id)
    if not found then return end

    -- Warn when a prompt of the shop's own already switches this view
    local focused = item
    if not focused and Nav.GetCurrentKey() == key then
        focused = Render.focused
    end

    local prompt = Render.GetAutoTogglePrompt(menu, focused, group)
    if prompt then
        local message = ("The %s prompt already switches the '%s' view. Yours shows a second one."):format(Util.Capitalize(prompt), group)
        Util.DebugWarn(menu.owner, message, Util.GetWhere(key, focused and focused.id, "views"))
    end

    local previous, new = State.ToggleView(menu, item, group)
    if new then
        Render.ApplyViewChange(menu, item, group, previous, new)
    end

    return new
end)
Consumers.AddExport("GetView", function(key, id, group)
    local menu = getMenu(key)
    if not menu or not Keys.VIEWS[group] then return nil end

    return State.GetView(menu, id ~= nil and menu.byId[id] or nil, group)
end)
Consumers.AddExport("StartCooldown", function(key, id, durationMs, prompt)
    local menu = getMenu(key)
    if not menu or id == nil then return end

    if type(durationMs) ~= "number" or durationMs <= 0 then
        Util.Warn("A cooldown needs a number of milliseconds above 0. Not starting it.", Util.GetWhere(key, id))
        return
    end

    Cooldowns.Start(menu, id, prompt, durationMs)
end)
Consumers.AddExport("ClearCooldown", function(key, id, prompt)
    local menu = getMenu(key)
    if menu then
        Cooldowns.Clear(menu, id, prompt)
    end
end)
Consumers.AddExport("GetCooldown", function(key, id, prompt)
    local menu = getMenu(key)
    return menu and Cooldowns.GetRemaining(menu, id, prompt) or 0
end)
Consumers.AddExport("ResetValue", function(key, id)
    local menu, item = getMenuAndItem(key, id)
    return item ~= nil and Render.ResetValue(menu, item)
end)
Consumers.AddExport("ResetValues", function(key)
    local menu = getMenu(key)
    if not menu then return 0 end

    local count = 0
    for _, item in ipairs(menu.items) do
        if Render.ResetValue(menu, item) then
            count = count + 1
        end
    end

    return count
end)
Consumers.AddExport("IsChanged", function(key, id)
    local _, item = getMenuAndItem(key, id)
    return item ~= nil and Values.IsChanged(item)
end)
Consumers.AddExport("IsShown", function(key)
    return Nav.GetCurrentKey() == key
end)
Consumers.AddExport("IsFocused", function(key, id)
    return Nav.GetCurrentKey() == key and Render.focused ~= nil and Render.focused.id == id and not (State.GetMenu(key) or {}).lazy
end)

Consumers.AddExport("Open", function(key, options)
    local menu = getMenu(key)
    if not menu then return { ok = false, err = "no such menu" } end

    local ok, failure = Nav.Open(key, options)
    return { ok = ok, err = failure }
end)

--- Copies what native-catalog reads of a customization menu's row: its component,
--- whether it is equipped and its camera page.
---@param item table? The row's item.
---@return table? copy
local function copyCustomizeRow(item)
    if not item then return nil end

    local values = item.values
    return {
        component = values.component,
        equipped = values.equipped,
        cameraPage = values.cameraPage,
    }
end

--- Creates the focus hook that tells native-catalog of each focus of a
--- customization menu, as { key, cameraPage, items } and the focused row.
---@param onFocus function native-catalog's function.
---@return fun(menu: table, focused: table?) hook
local function createCatalogFocusHook(onFocus)
    return function(menu, focused)
        local rows = {}
        for index, item in ipairs(menu.items or {}) do
            rows[index] = copyCustomizeRow(item)
        end

        pcall(onFocus, {
            key = menu.key,
            cameraPage = menu.values.cameraPage,
            items = rows,
        }, copyCustomizeRow(focused))
    end
end

--- Removes a focus hook, unless another one took its place.
---@param hook function? The hook.
local function releaseFocusHook(hook)
    if hook and Render.focusHook == hook then
        Render.focusHook = nil
    end
end

-- native-catalog's book opens shop menus: the menu an item `opens` once the book
-- has closed, and an item's customization menu over the counter's open book
-- (overBook). onClose gets the close reason and whether Back was held; onFocus
-- gets each focus of a customization menu, as { key, cameraPage, items } and the
-- focused row, the rows copied by copyCustomizeRow. Both are native-catalog's
-- functions, so a call that fails once native-catalog stopped is dropped
Consumers.AddExport("OpenForCatalog", function(key, options, onClose, onFocus)
    if not getMenu(key) then return { ok = false, err = "no such menu" } end

    options = type(options) == "table" and options or {}
    local hook = onFocus and createCatalogFocusHook(onFocus)
    if hook then
        Render.focusHook = hook
    end

    local ok, failure = Nav.Open(key, {
        path = {},
        overBook = options.overBook == true,
        context = options.context,
        onClose = function(reason, held)
            releaseFocusHook(hook)
            if onClose then
                pcall(onClose, reason, held)
            end
        end,
    })
    if not ok then
        releaseFocusHook(hook)
    end

    return { ok = ok, err = failure }
end)
Consumers.AddExport("GoTo", function(key, options)
    if getMenu(key) then
        Nav.GoTo(key, options)
    end
end)
Consumers.AddExport("Pick", function(key, options)
    if not getMenu(key) then return nil end

    -- Go to the picker in the open shop, or open the shop on it
    options = type(options) == "table" and options or {}
    local session = Nav.session
    if session then
        if not session.current then return nil end

        local pick = Picks.Create(getCaller(), false)
        Nav.GoTo(key, options, { pick = pick })
        return pick.id
    end

    local pick = Picks.Create(getCaller(), true)
    options.path = options.path or {}
    if not Nav.Open(key, options, pick) then
        Picks.Finish(pick, nil)
    end

    return pick.id
end)
Consumers.AddExport("GetPickResult", Picks.Take)
Consumers.AddExport("GoBack", function()
    Nav.GoBack("script")
end)
Consumers.AddExport("Close", function()
    Nav.Close("script")
end)
Consumers.AddExport("Resume", function()
    local ok, failure = Nav.Resume()
    return { ok = ok, err = failure }
end)
Consumers.AddExport("GetCurrent", function()
    local key = Nav.GetCurrentKey()
    if not key then return nil end

    local menu = State.GetMenu(key)
    local item = Render.focused

    return {
        menu = key,
        item = item and not menu.lazy and item.id or nil,
        index = item and Render.focus + 1 or nil,
    }
end)

--- Warns in debug mode when a notice or toast is posted while the shop is on
--- screen, as the game holds feed notices back until the shop closes.
---@param what string The call, such as "NativeShop.Notify".
local function warnIfShopShown(what)
    local session = Nav.session
    if not session or session.closing then return end

    local owner = getCaller()
    Util.DebugWarn(owner, ("%s was called while the shop is open. The game shows no feed notices over the shop, so it shows once the shop closes; show it in the menu instead, such as with item:ShowResult."):format(what), {
        { "Resource", owner },
        { "Menu", tostring(Nav.GetCurrentKey()) },
    }, ("feed:%s:%s"):format(owner, what))
end

Consumers.AddExport("Notify", function(text, duration)
    warnIfShopShown("NativeShop.Notify")
    Toast.Notify(text, duration)
end)

Consumers.AddExport("ShowToast", function(definition)
    if type(definition) ~= "table" then return end

    warnIfShopShown("NativeShop.ShowToast")

    local key = definition.opens
    if key and not State.GetMenu(key) then
        Util.Warn(("Menu '%s' for the toast does not exist. Showing the toast without it."):format(tostring(key)))
        key = nil
    end

    Toast.Show({
        key = key,
        focus = definition.focus,
        title = definition.title,
        text = definition.text,
        icon = definition.icon,
        interactionText = definition.interactionText,
        duration = definition.duration,
    })
end)

-- The game's own text under each key we have replaced
local originals = {}

Consumers.AddExport("SetText", function(key, text)
    if type(key) ~= "string" then return end

    if originals[key] == nil then
        originals[key] = GetStringFromHashKey(key) or ""
    end

    AddTextEntry(key, text ~= nil and Util.GetTextString(text) or originals[key])
    -- The UI reads these texts only when a screen is built
    Nav.Rebuild()
end)

Consumers.AddExport("ShowCard", function(definition)
    if type(definition) ~= "table" then return end

    if definition.tip ~= nil and not definition.horse then
        Util.DebugWarn(getCaller(), "Only the horse card has a tip line. Not showing the tip.")
    end

    Card.Show(definition)
    Card.owner = getCaller()
end)
Consumers.AddExport("IsCardShown", function()
    return Card.shown
end)
Consumers.AddExport("ShowKeyboard", function(definition)
    if type(definition) ~= "table" then
        definition = {}
    end

    return Keyboard.Show(getCaller(), definition)
end)
Consumers.AddExport("CloseKeyboard", function()
    return Keyboard.Close(getCaller())
end)
Consumers.AddExport("GetKeyboardResult", function(id)
    return Keyboard.Take(id)
end)
Consumers.AddExport("BindKey", function(key, definition)
    if type(definition) ~= "table" or type(key) ~= "string" then return false end

    -- A bare menu id is the caller's own, as the Lua API reads it; a full key has a
    -- colon
    local owner = getCaller()
    if not key:find(":", 1, true) then
        key = owner .. ":" .. key
    end

    return Launcher.Bind(owner, key, definition)
end)
Consumers.AddExport("UnbindKey", function(control)
    Launcher.Unbind(getCaller(), control)
end)
Consumers.AddExport("SetDebug", function(on)
    Util.SetDebug(getCaller(), on)
end)

Consumers.AddExport("GetItemDatabase", function(item)
    if type(item) ~= "string" and type(item) ~= "number" then return nil end

    local info = ItemDatabase.Lookup(item)
    if not info then return nil end

    return Util.Copy(info)
end)

-- A consumer that stops takes its menus and its card with it
-- The shop closes if one of its menus was on screen
AddEventHandler("onResourceStop", function(name)
    if name == Util.RESOURCE then return end

    Launcher.RemoveOwner(name)
    Permissions.RemoveOwner(name)
    PlayerSettings.RemoveGroup(name)
    Bridge.ForgetRuns(name)
    if Consumers.Has(name) or next(State.menus) then
        State.RemoveOwner(name)
    end

    Consumers.Forget(name)

    if Card.owner == name then
        Card.Close()
    end
end)
