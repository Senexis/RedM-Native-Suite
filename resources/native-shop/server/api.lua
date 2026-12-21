-- Native Suite server API, loaded in any resource's server side with:
--     server_script "@native-shop/server/api.lua"
-- It defines the global NativeShop on the server, whose callbacks answer the
-- client's NativeShop.Request and the serverAction key of rows. Each call is
-- checked here before its handler runs: its rate limit, its ace permission and
-- its own check, so a modified client can't skip them. Refusals go back as a
-- status that the client turns into a text in the player's language
--
-- The callbacks are the library's (NativeLib.Server), so the channel is too: a
-- client sends "<resource>:lib:request" and gets "<its resource>:lib:answer"

if NativeShop and NativeShop.__serverApi then return end

-- The suite's library, whose server callbacks NativeShop's are: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "server/init.lua")
    if not source then
        error(("[NativeShop] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/server/init.lua", "t")()
end

local RESOURCE <const> = GetCurrentResourceName()

-- The core loads this file too, onto the table its namespace.lua made
NativeShop = NativeShop or {}
NativeShop.__serverApi = true

local helpers <const> = NativeLib.ApiHelpers.Create({
    core = "native-shop",
    logName = "NativeShop",
    namespace = NativeShop,
})
local printWarning <const> = helpers.PrintWarning

--- Registers a callback for NativeShop.Request and a row's serverAction. The
--- handler runs in its own thread and gets client arguments, so check each one.
---@param name string The callback's name, without a colon.
---@param handler fun(player: integer, ...): boolean?, ... Returns ok and values.
---@param options table? { ace?, check?, reason?, rateLimit?, queue?, audit? }; see
--- Server Actions.
---@return boolean ok Whether the callback is registered.
function NativeShop.RegisterCallback(name, handler, options)
    return NativeLib.Server.RegisterCallback(name, handler, options)
end

--- Removes a callback. Calls to it are answered as missing from then on.
---@param name string The callback's name.
function NativeShop.RemoveCallback(name)
    NativeLib.Server.RemoveCallback(name)
end

--- Marks one of this resource's own texts, by its key, for a reason or result a
--- callback returns. The player's client reads it from the resource's client
--- locales, in the player's language.
---@param key string The text's key in the resource's locales files.
---@param values table? Values for the text's placeholders, as for the client's
--- NativeShop.Translate.
---@return table text A translated text.
function NativeShop.GetText(key, values)
    return { __nativeText = key, resource = RESOURCE, values = values }
end

--- Marks a text the game already has, by its text key, for a reason or result a
--- callback returns.
---@param key string The game's text key.
---@return table text A game text.
function NativeShop.GetGameText(key)
    return { __nativeGameText = key }
end

-- Server menus: NativeShop.OpenFor and NativeShop.PickFor send a player menu
-- definitions, which the core's client defines and opens for this resource, so it
-- needs no client script. Handler functions stay here: each one goes as a marked
-- slot ({ __nativeShopServer = slot }), and the client calls the core's "_menus"
-- callback with the slot and the event when it wants one run. Only the slots of
-- the menus last sent to a player can run, and row data stays here too

-- The callback the core's client calls for server menus
local MENUS_CALLBACK <const> = "_menus"

-- How long OpenFor and PickFor wait for the client to say whether the menu opened
local OPEN_TIMEOUT_MS <const> = 10000

-- Keys that take a handler without the "on" prefix
local HANDLER_KEYS <const> = { items = true, canEnter = true, canLeave = true, validate = true }

-- Keys that start with "on" but hold a value rather than a handler
local VALUE_ON_KEYS <const> = { onHorse = true }

-- Handler keys a server menu can't have, since the core asks them too often or
-- needs their answer at once: why, for the warning
local UNSUPPORTED_KEYS <const> = {
    onTick = "runs too often to ask the server",
    onFocus = "runs too often to ask the server",
    onBlur = "runs too often to ask the server",
    closeWhen = "needs its answer at once",
    item = "needs its answer at once",
    serverArgs = "is for client scripts; use onSelect",
}

-- Keys that hold client-side objects
local CLIENT_KEYS <const> = { store = true, bind = true }

-- What each player was sent since their shop last closed, by player: { handlers,
-- data, onClose, shownId }; handlers by slot are { handler, menu, builder }, data
-- is each row's data by menu id, then row id, and shownId is the request that
-- opened the shop
local sessions = {}

-- The OpenFor and PickFor calls that wait for the client, by request id: { player,
-- session, opened, ok, err, picked, menu, item, done }
local waits = {}

-- The last request id handed out
local waitSerial = 0

--- Checks whether a key takes a handler function.
---@param key any The key.
---@return boolean
local function isHandlerKey(key)
    if type(key) ~= "string" or VALUE_ON_KEYS[key] then return false end

    return key:match("^on%u") ~= nil or HANDLER_KEYS[key] == true
end

-- Defined further down, but called before that
local copyRows

--- Copies a value to send to the client, turning handler functions into marked
--- slots.
---@param session table The player's session.
---@param value any The value.
---@param slot string The start of the slots of its handlers, such as
--- "store|beans|".
---@param menuId string The menu the value belongs to.
---@param where table Detail lines that say where the value is, for warnings.
---@return any copy
local function copyValue(session, value, slot, menuId, where)
    if type(value) ~= "table" then return value end

    local copy = {}
    for key, field in pairs(value) do
        local fieldSlot = slot .. tostring(key)
        if type(field) == "function" then
            local details = { table.unpack(where) }
            details[#details + 1] = { "Key", key }
            if not isHandlerKey(key) then
                printWarning("Server menus can't have bound keys. Ignoring it.", details)
            elseif UNSUPPORTED_KEYS[key] then
                printWarning(("Server menus can't have %s: it %s. Ignoring it."):format(key, UNSUPPORTED_KEYS[key]), details)
            else
                session.handlers[fieldSlot] = { handler = field, menu = menuId }
                copy[key] = { __nativeShopServer = fieldSlot }
            end
        elseif CLIENT_KEYS[key] then
            local details = { table.unpack(where) }
            details[#details + 1] = { "Key", key }
            printWarning("Server menus can't have stores. Ignoring it.", details)
        else
            copy[key] = copyValue(session, field, fieldSlot .. ".", menuId, where)
        end
    end

    return copy
end

--- Copies a menu definition to send to the client, with its rows. Rows with an
--- inline menu (`menu = { ... }`) open it by id instead, and it is added to the
--- list.
---@param session table The player's session.
---@param definition table The menu's definition.
---@param id string The menu's id.
---@param list table[] The copied menus, which this one and its inline menus join.
local function copyMenu(session, definition, id, list)
    -- Forget the handlers of a menu this one replaces
    for slot in pairs(session.handlers) do
        local menuId = slot:match("^(.-)[#|]")
        if menuId == id then
            session.handlers[slot] = nil
        end
    end

    local copy = {}
    list[#list + 1] = copy
    for key, value in pairs(definition) do
        if key == "items" and type(value) == "table" then
            copy.items = copyRows(session, id, value, list)
        elseif key == "items" and type(value) == "function" then
            session.handlers[id .. "#items"] = { handler = value, menu = id, builder = true }
            copy.items = { __nativeShopServer = id .. "#items" }
        elseif key ~= "id" then
            copy[key] = copyValue(
                session,
                {
                    [key] = value,
                },
                id .. "#",
                id,
                {
                    { "Menu", id },
                }
            )[key]
        end
    end

    copy.id = id
end

--- Copies a menu's rows to send to the client, keeping their data here. Rows
--- without an id get "_<position>", as the client gives them.
---@param session table The player's session.
---@param menuId string The menu's id.
---@param rows table[] The rows.
---@param list table[]? The copied menus, which the rows' inline menus join.
---@return table[] copies
copyRows = function(session, menuId, rows, list)
    -- Forget the rows' old handlers and data, as when a builder runs again
    local prefix = menuId .. "|"
    for slot in pairs(session.handlers) do
        if slot:sub(1, #prefix) == prefix then
            session.handlers[slot] = nil
        end
    end

    session.data[menuId] = {}
    local copies = {}
    for position, row in ipairs(rows) do
        if type(row) == "table" then
            local id = row.id
            if id == nil then
                id = "_" .. position
            end

            local where = {
                { "Menu", menuId },
                { "Item", id },
            }
            local copy = {}
            for key, value in pairs(row) do
                if key == "menu" and type(value) == "table" then
                    local childId = value.id or (menuId .. "." .. tostring(id))
                    local child = {}
                    for childKey, childValue in pairs(value) do
                        child[childKey] = childValue
                    end
                    child.parent = child.parent or menuId
                    if list then
                        copyMenu(session, child, childId, list)
                        copy.opens = childId
                    else
                        printWarning("Rows a builder returns can't have an inline menu. Ignoring it.", where)
                    end
                elseif key ~= "data" and key ~= "id" then
                    copy[key] = copyValue(session, { [key] = value }, prefix .. tostring(id) .. "|", menuId, where)[key]
                end
            end

            copy.id = id
            session.data[menuId][id] = row.data
            copies[#copies + 1] = copy
        end
    end

    return copies
end

--- Ends what a player was last sent: its handlers can't run anymore, the PickFor
--- waiting on it gets nothing, and its onClose runs.
---@param player integer The player's server id.
---@param reason string? Why it ended, for onClose; nil runs no onClose.
---@param keepWaits boolean? Leaves the PickFor waiting, as when the client closed
--- the shop and answers the pick itself.
local function endSession(player, reason, keepWaits)
    local session = sessions[player]
    sessions[player] = nil
    for _, wait in pairs(waits) do
        if wait.player == player and not keepWaits then
            wait.done = true
        end
    end

    if session and session.onClose and reason then
        local ok, failure = pcall(session.onClose, player, reason)
        if not ok then
            printWarning("A server menu's onClose failed.", { { "Error", failure } })
        end
    end
end

--- Checks whether the current code runs in a thread, so it can wait.
---@return boolean
local function canWait()
    return coroutine.isyieldable()
end

--- Waits until a call to the client is answered, or the time is up.
---@param wait table The wait.
---@param field string The field the answer sets.
---@param timeoutMs integer? How long to wait at most; forever when nil.
local function waitFor(wait, field, timeoutMs)
    local startMs = GetGameTimer()
    while not wait[field] and not wait.done do
        if timeoutMs and GetGameTimer() - startMs >= timeoutMs then return end

        Wait(0)
    end
end

--- Sends a player menus, and waits for the client to say whether they opened.
---@param player any The player's server id.
---@param menu any The menu definition, or a list of them.
---@param options table? Open options.
---@param mode string "open" or "pick".
---@param what string The function's name, for warnings.
---@return table? wait Nil when nothing was sent.
---@return string? reason Why nothing was sent.
local function sendMenus(player, menu, options, mode, what)
    player = tonumber(player)
    if not player or not GetPlayerName(tostring(player)) then
        printWarning(what .. " needs a player's server id. Not opening the menu.", {
            { "Player", tostring(player) },
        })
        return nil, "no such player"
    end

    if type(menu) ~= "table" then
        printWarning(what .. " needs a menu definition. Not opening the menu.")
        return nil, "no such menu"
    end

    -- The menus join what the player was sent before, replacing menus with the same id
    local definitions = type(menu[1]) == "table" and menu or { menu }
    local session = sessions[player] or { handlers = {}, data = {} }
    local list = {}
    for index, definition in ipairs(definitions) do
        local id = definition.id
        if id == nil then
            id = index == 1 and "main" or ("_menu" .. index)
        end

        if type(id) ~= "string" or id:find("[:|#]") then
            printWarning("Menu ids must be strings without ':', '|' or '#'. Not opening the menu.", {
                { "Menu", tostring(id) },
            })
            return nil, "no such menu"
        end

        copyMenu(session, definition, id, list)
    end

    -- Keep onClose here; the other options go to the client as they are
    local sentOptions = {}
    for key, value in pairs(type(options) == "table" and options or {}) do
        if key == "onClose" and type(value) == "function" then
            session.onClose = value
        elseif type(value) ~= "function" then
            sentOptions[key] = value
        end
    end

    sessions[player] = session

    waitSerial = waitSerial + 1
    local wait = { player = player, session = session }
    waits[waitSerial] = wait
    TriggerClientEvent("native-shop:openFor", player, RESOURCE, waitSerial, list, sentOptions, mode)
    return wait, waitSerial
end

--- Opens a menu for a player from the server; the core's client shows it and its
--- handlers run here. Waits for the client's answer when called from a thread.
---@param player integer The player's server id.
---@param menu table The menu's definition, or a list of definitions whose first
--- one opens.
---@param options table? Open options as on the client, plus onClose(player,
--- reason); see Server Menus.
---@return boolean ok Whether the menu opened; true without waiting outside a
--- thread.
---@return string? reason Why it did not, such as "busy", "no answer" or an
--- interrupt that holds.
function NativeShop.OpenFor(player, menu, options)
    local wait, failure = sendMenus(player, menu, options, "open", "NativeShop.OpenFor")
    if not wait then return false, failure end

    local id = failure
    if not canWait() then
        waits[id] = nil
        return true
    end

    waitFor(wait, "opened", OPEN_TIMEOUT_MS)
    waits[id] = nil
    if not wait.opened then return false, "no answer" end
    return wait.ok == true, wait.err
end

--- Shows a menu as a picker for a player and waits until they pick, go back or
--- close the shop. Needs a thread; takes what OpenFor takes.
---@param player integer The player's server id.
---@param menu table The menu's definition, or a list of definitions whose first
--- one shows.
---@param options table? Navigation options, and open options when the shop is
--- closed.
---@return any id The picked row's id; nil when nothing was picked.
---@return any data The picked row's data.
---@return string? menu The id of the menu the row is in.
function NativeShop.PickFor(player, menu, options)
    if not canWait() then
        printWarning("NativeShop.PickFor waits for the player, so it needs a thread. Not opening the menu.")
        return nil
    end

    local wait, id = sendMenus(player, menu, options, "pick", "NativeShop.PickFor")
    if not wait then return nil end

    waitFor(wait, "opened", OPEN_TIMEOUT_MS)
    if wait.opened and wait.ok then
        waitFor(wait, "picked")
    end

    waits[id] = nil
    if not wait.picked or wait.item == nil then return nil end

    local rows = wait.session.data[wait.menu]
    local data = rows and rows[wait.item]
    return wait.item, data, wait.menu
end

--- Closes a player's shop when it shows a menu this resource sent.
---@param player integer The player's server id.
---@param reason string The reason onClose gets.
local function closeFor(player, reason)
    endSession(player, reason)
    TriggerClientEvent("native-shop:closeFor", player, RESOURCE)
end

--- Closes a player's shop when it shows a menu this resource sent, and ends what
--- was sent: its handlers can't run anymore, and its onClose gets "script".
---@param player integer The player's server id, or -1 for every player this
--- resource sent menus.
function NativeShop.CloseFor(player)
    if player == -1 then
        for each in pairs(sessions) do
            closeFor(each, "script")
        end
        return
    end

    player = tonumber(player)
    if player then
        closeFor(player, "script")
    end
end

--- Runs a handler of a server menu for the player it was sent to.
---@param player integer The player's server id.
---@param slot any The handler's slot.
---@param event any The event, as the client sent it.
---@return any ... What the handler returned.
local function runMenuHandler(player, slot, event)
    local session = sessions[player]
    local entry = session and type(slot) == "string" and session.handlers[slot]
    if not entry then return false, NativeShop.GetGameText("MPC_ACTION_NOT_AVAILABLE") end

    -- The row's data comes from here, never from the client
    event = type(event) == "table" and event or {}
    event.data = nil
    local rows = session.data[event.menu]
    if rows and event.item ~= nil then
        event.data = rows[event.item]
    end

    if not entry.builder then return entry.handler(player, event) end

    local rowList = entry.handler(player, event)
    if sessions[player] ~= session then return false end
    return true, copyRows(session, entry.menu, type(rowList) == "table" and rowList or {})
end

NativeShop.RegisterCallback(MENUS_CALLBACK, function(player, kind, id, ...)
    if kind == "run" then return runMenuHandler(player, id, ...) end

    local wait = waits[id]
    local session = sessions[player]
    if kind == "opened" then
        local ok, failure, opensShop = ...
        if wait and wait.player == player then
            wait.ok = ok
            wait.err = failure
            wait.opened = true
        end

        -- The shop this request opened ends what the player was sent when it closes
        if ok and opensShop and session then
            session.shownId = id
        end
    elseif kind == "picked" and wait and wait.player == player then
        wait.menu, wait.item = ...
        wait.picked = true
    elseif kind == "closed" and session and session.shownId == id then
        endSession(player, type((...)) == "string" and (...) or "player", true)
    end
end)

-- Forget what a player who left was sent
AddEventHandler("playerDropped", function()
    endSession(source, "dropped")
end)

-- Close the menus this resource sent when it stops, since their handlers stop with
-- it
AddEventHandler("onResourceStop", function(name)
    if name == RESOURCE then
        for player in pairs(sessions) do
            closeFor(player, "stop")
        end
    end
end)
