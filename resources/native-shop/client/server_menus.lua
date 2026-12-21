-- Server menus: the client side of NativeShop.OpenFor, PickFor and CloseFor
-- (server/api.lua). Menus a server sends are defined here as "<resource>/<id>",
-- and each handler slot it marked calls that resource's "_menus" callback. The
-- server is told whether the menu opened, what was picked and when the shop closes

local Util <const> = NativeLib.Util

-- The callback of a resource's server that runs its menus' handlers
local CALLBACK <const> = "_menus"

-- Keys that name a menu, which take the resource's own menus by id
local MENU_REF_KEYS <const> = { opens = true, back = true, parent = true }

-- The shop a server menu opened: { resource, id }, until it closes
local shown = nil

-- How many close events to skip, for shops a server menu replaced and already
-- reported
local skippedCloses = 0

--- Gets the id a server resource's menu has here.
---@param resource string The resource.
---@param id any The menu's id there, or a key ("resource:id") of any resource's
--- menu.
---@return any id
local function toLocalId(resource, id)
    if type(id) ~= "string" or id:find(":", 1, true) then return id end
    return resource .. "/" .. id
end

--- Gets the id a menu has on its server resource, from its key here:
--- "native-shop:base-demos/main" to "main". Other resources' menus keep their key.
---@param resource string The server resource.
---@param key string? The menu's key.
---@return string? id
local function toServerId(resource, key)
    if type(key) ~= "string" then return nil end

    local prefix = Util.RESOURCE .. ":" .. resource .. "/"
    if key:sub(1, #prefix) == prefix then return key:sub(#prefix + 1) end
    return key
end

--- Copies an event for the server: handles become ids, and functions and row data
--- are left out, since the server has the data itself.
---@param resource string The server resource.
---@param value any The event, or a value in it.
---@return any copy
local function toServerValue(resource, value)
    if type(value) ~= "table" then return value end
    if value.__nativeShopMenu then return toServerId(resource, value.key) end
    if value.__nativeShopItem then return value.id end

    local copy = {}
    for key, field in pairs(value) do
        if type(field) ~= "function" and key ~= "data" then
            copy[key] = toServerValue(resource, field)
        end
    end

    return copy
end

--- Calls a server resource's "_menus" callback and waits for its answer. Time a
--- server picker is shown doesn't count toward the timeout.
---@param resource string The server resource.
---@param ... any The callback's arguments.
---@return boolean ok
---@return any ... What it answered, or why it refused.
local function request(resource, ...)
    return NativeLib.Server.Request(resource .. ":" .. CALLBACK, ...)
end

--- Tells a server resource something, without waiting for its answer.
---@param resource string The server resource.
---@param ... any The callback's arguments.
local function tell(resource, ...)
    local arguments = table.pack(...)
    CreateThread(function()
        request(resource, table.unpack(arguments, 1, arguments.n))
    end)
end

-- Defined further down, but called before that
local fromServer

--- Creates the function that runs a handler on the server.
---@param resource string The server resource.
---@param slot string The handler's slot.
---@param builder boolean Whether it is an items builder, whose rows come back.
---@return function handler
local function createHandler(resource, slot, builder)
    if not builder then
        return function(event)
            return request(resource, "run", slot, toServerValue(resource, event))
        end
    end

    return function(event)
        local ok, rows = request(resource, "run", slot, toServerValue(resource, event))
        if not ok then
            error(("The server did not build the rows: %s"):format(NativeShop.ToString(rows)), 0)
        end

        return fromServer(resource, type(rows) == "table" and rows or {})
    end
end

--- Copies a definition from a server resource: its handler slots become handlers,
--- and the menus and callbacks it names without a resource become its own.
---@param resource string The server resource.
---@param value any The definition, or a value in it.
---@param key any The key the value is under.
---@return any copy
fromServer = function(resource, value, key)
    if MENU_REF_KEYS[key] then return toLocalId(resource, value) end
    if key == "serverAction" and type(value) == "string" and not value:find(":", 1, true) then
        return resource .. ":" .. value
    end
    if type(value) ~= "table" then return value end
    if type(value.__nativeShopServer) == "string" then
        return createHandler(resource, value.__nativeShopServer, key == "items")
    end

    local copy = {}
    for field, item in pairs(value) do
        copy[field] = fromServer(resource, item, field)
    end

    return copy
end

--- Copies the open options a server resource sent: the menus in the path become its
--- menus here.
---@param resource string The server resource.
---@param options any The options.
---@return table options
local function getOptions(resource, options)
    options = type(options) == "table" and options or {}
    if type(options.path) == "table" then
        local path = {}
        for index, entry in ipairs(options.path) do
            path[index] = toLocalId(resource, entry)
        end
        options.path = path
    end

    return options
end

RegisterNetEvent(NativeShop.NAME .. ":openFor", function(resource, id, menus, options, mode)
    if type(resource) ~= "string" or math.type(id) ~= "integer" or type(menus) ~= "table" then
        return
    end

    CreateThread(function()
        -- The first menu is the one to show
        local first = nil
        for _, definition in ipairs(menus) do
            if type(definition) == "table" then
                local copy = fromServer(resource, definition)
                copy.id = toLocalId(resource, definition.id)
                local menu = NativeShop.CreateMenu(copy)
                first = first or menu
            end
        end

        if not first then
            tell(resource, "opened", id, false, "no such menu")
            return
        end

        options = getOptions(resource, options)

        -- A picker hands back the row picked, or nothing
        if mode == "pick" then
            local opensShop = not NativeShop.IsOpen()
            if opensShop then
                shown = { resource = resource, id = id }
            end

            tell(resource, "opened", id, true, nil, opensShop)
            NativeLib.Server.PauseTimeouts(true)
            local item = NativeShop.Pick(first, options)
            NativeLib.Server.PauseTimeouts(false)
            tell(resource, "picked", id, item and toServerId(resource, item.menu.key), item and item.id)
            return
        end

        -- In an open shop, go to the menu there, so Back comes back to where the player
        -- was, unless it replaces the shop or another resource's server menu opened it.
        -- The menus' handlers can run until that shop closes
        if not options.replace and NativeShop.IsOpen() and (not shown or shown.resource == resource) then
            NativeShop.GoTo(first, options)
            shown = { resource = resource, id = id }
            tell(resource, "opened", id, true, nil, true)
            return
        end

        -- A replaced shop's server resource is told here, unless it is the same
        -- resource, whose handlers go on in the new shop
        local last = shown
        if options.replace and NativeShop.IsOpen() then
            skippedCloses = skippedCloses + 1
            shown = nil
            if last and last.resource ~= resource then
                tell(last.resource, "closed", last.id, "replaced")
                last = nil
            end
        end

        local ok, failure = NativeShop.Open(first, options)
        if ok then
            shown = { resource = resource, id = id }
        elseif last and not shown then
            tell(last.resource, "closed", last.id, "replaced")
        end

        tell(resource, "opened", id, ok, failure, ok)
    end)
end)

RegisterNetEvent(NativeShop.NAME .. ":closeFor", function(resource)
    if shown and shown.resource == resource then
        NativeShop.Close()
    end
end)

-- Tell the resource whose menu opened the shop when it closes, so its handlers
-- stop
NativeShop.AddEventHandler("close", function(event)
    if skippedCloses > 0 then
        skippedCloses = skippedCloses - 1
        return
    end

    local last = shown
    if not last then return end

    shown = nil
    tell(last.resource, "closed", last.id, event.reason)
end, { allResources = true })
