-- Native Suite API, loaded in any resource with:
--     client_script "@native-shop/client/api.lua"
-- It defines the global NativeShop in that resource. Definitions are copied into
-- the core, but functions stay here: we replace them with handler slots
-- ("menu|item|key", or "menu#key" for the menu's own) that the core names when it
-- wants one run. Item data stays here too, and we put it back into every event

if NativeShop and NativeShop.__api then return end

-- The suite's library, for server calls: loaded into this resource unless it loads
-- it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeShop] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

-- This resource, and the core resource we talk to
local RESOURCE <const> = GetCurrentResourceName()
local CORE <const> = "native-shop"

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeShop",
    namespace = NativeShop,
})
local getCore <const> = helpers.GetCore

--- Sets keys through handle:Set(key, value) one at a time, for Set(table).
---@param handle table The handle.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
local function setEach(handle, patch)
    local ok = true
    for key, value in pairs(patch) do
        if handle:Set(key, value) == false then
            ok = false
        end
    end

    return ok
end

-- The core loads this file too, onto the table its namespace.lua made
NativeShop = NativeShop or {}
NativeShop.__api = true

--- The value that clears a key in a patch:
--- `item:Update({ tooltip = NativeShop.unset })`. A nil in a patch leaves the key
--- as it is.
NativeShop.unset = { __nativeShopUnset = true }

--- Marks a text the game already has, by its text key, for any text field.
---@param key string The game's text key.
---@return table text A game text.
function NativeShop.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- Logging
-- ===================================================================

-- We print in the core's shape (prefix, level, then detail lines) by hand, since
-- this file runs in the consumer's resource, where the core's Util does not exist

