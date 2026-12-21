-- Helpers for the tests of the catalog book: a fresh mock with native-shop,
-- native-translate, native-catalog and a consumer started, the consumer's
-- calls, the player's controls, and what the book's page list, prompts and
-- counter show

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CatalogBook = {}

-- The consumer resource, which loads both APIs
CatalogBook.READER = "reader"

-- Where the counter book is laid when a test gives it a place
CatalogBook.PLACE = { x = 10.0, y = 20.0, z = 1.0, w = 90.0 }

-- The frames a turn or an open takes to settle
local SETTLE_FRAMES <const> = 40

--- Starts a fresh mock with the book's game mocks, native-shop,
--- native-translate, native-catalog and the consumer. native-lib's mocks for
--- other apps stay out, as the book's own mocks stand in for them.
---@return table Mock
---@return table game The game table of tests/mocks/catalog.lua.
function CatalogBook.Start()
    for name in pairs(package.loaded) do
        if name == "mocks" or name:find("^mocks%.") then
            package.loaded[name] = nil
        end
    end

    local Mock = require("mocks")
    local game = require("mocks.catalog").Install(Mock)

    -- The shop's manifest globs generated files no checkout has
    local shopFiles = {}
    for _, file in ipairs(Fixture.GetClientFiles("resources/native-shop")) do
        if not file:find("*", 1, true) then
            shopFiles[#shopFiles + 1] = file
        end
    end

    require("mocks.native_shop").Start(Mock, shopFiles)
    Fixture.StartResource(Mock, "resources/native-translate")
    Fixture.StartResource(Mock, "resources/native-catalog")
    Mock.start(CatalogBook.READER, {
        "resources/native-shop/client/api.lua",
        "resources/native-catalog/client/api.lua",
    })
    return Mock, game
end

--- Calls body as the consumer, with its NativeCatalog and NativeShop.
---@param Mock table The mock.
---@param body function Gets NativeCatalog and NativeShop.
---@return any ... What body returns.
function CatalogBook.Call(Mock, body)
    local env = Mock.resources[CatalogBook.READER].env
    return Mock.run(CatalogBook.READER, body, env.NativeCatalog, env.NativeShop)
end

--- Creates a catalog as the consumer.
---@param Mock table The mock.
---@param definition table The catalog's keys.
---@return table catalog
function CatalogBook.Create(Mock, definition)
    return CatalogBook.Call(Mock, function(api)
        return api.Create(definition)
    end)
end

--- Calls a method of a catalog handle as the consumer.
---@param Mock table The mock.
---@param catalog table The handle.
---@param method string Such as "Open".
---@param ... any Its arguments.
---@return any ... What it returns.
function CatalogBook.Invoke(Mock, catalog, method, ...)
    local arguments = table.pack(...)
    return CatalogBook.Call(Mock, function()
        return catalog[method](catalog, table.unpack(arguments, 1, arguments.n))
    end)
end

--- Runs frames until a turn or an open has settled.
---@param Mock table The mock.
function CatalogBook.Settle(Mock)
    Mock.ticks(SETTLE_FRAMES)
end

--- Opens a catalog as the consumer and lets it settle.
---@param Mock table The mock.
---@param catalog table The handle.
---@param options table? Open's options.
---@return any ok
---@return any failure
function CatalogBook.Open(Mock, catalog, options)
    local ok, failure = CatalogBook.Invoke(Mock, catalog, "Open", options)
    CatalogBook.Settle(Mock)
    return ok, failure
end

--- Closes a catalog as the consumer and lets it settle.
---@param Mock table The mock.
---@param catalog table The handle.
function CatalogBook.Close(Mock, catalog)
    CatalogBook.Invoke(Mock, catalog, "Close")
    CatalogBook.Settle(Mock)
end

--- Checks whether a catalog is open.
---@param Mock table The mock.
---@param catalog table The handle.
---@return boolean
function CatalogBook.IsOpen(Mock, catalog)
    return CatalogBook.Invoke(Mock, catalog, "IsOpen")
end

--- Presses and releases a control within a frame, or holds it for a number of
--- frames.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/catalog.lua.
---@param control string Such as "INPUT_GAME_MENU_ACCEPT".
---@param frames integer? The frames to hold it; a tap when nil.
function CatalogBook.Press(Mock, game, control, frames)
    local hash = Mock.u32(Mock.joaat(control))
    Mock.justPressed[hash] = true
    Mock.pressed[hash] = true
    Mock.tick()
    for _ = 1, (frames or 1) - 1 do
        Mock.tick()
    end

    Mock.pressed[hash] = nil
    game.justReleased[hash] = true
    Mock.tick()
    game.justReleased[hash] = nil
end

--- Gets the page each of the four layers shows: { [0] = n, ... }.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/catalog.lua.
---@return table
function CatalogBook.GetShownPages(Mock, game)
    local list = Mock.get("DynamicCatalogItems.DynamicCatalogItemsArray")
    local shown = {}
    for position, entry in ipairs(list and game.layers[list.id] or {}) do
        shown[position - 1] = tonumber(entry.path:match("Page_(%d+)[_B]*$"))
    end

    return shown
end

--- Fails unless the list holds both sheets and they show the same spread, as
--- at rest.
---@param Mock table The mock.
---@param game table The game table of tests/mocks/catalog.lua.
function CatalogBook.AssertMirrored(Mock, game)
    local shown = CatalogBook.GetShownPages(Mock, game)
    local count = 0
    for _ in pairs(shown) do
        count = count + 1
    end

    lu.assertEquals(count, 4)
    lu.assertEquals(shown[2], shown[0])
    lu.assertEquals(shown[3], shown[1])
end

--- Counts the notices the player was shown.
---@param Mock table The mock.
---@return integer
function CatalogBook.CountNotices(Mock)
    local notices = 0
    for _, call in ipairs(Mock.natives or {}) do
        if call.hash == 0x049D5C615BD38BAD then -- _UI_FEED_POST_HELP_TEXT
            notices = notices + 1
        end
    end

    return notices
end

--- Gets the shown prompt that holds a control, or nil.
---@param Mock table The mock.
---@param control string Such as "INPUT_GAME_MENU_ACCEPT".
---@return table? prompt
function CatalogBook.FindPrompt(Mock, control)
    local hash = Mock.u32(Mock.joaat(control))
    for _, prompt in pairs(Mock.prompts) do
        if prompt.controls and prompt.controls[hash] and prompt.visible and not prompt.deleted then
            return prompt
        end
    end

    return nil
end

--- Gets the Zoom prompt when one is made and not deleted.
---@param Mock table The mock.
---@return table? prompt
function CatalogBook.FindZoomPrompt(Mock)
    local hash = Mock.u32(Mock.joaat("INPUT_INSPECT_ZOOM"))
    for _, prompt in pairs(Mock.prompts) do
        if prompt.control == hash and not prompt.deleted then return prompt end
    end

    return nil
end

--- Gets the text a prompt reads, as the key of its text.
---@param Mock table The mock.
---@param prompt table? The prompt.
---@return string?
function CatalogBook.GetPromptText(Mock, prompt)
    return prompt and Mock.varText[prompt.text]
end

--- Completes a prompt's hold or press for two frames.
---@param Mock table The mock.
---@param prompt table The prompt.
function CatalogBook.CompletePrompt(Mock, prompt)
    prompt.completed = true
    Mock.ticks(2)
    prompt.completed = false
end

--- Gets the counter's newest weapon object.
---@param game table The game table of tests/mocks/catalog.lua.
---@return table? object
---@return integer? id
function CatalogBook.GetWeaponObject(game)
    local counter = game.counter
    for id = counter.nextObject, 900, -1 do
        local object = counter.objects[id]
        if object and object.weapon then return object, id end
    end

    return nil
end

--- Checks whether a weapon object carries a component.
---@param Mock table The mock.
---@param object table? The weapon object.
---@param component string Such as "COMPONENT_RIFLE_SPRINGFIELD_SIGHT_A".
---@return boolean
function CatalogBook.Carries(Mock, object, component)
    return object ~= nil and object.components ~= nil and object.components[Mock.u32(Mock.joaat(component))] == true
end

--- Gets the player's counter scene, the one before the lightrig.
---@param game table The game table of tests/mocks/catalog.lua.
---@return table scene
function CatalogBook.GetPlayerScene(game)
    return game.counter.scenes[game.counter.nextScene - 1]
end

--- Creates the Wheeler catalog as the consumer: six cans on grid4 pages, a
--- rifle on a single1 page and soap on sale, with handlers that log to log.
---@param Mock table The mock.
---@param log string[] Gets "open", "close:<reason>", "turn:<page>" and
--- "select:<item>:<data>".
---@return table catalog
function CatalogBook.CreateWheeler(Mock, log)
    local items = {}
    for index = 1, 6 do
        items[index] = {
            id = "can" .. index,
            label = "Can " .. index,
            brand = "Bailey's",
            price = { cash = index + 0.5 },
        }
    end

    return CatalogBook.Create(Mock, {
        id = "wheeler",
        title = "Wheeler, Rawson & Co.",
        sections = {
            { id = "food", label = "Provisions", layout = "grid4", items = items },
            {
                id = "guns",
                label = "Rifles",
                image = { "catalog_interior", "header_rifles" },
                pages = {
                    {
                        layout = "single1",
                        item = {
                            id = "rifle",
                            label = "Rifle",
                            price = { cash = 156 },
                            stats = { { label = "Damage", value = 70 } },
                        },
                    },
                },
            },
            {
                id = "misc",
                label = "Sundries",
                layout = "grid4",
                items = { { id = "soap", label = "Soap", price = { cash = 0.25, was = 0.5 } } },
            },
        },
        onOpen = function()
            log[#log + 1] = "open"
        end,
        onClose = function(event)
            log[#log + 1] = "close:" .. event.reason
        end,
        onTurn = function(event)
            log[#log + 1] = "turn:" .. event.page
        end,
        onSelect = function(event)
            log[#log + 1] = "select:" .. tostring(event.item.id) .. ":" .. tostring(event.data)
        end,
    })
end

return CatalogBook