--- Formats a message and its detail lines as one block, naming this resource first.
---@param level string "Warning" or "Error".
---@param message string A sentence, ending with a colon when the details describe
--- a failure.
---@param details table? Detail lines: { label, value } pairs, or strings printed
--- as they are.
---@return string text The lines, joined with line breaks.
local function formatLines(level, message, details)
    local lines = {
        ("[NativeShop] %s: %s"):format(level, message),
        ("  Resource: %s"):format(RESOURCE),
    }
    for _, detail in ipairs(details or {}) do
        if type(detail) == "table" then
            lines[#lines + 1] = ("  %s: %s"):format(detail[1], tostring(detail[2]))
        else
            lines[#lines + 1] = "  " .. tostring(detail)
        end
    end

    return table.concat(lines, "\n")
end

--- Prints a warning about this resource's definition or call, in one print.
---@param message string A sentence saying what is wrong and what the shop does
--- about it.
---@param details table? Detail lines: where it happened, and any longer value.
local function printWarning(message, details)
    print(formatLines("Warning", message, details))
end

--- Gets the detail lines that name a handler from its slot: its menu, its item, and
--- its key.
---@param slot string The handler slot, such as "store|beans|onSelect".
---@return table details { label, value } pairs.
local function getSlotDetails(slot)
    local control = slot:match("^key:(.+)$")
    if control then
        return {
            { "Handler", "BindKey" },
            { "Control", control },
        }
    end

    local id, separator, path = slot:match("^([^|#]+)([|#])(.*)$")
    if not id then return { { "Handler", slot } } end

    -- Keys never hold the separator, so its last one splits them
    local details = { { "Menu", id } }
    if separator == "|" then
        local item, key = path:match("^(.*)|([^|]*)$")
        details[#details + 1] = { "Item", item }
        details[#details + 1] = { "Handler", key }
    else
        details[#details + 1] = { "Handler", path }
    end

    return details
end

--- Prints an error a handler raised, with the Lua error under the lines that name
--- the handler.
---@param details table Detail lines that name the handler, as getSlotDetails gives
--- them.
---@param failure any The Lua error.
local function printError(details, failure)
    local lines = {}
    for _, detail in ipairs(details) do
        lines[#lines + 1] = detail
    end

    lines[#lines + 1] = tostring(failure)
    print(formatLines("Error", "A handler failed:", lines))
end

-- ===================================================================
-- Translations
-- ===================================================================

-- This resource's texts by key, read from its locales folder on first use
local translations = nil

-- The keys already warned about, so each one warns once
local missingTexts = {}

--- Gets one of this resource's texts from its locales folder, in the language now.
--- A missing text falls back to English, then to the key; plural forms follow
--- `values.count`.
---@param key string The text's key, such as "menu.title".
---@param values table? Values for the `{name}` placeholders, which may be texts.
---@return string text The text with its placeholders filled in; the key when
--- no language has it.
function NativeShop.Translate(key, values)
    translations = translations or getCore():GetTranslations(RESOURCE) or {}

    local text = translations[key]
    if text == nil then
        text = getCore():PickText(RESOURCE, key, values)
    end

    if text == nil then
        if not missingTexts[key] then
            missingTexts[key] = true
            printWarning("A text has no translation, so its key shows instead:", {
                { "Key", tostring(key) },
            })
        end

        return tostring(key)
    end

    if not values then return text end

    return (text:gsub("{([%w_]+)}", function(name)
        local value = values[name]
        if value == nil then return nil end
        return NativeShop.ToString(value)
    end))
end

--- Gets the string a text reads as now: a string or number as it is, a
--- NativeShop.GetText value in the language now, a NativeShop.GetGameText value as
--- the game has it, and a NativeShop.Format... value in the language now and the
--- units in use.
---@param text any The text.
---@return string text The text as it reads now.
function NativeShop.ToString(text)
    if type(text) == "table" then
        if text.__nativeGameText then return GetStringFromHashKey(text.__nativeGameText) end
        if text.__nativeFormat then return getCore():GetTextString(text) end
        if text.__nativeText then
            if text.resource == RESOURCE then
                return NativeShop.Translate(text.__nativeText, text.values)
            end
            return getCore():GetTextString(text)
        end
    end

    return tostring(text)
end

--- Marks one of this resource's own texts, by its key, for any text field. The shop
--- reads it in the language at the time it shows, so it follows
--- NativeShop.SetLanguage.
---@param key string The text's key in the resource's locales files.
---@param values table? Values for the text's placeholders, as for
--- NativeShop.Translate.
---@return table text A translated text.
function NativeShop.GetText(key, values)
    return { __nativeText = key, resource = RESOURCE, values = values }
end

--- Finds the entries of a list that match a search the way a menu's own search
--- does. Lazy lists use it to search their own data with event.search.
---@generic T
---@param list T[] The entries.
---@param search string? What was searched, such as event.search; nil or blank
--- keeps every entry.
---@param getTexts fun(entry: any): any Gives the texts an entry is found by: one
--- text, or a list of texts with its label first. A text can be a string or a
--- NativeShop.GetText value.
---@param rank boolean? false keeps the list's order instead of putting the best
--- matches first.
---@return any[] matches A new list.
function NativeShop.SearchList(list, search, getTexts, rank)
    if type(search) ~= "string" or not search:find("%S") then
        return table.move(list, 1, #list, 1, {})
    end

    local texts = {}
    for index, entry in ipairs(list) do
        local entryTexts = getTexts(entry)
        if type(entryTexts) ~= "table" or entryTexts.__nativeText or entryTexts.__nativeGameText or entryTexts.__nativeFormat then
            entryTexts = { entryTexts }
        end

        texts[index] = entryTexts
    end

    -- Keep the matches, best first unless asked not to, ties in the list's order
    local scores = getCore():ScoreSearch(search, texts) or {}
    local found = {}
    for index, entry in ipairs(list) do
        if scores[index] then
            found[#found + 1] = { entry = entry, score = scores[index], index = index }
        end
    end

    if rank ~= false then
        table.sort(found, function(first, second)
            if first.score ~= second.score then return first.score > second.score end
            return first.index < second.index
        end)
    end

    local matches = {}
    for index, match in ipairs(found) do
        matches[index] = match.entry
    end

    return matches
end

--- Gets the language texts are shown in: the one picked with
--- NativeShop.SetLanguage, else the game's.
---@return string language A language code: "en", "fr", "de", "it", "es", "pt-BR",
--- "pl", "ru", "ko", "zh-Hant", "ja", "es-MX" or "zh-Hans".
---@return boolean picked Whether it was picked with NativeShop.SetLanguage, rather
--- than the game's.
function NativeShop.GetLanguage()
    return getCore():GetLanguage()
end

--- Picks the language every resource's texts show in, kept between sessions. The
--- open shop redraws and every resource gets the "language" event.
---@param language string? A language code, as NativeShop.GetLanguage returns; nil
--- goes back to the game's language.
---@return boolean changed False when the code is not one of the game's languages.
function NativeShop.SetLanguage(language)
    return getCore():SetLanguage(language) == true
end

-- ===================================================================
-- Formats
-- ===================================================================

--- Creates a format value: a text the core writes out each time it shows.
---@param kind string The format's kind, such as "distance".
---@param value number The value to write out.
---@param decimals integer? The decimals, for the kinds that take them.
---@param minutes integer? The minutes, for a time of day.
---@return table text A format value.
local function createFormat(kind, value, decimals, minutes)
    if type(value) ~= "number" then
        printWarning(("NativeShop.Format%s needs a number. Showing 0 instead."):format(kind:sub(1, 1):upper() .. kind:sub(2)), {
            { "Value", tostring(value) },
        })
        value = 0
    end

    return { __nativeFormat = kind, value = value, decimals = decimals, minutes = minutes }
end

--- Formats a number for any text field, with the decimal mark and thousands
--- separator of the language the player reads, such as "1,250.5" in English or
--- "1.250,5" in German.
---@param value number The number.
---@param decimals integer? How many decimals to show; 0 by default.
---@return table text A format value: put it in a text field, a placeholder value,
--- or read it with NativeShop.ToString.
function NativeShop.FormatNumber(value, decimals)
    return createFormat("number", value, decimals)
end

--- Formats an amount of cash as the game writes money, such as "$12.50", or "25¢"
--- below a dollar.
---@param dollars number The amount in dollars.
---@return table text A format value, as NativeShop.FormatNumber gives.
function NativeShop.FormatMoney(dollars)
    return createFormat("money", dollars)
end

--- Formats a weight in the units in use (see NativeShop.GetUnits): "2.5 kg" in
--- metric, "5.5 lb" in imperial.
---@param kilograms number The weight in kilograms.
---@param decimals integer? How many decimals to show; 1 by default.
---@return table text A format value, as NativeShop.FormatNumber gives.
function NativeShop.FormatWeight(kilograms, decimals)
    return createFormat("weight", kilograms, decimals)
end

--- Formats a temperature in the units in use (see NativeShop.GetUnits): "21 °C" in
--- metric, "70 °F" in imperial.
---@param celsius number The temperature in degrees Celsius, as the game gives it.
---@return table text A format value, as NativeShop.FormatNumber gives.
function NativeShop.FormatTemperature(celsius)
    return createFormat("temperature", celsius)
end

--- Formats a time of day on the clock in use (see NativeShop.GetUnits): "15:05" on
--- the 24-hour clock, "3:05 PM" on the 12-hour clock.
---@param hours integer The hour, 0 to 23, such as GetClockHours() gives.
---@param minutes integer? The minutes, 0 to 59; 0 by default.
---@return table text A format value, as NativeShop.FormatNumber gives.
function NativeShop.FormatTime(hours, minutes)
    return createFormat("time", hours, nil, minutes)
end

--- Formats a fraction as a percentage, such as "80%" for 0.8.
---@param fraction number The fraction: 1 is 100%.
---@param decimals integer? How many decimals to show; 0 by default.
---@return table text A format value, as NativeShop.FormatNumber gives.
function NativeShop.FormatPercent(fraction, decimals)
    return createFormat("percent", fraction, decimals)
end

--- Formats a distance in the units in use (see NativeShop.GetUnits): "850 m" or
--- "12.4 km" in metric, "2,790 ft" or "1.2 mi" in imperial.
---@param meters number The distance in meters, as the game gives it.
---@return table text A format value, as NativeShop.FormatNumber gives.
function NativeShop.FormatDistance(meters)
    return createFormat("distance", meters)
end

--- Formats a speed in the units in use (see NativeShop.GetUnits): "24 kph" in
--- metric, "15 mph" in imperial.
---@param metersPerSecond number The speed in meters a second, as the game gives
--- it.
---@return table text A format value, as NativeShop.FormatNumber gives.
function NativeShop.FormatSpeed(metersPerSecond)
    return createFormat("speed", metersPerSecond)
end

--- Formats a length of time with its largest part and the one under it, such as "45
--- s", "5 min 30 s", "2 h 10 min" or "3 days 4 h".
---@param seconds number The length in seconds.
---@return table text A format value, as NativeShop.FormatNumber gives.
function NativeShop.FormatDuration(seconds)
    return createFormat("duration", seconds)
end

--- Formats how long ago something happened, with its largest part, such as "5 min
--- ago" or "3 days ago", or "just now" under a minute. The text doesn't count on by
--- itself: refresh the row to show a newer time.
---@param seconds number How many seconds ago it happened.
---@return table text A format value, as NativeShop.FormatNumber gives.
function NativeShop.FormatAgo(seconds)
    return createFormat("ago", seconds)
end

--- Gets one of the units settings the formats use, and where it comes from: the
--- player's pick (NativeShop.SetUnits), else the server's (the core's
--- NativeLib.SetUnit), else the player's game settings.
---@param setting string "measurements" (distances and speeds), "weight",
--- "temperature" or "clock" (the time of day).
---@return boolean? metric True for metric (or the 24-hour clock), false for
--- imperial (or the 12-hour clock); nil when setting is none of the four.
---@return string? source "player", "server" or "game".
function NativeShop.GetUnits(setting)
    return getCore():GetUnits(setting)
end

--- Picks one of the units settings for the player, over the server's and the
--- game's, kept between sessions. The open shop redraws and every resource gets the
--- "units" event.
---@param setting string "measurements", "weight", "temperature" or "clock".
---@param metric boolean? True for metric (or the 24-hour clock), false for
--- imperial (or the 12-hour clock), nil to go back to the server's or the game's.
---@return boolean changed False when setting or metric is not one of those.
function NativeShop.SetUnits(setting, metric)
    return getCore():SetUnits(setting, metric) == true
end

-- ===================================================================
-- Stores
-- ===================================================================

-- A store is a table that remembers who read each of its keys: bound keys, items
-- builders and polls. Its data lives in plain tables, and the store and every
-- table in it are stand-ins that read and write through to them, so writing a key
-- can update whatever read it. Watchers are what record their reads

-- The plain table behind each stand-in, and the stand-in of each plain table
local plainTables = setmetatable({}, { __mode = "k" })
local standIns = setmetatable({}, { __mode = "k" })

-- The stand-ins that are stores themselves, which have the store methods
local storeRoots = setmetatable({}, { __mode = "k" })

-- The key a watcher reads when it goes through a whole table, with pairs or #: it
-- changes when a key is added or removed
local EVERY_KEY <const> = {}

-- The watchers that read each key, by plain table and then key: a set of watchers
local readers = setmetatable({}, { __mode = "k" })

-- The watcher whose reads are being recorded
local activeWatcher = nil

-- The watchers to update on the next frame, and whether that update is planned
local dueWatchers = {}
local flushPlanned = false

-- Defined further down, but called before that
local flushWatchers

--- Plans the watchers' update for the next frame, so every write in a frame updates
--- them once.
local function planFlush()
    if flushPlanned then return end

    flushPlanned = true
    CreateThread(function()
        flushPlanned = false
        flushWatchers()
    end)
end

--- Records that the active watcher read a key of a plain table.
---@param plain table The plain table.
---@param key any The key, or EVERY_KEY.
local function track(plain, key)
    local watcher = activeWatcher
    if not watcher then return end

    local byKey = readers[plain]
    if not byKey then
        byKey = {}
        readers[plain] = byKey
    end

    local watchers = byKey[key]
    if not watchers then
        watchers = {}
        byKey[key] = watchers
    end

    if not watchers[watcher] then
        watchers[watcher] = true
        watcher.sets[#watcher.sets + 1] = watchers
    end
end

--- Marks every watcher that read a key of a plain table as due.
---@param plain table The plain table.
---@param key any The key, or EVERY_KEY.
local function trigger(plain, key)
    local byKey = readers[plain]
    local watchers = byKey and byKey[key]
    if not watchers or not next(watchers) then return end

    for watcher in pairs(watchers) do
        dueWatchers[watcher] = true
    end

    planFlush()
end

--- Forgets the reads a watcher recorded.
---@param watcher table The watcher.
local function forgetReads(watcher)
    for _, watchers in ipairs(watcher.sets) do
        watchers[watcher] = nil
    end

    watcher.sets = {}
end

--- Creates a watcher: something that records its reads and is updated when one
--- changes.
---@param update fun(watcher: table) Runs on the frame after a key it read changed.
---@param menuKey string? The menu it belongs to, for polls that only run while it
--- shows.
---@return table watcher
local function createWatcher(update, menuKey)
    return { update = update, menu = menuKey, sets = {} }
end

--- Stops a watcher: it forgets its reads and is no longer updated.
---@param watcher table? The watcher.
local function stopWatcher(watcher)
    if not watcher then return end

    watcher.stopped = true
    forgetReads(watcher)
end

--- Runs a function as a watcher, recording the keys it reads in place of the ones
--- it read before.
---@param watcher table The watcher.
---@param body function The function, which must not raise errors.
---@return any result What body returns.
local function record(watcher, body)
    forgetReads(watcher)

    local previous = activeWatcher
    activeWatcher = watcher
    local ok, result = pcall(body)
    activeWatcher = previous
    if not ok then
        error(result, 0)
    end

    return result
end

-- The metatable of stand-ins
local StandInMetatable = {}

-- The methods of stores, such as store:Poll
local Store = {}

--- Gets the stand-in of a plain table, making it once. Other values, tables with a
--- metatable of their own and stand-ins come back as they are.
---@param value any The value.
---@return any value
local function toStandIn(value)
    if type(value) ~= "table" or plainTables[value] or getmetatable(value) ~= nil then
        return value
    end

    local standIn = standIns[value]
    if not standIn then
        standIn = setmetatable({}, StandInMetatable)
        plainTables[standIn] = value
        standIns[value] = standIn
    end

    return standIn
end

--- Gets the plain table behind a stand-in; other values come back as they are.
---@param value any The value.
---@return any value
local function toPlain(value)
    return plainTables[value] or value
end

StandInMetatable.__index = function(standIn, key)
    local plain = plainTables[standIn]
    local value = plain[key]
    if value == nil and storeRoots[standIn] and Store[key] then return Store[key] end

    track(plain, key)
    return toStandIn(value)
end

StandInMetatable.__newindex = function(standIn, key, value)
    local plain = plainTables[standIn]
    value = toPlain(value)

    local previous = plain[key]
    if previous == value then return end

    plain[key] = value
    trigger(plain, key)
    if previous == nil or value == nil then
        trigger(plain, EVERY_KEY)
    end
end

StandInMetatable.__len = function(standIn)
    local plain = plainTables[standIn]
    track(plain, EVERY_KEY)
    return #plain
end

StandInMetatable.__pairs = function(standIn)
    local plain = plainTables[standIn]
    track(plain, EVERY_KEY)

    return function(_, key)
        local nextKey, value = next(plain, key)
        if nextKey ~= nil then
            track(plain, nextKey)
        end

        return nextKey, toStandIn(value)
    end, standIn, nil
end

--- Creates a store: a table that updates the bound keys, items builders and polls
--- that read it when written. Natives, events and exports see an empty table, so
--- pass them `NativeShop.ToPlain(store)`.
---@param data table? The data to start with, which the store takes over.
---@return table store The store.
function NativeShop.CreateStore(data)
    if data ~= nil and (type(data) ~= "table" or getmetatable(data) ~= nil and not plainTables[data]) then
        printWarning("NativeShop.CreateStore takes a plain table. Starting empty.")
        data = nil
    end

    local store = toStandIn(toPlain(data) or {})
    storeRoots[store] = true
    return store
end

--- Gets the plain table behind a store, or behind a table read from one, so it can
--- be passed to natives, events and exports. It is the store's own data, not a
--- copy: change it through the store, or nothing updates.
---@param value any A store, a table read from one, or any other value, which comes
--- back as it is.
---@return any value The plain table, or the value itself when it is not a
--- store.
function NativeShop.ToPlain(value)
    return toPlain(value)
end

--- Checks whether a value is a store, or a table read from one.
---@param value any The value.
---@return boolean isStore Whether it is a store, or a table read from one.
function NativeShop.IsStore(value)
    return plainTables[value] ~= nil
end

-- The polls by their stop function: { store, plain, key, read, intervalMs, dueAt }
local polls = {}

-- The menus of this resource on screen, by key
local shownMenus = {}

-- Whether the loop that runs the polls is running
local pollLoopRunning = false

-- How long the poll loop waits while no menu on screen reads a polled key
local POLL_IDLE_MS <const> = 250

-- An empty table to loop over where there is no table, never written to
local NOTHING <const> = {}

--- Checks whether a watcher of a menu on screen read a key.
---@param plain table The plain table.
---@param key any The key.
---@param menuKey string? Only this menu, when given.
---@return boolean
local function isReadOnScreen(plain, key, menuKey)
    local byKey = readers[plain]
    for watcher in pairs(byKey and byKey[key] or NOTHING) do
        if watcher.menu and shownMenus[watcher.menu] and (menuKey == nil or watcher.menu == menuKey) then
            return true
        end
    end

    return false
end

--- Runs a poll's read function and writes what it returns into its key.
---@param poll table The poll.
local function runPoll(poll)
    local ok, value = pcall(poll.read)
    if ok then
        poll.store[poll.key] = value
        return
    end

    if not poll.failed then
        poll.failed = true
        printError({
            { "Handler", "store:Poll" },
            { "Key", tostring(poll.key) },
        }, value)
    end
end

--- Runs the polls that are due, while a menu of this resource is on screen: each
--- poll runs every intervalMs while a menu on screen reads its key. The loop stops
--- once no menu is on screen or there are no polls, so nothing runs meanwhile.
local function startPollLoop()
    if pollLoopRunning or next(shownMenus) == nil or next(polls) == nil then return end

    pollLoopRunning = true
    CreateThread(function()
        while next(shownMenus) ~= nil and next(polls) ~= nil do
            local now = GetGameTimer()
            local waitMs = POLL_IDLE_MS
            for _, poll in pairs(polls) do
                if isReadOnScreen(poll.plain, poll.key) then
                    if poll.dueAt == nil or now >= poll.dueAt then
                        poll.dueAt = now + poll.intervalMs
                        runPoll(poll)
                    end

                    waitMs = math.min(waitMs, poll.dueAt - now)
                end
            end

            Wait(math.max(waitMs, 0))
        end

        pollLoopRunning = false
    end)
end

--- Keeps a key of the store up to date with a function, every intervalMs while a
--- menu of this resource that reads the key is on screen. Polling a key again
--- replaces its poll.
---@param key any The store's key to write.
---@param read fun(): any Gets the key's new value. It must not Wait.
---@param intervalMs integer? How often it runs, in milliseconds; 500 by default.
---@return fun() stop Stops the poll.
function Store:Poll(key, read, intervalMs)
    local plain = plainTables[self]
    if type(read) ~= "function" or key == nil then
        printWarning("store:Poll needs a key and a read function. Not polling.", {
            { "Key", tostring(key) },
        })
        return function() end
    end

    intervalMs = math.max(tonumber(intervalMs) or 500, 0)

    -- Replace the key's poll, if it has one
    for stop, poll in pairs(polls) do
        if poll.plain == plain and poll.key == key then
            stop()
        end
    end

    local poll = { store = self, plain = plain, key = key, read = read, intervalMs = intervalMs }
    --- Stops the poll.
    local function stop()
        poll.stopped = true
        polls[stop] = nil
    end

    polls[stop] = poll
    startPollLoop()
    return stop
end

--- Runs the polls whose key a menu read, as it shows.
---@param menuKey string The menu's key.
local function runPollsOf(menuKey)
    local now = GetGameTimer()
    for _, poll in pairs(polls) do
        if isReadOnScreen(poll.plain, poll.key, menuKey) then
            poll.dueAt = now + poll.intervalMs
            CreateThread(function()
                runPoll(poll)
            end)
        end
    end

    startPollLoop()
end

--- Reads a path of a store: "name", or "parent.child" through the tables in it.
---@param store table The store.
---@param path any The path, or any other key.
---@return any value
local function readPath(store, path)
    if type(path) ~= "string" then return store[path] end

    local value = store
    for part in path:gmatch("[^%.]+") do
        if type(value) ~= "table" then return nil end
        value = value[part]
    end

    return value
end

--- Writes a path of a store, as readPath reads it. The tables on the way must
--- exist.
---@param store table The store.
---@param path any The path, or any other key.
---@param value any The value.
---@return boolean written False when a table on the way is missing.
local function writePath(store, path, value)
    if type(path) ~= "string" then
        store[path] = value
        return true
    end

    local parent = store
    local last = nil
    for part in path:gmatch("[^%.]+") do
        if last ~= nil then
            parent = parent[last]
            if type(parent) ~= "table" then return false end
        end

        last = part
    end

    if last == nil then return false end

    parent[last] = value
    return true
end

-- ===================================================================
-- Local Registries
-- ===================================================================

-- Handler functions, by slot
local handlers = {}

-- Item data, by menu id and then item id
local itemData = {}

-- Lazy items' data, by menu id and then index
local lazyData = {}

-- The counts behind the ids of menus and items defined without one
local autoMenuCount = 0
local autoItemCounts = {}

-- Event listeners, by phase and scope ("after:own", "before:all"), then event
-- name: a set of handler functions
local listeners = {
    ["after:own"] = {},
    ["after:all"] = {},
    ["before:own"] = {},
    ["before:all"] = {},
}

-- The events a "before" handler can cancel
local CANCELABLE <const> = { open = true, prompt = true, change = true }

-- Row presets, by name: item definitions that items name with their preset key
local presets = {}

-- Menu handles, by menu key, so each menu has one handle
local handles = {}

-- The itemDatabaseMenus options of each menu, shared by the menus it links to
local linkedOptions = {}

-- The server actions of rows and menus, by the slot of the Select handler that
-- runs them, or of the onChange handler on a value row: { name, args, onChange }
local serverActions = {}

-- The Select slots whose server action waits for its answer, so a second press
-- does nothing
local runningActions = {}

-- Calls a server callback and waits for its answer (defined with
-- NativeShop.Request)
local sendRequest

--- Gets the full key of a menu handle or id. Ids without a resource are this
--- resource's.
---@param reference any A handle, an id, or a full key ("resource:id").
---@return string? key Nil when reference is neither a handle nor a string.
local function getKey(reference)
    if type(reference) == "table" and reference.__nativeShopMenu then return reference.key end
    if type(reference) ~= "string" then return nil end
    if reference:find(":", 1, true) then return reference end
    return RESOURCE .. ":" .. reference
end

--- Gets the id in a menu key ("resource:id" to "id") when it is this resource's.
---@param key string The full key.
---@return string? id Nil when the key is another resource's.
local function getLocalId(key)
    local resource, id = key:match("^(.-):(.*)$")
    if resource == RESOURCE then return id end
end

-- The slots each lazy row registered, by the row's slot base, so a rebuilt row
-- drops only its own slots; and the base being built
local lazySlots = {}
local collectingBase = nil

--- Notes a slot the lazy row being built registers.
---@param slot string The slot.
local function collectSlot(slot)
    if not collectingBase then return end

    local slots = lazySlots[collectingBase]
    if not slots then
        slots = {}
        lazySlots[collectingBase] = slots
    end

    slots[#slots + 1] = slot
end

--- Drops every handler whose slot starts with a prefix.
---@param prefix string The start of the slots to drop, such as "store|".
local function releaseSlots(prefix)
    for base in pairs(lazySlots) do
        if base:sub(1, #prefix) == prefix then
            lazySlots[base] = nil
        end
    end

    for slot in pairs(serverActions) do
        if slot:sub(1, #prefix) == prefix then
            serverActions[slot] = nil
        end
    end

    for slot in pairs(handlers) do
        if slot:sub(1, #prefix) == prefix then
            handlers[slot] = nil
        end
    end
end

--- Keeps a handler function under a slot name.
---@param slot string The name the core calls the handler by.
---@param handler function The handler.
---@return string slot The slot, to send to the core in the handler's place.
local function registerHandler(slot, handler)
    handlers[slot] = handler
    collectSlot(slot)
    return slot
end

--- Copies a value so it can be sent to the core: handles become their keys, and
--- functions are dropped with a warning.
---@param value any The value to copy.
---@param where table Detail lines that say where the value is, for the warning.
---@return any copy
local function convert(value, where)
    local valueType = type(value)
    if valueType == "function" then
        printWarning("A function is only allowed as a handler. Ignoring it.", where)
        return nil
    end

    if valueType ~= "table" then return value end

    value = toPlain(value)
    if value.__nativeShopMenu then return value.key end
    if value.__nativeShopItem then return value.id end

    local copy = {}
    for key, field in pairs(value) do
        copy[key] = convert(field, where)
    end

    return copy
end

--- Copies a table, one level deep.
---@param source table The table to copy.
---@return table copy
local function copyTable(source)
    local copy = {}
    for key, value in pairs(source) do
        copy[key] = value
    end

    return copy
end

-- Defined further down, but called before that
local defineMenu, defineItemDatabaseMenu, convertItemPatch, getMenuHandle, getItemHandle

-- ===================================================================
-- Bound Keys
-- ===================================================================

-- A key of a menu or item set to a function, when it is not a handler key, is
-- bound: the function gives the key's value, and runs again when a store key it
-- read changes. The new values reach the core once a frame, one patch per menu.
-- Items bind their value to a store key with bind, and menus refresh on events
-- with refreshOn; the store, bind and refreshOn keys stay in this resource

-- Keys that take a handler function without the "on" prefix; a serverArgs function
-- gives a server action's arguments
local HANDLER_KEYS <const> = {
    items = true,
    item = true,
    closeWhen = true,
    canEnter = true,
    canLeave = true,
    validate = true,
    serverArgs = true,
}

-- Keys that start with "on" but hold a value rather than a handler
local VALUE_ON_KEYS <const> = { onHorse = true }

-- The watchers of items with bound keys, by local menu id and then item id
local itemWatchers = {}

-- The watchers of menus' own bound keys, and of their items builders, by local
-- menu id
local menuWatchers = {}
local builderWatchers = {}

-- The store each menu names with its store key, by local menu id
local menuStores = {}

-- The events each menu refreshes on (refreshOn), and their event handlers, by
-- local menu id
local refreshNames = {}
local refreshHandlers = {}

-- What the watchers send on the next flush: item patches by menu key and item id,
-- menu patches by menu key, and the menus to refresh
local itemPatches = {}
local menuPatches = {}
local dueRefreshes = {}

--- Checks whether a key takes a handler function, rather than being bound by one.
---@param key any The key.
---@return boolean
local function isHandlerKey(key)
    if type(key) ~= "string" or VALUE_ON_KEYS[key] then return false end

    return key:match("^on%u") ~= nil or HANDLER_KEYS[key] == true
end

--- Checks whether a menu key takes a handler function: a lazy list's count function
--- too, which counts its items for its search, filter and sort.
---@param key any The key.
---@return boolean
local function isMenuHandlerKey(key)
    return key == "count" or isHandlerKey(key)
end

--- Checks whether a value is NativeShop.unset.
---@param value any The value.
---@return boolean
local function isUnset(value)
    return type(value) == "table" and value.__nativeShopUnset == true
end

--- Checks whether two values sent to the core are the same, tables key by key.
---@param first any
---@param second any
---@return boolean
local function isSame(first, second)
    if first == second then return true end
    if type(first) ~= "table" or type(second) ~= "table" then return false end

    for key, value in pairs(first) do
        if not isSame(value, second[key]) then return false end
    end

    for key in pairs(second) do
        if first[key] == nil then return false end
    end

    return true
end

--- Gets the values of a watcher's bound keys, recording the store keys they read. A
--- function that raises an error leaves its key out, so the key keeps its last
--- value.
---@param watcher table The watcher: bound (key -> function), getEvent and where.
---@return table values Key -> the value as the core takes it; NativeShop.unset for
--- nil.
local function evaluate(watcher)
    local event = watcher.getEvent()
    return record(watcher, function()
        local values = {}
        for key, compute in pairs(watcher.bound) do
            local where = copyTable(watcher.where)
            where[#where + 1] = { "Key", key }

            local ok, value = pcall(compute, event)
            if not ok then
                printError(where, value)
            elseif value == nil then
                values[key] = NativeShop.unset
            else
                values[key] = convert(value, where)
            end
        end

        return values
    end)
end

--- Updates a watcher's bound keys, sending the ones whose value changed.
---@param watcher table The watcher.
local function updateBound(watcher)
    local patch = nil
    for key, value in pairs(evaluate(watcher)) do
        if not isSame(value, watcher.last[key]) then
            watcher.last[key] = value
            patch = patch or {}
            patch[key] = value
        end
    end

    if patch then
        watcher.send(patch)
    end
end

--- Creates the watcher of an item's bound keys.
---@param menuId string The local id of the item's menu.
---@param id any The item's id.
---@param getData fun(): any Gets the item's data, for the functions' event.
---@return table watcher
local function createItemWatcher(menuId, id, getData)
    local menuKey = getKey(menuId)
    local watcher = createWatcher(updateBound, menuKey)
    watcher.bound = {}
    watcher.last = {}
    watcher.where = {
        { "Menu", menuId },
        { "Item", id },
    }

    watcher.getEvent = function()
        local menu = getMenuHandle(menuKey)
        return { menu = menu, item = getItemHandle(menu, id), data = getData() }
    end

    watcher.send = function(patch)
        itemPatches[menuKey] = itemPatches[menuKey] or {}
        local pending = itemPatches[menuKey][id] or {}
        for key, value in pairs(patch) do
            pending[key] = value
        end

        itemPatches[menuKey][id] = pending
    end

    return watcher
end

--- Creates the watcher of a menu's own bound keys.
---@param menuId string The menu's local id.
---@return table watcher
local function createMenuWatcher(menuId)
    local menuKey = getKey(menuId)
    local watcher = createWatcher(updateBound, menuKey)
    watcher.bound = {}
    watcher.last = {}
    watcher.where = { { "Menu", menuId } }

    watcher.getEvent = function()
        return { menu = getMenuHandle(menuKey) }
    end

    watcher.send = function(patch)
        local pending = menuPatches[menuKey] or {}
        for key, value in pairs(patch) do
            pending[key] = value
        end

        menuPatches[menuKey] = pending
    end

    return watcher
end

--- Gets the watcher of a menu's items builder, making it once. A store key the
--- builder read changing refreshes the menu while it is on screen.
---@param menuId string The menu's local id.
---@return table watcher
local function getBuilderWatcher(menuId)
    local watcher = builderWatchers[menuId]
    if not watcher then
        watcher = createWatcher(function(self)
            if shownMenus[self.menu] then
                dueRefreshes[self.menu] = true
            end
        end, getKey(menuId))
        builderWatchers[menuId] = watcher
    end

    return watcher
end

--- Puts the values of a watcher's bound keys into a definition or patch, recording
--- them as sent.
---@param watcher table The watcher.
---@param target table The definition or patch.
---@param keys table? These keys, and the others only when their value changed (a
--- set); all when nil.
---@param keepUnset boolean? Whether a key that is nil goes in as NativeShop.unset,
--- as a patch needs.
local function fillBound(watcher, target, keys, keepUnset)
    for key, value in pairs(evaluate(watcher)) do
        if keys == nil or keys[key] or not isSame(value, watcher.last[key]) then
            watcher.last[key] = value
            if keepUnset or not isUnset(value) then
                target[key] = value
            end
        end
    end
end

--- Stops watching an item, dropping what it was about to send.
---@param menuId string The local id of the item's menu.
---@param id any The item's id.
local function stopItemWatcher(menuId, id)
    local byId = itemWatchers[menuId]
    if not byId or not byId[id] then return end

    stopWatcher(byId[id])
    byId[id] = nil

    local pending = itemPatches[getKey(menuId)]
    if pending then
        pending[id] = nil
    end
end

--- Stops watching every item of a menu, dropping what they were about to send.
---@param menuId string The menu's local id.
local function stopItemWatchers(menuId)
    for _, watcher in pairs(itemWatchers[menuId] or {}) do
        stopWatcher(watcher)
    end

    itemWatchers[menuId] = nil
    itemPatches[getKey(menuId)] = nil
end

--- Gets the store and path an item's bind names: its own store, else its menu's.
---@param menuId string The local id of the item's menu.
---@param bind any The bind key: a store key, or a path such as "horse.name".
---@param store any The item's own store key.
---@param where table Detail lines that say where the item is, for warnings.
---@return table? binding { store, path }; nil when there is no store.
local function getBinding(menuId, bind, store, where)
    if bind == nil or bind == false or isUnset(bind) then return nil end

    store = store or menuStores[menuId]
    if not plainTables[store] then
        printWarning("bind needs a store: the item's or its menu's store key. Ignoring it.", where)
        return nil
    end

    return { store = store, path = bind }
end

--- Makes an item's bind a bound value: the value reads the store, and a change the
--- player makes writes it back (noteEvent).
---@param bound table The item's bound keys, which get value.
---@param binding table { store, path }.
local function bindValue(bound, binding)
    bound.value = function()
        return readPath(binding.store, binding.path)
    end
end

--- Sets the events a menu refreshes on while it is on screen, replacing the ones
--- before.
---@param menuId string The menu's local id.
---@param names any An event name or a list of them; nil for none.
local function setRefreshTriggers(menuId, names)
    for _, handler in ipairs(refreshHandlers[menuId] or {}) do
        RemoveEventHandler(handler)
    end

    refreshHandlers[menuId] = nil
    refreshNames[menuId] = nil
    if names == nil or isUnset(names) then return end

    if type(names) == "string" then
        names = { names }
    end

    if type(names) ~= "table" then
        printWarning("refreshOn takes an event name or a list of them. Ignoring it.", {
            { "Menu", menuId },
        })
        return
    end

    -- Refresh on each event, once a frame however often it fires
    local menuKey = getKey(menuId)
    local eventHandlers = {}
    for _, name in ipairs(names) do
        if type(name) == "string" then
            eventHandlers[#eventHandlers + 1] = AddEventHandler(name, function()
                if shownMenus[menuKey] then
                    dueRefreshes[menuKey] = true
                    planFlush()
                end
            end)
        else
            printWarning("refreshOn takes event names. Ignoring one that is not a string.", {
                { "Menu", menuId },
                { "Event", tostring(name) },
            })
        end
    end

    refreshHandlers[menuId] = eventHandlers
    refreshNames[menuId] = names
end

--- Sets the store a menu's items bind to.
---@param menuId string The menu's local id.
---@param store any The store; nil for none.
local function setMenuStore(menuId, store)
    if store ~= nil and not isUnset(store) and not plainTables[store] then
        printWarning("The store key takes a store from NativeShop.CreateStore. Ignoring it.", {
            { "Menu", menuId },
        })
        store = nil
    end

    menuStores[menuId] = not isUnset(store) and store or nil
end

--- Stops everything this resource does for a menu's bound keys and refresh
--- triggers, as it is replaced or removed.
---@param menuId string The menu's local id.
local function forgetBound(menuId)
    stopItemWatchers(menuId)
    stopWatcher(menuWatchers[menuId])
    stopWatcher(builderWatchers[menuId])
    menuWatchers[menuId] = nil
    builderWatchers[menuId] = nil
    menuPatches[getKey(menuId)] = nil
    setRefreshTriggers(menuId, nil)
    menuStores[menuId] = nil
end

--- Sends the watchers' new values to the core, after updating the watchers that are
--- due.
flushWatchers = function()
    local due = dueWatchers
    dueWatchers = {}
    for watcher in pairs(due) do
        if not watcher.stopped then
            watcher.update(watcher)
        end
    end

    local menus = menuPatches
    local items = itemPatches
    local refreshes = dueRefreshes
    menuPatches = {}
    itemPatches = {}
    dueRefreshes = {}
    for menuKey, patch in pairs(menus) do
        getCore():UpdateMenu(menuKey, patch, false)
    end

    for menuKey, patches in pairs(items) do
        getCore():UpdateItems(menuKey, patches, false)
    end

    for menuKey in pairs(refreshes) do
        getCore():Refresh(menuKey)
    end
end

--- Keeps track of what the core reports about this resource's menus: which are on
--- screen, and the changes the player makes to rows that bind their value.
---@param name string The event's name.
---@param event table The event, as the core sends it.
local function noteEvent(name, event)
    if name == "enter" then
        shownMenus[event.menu] = true
        runPollsOf(event.menu)
    elseif name == "leave" then
        shownMenus[event.menu] = nil
    elseif name == "change" and event.item ~= nil and event.menu then
        local menuId = getLocalId(event.menu) or event.menu
        local watcher = itemWatchers[menuId] and itemWatchers[menuId][event.item]
        local binding = watcher and watcher.binding
        if not binding then return end

        watcher.last.value = convert(event.value, watcher.where)
        if not writePath(binding.store, binding.path, event.value) then
            printWarning("A bound row's change could not be written: a table on its bind path is missing.", {
                { "Menu", menuId },
                { "Item", event.item },
                { "Bind", tostring(binding.path) },
            })
        end
    end
end

--- Checks whether a definition or patch makes a value row, whose server action runs
--- on change: options, a range, a toggle or an input.
---@param source table The definition or patch.
---@return boolean
local function isChangeRow(source)
    if type(source.options) == "table" and #source.options > 0 then return true end
    return type(source.range) == "table" or (source.toggle ~= nil and source.toggle ~= false) or type(source.input) == "table"
end

--- Runs the server action of a row or menu as its Select handler, or of a value row
--- as its onChange, returning the server's ok and text. A Select press while the
--- last one waits does nothing.
---@param slot string The handler's slot, which the action is kept under.
---@param event table The Select or change event.
---@return boolean? ok
---@return any text
local function runServerAction(slot, event)
    local action = serverActions[slot]
    if not action or not action.name or runningActions[slot] then return nil end

    -- Get the arguments; a function that returns nothing cancels the action
    local arguments = action.args
    if type(arguments) == "function" then
        arguments = arguments(event)
        if arguments == nil or arguments == false then return nil end

        if type(arguments) ~= "table" then
            printWarning("A serverArgs function must return a list of arguments. Not running the action.", {
                { "Action", action.name },
            })
            return nil
        end
    elseif action.onChange then
        -- A change sends the row's new value after the listed arguments
        local list = arguments or {}
        arguments = table.pack(table.unpack(list, 1, list.n or #list))
        arguments.n = arguments.n + 1
        arguments[arguments.n] = event.value
    end

    arguments = arguments or {}
    runningActions[slot] = not action.onChange or nil
    local results = table.pack(pcall(sendRequest, action.name, table.pack(table.unpack(arguments, 1, arguments.n or #arguments))))
    runningActions[slot] = nil
    if not results[1] then
        error(results[2], 0)
    end

    -- Show the wait on the row as Select's cooldown until the server allows it: the
    -- refusal plays the error sound and replaces the row's last result, but isn't
    -- kept, so its fixed "Wait 10 s" doesn't outlive the countdown. A change past
    -- the rate limit goes back instead, so the row shows what the server has
    local waitMs = results[2]
    local ok = results[3]
    local text = results[4]
    if waitMs and event.item and not action.onChange then
        event.item:ShowResult(false, text)
        event.item:ClearResult()
        event.item:StartCooldown(waitMs, "select")
        return nil
    end

    return ok, text
end

--- Takes the serverAction and serverArgs keys of a definition or patch out of its
--- copy for the core, keeping them here, and puts in the handler that runs the
--- action: Select's, or on a value row onChange's.
---@param source table The definition or patch.
---@param copy table Its copy for the core.
---@param slot string The slot of the Select handler, such as
--- "store|beans|onSelect".
---@param where table Detail lines that say where the keys are, for warnings.
---@param changeRow boolean? Whether the row's action runs on change (isChangeRow).
local function convertServerAction(source, copy, slot, where, changeRow)
    -- The keys stay out of the core, and so does the slot a serverArgs function got
    local name = source.serverAction
    local arguments = source.serverArgs
    copy.serverAction = nil
    copy.serverArgs = nil
    if name == nil and arguments == nil then return end

    local handlerKey = "onSelect"
    local changeSlot = slot:gsub("onSelect$", "onChange")
    if changeSlot ~= slot and (changeRow or serverActions[changeSlot]) then
        handlerKey = "onChange"
        slot = changeSlot
    end

    local action = serverActions[slot] or {}
    action.onChange = handlerKey == "onChange" or nil
    if arguments ~= nil then
        if arguments == NativeShop.unset then
            action.args = nil
        elseif type(arguments) == "table" or type(arguments) == "function" then
            action.args = arguments
        else
            printWarning("serverArgs must be a list of arguments or a function that returns one. Ignoring it.", where)
        end
    end

    serverActions[slot] = action
    collectSlot(slot)
    if name == nil then return end

    if name == NativeShop.unset then
        serverActions[slot] = nil
        if source[handlerKey] == nil then
            copy[handlerKey] = NativeShop.unset
        end
    elseif type(name) ~= "string" or name == "" then
        printWarning("serverAction must be the name of a server callback. Ignoring it.", where)
    elseif source[handlerKey] ~= nil then
        printWarning(("A row has both serverAction and %s. Only %s runs."):format(handlerKey, handlerKey), where)
    else
        action.name = name
        copy[handlerKey] = registerHandler(slot, function(event)
            return runServerAction(slot, event)
        end)
    end
end

--- Gets an item definition with its presets filled in under the item's own keys,
--- table keys merged key by key. Presets may name presets of their own.
---@param definition table The item's definition.
---@param where table Detail lines that say where the item is, for warnings.
---@param seen table? The presets already filled in on this path, to stop loops.
---@return table definition The definition itself when it names no preset, else a
--- new table.
local function applyPresets(definition, where, seen)
    local names = definition.preset
    if names == nil then return definition end
    if type(names) ~= "table" then
        names = { names }
    end

    -- Fill in each preset in turn, so later presets win over earlier ones
    local merged = {}
    seen = seen or {}
    for _, name in ipairs(names) do
        local preset = presets[name]
        if not preset then
            printWarning(("Preset '%s' is not defined. Ignoring it."):format(tostring(name)), where)
        elseif seen[name] then
            printWarning(("Preset '%s' names itself through its presets. Ignoring it."):format(tostring(name)), where)
        else
            seen[name] = true
            for key, value in pairs(applyPresets(preset, where, seen)) do
                merged[key] = value
            end

            seen[name] = nil
        end
    end

    -- Put the item's own keys over the presets', merging plain tables one level deep
    for key, value in pairs(definition) do
        local base = merged[key]
        if type(value) == "table" and type(base) == "table" and value[1] == nil and base[1] == nil and not value.__nativeShopMenu and not value.__nativeShopUnset then
            local combined = copyTable(base)
            for field, fieldValue in pairs(value) do
                combined[field] = fieldValue
            end

            merged[key] = combined
        else
            merged[key] = value
        end
    end

    merged.preset = nil
    return merged
end

--- Copies an item definition for the core. Handler functions become slots under
--- slotBase, an inline menu is defined as a child and becomes `opens`, and bound
--- keys get their values.
---@param menuId string The local id of the item's menu.
---@param definition table The item's definition.
---@param id any The item's id.
---@param slotBase string The start of the item's handler slots, such as
--- "store|beans".
---@param dataStore table? Where the item's data is kept, by item id; without it,
--- bound keys are not watched.
---@return table copy The item as the core takes it.
local function copyItem(menuId, definition, id, slotBase, dataStore)
    local where = {
        { "Menu", menuId },
        { "Item", id },
    }
    definition = applyPresets(definition, where)

    -- Where each key is, for warnings: the key line changes for each key, as a warning
    -- prints at once
    local keyLine = { "Key", nil }
    local keyWhere = { where[1], where[2], keyLine }

    -- Copy each key, turning handlers into slots and inline menus into opens
    local copy = {}
    local bound = {}
    for key, value in pairs(definition) do
        if type(value) == "function" and isHandlerKey(key) then
            copy[key] = registerHandler(slotBase .. "|" .. key, value)
        elseif type(value) == "function" then
            bound[key] = value
        elseif key == "menu" and type(value) == "table" and not value.__nativeShopMenu then
            local child = copyTable(value)

            child.id = child.id or (menuId .. "." .. tostring(id))
            child.parent = child.parent or menuId
            local childHandle = defineMenu(child)
            if childHandle then
                copy.opens = childHandle.key
            end
        elseif key == "menu" then
            copy.opens = value.key
        elseif key == "opens" then
            copy.opens = getKey(value) or value
        elseif key == "itemDatabaseMenu" then
            local linked = defineItemDatabaseMenu(menuId, definition, id)
            copy.opens = linked and linked.key or copy.opens
        elseif key ~= "data" and key ~= "bind" and key ~= "store" then
            keyLine[2] = key
            copy[key] = convert(value, keyWhere)
        end
    end

    convertServerAction(definition, copy, slotBase .. "|onSelect", where, isChangeRow(definition))

    -- The item's data stays in this resource
    copy.id = id
    if dataStore then
        dataStore[id] = definition.data
        stopItemWatcher(menuId, id)
    end

    -- Bind the value to the store, which wins over a value of its own
    local binding = getBinding(menuId, definition.bind, definition.store, where)
    if binding then
        if definition.value ~= nil then
            printWarning("bind sets the value, so the item's value is ignored.", where)
        end

        bindValue(bound, binding)
    end

    -- Fill in the bound keys, watching them unless the item is a lazy list's
    if next(bound) then
        local watcher = createItemWatcher(menuId, id, function()
            if dataStore then return dataStore[id] end
            return definition.data
        end)
        watcher.bound = bound
        watcher.binding = binding
        watcher.store = definition.store
        fillBound(watcher, copy)
        if dataStore then
            itemWatchers[menuId] = itemWatchers[menuId] or {}
            itemWatchers[menuId][id] = watcher
        else
            stopWatcher(watcher)
        end
    end

    return copy
end

--- Gets the next id for an item added without one: "_+1", "_+2" and so on, per
--- menu.
---@param menuId string The local id of the menu.
---@return string id
local function getNextItemId(menuId)
    autoItemCounts[menuId] = (autoItemCounts[menuId] or 0) + 1
    return "_+" .. autoItemCounts[menuId]
end

--- Copies a list of item definitions, replacing the menu's item handlers and data.
--- Ids default to "_<position>", so they stay the same each build.
---@param menuId string The local id of the menu.
---@param list table[]? The item definitions.
---@return table[] copies The items as the core takes them.
local function copyItems(menuId, list)
    -- Forget the menu's old item handlers and data
    local copies = {}
    itemData[menuId] = {}
    releaseSlots(menuId .. "|")
    stopItemWatchers(menuId)

    -- Copy each item, giving the ones without an id their position
    for position, definition in ipairs(list or {}) do
        if type(definition) == "table" then
            local id = definition.id
            if id == nil then
                id = "_" .. position
            end

            copies[#copies + 1] = copyItem(menuId, definition, id, menuId .. "|" .. tostring(id), itemData[menuId])
        end
    end

    return copies
end

-- ===================================================================
-- Handles
-- ===================================================================

local Menu = {}
local Item = {}

--- Lowers a name's first letter, so SetTitle sets the title key.
---@param text string The name after Set or Get, such as "Title".
---@return string key
local function lowerFirstLetter(text)
    return text:sub(1, 1):lower() .. text:sub(2)
end

--- Makes an __index function that makes Set<Key> and Get<Key> methods on the fly.
--- Named methods win.
---@param methods table The named methods of the handle's kind.
---@return fun(handle: table, key: any): any index
local function createDynamicIndex(methods)
    return function(_, key)
        local method = methods[key]
        if method then return method end
        if type(key) ~= "string" then return nil end

        -- Make Set<Key>(value) as Set("<key>", value), and Get<Key>() as Get("<key>")
        local name = key:match("^Set(%u.*)$")
        if name then
            return function(handle, value)
                return handle:Set(lowerFirstLetter(name), value)
            end
        end

        name = key:match("^Get(%u.*)$")
        if name then
            return function(handle)
                return handle:Get(lowerFirstLetter(name))
            end
        end
    end
end

local MenuMetatable = { __index = createDynamicIndex(Menu) }
local ItemMetatable = { __index = createDynamicIndex(Item) }

--- Makes a function that gets the handle for a key, making each handle once.
---@param marker string The field that marks the handle's kind, such as
--- "__nativeShopMenu".
---@param metatable table The metatable of the handle's kind.
---@param cache table Key -> handle.
---@return fun(key: string?): table? getHandle Gets the handle for a key; nil for a
--- nil key.
local function createHandleGetter(marker, metatable, cache)
    return function(key)
        if not key then return nil end

        local handle = cache[key]
        if not handle then
            handle = setmetatable({
                [marker] = true,
                key = key,
                id = getLocalId(key) or key,
            }, metatable)
            cache[key] = handle
        end

        return handle
    end
end

-- Gets the handle for a menu key
getMenuHandle = createHandleGetter("__nativeShopMenu", MenuMetatable, handles)

--- Gets a handle for an item of a menu.
---@param menu table? The menu's handle.
---@param id any The item's id.
---@return table item
getItemHandle = function(menu, id)
    return setmetatable({ __nativeShopItem = true, menu = menu, id = id }, ItemMetatable)
end

--- Gets the menu's local id when it is this resource's. Warns otherwise, since only
--- a resource's own menus can run its handlers.
---@param menu table The menu's handle.
---@param where table Detail lines that say where the handler is, for the warning.
---@return string? id Nil when the menu is another resource's.
local function getOwnId(menu, where)
    local id = getLocalId(menu.key)
    if not id then
        printWarning("Handlers can only be set on your own menus. Ignoring it.", where)
    end

    return id
end

--- Converts one menu patch into what the core takes.
---@param menu table The menu's handle.
---@param patch table Key -> new value.
---@return table converted
local function convertMenuPatch(menu, patch)
    local id = getLocalId(menu.key)
    local converted = {}
    local bound = {}

    -- The store comes first, since new items bind to it
    if patch.store ~= nil and getOwnId(menu, { { "Menu", menu.key }, { "Key", "store" } }) then
        setMenuStore(id, patch.store)
    end

    for key, value in pairs(patch) do
        local where = {
            { "Menu", menu.key },
            { "Key", key },
        }
        if type(value) == "function" then
            if getOwnId(menu, where) then
                if isMenuHandlerKey(key) then
                    converted[key] = registerHandler(id .. "#" .. key, value)
                else
                    bound[key] = value
                end
            end
        elseif key == "items" and type(value) == "table" then
            converted.items = copyItems(id or menu.key, value)
        elseif key == "refreshOn" then
            if getOwnId(menu, where) then
                setRefreshTriggers(id, value)
            end
        elseif key ~= "store" then
            converted[key] = convert(value, where)
        end
    end

    if (patch.serverAction ~= nil or patch.serverArgs ~= nil) and getOwnId(menu, {
        { "Menu", menu.key },
        { "Key", "serverAction" },
    }) then
        convertServerAction(patch, converted, id .. "#onSelect", { { "Menu", menu.key } })
    end

    -- A value set here replaces the key's binding, and a function binds it
    local watcher = id and menuWatchers[id]
    if watcher then
        for key in pairs(converted) do
            watcher.bound[key] = nil
            watcher.last[key] = nil
        end
    end

    if next(bound) then
        if not watcher then
            watcher = createMenuWatcher(id)
            menuWatchers[id] = watcher
        end

        for key, compute in pairs(bound) do
            watcher.bound[key] = compute
        end

        fillBound(watcher, converted, bound, true)
    elseif watcher and not next(watcher.bound) then
        stopWatcher(watcher)
        menuWatchers[id] = nil
    end

    return converted
end

--- Opens the shop on this menu.
---@param options table? Open options: focus, path, context, history, holdToClose,
--- orbitCamera, replace, allowWalking, closeOnInterrupt and interrupts.
---@return boolean ok Whether the shop opened.
---@return string? reason Why it did not, such as "busy".
function Menu:Open(options)
    return NativeShop.Open(self, options)
end

--- Moves to this menu in the open shop, putting the current one behind it for Back.
---@param options table? Navigation options: focus, path, context and history
--- (false: Back skips this menu once the player moves on from it).
function Menu:GoTo(options)
    return NativeShop.GoTo(self, options)
end

--- Shows this menu as a picker and waits until the player picks a row, as
--- NativeShop.Pick does. Only a thread (such as a handler) can wait.
---@param options table? Navigation options: focus, context and path; when the shop
--- is closed, open options too.
---@return table? item The picked row's handle; nil when nothing was picked.
---@return any data The picked row's data, for rows of this resource's menus.
function Menu:Pick(options)
    return NativeShop.Pick(self, options)
end

--- Sets one key of the menu. Same as menu:Set<Key>(value).
---@param key string|table The menu key, such as "title", or a table of key ->
--- new value.
---@param value any Its new value.
function Menu:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    if key == "items" and type(value) == "table" then return self:SetItems(value) end
    getCore():UpdateMenu(self.key, convertMenuPatch(self, { [key] = value }), false)
end

--- Changes several keys of the menu at once. Table values, such as prompts and
--- details, merge key by key into the tables already set.
---@param patch table Key -> new value.
function Menu:Update(patch)
    if type(patch) ~= "table" then return end
    getCore():UpdateMenu(self.key, convertMenuPatch(self, patch), true)
end

--- Gets one key of the menu, as menu:Get<Key>() does. Handler keys read back as
--- their functions.
---@param key string The menu key, such as "title".
---@return any value The key's value; nil when it is not set.
function Menu:Get(key)
    local id = getLocalId(self.key)
    if key == "store" then return id and menuStores[id] end
    if key == "refreshOn" then return id and refreshNames[id] end

    local value = getCore():GetMenu(self.key, key)
    if type(value) == "string" and handlers[value] and isMenuHandlerKey(key) then
        return handlers[value]
    end

    return value
end

--- Gets the handle of one of the menu's items.
---@param id any The item's id.
---@return table? item Nil when the menu has no such item.
function Menu:GetItem(id)
    if getCore():HasItem(self.key, id) then return getItemHandle(self, id) end
    return nil
end

--- Gets the handles of all the menu's items, in order, hidden ones included.
---@return table[] items The item handles; empty when the menu has none.
function Menu:GetItems()
    local itemHandles = {}
    for index, id in ipairs(getCore():GetItemIds(self.key) or {}) do
        itemHandles[index] = getItemHandle(self, id)
    end

    return itemHandles
end

--- Puts every value row of the menu with a `default` back on it, as item:Reset()
--- does for one.
---@return integer count How many rows changed.
function Menu:ResetValues()
    return getCore():ResetValues(self.key) or 0
end

--- Replaces the menu's items; focus stays on the same item id when it still exists.
--- On a menu with an items builder this drops the builder; use `menu:Refresh()`.
---@param list table[] The item definitions.
function Menu:SetItems(list)
    local id = getLocalId(self.key) or self.key
    getCore():SetItems(self.key, copyItems(id, list))
end

--- Adds an item to the menu. With max the menu keeps at most that many rows,
--- removing the first rows when the item goes at the end, else the last.
---@param definition table The item's definition.
---@param options integer|table? Where to insert it (the end when nil), or {
--- position, max }.
---@return table? item The item's handle; nil when it was not added.
function Menu:AddItem(definition, options)
    if type(definition) ~= "table" then return nil end

    local position = options
    local max = nil
    if type(options) == "table" then
        position = options.position
        max = options.max
    end

    local menuId = getLocalId(self.key) or self.key
    local id = definition.id
    if id == nil then
        id = getNextItemId(menuId)
    end

    itemData[menuId] = itemData[menuId] or {}
    local copy = copyItem(menuId, definition, id, menuId .. "|" .. tostring(id), itemData[menuId])
    local added, removed = getCore():AddItem(self.key, copy, position, max)
    if added == nil then return nil end

    -- Forget the handlers and data of the rows the maximum removed
    for _, removedId in ipairs(removed or {}) do
        releaseSlots(menuId .. "|" .. tostring(removedId) .. "|")
        itemData[menuId][removedId] = nil
        stopItemWatcher(menuId, removedId)
    end

    return getItemHandle(self, added)
end

--- Removes an item, with its handlers and data.
---@param id any The item's id.
function Menu:RemoveItem(id)
    local menuId = getLocalId(self.key) or self.key
    getCore():RemoveItem(self.key, id)
    releaseSlots(menuId .. "|" .. tostring(id) .. "|")
    stopItemWatcher(menuId, id)
    if itemData[menuId] then
        itemData[menuId][id] = nil
    end
end

--- Moves an item to another position.
---@param id any The item's id.
---@param position integer? The item's new position.
function Menu:MoveItem(id, position)
    getCore():MoveItem(self.key, id, position)
end

--- Applies patches to several items at once, as item:Update does for one.
---@param patches table<any, table> Item id -> patch.
function Menu:UpdateItems(patches)
    if type(patches) ~= "table" then return end

    local converted = {}
    for id, patch in pairs(patches) do
        if type(patch) == "table" then
            converted[id] = convertItemPatch(getItemHandle(self, id), patch)
        end
    end

    getCore():UpdateItems(self.key, converted, true)
end

--- Puts the menu's items in order, as table.sort does.
---@param compare fun(first: table, second: table): boolean Gets two item handles;
--- true when the first goes first.
function Menu:SortItems(compare)
    local itemHandles = self:GetItems()
    table.sort(itemHandles, compare)

    local ids = {}
    for index, item in ipairs(itemHandles) do
        ids[index] = item.id
    end

    getCore():OrderItems(self.key, ids)
end

--- Focuses an item of the menu, on screen when the menu is shown, otherwise the
--- next time it is.
---@param reference any An item id, or a 1-based position.
function Menu:Focus(reference)
    getCore():Focus(self.key, reference)
end

--- Runs the menu's items builder again, or asks a lazy list for its rows again. A
--- builder that waits shows the Loading row; one that errors goes back a menu.
function Menu:Refresh()
    getCore():Refresh(self.key)
end

--- Gets what the player searched the menu for with its Search row (see the menu's
--- search key).
---@return string? text Nil when nothing is searched.
function Menu:GetSearchText()
    return getCore():GetSearchText(self.key)
end

--- Searches the menu as if the player typed the text on its Search row: on screen,
--- its items builder runs again, or its list is filtered again. The search goes
--- once the player goes back past the menu or the shop closes.
---@param text string? The text to search; nil or "" clears the search.
function Menu:SetSearchText(text)
    getCore():SetSearchText(self.key, text)
end

--- Gets what the player filtered the menu by with its Filter row (see the menu's
--- filter key).
---@return any id The filter choice's id; nil while every row shows (All).
function Menu:GetFilterChoice()
    return getCore():GetFilterChoice(self.key)
end

--- Filters the menu as if the player chose it on its Filter row: on screen, its
--- items builder runs again, or its list is filtered again. The filter goes once
--- the player goes back past the menu or the shop closes; a search keeps it.
---@param id any The filter choice's id; nil to show every row (All).
function Menu:SetFilterChoice(id)
    getCore():SetFilterChoice(self.key, id)
end

--- Gets what the player sorted the menu by with its Sort row (see the menu's sort
--- key).
---@return any id The sort choice's id; nil for the menu's own order, or Relevance
--- while searching.
---@return boolean? descending Whether it goes from high to low.
function Menu:GetSortOrder()
    return getCore():GetSortOrder(self.key)
end

--- Sorts the menu as if the player chose it on its Sort row: on screen, its items
--- builder runs again, or its list is put in order again. The sort goes once the
--- player goes back past the menu or the shop closes, and a new search starts on
--- Relevance.
---@param id any The sort choice's id; nil for the menu's own order, or Relevance
--- while searching.
---@param descending boolean? Whether it goes from high to low; the choice's
--- descending by default.
function Menu:SetSortOrder(id, descending)
    getCore():SetSortOrder(self.key, id, descending)
end

--- Sets the menu's view for a group, for every item that does not choose its own.
---@param group string The view group.
---@param view string The view to show.
function Menu:SetView(group, view)
    getCore():SetView(self.key, nil, group, view)
end

--- Switches the menu's view for a group between the group's two views.
---@param group string The view group.
---@return string? view The new view.
function Menu:ToggleView(group)
    return getCore():ToggleView(self.key, nil, group)
end

--- Gets the view the menu shows for a group.
---@param group string The view group.
---@return string? view The view's name; nil when the group has none.
function Menu:GetView(group)
    return getCore():GetView(self.key, nil, group)
end

--- Checks whether the shop is showing this menu.
---@return boolean shown Whether the shop is open on this menu.
function Menu:IsShown()
    return getCore():IsShown(self.key) == true
end

--- Binds a control to open this menu from gameplay (see NativeShop.BindKey).
---@param definition table { control, text?, hold?, options? }, as
--- NativeShop.BindKey takes it.
---@return fun()? unbind Removes the binding; nil when the control was not bound.
function Menu:BindKey(definition)
    return NativeShop.BindKey(self, definition)
end

--- Removes the menu, with its handlers and data. Closes the shop when the menu is
--- on screen.
function Menu:Remove()
    getCore():RemoveMenu(self.key)
    local id = getLocalId(self.key)
    if id then
        releaseSlots(id .. "|")
        releaseSlots(id .. "#")
        itemData[id] = nil
        lazyData[id] = nil
        forgetBound(id)
    end

    handles[self.key] = nil
end

--- Converts one item patch into what the core takes. The item's data stays here.
---@param item table The item's handle.
---@param patch table Key -> new value.
---@return table converted
convertItemPatch = function(item, patch)
    local menuId = getLocalId(item.menu.key) or item.menu.key
    local converted = {}
    local bound = {}
    for key, value in pairs(patch) do
        local where = {
            { "Menu", item.menu.key },
            { "Item", item.id },
            { "Key", key },
        }
        if key == "data" then
            itemData[menuId] = itemData[menuId] or {}
            itemData[menuId][item.id] = value
        elseif key == "preset" then
            printWarning("Presets only apply when an item is added. Ignoring it.", where)
        elseif type(value) == "function" then
            if getOwnId(item.menu, where) then
                if isHandlerKey(key) then
                    converted[key] = registerHandler(menuId .. "|" .. tostring(item.id) .. "|" .. key, value)
                else
                    bound[key] = value
                end
            end
        elseif key == "menu" or key == "opens" then
            local copy = copyItem(menuId, {
                [key] = value,
            }, item.id, menuId .. "|" .. tostring(item.id))
            converted.opens = copy.opens
        elseif key ~= "bind" and key ~= "store" then
            converted[key] = convert(value, where)
        end
    end

    local where = { { "Menu", item.menu.key }, { "Item", item.id } }
    if (patch.serverAction ~= nil or patch.serverArgs ~= nil) and getOwnId(item.menu, where) then
        local changeRow = isChangeRow(patch) or isChangeRow({
            options = item:Get("options"),
            range = item:Get("range"),
            toggle = item:Get("toggle"),
            input = item:Get("input"),
        })
        convertServerAction(patch, converted, menuId .. "|" .. tostring(item.id) .. "|onSelect", where, changeRow)
    end

    -- A value set here replaces the key's binding, a new bind replaces the old, and a
    -- function binds the key
    local watcher = itemWatchers[menuId] and itemWatchers[menuId][item.id]
    if watcher then
        for key in pairs(converted) do
            watcher.bound[key] = nil
            watcher.last[key] = nil
            if key == "value" then
                watcher.binding = nil
            end
        end

        if patch.bind ~= nil then
            watcher.bound.value = nil
            watcher.binding = nil
        end
    end

    local binding = getBinding(menuId, patch.bind, patch.store or watcher and watcher.store, where)
    if binding then
        bindValue(bound, binding)
    end

    if next(bound) then
        if not watcher then
            watcher = createItemWatcher(menuId, item.id, function()
                return itemData[menuId] and itemData[menuId][item.id]
            end)
            itemWatchers[menuId] = itemWatchers[menuId] or {}
            itemWatchers[menuId][item.id] = watcher
        end

        for key, compute in pairs(bound) do
            watcher.bound[key] = compute
        end

        watcher.binding = binding or watcher.binding
        watcher.store = patch.store or watcher.store
        fillBound(watcher, converted, bound, true)
    elseif watcher and not next(watcher.bound) then
        stopItemWatcher(menuId, item.id)
    end

    return converted
end

--- Sets one key of the item, as item:Set<Key>(value) does. Detail tables, such as
--- price, replace the whole detail.
---@param key string|table The item key, such as "price", or a table of key ->
--- new value.
---@param value any Its new value.
function Item:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    getCore():UpdateItem(self.menu.key, self.id, convertItemPatch(self, { [key] = value }), false)
end

--- Changes several keys of the item at once. Detail tables merge key by key into
--- the ones already set.
---@param patch table Key -> new value.
function Item:Update(patch)
    if type(patch) ~= "table" then return end
    getCore():UpdateItem(self.menu.key, self.id, convertItemPatch(self, patch), true)
end

--- Gets one key of the item, as item:Get<Key>() does. Handler keys read back as
--- their functions, and "data" reads the item's data.
---@param key string The item key, such as "price".
---@return any value
function Item:Get(key)
    if key == "data" then
        local menuId = getLocalId(self.menu.key) or self.menu.key
        return itemData[menuId] and itemData[menuId][self.id]
    end

    local value = getCore():GetItem(self.menu.key, self.id, key)
    if type(value) == "string" and handlers[value] and key:match("^on%u") then
        return handlers[value]
    end
    return value
end

--- Puts a value row back on its `default`, as its Restore Default prompt does: the
--- "before" change handlers can keep the value, then onChange and "change" run with
--- `event.reset`.
---@return boolean reset Whether the value changed; false when it was on its
--- default already.
function Item:Reset()
    return getCore():ResetValue(self.menu.key, self.id) == true
end

--- Checks whether a value row with a `default` has another value now.
---@return boolean changed False for a row without a value or a default.
function Item:IsChanged()
    return getCore():IsChanged(self.menu.key, self.id) == true
end

--- Sets the item's view for a group.
---@param group string The view group.
---@param view string The view to show.
function Item:SetView(group, view)
    getCore():SetView(self.menu.key, self.id, group, view)
end

--- Switches the item's view for a group between the group's two views.
---@param group string The view group.
---@return string? view The new view.
function Item:ToggleView(group)
    return getCore():ToggleView(self.menu.key, self.id, group)
end

--- Gets the view the item shows for a group.
---@param group string The view group.
---@return string? view The view's name; nil when the group has none.
function Item:GetView(group)
    return getCore():GetView(self.menu.key, self.id, group)
end

--- Shows a result on the item's row as its tooltip, in red with the error sound
--- when it failed. It stays until the player leaves the menu or acts on the row.
---@param ok boolean Whether it worked.
---@param text any? The text, such as "Saved" or NativeShop.GetText("..."). By
--- default, when it did not work, "Something went wrong."
---@return boolean shown Whether the menu is on screen, so the result shows.
function Item:ShowResult(ok, text)
    return getCore():ShowResult(self.menu.key, self.id, ok == true, text) == true
end

--- Clears the result on the item's row, so its own tooltip shows again.
function Item:ClearResult()
    getCore():ShowResult(self.menu.key, self.id, nil)
end

--- Starts a cooldown on the item's row, graying out its prompts while its tooltip
--- counts down. A cooldown that already runs longer stays.
---@param durationMs integer How long it lasts, in milliseconds.
---@param prompt string? A prompt's name, such as "select", to gray out only that
--- one; by default every prompt that acts on the row.
function Item:StartCooldown(durationMs, prompt)
    getCore():StartCooldown(self.menu.key, self.id, durationMs, prompt)
end

--- Ends the cooldowns on the item's row, so its prompts can be used again.
---@param prompt string? A prompt's name to end only its own cooldown; by default
--- every cooldown on the row.
function Item:ClearCooldown(prompt)
    getCore():ClearCooldown(self.menu.key, self.id, prompt)
end

--- Gets how long is left of a cooldown on the item's row.
---@param prompt string? A prompt's name, for how long that prompt waits; by
--- default the longest cooldown on the row.
---@return integer remainingMs 0 when none runs.
function Item:GetCooldown(prompt)
    return getCore():GetCooldown(self.menu.key, self.id, prompt) or 0
end

--- Focuses the item.
function Item:Focus()
    getCore():Focus(self.menu.key, self.id)
end

--- Removes the item from its menu.
function Item:Remove()
    self.menu:RemoveItem(self.id)
end

--- Checks whether the shop shows the item's menu with the item focused.
---@return boolean focused Whether the item has focus on screen.
function Item:IsFocused()
    return getCore():IsFocused(self.menu.key, self.id) == true
end

-- The onCancel and onDone handlers of each busy started from script, by the core's
-- token
local busyHandlers = {}

local BusyHandle = {}
local BusyMetatable = { __index = BusyHandle }

--- Creates the handle of a busy from the core's token.
---@param serial integer? The core's token; nil for a busy that could not start.
---@return table busy A handle with Set, SetText, IsCanceled, IsActive and Finish.
local function createBusyHandle(serial)
    return setmetatable({ serial = serial }, BusyMetatable)
end

--- Starts a busy menu or a busy row in the core, keeping its onCancel and onDone
--- here.
---@param menu table The menu's handle.
---@param id any The item id for a busy row; nil for a busy menu.
---@param options any The options StartBusy got.
---@param method string The method's name, for the warning.
---@return table busy The busy's handle.
local function startBusy(menu, id, options, method)
    if options ~= nil and type(options) ~= "table" then
        printWarning(("%s takes a table of options. Ignoring them."):format(method), {
            { "Menu", menu.key },
            { "Item", id },
        })
        options = nil
    end

    options = options or {}
    local callbacks = type(options.onCancel) == "function" or type(options.onDone) == "function"
    local serial = getCore():StartBusy(menu.key, id, {
        text = convert(options.text),
        cancel = convert(options.cancel),
        spinner = options.spinner == true,
        showDelayMs = options.showDelayMs,
        max = options.max,
        durationMs = options.durationMs,
        remaining = options.remaining == true,
        callbacks = callbacks,
    })
    if serial and callbacks then
        busyHandlers[serial] = {
            menu = menu.key,
            item = id,
            onCancel = options.onCancel,
            onDone = options.onDone,
        }
    end

    return createBusyHandle(serial)
end

--- Makes the menu busy: prompts hide, controls are off and the busyspinner shows
--- its text and progress. It runs until Finish, durationMs, a cancel or the close.
---@param options table? { text, cancel, showDelayMs, max, durationMs, remaining,
--- onCancel, onDone }; cancel (true or a label) lets Back cancel it.
---@return table busy A handle with Set(value, text), SetText(text), IsCanceled(),
--- IsActive() and Finish().
function Menu:StartBusy(options)
    return startBusy(self, nil, options, "menu:StartBusy")
end

--- Checks whether the menu is busy, from a press or menu:StartBusy.
---@return boolean busy Whether the menu is busy.
function Menu:IsBusy()
    return getCore():IsMenuBusy(self.key) == true
end

--- Makes the item's row busy: its prompts but Back and its value are off and its
--- progress shows on the row. It outlives the menu and ends with Finish,
--- durationMs, a cancel or its resource stopping.
---@param options table? { text, cancel, spinner, showDelayMs, max, durationMs,
--- remaining, onCancel, onDone }; spinner shows the progress in the busyspinner.
---@return table busy A handle with Set(value, text), SetText(text), IsCanceled(),
--- IsActive() and Finish().
function Item:StartBusy(options)
    return startBusy(self.menu, self.id, options, "item:StartBusy")
end

--- Checks whether the item's row is busy, from a press or item:StartBusy.
---@return boolean busy Whether the row is busy.
function Item:IsBusy()
    return getCore():IsRowBusy(self.menu.key, self.id) == true
end

--- Sets how far along the busy is, and optionally the text it shows instead of the
--- percentage, such as NativeShop.GetText("brew.step", { count = 3, total = 8 }).
---@param value number? From 0 to the busy's max; nil shows only its text.
---@param text any? The text to show instead of the percentage.
function BusyHandle:Set(value, text)
    if not self.serial then return end
    getCore():SetBusy(self.serial, value, convert(text))
end

--- Sets the busy's spinner text.
---@param text any The text; nil goes back to "Processing".
function BusyHandle:SetText(text)
    if not self.serial then return end
    getCore():SetBusyText(self.serial, convert(text))
end

--- Checks whether the player canceled the busy. One that has ended reads as
--- canceled too, so a loop that checks it stops.
---@return boolean
function BusyHandle:IsCanceled()
    if not self.serial then return true end
    return getCore():IsBusyCanceled(self.serial) ~= false
end

--- Checks whether the busy still runs.
---@return boolean
function BusyHandle:IsActive()
    if not self.serial then return false end
    return getCore():IsBusyActive(self.serial) == true
end

--- Ends the busy now. A press's busy also ends when its handler returns.
function BusyHandle:Finish()
    if not self.serial then return end
    busyHandlers[self.serial] = nil
    getCore():FinishBusy(self.serial)
end

-- ===================================================================
-- Defining Menus
-- ===================================================================

--- Defines a menu in the core and returns its handle. Menus without an id get
--- "_menu1", "_menu2" and so on.
---@param definition table The menu's definition.
---@return table? menu Nil when the definition or id is not valid.
defineMenu = function(definition)
    if type(definition) ~= "table" then
        printWarning("NativeShop.CreateMenu needs a definition table. Not creating the menu.")
        return nil
    end

    local id = definition.id
    if id == nil then
        autoMenuCount = autoMenuCount + 1
        id = "_menu" .. autoMenuCount
    end

    if type(id) ~= "string" or id:find("[:|#]") then
        printWarning("Menu ids must be strings without ':', '|' or '#'. Not creating the menu.", {
            { "Menu", id },
        })
        return nil
    end

    -- Forget the handlers, data and bound keys of a menu this one replaces
    releaseSlots(id .. "|")
    releaseSlots(id .. "#")
    forgetBound(id)
    lazyData[id] = {}
    linkedOptions[id] = definition.itemDatabaseMenus

    -- Keep the store first, since the items bind to it, and listen for the refresh
    -- triggers
    setMenuStore(id, definition.store)
    setRefreshTriggers(id, definition.refreshOn)

    -- Copy each key, turning handlers into slots and keeping bound keys' functions
    -- itemDatabaseMenus stays in this resource, since its handlers do
    local converted = {}
    local bound = {}
    for key, value in pairs(definition) do
        if key == "items" and type(value) == "table" then
            converted.items = copyItems(id, value)
        elseif type(value) == "function" and isMenuHandlerKey(key) then
            converted[key] = registerHandler(id .. "#" .. key, value)
        elseif type(value) == "function" then
            bound[key] = value
        elseif key ~= "itemDatabaseMenus" and key ~= "store" and key ~= "refreshOn" then
            converted[key] = convert(value, {
                { "Menu", id },
                { "Key", key },
            })
        end
    end

    convertServerAction(definition, converted, id .. "#onSelect", { { "Menu", id } })

    if next(bound) then
        local watcher = createMenuWatcher(id)
        watcher.bound = bound
        menuWatchers[id] = watcher
        fillBound(watcher, converted)
    end

    converted.id = id
    local key = getCore():Define(converted)
    if not key then return nil end
    return getMenuHandle(key)
end

-- ===================================================================
-- Item Database Menus
-- ===================================================================

-- Rows that open a menu of one of the game's shop layouts, built from the item
-- database (itemDatabaseMenu = { layout, menu })

-- The layout key and menu key each linked menu was built from, by menu id
local linkedMenus = {}

--- Gets a hash from a name, a hash, or an id of eight hex digits as shop layouts
--- print them.
---@param reference string|integer The name, hash or id.
---@return integer? hash Nil when reference is neither a string nor a number.
local function getHash(reference)
    if type(reference) == "number" then return reference end
    if type(reference) ~= "string" then return nil end
    if reference:match("^%x%x%x%x%x%x%x%x$") or reference:match("^0x%x+$") then
        return tonumber(reference:gsub("^0x", ""), 16)
    end
    return joaat(reference)
end

--- Gets a layout menu's id: its hash as eight hex digits.
---@param hash integer The menu's hash.
---@return string id
local function getLayoutId(hash)
    return ("%08X"):format(hash & 0xFFFFFFFF)
end

--- Checks whether a shop layout item shows as a row: the item database knows it, it
--- is not a bundle, and it is not one of a catalog page's adverts.
---@param item table An item of a shop layout page.
---@return boolean
local function isLayoutItemShown(item)
    return item.valid and not item.bundle and item.group ~= "ADVERT"
end

-- Defined further down, but called before that
local getLayoutChildren

--- Gets the game action a layout menu stands for (ACTION_CLEAN_WEAPON,
--- ACTION_CARE_HORSE, ...). Such a menu shows nothing, it is a row that does
--- something.
---@param menu table A menu of a shop layout.
---@return string? action Nil for other menus.
local function getLayoutAction(menu)
    if menu.scene or menu.untyped then return nil end

    local name = NativeShop.GetHashName(menu.type)
    return name:find("^ACTION_") and name or nil
end

--- Gets the label of an action row: the menu's own text, else the action key's
--- ("Clean Weapon" for ACTION_CLEAN_WEAPON), else the action's name.
---@param menu table The action's layout menu.
---@param action string The action's name.
---@return string label
local function getActionLabel(menu, action)
    return menu.label or menu.typeLabel or action
end

--- Checks whether a layout menu shows as a row: an action, or a menu with an item
--- on one of its pages or a menu under it that shows.
---@param layout table The shop layout.
---@param menu table A menu of the layout.
---@return boolean
local function hasLayoutRows(layout, menu)
    if getLayoutAction(menu) then return true end

    for _, page in ipairs(menu.pages) do
        if not page.all and NativeShop.IsShopLayoutShown(page) then
            for _, item in ipairs(page.items) do
                if isLayoutItemShown(item) then return true end
            end
        end
    end

    return #getLayoutChildren(layout, menu) > 0
end

--- Gets the menus under a layout menu that show as rows: those the game shows the
--- player and that have rows. A menu without a type and without pages is only a
--- folder, so its own menus show in its place.
---@param layout table The shop layout.
---@param menu table A menu of the layout.
---@return table[] children
getLayoutChildren = function(layout, menu)
    local children = {}
    for _, childId in ipairs(menu.children) do
        local child = layout.menus[childId]
        if child and NativeShop.IsShopLayoutShown(child) then
            if child.untyped and #child.pages == 0 then
                for _, grandchild in ipairs(getLayoutChildren(layout, child)) do
                    children[#children + 1] = grandchild
                end
            elseif hasLayoutRows(layout, child) then
                children[#children + 1] = child
            end
        end
    end

    return children
end

--- Gets the scene of a layout menu: its type's, or for a menu without a type a
--- weapon list when it holds weapons, a list with descriptions when it holds other
--- items, else a menu list.
---@param menu table A menu of a shop layout.
---@return string scene
local function getLayoutScene(menu)
    if menu.scene then return menu.scene end

    local any = false
    for _, page in ipairs(menu.pages) do
        for _, item in ipairs(page.items) do
            if isLayoutItemShown(item) and item.group == "WEAPON" then return "weapon" end
            any = any or isLayoutItemShown(item)
        end
    end

    return any and "description" or "menu"
end

--- Gets a layout menu's tabs: one per page with items, plus the game's "All" page.
--- Scenes without a tab bar ignore them.
---@param menu table A menu of a shop layout.
---@return table[]? tabs Nil when fewer than two pages have items.
local function getLayoutTabs(menu)
    local tabs = {}
    local filled = 0
    for index, page in ipairs(menu.pages) do
        if page.all then
            tabs[#tabs + 1] = { id = page.id, label = page.label or "All", all = true }
        elseif #page.items > 0 and NativeShop.IsShopLayoutShown(page) then
            filled = filled + 1
            tabs[#tabs + 1] = { id = page.id, label = page.label or ("Page %d"):format(index) }
        end
    end

    if filled < 2 then return nil end
    return tabs
end

-- Defined further down, but called before that
local defineLinkedMenu

--- Creates the entry a row of an item database menu is about, as handlers get it in
--- event.shopLayout.
---@param layout table The shop layout.
---@param menu table The layout menu.
---@param page table? The page the row's item is on.
---@param item table? The page's item, whose fields are copied into the entry.
---@return table entry
local function createLayoutEntry(layout, menu, page, item)
    local entry = { layout = layout, menu = menu, page = page }
    for key, value in pairs(item or {}) do
        entry[key] = value
    end

    return entry
end

--- Gets the rows of an item database menu: its sub-menus, then a palette row per
--- page on palette scenes, else its pages' items. The options' row function shapes
--- each row.
---@param id string The menu's id.
---@param layout table The shop layout.
---@param menu table The layout menu.
---@param from table The row that linked here.
---@param options table The linking menu's itemDatabaseMenus options.
---@return table[] rows
local function getLinkedRows(id, layout, menu, from, options)
    local rows = {}
    local seen = {}
    local shape = options.row or function(row)
        return row
    end

    -- Add a row for each menu under it: an action row, or a row that opens the menu
    for _, child in ipairs(getLayoutChildren(layout, menu)) do
        local action = getLayoutAction(child)
        if action then
            local label = getActionLabel(child, action)
            rows[#rows + 1] = shape({
                id = "action_" .. child.id,
                label = label,
                tooltip = child.description or label,
                data = { shopLayout = createLayoutEntry(layout, child), action = action },
            }, createLayoutEntry(layout, child), from)
        else
            local opened = defineLinkedMenu(id .. "." .. child.id, id, layout, child, from, options)
            rows[#rows + 1] = shape({
                id = "menu_" .. child.id,
                label = child.label or "Menu",
                tooltip = child.description or ("Browse %s"):format(child.label or "this menu"),
                opens = opened and opened.key,
                data = { shopLayout = createLayoutEntry(layout, child) },
            }, createLayoutEntry(layout, child), from)
        end
    end

    -- Add the pages: a palette row per page on palette scenes, else a row per item
    local tabbed = menu.scene ~= "palette" and getLayoutTabs(menu) ~= nil
    for index, page in ipairs(menu.pages) do
        local items = NativeShop.IsShopLayoutShown(page) and page.items or {}
        if menu.scene == "palette" then
            -- Gather the page's items with an image into the swatches of one row
            local swatches = {}
            local entries = {}
            for _, item in ipairs(items) do
                local info = isLayoutItemShown(item) and NativeShop.GetItemDatabase(item.item)
                if info and info.image then
                    swatches[#swatches + 1] = {
                        info.image[1],
                        info.image[2],
                        name = info.label or getLayoutId(item.item),
                    }
                    entries[#entries + 1] = createLayoutEntry(layout, menu, page, item)
                end
            end

            if #swatches > 0 then
                rows[#rows + 1] = shape({
                    id = page.id,
                    label = page.label or ("Part %d"):format(index),
                    palette = { value = 1, swatches = swatches },
                    tooltip = "Use left and right to see each one",
                    data = {
                        shopLayout = createLayoutEntry(layout, menu, page),
                        swatches = entries,
                    },
                }, createLayoutEntry(layout, menu, page), from)
            end
        else
            -- Add each item once, opening the layout menu it links to
            for _, item in ipairs(items) do
                local rowId = tabbed and (page.id .. "_" .. item.id) or item.id
                if isLayoutItemShown(item) and not page.all and not seen[rowId] then
                    seen[rowId] = true
                    local entry = createLayoutEntry(layout, menu, page, item)
                    local opened = nil
                    if item.link then
                        local linkedLayout = NativeShop.GetShopLayout(item.link.layout)
                        local linkedMenu = linkedLayout and linkedLayout.menus[getLayoutId(item.link.menu)]
                        opened = linkedMenu and defineLinkedMenu(id .. "." .. rowId, id, linkedLayout, linkedMenu, { itemDatabase = item.item }, options)
                    end

                    rows[#rows + 1] = shape({
                        id = rowId,
                        itemDatabase = item.item,
                        tabs = tabbed and { page.id } or nil,
                        opens = opened and opened.key,
                        data = { shopLayout = entry },
                    }, entry, from)
                end
            end
        end
    end

    return rows
end

--- Creates a handler for an item database menu: the options' handler, with
--- event.shopLayout (the layout entry of the row, or of the palette swatch chosen)
--- and event.linkedFrom set.
---@param handler function? The options' handler.
---@param menu table The layout menu.
---@param layout table The shop layout.
---@param from table The row that linked here.
---@return function? handler Nil when there is no handler to wrap.
local function createLinkedHandler(handler, menu, layout, from)
    if not handler then return nil end

    return function(event)
        local data = event.data or {}
        event.linkedFrom = from
        event.action = data.action
        event.shopLayout = data.shopLayout or createLayoutEntry(layout, menu)
        if data.swatches then
            event.shopLayout = data.swatches[event.value or 1] or event.shopLayout
        end

        return handler(event)
    end
end

--- Defines the menu for one layout menu, once per id.
---@param id string The menu's id.
---@param parent string The menu it opens from.
---@param layout table The shop layout.
---@param menu table The layout menu.
---@param from table The row that linked here: its id, label and itemDatabase.
---@param options table The linking menu's itemDatabaseMenus options.
---@return table? menu The menu's handle; nil when it could not be defined.
defineLinkedMenu = function(id, parent, layout, menu, from, options)
    -- Reuse the menu when it was built from the same layout menu
    local known = linkedMenus[id]
    if known and known.layout == layout.key and known.menu == menu.key then
        return getMenuHandle(getKey(id))
    end

    -- Use the linking row's label as the subtitle, else its item's
    linkedMenus[id] = { layout = layout.key, menu = menu.key }
    local subtitle = from.label or nil
    if not subtitle and from.itemDatabase then
        local info = NativeShop.GetItemDatabase(from.itemDatabase)
        subtitle = info and info.label
    end

    -- Define the menu, with rows built each time it opens
    return defineMenu({
        id = id,
        parent = parent,
        title = (menu.label or "Menu"):upper(),
        subtitle = subtitle or menu.label,
        scene = getLayoutScene(menu),
        tabs = menu.scene ~= "palette" and getLayoutTabs(menu) or nil,
        items = function()
            return getLinkedRows(id, layout, menu, from, options)
        end,
        onSelect = (options.onSelect or options.onAction) and createLinkedHandler(function(event)
            local handler = event.action and options.onAction or not event.action and options.onSelect
            if handler then return handler(event) end
        end, menu, layout, from),
        onFocus = createLinkedHandler(options.onFocus, menu, layout, from),
        onChange = createLinkedHandler(options.onChange, menu, layout, from),
        onEnter = createLinkedHandler(options.onEnter, menu, layout, from),
        onLeave = createLinkedHandler(options.onLeave, menu, layout, from),
        itemDatabaseMenus = options,
    })
end

--- Defines the menu an item's itemDatabaseMenu opens. { layout, menu } names a shop
--- layout of the item database and one of its menus (by name, hash or id; its first
--- root menu by default).
---@param menuId string The local id of the item's menu.
---@param definition table The item's definition.
---@param itemId any The item's id.
---@return table? menu The menu's handle; nil when the game has no such layout or
--- menu.
defineItemDatabaseMenu = function(menuId, definition, itemId)
    -- Find the layout and its menu
    local where = {
        { "Menu", menuId },
        { "Item", itemId },
        { "Key", "itemDatabaseMenu" },
    }
    local link = definition.itemDatabaseMenu
    local layout = type(link) == "table" and NativeShop.GetShopLayout(getHash(link.layout))
    if not layout then
        local name = tostring(type(link) == "table" and link.layout)
        printWarning(("The item database has no shop layout '%s'. Ignoring it."):format(name), where)
        return nil
    end

    local menu = link.menu and layout.menus[getLayoutId(getHash(link.menu) or 0)] or layout.menus[layout.roots[1]]
    if not menu then
        printWarning(("Shop layout '%s' has no menu '%s'. Ignoring it."):format(tostring(link.layout), tostring(link.menu)), where)
        return nil
    end

    -- Define the menu, remembering the row that links to it
    local from = {
        menu = menuId,
        id = itemId,
        label = definition.label,
        itemDatabase = definition.itemDatabase,
        data = definition.data,
    }
    return defineLinkedMenu(menuId .. "." .. tostring(itemId) .. "." .. layout.id, menuId, layout, menu, from, linkedOptions[menuId] or {})
end

-- ===================================================================
-- The Dispatcher
-- ===================================================================

-- The core calls it for handlers, events, builders and lazy items

--- Completes an event from the core with handles and data.
---@param event table The event from the core.
---@return table completed The event the handler gets.
local function completeEvent(event)
    -- Put in the menu's handle, and the item's handle and data
    local menu = getMenuHandle(event.menu)
    local menuId = event.menu and (getLocalId(event.menu) or event.menu)
    local completed = copyTable(event)

    completed.menu = menu
    completed.lazy = nil
    if event.lazy then
        completed.item = nil
        completed.data = menuId and lazyData[menuId] and lazyData[menuId][event.index]
    elseif event.item ~= nil then
        completed.item = getItemHandle(menu, event.item)
        completed.data = menuId and itemData[menuId] and itemData[menuId][event.item]
    end

    -- Put in the handles of the menus a move is from and to
    if event.from then
        completed.from = getMenuHandle(event.from)
    end

    if event.to then
        completed.to = getMenuHandle(event.to)
    end

    return completed
end

--- Gets the accurate network time in milliseconds, which keeps counting within a
--- frame, unlike the game timer. Only differences between readings mean anything.
---@return integer milliseconds
local function getClockMs()
    if type(GetNetworkTimeAccurate) == "function" then return GetNetworkTimeAccurate() end
    return Citizen.InvokeNative(0x89023FBBF9200E9F, Citizen.ResultAsInteger()) -- GET_NETWORK_TIME_ACCURATE
end

--- Hands how long a handler held up the game to the core, which warns in debug mode
--- when it was too long. Runs under a millisecond are not sent.
---@param what string What ran, such as "A handler".
---@param elapsedMs number How long it ran before it returned or first waited.
---@param details table Detail lines that name the handler.
local function reportTime(what, elapsedMs, details)
    if elapsedMs < 1 then return end
    getCore():WarnIfSlow(what, elapsedMs, details)
end

--- Runs a function in a thread of its own right away, timing it up to its first
--- Wait.
---@param body function The function.
---@param what string What runs, for the debug warning.
---@param details table Detail lines that name it.
local function runTimed(body, what, details)
    local startMs = getClockMs()
    Citizen.CreateThreadNow(body)
    reportTime(what, getClockMs() - startMs, details)
end

--- Checks whether a reason says a server call failed or got no answer, so calling
--- it again may work: NativeShop.Request gives those reasons a retry mark.
---@param text any The reason a handler returned.
---@return boolean
local function canRetry(text)
    return type(text) == "table" and text.retry == true
end

--- Shows on a row what its handler did: its error, false, or true and a text. With
--- a run, the core also rolls back a refused change and offers Retry.
---@param row table The core's event the handler ran for: menu, and item when it
--- ran for a row.
---@param ok boolean Whether the handler ran without an error.
---@param result any What it returned first.
---@param text any What it returned second.
---@param run integer? The core's number for the run, for a handler of a row.
local function showOutcome(row, ok, result, text, run)
    if run then
        getCore():FinishRun(run, ok, result, text, ok and result == false and canRetry(text))
    elseif not ok then
        getCore():ShowResult(row.menu, row.item, false)
    elseif result == false or result == true and text ~= nil then
        getCore():ShowResult(row.menu, row.item, result, text)
    end
end

--- Runs a function in a thread of its own, timed up to its first Wait when timed,
--- as the core asks while debug mode is on: timing takes a second thread.
---@param body function The function.
---@param timed boolean? Whether to time it.
---@param what string What runs, for the debug warning.
---@param details table|string Detail lines that name it, or its handler slot to
--- get them from.
local function runThread(body, timed, what, details)
    if not timed then
        CreateThread(body)
        return
    end

    CreateThread(function()
        runTimed(body, what, type(details) == "string" and getSlotDetails(details) or details)
    end)
end

--- Runs a handler in its own thread, printing any error it raises.
---@param handler function The handler.
---@param event table The completed event.
---@param details table|string Detail lines that name the handler in the error, or
--- its slot to get them from only when they are needed.
---@param busy integer? The core's busy token, reported back when the handler
--- returns.
---@param row table? The core's event, for a handler whose error or result shows on
--- its row.
---@param what string? What runs, for the debug warning; "A handler" when nil.
---@param run integer? The core's number for the run, for a handler of a row.
---@param timed boolean? Whether to time it for the debug warning.
local function runInThread(handler, event, details, busy, row, what, run, timed)
    runThread(function()
        local ok, result, text = pcall(handler, event)
        if row and row.menu then
            showOutcome(row, ok, result, text, run)
        end

        if busy then
            getCore():FinishHandler(busy)
        end

        if not ok then
            printError(type(details) == "string" and getSlotDetails(details) or details, result)
        end
    end, timed, what or "A handler", details)
end

-- The detail lines that name an event's listeners in errors, by phase and event
-- name
local listenerDetails = { after = {}, before = {} }

--- Gets the detail lines that name an event's listeners in errors, made once per
--- event.
---@param phase string "after" or "before".
---@param name string The event's name.
---@return table details
local function getListenerDetails(phase, name)
    local details = listenerDetails[phase][name]
    if not details then
        details = {
            { "Handler", "AddEventHandler" },
            { "Event", name },
        }
        if phase == "before" then
            details[3] = { "Phase", "before" }
        end

        listenerDetails[phase][name] = details
    end

    return details
end

--- Runs the "before" handlers in a set, without letting them Wait, until one
--- cancels.
---@param handlerSet table? A set of handler functions.
---@param event table The completed event, with its Cancel method.
---@param state table { canceled }, set when a handler cancels.
---@param details table Detail lines that name the handlers in errors.
local function runBeforeHandlers(handlerSet, event, state, details)
    for handler in pairs(handlerSet or NOTHING) do
        local routine = coroutine.create(handler)
        local ok, result = coroutine.resume(routine, event)
        if not ok then
            printError(details, result)
        elseif coroutine.status(routine) ~= "dead" then
            printWarning('A "before" handler must not Wait. Letting the event go ahead.', details)
        elseif result == false then
            state.canceled = true
        end

        if state.canceled then return end
    end
end

-- The tick slots whose handler is running, so a slow tick is not run twice at once
local ticking = {}

-- The number of the newest build of each menu whose items builder runs, by local
-- menu id
local building = {}

--- Handles one call from the core: runs a handler or tick, fires an event to
--- listeners, builds a menu's items or one lazy item, or asks an input row's
--- validate function.
---@param request table { call, slot, event, name, index, menu, busy, token,
--- serial, what }
---@return any result True for a handler it started, the copied items for "build",
--- the copied item for "lazy", { reason, text } for a "check" that says to close,
--- and { ok, reason } or "waiting" for "validate" and "guard".
local function dispatch(request)
    -- Happens when a prompt or other handler runs
    if request.call == "handler" then
        local handler = handlers[request.slot]
        if not handler then return nil end

        local event = completeEvent(request.event)
        if request.busy then
            event.busy = createBusyHandle(request.busy)
        end

        runInThread(handler, event, request.slot, request.busy, request.event, nil, request.run, request.timed)
        return true

    -- Happens when a busy started from script is canceled, its time is up, or it ends
    elseif request.call == "busy" then
        local entry = busyHandlers[request.serial]
        if not entry then return end

        busyHandlers[request.serial] = nil
        local handler = nil
        if request.what == "cancel" then
            handler = entry.onCancel
        elseif request.what == "done" then
            handler = entry.onDone
        end

        if type(handler) == "function" then
            local event = completeEvent({ menu = entry.menu, item = entry.item })
            event.busy = createBusyHandle(request.serial)
            local details = { { "Menu", entry.menu }, { "Item", entry.item } }
            runInThread(handler, event, details, nil, nil, request.what == "cancel" and "An onCancel handler" or "An onDone handler", nil, request.timed)
        end

    -- Happens when a menu's onTick is due, unless the last one still runs
    elseif request.call == "tick" then
        local handler = handlers[request.slot]
        if not handler or ticking[request.slot] then return end

        ticking[request.slot] = true
        local event = completeEvent(request.event)
        local slot = request.slot
        runThread(function()
            local ok, failure = pcall(handler, event)
            ticking[slot] = nil
            if not ok then
                printError(getSlotDetails(slot), failure)
            end
        end, request.timed, "A tick handler", slot)

    -- Happens when an event fires for the listeners of NativeShop.AddEventHandler
    -- Another resource's events only reach the listeners of every resource's menus
    elseif request.call == "event" then
        if not request.all and type(request.event) == "table" then
            noteEvent(request.name, request.event)
        end

        local ownListeners = not request.all and listeners["after:own"][request.name] or NOTHING
        local allListeners = listeners["after:all"][request.name] or NOTHING
        if next(ownListeners) or next(allListeners) then
            local event = completeEvent(request.event)
            local details = getListenerDetails("after", request.name)
            for handler in pairs(ownListeners) do
                runInThread(handler, event, details, nil, nil, "An event handler", nil, request.timed)
            end

            for handler in pairs(allListeners) do
                runInThread(handler, event, details, nil, nil, "An event handler", nil, request.timed)
            end
        end

    -- Happens before a cancelable event, for the "before" listeners of
    -- NativeShop.AddEventHandler
    elseif request.call == "before" then
        local event = completeEvent(request.event)
        local state = { canceled = false }
        event.Cancel = function()
            state.canceled = true
        end

        local details = getListenerDetails("before", request.name)
        if not request.all then
            runBeforeHandlers(listeners["before:own"][request.name], event, state, details)
        end

        if not state.canceled then
            runBeforeHandlers(listeners["before:all"][request.name], event, state, details)
        end

        return not state.canceled

    -- Happens when a menu's items builder runs, as the menu is entered
    elseif request.call == "build" then
        local handler = handlers[request.slot]
        if not handler then return nil end

        -- The builder answers now when it returns without waiting, else through
        -- FinishBuild unless a newer build replaced it
        local menuId = getLocalId(request.event.menu) or request.event.menu
        -- The store keys it reads before it first waits refresh the menu when they change
        local event = completeEvent(request.event)
        local token = request.token
        local waited = false
        local answer
        building[menuId] = token
        record(getBuilderWatcher(menuId), function()
            Citizen.CreateThreadNow(function()
                local ok, list = pcall(handler, event)
                if not ok then
                    printError(getSlotDetails(request.slot), list)
                end

                if building[menuId] ~= token then return end

                building[menuId] = nil
                local copies = ok and copyItems(menuId, type(list) == "table" and list or {}) or false
                if waited then
                    getCore():FinishBuild(token, copies)
                else
                    answer = copies
                end
            end)
        end)

        if answer ~= nil then return answer or nil end

        waited = true
        return "loading"

    -- Happens when the player typed on an input row with a validate function
    elseif request.call == "validate" then
        local handler = handlers[request.slot]
        if not handler then return nil end

        -- It answers now when it returns without waiting, else through FinishValidate;
        -- an error refuses the text
        local event = completeEvent(request.event)
        local waited = false
        local answer
        Citizen.CreateThreadNow(function()
            local ok, valid, reason = pcall(handler, event)
            if not ok then
                printError(getSlotDetails(request.slot), valid)
                valid = false
                reason = nil
            end

            if waited then
                getCore():FinishValidate(request.token, valid, reason)
            else
                answer = { ok = valid, reason = reason }
            end
        end)

        if answer ~= nil then return answer end

        waited = true
        return "waiting"

    -- Happens when the core checks a menu's close condition (closeWhen)
    elseif request.call == "check" then
        local handler = handlers[request.slot]
        if not handler then return nil end

        local ok, reason, text = pcall(handler, completeEvent(request.event))
        if not ok then
            printError(getSlotDetails(request.slot), reason)
            return nil
        end

        if not reason then return nil end
        return {
            reason = reason,
            text = convert(text, getSlotDetails(request.slot)),
        }

    -- Happens when the shop asks a menu's guard (canEnter or canLeave) before moving
    elseif request.call == "guard" then
        local handler = handlers[request.slot]
        if not handler then return nil end

        -- It answers now when it returns without waiting, else through FinishGuard; a
        -- guard that raises an error allows the move, so it never traps the player
        local event = completeEvent(request.event)
        local waited = false
        local answer
        Citizen.CreateThreadNow(function()
            local ok, allowed, reason = pcall(handler, event)
            if not ok then
                printError(getSlotDetails(request.slot), allowed)
                allowed = true
                reason = nil
            end

            local result = {
                ok = allowed ~= false,
                reason = allowed == false and convert(reason, getSlotDetails(request.slot)) or nil,
            }
            if waited then
                getCore():FinishGuard(request.token, result.ok, result.reason)
            else
                answer = result
            end
        end)

        if answer then return answer end

        waited = true
        return "waiting"

    -- Happens when a lazy list's count function is asked how many items its search,
    -- filter and sort leave
    elseif request.call == "count" then
        local handler = handlers[request.slot]
        if not handler then return 0 end

        local ok, count = pcall(handler, completeEvent(request.event))
        if not ok then
            printError(getSlotDetails(request.slot), count)
            return 0
        end

        return count

    -- Happens when the game asks for a row of a lazy list
    elseif request.call == "lazy" then
        local handler = handlers[request.slot]
        if not handler then return nil end

        local ok, definition = pcall(handler, request.index, request.event and completeEvent(request.event))
        if not ok then
            local details = getSlotDetails(request.slot)
            details[#details + 1] = { "Index", request.index }
            printError(details, definition)
            return nil
        end

        if type(definition) ~= "table" then return nil end

        -- Drop the slots the row registered when it was built before, then build it again
        local menuId = getLocalId(request.menu) or request.menu
        lazyData[menuId] = lazyData[menuId] or {}
        local base = menuId .. "|@" .. request.index
        for _, slot in ipairs(lazySlots[base] or NOTHING) do
            handlers[slot] = nil
            serverActions[slot] = nil
        end

        lazySlots[base] = nil
        collectingBase = base
        local copied, copy = pcall(copyItem, menuId, definition, definition.id or ("@" .. request.index), base)
        collectingBase = nil
        if not copied then
            error(copy, 0)
        end

        lazyData[menuId][request.index] = definition.data
        return copy
    end

    return nil
end

-- Whether the core has our dispatcher
local registered = false

--- Tells the core which events this resource listens to, so it sends only those
--- (and the "enter", "leave" and "change" of its own menus, which always reach it).
---@param name string The event's name.
---@param listKey string "before:own", "before:all", "after:own" or "after:all".
local function sendListening(name, listKey)
    local phase, scope = listKey:match("^(%a+):(%a+)$")
    local on = next(listeners[listKey][name] or NOTHING) ~= nil
    getCore():SetListening(name, phase, scope == "all", on)
end

--- Registers the dispatcher with the core unless it already is, then tells it what
--- this resource listens to.
local function ensureRegistered()
    if not registered then
        local ok, accepted = pcall(function()
            return getCore():Register(dispatch)
        end)
        registered = ok and accepted == true
        if registered then
            for listKey, byName in pairs(listeners) do
                for name in pairs(byName) do
                    sendListening(name, listKey)
                end
            end
        end
    end
end

-- Tell the listeners when a units setting changes
AddEventHandler("native-shop:units", function(setting, metric)
    local details = {
        { "Handler", "AddEventHandler" },
        { "Event", "units" },
    }
    for _, listKey in ipairs({ "after:own", "after:all" }) do
        for handler in pairs(listeners[listKey].units or {}) do
            runInThread(handler, {
                setting = setting,
                metric = metric,
            }, details, nil, nil, "An event handler")
        end
    end
end)

-- Read the texts again when the language changes, then tell the listeners
AddEventHandler("native-shop:language", function(language)
    translations = nil
    local details = {
        { "Handler", "AddEventHandler" },
        { "Event", "language" },
    }
    for _, listKey in ipairs({ "after:own", "after:all" }) do
        for handler in pairs(listeners[listKey].language or {}) do
            runInThread(handler, { language = language }, details, nil, nil, "An event handler")
        end
    end
end)

-- Register again when the core restarts, since it has forgotten the dispatcher
AddEventHandler("onClientResourceStart", function(name)
    if name == CORE then
        registered = false
        shownMenus = {}
        ensureRegistered()
    end
end)

-- ===================================================================
-- The Module
-- ===================================================================

--- Creates a menu and returns its handle. Reusing an id replaces that menu, and
--- menus without an id get "_menu1", "_menu2" and so on.
---@param definition table The menu's definition: id, title, subtitle, scene,
--- style, items, tabs, prompts, details and handlers.
---@return table? menu Nil when the definition or id is not valid.
function NativeShop.CreateMenu(definition)
    ensureRegistered()
    return defineMenu(definition)
end

--- Gets the handle of an existing menu.
---@param reference any A menu id, key or handle.
---@return table? menu Nil when there is no such menu.
function NativeShop.GetMenu(reference)
    local key = getKey(reference)
    if key and getCore():HasMenu(key) then return getMenuHandle(key) end
    return nil
end

--- Converts navigation options for the core: path entries become keys, and a focus
--- handle its id.
---@param options table? The open or navigation options.
---@return table? converted Nil when options is not a table.
local function convertNavOptions(options)
    if type(options) ~= "table" then return nil end

    local converted = copyTable(options)

    if options.path then
        converted.path = {}
        for index, entry in ipairs(options.path) do
            converted.path[index] = getKey(entry)
        end
    end

    if type(options.focus) == "table" and options.focus.__nativeShopItem then
        converted.focus = options.focus.id
    end

    return converted
end

--- Opens the shop on a menu. Fails while another shop is open, unless
--- options.replace closes it first.
---@param menu any A menu id, key or handle.
---@param options table? Open options: focus, path, context, history, holdToClose,
--- orbitCamera, replace, allowWalking, closeOnInterrupt and interrupts.
---@return boolean ok Whether the shop opened.
---@return string? reason Why it did not, such as "busy", "no such menu", or an
--- interrupt that holds (such as "moving") for a shop that closes on interrupts.
function NativeShop.Open(menu, options)
    ensureRegistered()
    local key = getKey(menu)
    if not key then return false, "no such menu" end

    -- Close the shop that is open first when asked to replace it
    if type(options) == "table" and options.replace and NativeShop.IsOpen() then
        NativeShop.Close()
        NativeShop.WaitFor(function()
            return not NativeShop.IsOpen()
        end, 5000)
    end

    local result = getCore():Open(key, convertNavOptions(options)) or {}
    return result.ok == true, result.err
end

--- Moves to a menu in the open shop, putting the current one behind it for Back.
---@param menu any A menu id, key or handle.
---@param options table? Navigation options: focus, path, context and history
--- (false: Back skips this menu once the player moves on from it).
function NativeShop.GoTo(menu, options)
    local key = getKey(menu)
    if key then
        getCore():GoTo(key, convertNavOptions(options))
    end
end

--- Shows a menu as a picker, waits until the player picks a row with Select, then
--- returns to the menu before it. Only a thread (such as a handler) can wait.
---@param menu any A menu id, key or handle.
---@param options table? Navigation options: focus, context and path; when the shop
--- is closed, open options too.
---@return table? item The picked row's handle; nil when nothing was picked.
---@return any data The picked row's data, for rows of this resource's menus.
function NativeShop.Pick(menu, options)
    ensureRegistered()
    local key = getKey(menu)
    if not key then return nil end

    -- Go to the picker, then wait for the player to pick
    local id = getCore():Pick(key, convertNavOptions(options))
    if not id then return nil end

    local result = nil
    while not result do
        Wait(0)
        if GetResourceState(CORE) ~= "started" then return nil end

        result = getCore():GetPickResult(id)
    end

    if not result.picked then return nil end

    -- Hand back the row's handle, and its data when it is one of ours
    local menuId = getLocalId(result.menu)
    local data = nil
    if menuId and itemData[menuId] and itemData[menuId][result.item] ~= nil then
        data = itemData[menuId][result.item]
    elseif menuId and lazyData[menuId] then
        data = lazyData[menuId][result.index]
    end

    return getItemHandle(getMenuHandle(result.menu), result.item), data
end

-- The dialogs of this resource that are open, one inside another
local dialogDepth = 0

-- The footer of a dialog's rows when neither the row nor the dialog gives one
local DIALOG_TOOLTIP <const> = { __nativeText = "dialogs.tooltip", resource = CORE }

--- Shows a short menu of rows as a picker (NativeShop.Pick) and gets the id of the
--- row picked.
---@param text any The question, shown as the subtitle.
---@param rows table[] The rows.
---@param options table The dialog's options: title and focus, and open options
--- when the shop is closed.
---@return any id The picked row's id; nil when nothing was picked.
local function showDialog(text, rows, options)
    -- Take the title of the menu on screen unless one is given
    local title = options.title
    if title == nil then
        local current = NativeShop.GetCurrent()
        title = current and current:Get("title")
    end

    -- Define the dialog's menu, one per depth, then pick from it
    dialogDepth = dialogDepth + 1
    local menu = NativeShop.CreateMenu({
        id = "_dialog" .. dialogDepth,
        title = title or NativeShop.GetGameText("CONFIRM"),
        subtitle = text,
        items = rows,
    })
    local pickOptions = copyTable(options)
    pickOptions.title = nil
    pickOptions.description = nil
    pickOptions.tooltip = nil
    pickOptions.focus = options.focus or rows[1].id
    local ok, item = pcall(NativeShop.Pick, menu, pickOptions)
    dialogDepth = dialogDepth - 1
    if not ok then
        error(item, 0)
    end

    return item and item.id
end

--- Asks the player to confirm on a short menu with Yes and No, and waits for the
--- answer. Only a thread (such as a handler or a guard) can wait.
---@param text any The question, shown as the subtitle, such as "Sell Buell?".
---@param options table? { title, description, tooltip, confirm, cancel, focus },
--- plus open options when the shop is closed. The tooltip (the footer) defaults to
--- "Choose an answer".
---@return boolean confirmed True when the player picked Yes; false for No, Back or
--- a close.
function NativeShop.Confirm(text, options)
    options = type(options) == "table" and options or {}
    local tooltip = options.tooltip
    if tooltip == nil then
        tooltip = DIALOG_TOOLTIP
    end

    local rows = {
        {
            id = "confirm",
            label = options.confirm or NativeShop.GetGameText("SHOP_YES"),
            description = options.description,
            tooltip = tooltip,
        },
        {
            id = "cancel",
            label = options.cancel or NativeShop.GetGameText("SHOP_NO"),
            description = options.description,
            tooltip = tooltip,
        },
    }

    return showDialog(text, rows, options) == "confirm"
end

--- Asks the player to choose one of a few choices on a short menu, and waits for
--- the answer. Only a thread (such as a handler or a guard) can wait.
---@param text any The question, shown as the subtitle, such as "Which Saddle?".
---@param choices table[] Each a text (its label), or a row definition such as {
--- label, description, tooltip, enabled, reason }.
---@param options table? { title, description, tooltip, focus }, plus open options
--- when the shop is closed. A choice's own description and tooltip win; the tooltip
--- (the footer) defaults to "Choose an answer".
---@return integer? index The position of the choice picked; nil for Back or a
--- close.
---@return any choice The choice picked, as given.
function NativeShop.Ask(text, choices, options)
    options = type(options) == "table" and options or {}
    local tooltip = options.tooltip
    if tooltip == nil then
        tooltip = DIALOG_TOOLTIP
    end

    -- Make a row of each choice, numbered by its position
    local rows = {}
    for index, choice in ipairs(type(choices) == "table" and choices or {}) do
        local row = type(choice) == "table" and not choice.__nativeText and not choice.__nativeGameText and not choice.__nativeFormat and copyTable(choice) or { label = choice }
        row.id = index
        row.description = row.description or options.description
        if row.tooltip == nil then
            row.tooltip = tooltip
        end
        row.onSelect = nil
        rows[#rows + 1] = row
    end

    if #rows == 0 then
        printWarning("NativeShop.Ask needs at least one choice. Not asking.")
        return nil
    end

    local index = showDialog(text, rows, options)
    if index == nil then return nil end
    return index, choices[index]
end

--- Goes back one menu, as the player pressing Back does. Closes the shop on the
--- first menu.
function NativeShop.GoBack()
    getCore():GoBack()
end

--- Goes back to the first menu of the stack.
function NativeShop.GoHome()
    getCore():GoHome()
end

--- Closes the shop and forgets where the player was.
function NativeShop.Close()
    getCore():Close()
end

--- Closes the shop but keeps the menu stack and focus for NativeShop.Resume.
function NativeShop.Hide()
    getCore():Hide()
end

--- Opens a hidden shop again where NativeShop.Hide left it.
---@return boolean ok Whether the shop opened.
---@return string? reason Why it did not: "nothing hidden", "busy" or "the menu is
--- gone".
function NativeShop.Resume()
    local result = getCore():Resume() or {}
    return result.ok == true, result.err
end

--- Checks whether any shop is on screen.
---@return boolean open Whether a shop is on screen.
function NativeShop.IsOpen()
    return getCore():IsOpen() == true
end

--- Gets the menu the shop shows and its focused item.
---@return table? menu Nil when the shop is not open.
---@return table? item Nil when no item is focused.
function NativeShop.GetCurrent()
    local shown = getCore():GetCurrent()
    if not shown then return nil end

    local menu = getMenuHandle(shown.menu)
    return menu, shown.item ~= nil and getItemHandle(menu, shown.item) or nil
end

--- Lets the player walk while the shop is open, or not. A menu's own allowWalking
--- key still wins while that menu, or a menu gone to from it, shows.
---@param on boolean Whether the player can walk.
function NativeShop.AllowWalking(on)
    getCore():AllowWalking(on == true)
end

--- Turns the game's orbit camera on or off while the shop is open. A menu's own
--- orbitCamera key still wins while that menu, or a menu gone to from it, shows.
---@param on boolean Whether the orbit camera is on.
function NativeShop.SetOrbitCamera(on)
    getCore():SetOrbitCamera(on == true)
end

--- Turns hold-to-close (holding Back closes the shop) on or off while the shop is
--- open, over the player's own pick in the settings menu.
---@param on boolean Whether holding Back closes the shop.
function NativeShop.SetHoldToClose(on)
    getCore():SetHoldToClose(on == true)
end

--- Shows the core's settings menu (`native-shop:settings`), going to it in an open
--- shop or opening the shop on it.
---@param options table? Navigation options in an open shop; open options
--- otherwise.
---@return boolean ok Whether it shows.
---@return string? reason Why it did not, as NativeShop.Open says.
function NativeShop.OpenSettings(options)
    local key = CORE .. ":settings"
    if NativeShop.IsOpen() then
        NativeShop.GoTo(key, options)
        return true
    end

    return NativeShop.Open(key, options)
end

--- Adds a row that opens this resource's own settings menu to the core's settings
--- menu. Each resource has one such row, so adding again replaces it.
---@param menu any A menu id, key or handle.
---@param row table? The row's label, description and tooltip; the label is this
--- resource's name by default.
---@return fun() remove Takes the row out again.
function NativeShop.AddSettings(menu, row)
    ensureRegistered()
    local key = getKey(menu)
    if not key then
        printWarning("NativeShop.AddSettings needs a menu id, key or handle. Not adding the settings.")
        return function() end
    end

    row = type(row) == "table" and row or {}
    getCore():AddSettings(key, {
        label = convert(row.label or RESOURCE, { { "Settings", key } }),
        description = convert(row.description, { { "Settings", key } }),
        tooltip = convert(row.tooltip, { { "Settings", key } }),
    })

    return function()
        getCore():RemoveSettings(key)
    end
end

--- Listens to a shop event on this resource's menus, or every resource's with
--- allResources. A "before" handler runs first, must not Wait, and can cancel
--- "open", "prompt" and "change" by returning false or calling `event:Cancel()`.
---@param name string The event's name, such as "open", "close" or "focus".
---@param handler fun(event: table) Gets the event. A "before" handler returns
--- false to cancel it.
---@param options table? { phase = "before" | "after", allResources = boolean };
--- "after" and only this resource's menus when nil.
---@return fun() off Stops listening.
function NativeShop.AddEventHandler(name, handler, options)
    ensureRegistered()
    options = type(options) == "table" and options or {}

    -- Check the handler and the phase
    local phase = options.phase or "after"
    local details = {
        { "Handler", "AddEventHandler" },
        { "Event", name },
    }
    if type(handler) ~= "function" then
        printWarning("NativeShop.AddEventHandler needs a handler function. Not listening.", details)
        return function() end
    end

    if phase ~= "before" and phase ~= "after" then
        printWarning('The phase option is "before" or "after". Not listening.', details)
        return function() end
    end

    if phase == "before" and not CANCELABLE[name] then
        printWarning('Only "open", "prompt" and "change" have a "before" phase. Not listening.', details)
        return function() end
    end

    -- Add the handler, telling the core when it is the first of its kind
    local listKey = phase .. ":" .. (options.allResources and "all" or "own")
    local byName = listeners[listKey]
    byName[name] = byName[name] or {}
    byName[name][handler] = true
    sendListening(name, listKey)

    return function()
        if not byName[name] then return end

        byName[name][handler] = nil
        if not next(byName[name]) then
            byName[name] = nil
            sendListening(name, listKey)
        end
    end
end

--- Defines a row preset: keys and handlers that items take with `preset = "name"`.
--- Presets apply when an item is added, so define them before the menus using them.
---@param name string The preset's name.
---@param definition table? Item keys and handlers, as in an item definition; nil
--- removes the preset.
function NativeShop.DefinePreset(name, definition)
    if type(name) ~= "string" or (definition ~= nil and type(definition) ~= "table") then
        printWarning("NativeShop.DefinePreset needs a name and a definition table. Not defining the preset.", {
            { "Preset", tostring(name) },
        })
        return
    end

    if definition and definition.id ~= nil then
        printWarning("A preset cannot set an item id. Ignoring the id.", {
            { "Preset", name },
        })
        definition = copyTable(definition)
        definition.id = nil
    end

    presets[name] = definition
end

--- Binds a control to open a menu from gameplay: pressing it shows a hold prompt,
--- and holding that to the end opens the menu. A control opens one menu: a control
--- another resource bound is refused, and binding one again from this resource
--- replaces the binding.
---@param menu any A menu id, key or handle.
---@param definition table { control, text?, hold?, options? }; options may be a
--- function that returns them.
---@return fun()? unbind Removes the binding; nil when the control was not bound.
function NativeShop.BindKey(menu, definition)
    ensureRegistered()

    -- Check the menu and the definition
    local key = getKey(menu)
    if not key then
        printWarning("NativeShop.BindKey needs a menu id, key or handle. Not binding the control.")
        return nil
    end

    if type(definition) ~= "table" or type(definition.control) ~= "string" then
        printWarning("NativeShop.BindKey needs a definition with a control name. Not binding the control.", {
            { "Menu", key },
            { "Expected", 'a control name, such as "INPUT_PHOTO_MODE"' },
        })
        return nil
    end

    -- Make the handler that opens the menu, calling an options function only then
    local control = definition.control
    local options = definition.options
    local slot = "key:" .. control

    --- Opens the menu with the binding's options.
    local function openMenu()
        local openOptions = options
        if type(options) == "function" then
            openOptions = options()
        end

        local ok, failure = NativeShop.Open(key, openOptions)
        if not ok then
            printWarning("A bound control could not open its menu:", {
                { "Control", control },
                { "Menu", key },
                { "Reason", failure },
            })
        end
    end

    -- Bind the control in the core, putting the old handler back when it refuses
    local previous = handlers[slot]
    registerHandler(slot, openMenu)
    local accepted = getCore():BindKey(key, {
        control = control,
        text = convert(definition.text, {
            { "Call", "NativeShop.BindKey" },
            { "Control", control },
            { "Key", "text" },
        }),
        hold = definition.hold,
        slot = slot,
    })
    if accepted ~= true then
        handlers[slot] = previous
        return nil
    end

    -- Unbind only while this binding is the control's, not one that replaced it
    return function()
        if handlers[slot] ~= openMenu then return end

        handlers[slot] = nil
        getCore():UnbindKey(control)
    end
end

--- Gets a command's usage: its name, then each argument, optional ones in brackets.
---@param name string The command with its subcommand, such as "demos card".
---@param arguments table[]? The arguments, each { name, help?, optional? }.
---@return string usage Such as "/demos card [horse]".
local function getUsage(name, arguments)
    local parts = { "/" .. name }
    for _, entry in ipairs(arguments or {}) do
        local argumentName = tostring(entry.name)
        parts[#parts + 1] = entry.optional and ("[" .. argumentName .. "]") or ("<" .. argumentName .. ">")
    end

    return table.concat(parts, " ")
end

--- Registers a chat command with subcommands, chat suggestions and a "help"
--- subcommand. The first word picks a subcommand, else run gets every word.
---@param name string The command, without the slash, such as "demos".
---@param definition table { help, run, args, subcommands }; each subcommand is
--- { help, run, args }.
---@return boolean registered False when the name or definition is not valid.
function NativeShop.RegisterCommand(name, definition)
    if type(name) ~= "string" or name == "" or type(definition) ~= "table" then
        printWarning("NativeShop.RegisterCommand needs a name and a definition table. Not registering the command.", {
            { "Command", tostring(name) },
        })
        return false
    end

    local subcommands = type(definition.subcommands) == "table" and definition.subcommands or {}
    local names = {}
    for subName, subcommand in pairs(subcommands) do
        if subName == "help" then
            printWarning("A subcommand cannot be named help, which lists the commands. Leaving it out.", {
                { "Command", name },
            })
        elseif type(subcommand) ~= "table" or type(subcommand.run) ~= "function" then
            printWarning("A subcommand needs a run function. Leaving it out.", {
                { "Command", name },
                { "Subcommand", tostring(subName) },
            })
        else
            names[#names + 1] = subName
        end
    end

    table.sort(names)

    --- Prints every way to use the command.
    local function printHelp()
        local lines = {
            ("%s: %s"):format(getUsage(name, definition.args), NativeShop.ToString(definition.help or "")),
        }
        for _, subName in ipairs(names) do
            local subcommand = subcommands[subName]
            lines[#lines + 1] = ("  %s: %s"):format(getUsage(name .. " " .. subName, subcommand.args), NativeShop.ToString(subcommand.help or ""))
        end

        lines[#lines + 1] = ("  /%s help: Lists these commands"):format(name)
        print(table.concat(lines, "\n"))
    end

    RegisterCommand(name, function(_, words)
        local first = words[1]
        local subcommand = first and subcommands[first]
        CreateThread(function()
            if first == "help" then
                printHelp()
            elseif subcommand and type(subcommand.run) == "function" then
                subcommand.run({ table.unpack(words, 2) })
            elseif type(definition.run) == "function" then
                definition.run(words)
            else
                printHelp()
            end
        end)
    end, false)

    --- Gets a chat suggestion's arguments in the chat resource's shape.
    ---@param arguments table[]? The arguments, each { name, help? }.
    ---@return table[] suggestions
    local function getParams(arguments)
        local suggestions = {}
        for _, argument in ipairs(arguments or {}) do
            suggestions[#suggestions + 1] = {
                name = tostring(argument.name),
                help = NativeShop.ToString(argument.help or ""),
            }
        end

        return suggestions
    end

    -- Suggest the command and each subcommand in the chat
    TriggerEvent("chat:addSuggestion", "/" .. name, NativeShop.ToString(definition.help or ""), getParams(definition.args))
    for _, subName in ipairs(names) do
        local subcommand = subcommands[subName]
        TriggerEvent("chat:addSuggestion", ("/%s %s"):format(name, subName), NativeShop.ToString(subcommand.help or ""), getParams(subcommand.args))
    end

    return true
end

--- Shows a feed toast that opens a menu when the player uses its prompt. Like
--- NativeShop.Notify, the game shows it only once the shop is closed.
---@param definition table { title, text, icon, interactionText, duration, opens,
--- focus }; duration is in milliseconds, Config.toastDurationMs (5000) by
--- default, and focus is the item to focus in the opened menu.
function NativeShop.ShowToast(definition)
    if type(definition) ~= "table" then return end

    local converted = convert(definition, { { "Call", "NativeShop.ShowToast" } })
    converted.opens = getKey(definition.opens)
    if type(definition.focus) == "table" and definition.focus.__nativeShopItem then
        converted.focus = definition.focus.id
    end

    getCore():ShowToast(converted)
end

--- Shows a short notice at the top left. The game shows none
--- over a shop, so the core holds the newest five until the shop closes.
---@param text any A text, or a game text.
---@param duration integer? Milliseconds; the core's Config.notifyDurationMs (4000)
--- by default.
function NativeShop.Notify(text, duration)
    getCore():Notify(convert(text, { { "Call", "NativeShop.Notify" } }), duration)
end

--- Sets a permission that menus, items and prompts name with their `permission`
--- key; denied rows and prompts gray out. It only decides what the shop shows.
---@param name string The permission's name, such as "admin" or "resource:name".
---@param definition table { allowed?, ace?, reason? }; an ace is asked of the
--- server each time a shop opens and is denied until it answers.
---@return boolean ok Whether the definition is valid.
function NativeShop.SetPermission(name, definition)
    ensureRegistered()
    local converted = convert(definition, {
        { "Call", "NativeShop.SetPermission" },
        { "Permission", tostring(name) },
    })
    return getCore():SetPermission(name, converted) == true
end

--- Checks whether a permission is allowed. A permission no resource has set is
--- denied.
---@param name string The permission's name, or "resource:name" for another
--- resource's.
---@return boolean allowed Whether the permission is allowed.
function NativeShop.IsAllowed(name)
    return getCore():IsAllowed(name) == true
end

--- Asks the server about every ace permission again. The shop redraws on the answer
--- and each changed permission fires the "permission" event.
function NativeShop.CheckPermissions()
    getCore():CheckPermissions()
end

--- Calls a server callback and waits for its answer, so call it from a thread. A
--- refused, failed or unanswered call returns `false` and a translated reason.
---@param name string The callback's name; "resource:name" calls another
--- resource's.
---@param ... any The arguments, which the callback gets after the player.
---@return boolean ok Whether the callback answered true.
---@return any ... A reason when ok is false; otherwise the callback's values.
function NativeShop.Request(name, ...)
    return select(2, sendRequest(name, table.pack(...)))
end

--- Calls a server callback and waits for its answer, as NativeShop.Request does,
--- also giving the rate limit's wait when the call was past it.
---@param name string The callback's name; "resource:name" calls another
--- resource's.
---@param arguments table The arguments, packed.
---@return integer? waitMs How long until the server allows the next call; nil
--- unless refused for that.
---@return boolean ok Whether the callback answered true.
---@return any ... A reason when ok is false; otherwise the callback's values.
function sendRequest(name, arguments)
    return NativeLib.Server.RequestWithWait(name, table.unpack(arguments, 1, arguments.n or #arguments))
end

--- Turns every shop, catalog and other suite UI off until this resource calls
--- NativeShop.Enable. What is open closes, and opening one fails, as "disabled".
---@param reason any? A text, or a game text; "You can't use this right now." by
--- default.
function NativeShop.Disable(reason)
    ensureRegistered()
    getCore():Disable(reason ~= nil and convert(reason, {
        { "Call", "NativeShop.Disable" },
    }) or nil)
end

--- Turns shops and catalogs on again after NativeShop.Disable. Another resource
--- that turned them off keeps them off.
function NativeShop.Enable()
    getCore():Enable()
end

--- Checks whether any resource has turned shops and catalogs off.
---@return boolean disabled Whether any resource has disabled them.
function NativeShop.IsDisabled()
    return getCore():IsDisabled() == true
end

--- Replaces a text the UI files set themselves, by its text key.
---@param key string The text key, such as "SHOP_HORSE_STAT_SPEED".
---@param text any? The new text; nil puts the game's own text back.
function NativeShop.SetText(key, text)
    getCore():SetText(key, text)
end

--- Shows an info card, hiding the shop while it shows. The card shows a moment
--- later.
---@param definition table { title, text, tip, horse }; only the horse card shows
--- the tip (debug mode warns about one elsewhere). horse is { speed,
--- acceleration, coat, handling }.
function NativeShop.ShowCard(definition)
    getCore():ShowCard(convert(definition, { { "Call", "NativeShop.ShowCard" } }))
end

--- Closes the info card and brings back the shop it hid.
function NativeShop.CloseCard()
    getCore():CloseCard()
end

--- Checks whether an info card is on screen. A card takes a moment to show after
--- NativeShop.ShowCard, longer when it hides the shop first.
---@return boolean shown Whether a card is on screen.
function NativeShop.IsCardShown()
    return getCore():IsCardShown() == true
end

--- Asks the player to type on the game's onscreen keyboard and waits for the
--- answer, hiding the shop meanwhile. On PC the game never shows the description.
---@param definition table? { title, description, default, maxLength, type }; type
--- is one of the game's text types, such as "alphabet".
---@return string? text What the player typed ("" for nothing); nil when they
--- canceled or no keyboard showed.
---@return string status "done", "canceled", "failed", or "busy" when another
--- keyboard is up.
function NativeShop.ShowKeyboard(definition)
    local id = getCore():ShowKeyboard(convert(definition or {}, {
        { "Call", "NativeShop.ShowKeyboard" },
    }))
    if not id then return nil, "busy" end

    local result = nil
    while not result do
        Wait(0)
        if GetResourceState(CORE) ~= "started" then return nil, "failed" end

        result = getCore():GetKeyboardResult(id)
    end

    return result.text, result.status
end

--- Closes the keyboard this resource showed, as if the player canceled it.
---@return boolean closed Whether one was up.
function NativeShop.CloseKeyboard()
    return getCore():CloseKeyboard() == true
end

--- Checks whether the onscreen keyboard is up, for any resource.
---@return boolean shown Whether a keyboard is up.
function NativeShop.IsKeyboardShown()
    return getCore():IsKeyboardShown() == true
end

--- Checks whether the menu on screen is busy, for any resource, so it takes no
--- input. Use item:IsBusy() for a busy row.
---@return boolean busy Whether the menu on screen is busy.
function NativeShop.IsBusy()
    return getCore():IsBusy() == true
end

--- Waits, one frame at a time, until condition() returns true or timeout
--- milliseconds pass. Only a thread (such as a handler) can wait.
---@param condition fun(): boolean The check, run once a frame.
---@param timeout integer Milliseconds.
---@return boolean met Whether condition() returned true in time.
function NativeShop.WaitFor(condition, timeout)
    local startedAt = GetGameTimer()
    while not condition() do
        if GetGameTimer() - startedAt >= timeout then return false end

        Wait(0)
    end

    return true
end

--- Gets a copy of what the game's item database knows about an item, as the core
--- reads it for the itemDatabase key.
---@param item string|integer The item's name or hash.
---@return table? info Nil when the game has no such item.
function NativeShop.GetItemDatabase(item)
    return getCore():GetItemDatabase(item)
end

--- Turns debug mode on or off for this resource, overriding the native_shop_debug
--- convar.
---@param on boolean? Off only when false.
function NativeShop.SetDebug(on)
    getCore():SetDebug(on ~= false)
end

-- The shop layouts the core read, by name or hash, false when the game has none
local layouts = {}

--- Checks whether the game shows a shop layout's menu or page to the player now, by
--- its view flags: menus only for the player's sex, platform and unlocked content,
--- pages only with their expansion unlocked.
---@param entry table A menu or page of a NativeShop.GetShopLayout layout.
---@return boolean shown Whether the player sees the entry.
function NativeShop.IsShopLayoutShown(entry)
    return getCore():IsShopLayoutShown(entry.flags or 0, entry.items ~= nil) ~= false
end

--- Gets one of the game's shop layouts (such as "ST_GUNSMITH"): its menus with
--- their scenes, pages and items. Each layout is read once per resource.
---@param layout string|integer The layout's name or hash.
---@return table? layout Nil when the game has no such layout.
function NativeShop.GetShopLayout(layout)
    if layouts[layout] == nil then
        layouts[layout] = getCore():GetShopLayout(layout) or false
    end

    return layouts[layout] or nil
end

--- Gets the game's name for an item database hash (a menu type, page layout, shop
--- type or item group), for logs.
---@param hash integer? The hash.
---@return string name Unknown hashes read as 0x and eight hex digits.
function NativeShop.GetHashName(hash)
    return getCore():GetHashName(hash)
end

--- Gets the names of a list of hashes, or of { tag, type } pairs such as an item's
--- tags, joined with commas, for logs.
---@param hashes table The hashes, or { tag, type } pairs.
---@return string names The names, such as "A, B"; "none" for an empty list.
function NativeShop.GetHashNames(hashes)
    return getCore():GetHashNames(hashes)
end

--- Gets the names of a shop layout menu's or page's flags, joined with "|", for
--- logs.
---@param entry table A menu or page of a NativeShop.GetShopLayout layout.
---@return string names The flag names, such as "A|B".
function NativeShop.GetFlagNames(entry)
    return getCore():GetFlagNames(entry.flags or 0, entry.items ~= nil)
end

--- Creates a ready-made handler that toggles a view on the focused item, or on the
--- menu for lazy lists.
---@param group string The view group.
---@return fun(event: table) handler The handler, for an onSelect or another
--- prompt handler.
function NativeShop.CreateViewToggle(group)
    return function(event)
        if event.item then
            event.item:ToggleView(group)
        elseif event.menu then
            event.menu:ToggleView(group)
        end
    end
end

-- Register the dispatcher as soon as the resource starts
CreateThread(ensureRegistered)
