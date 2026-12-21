-- Fixtures for the tests of native-shop: the core with its server side on a
-- fresh mock, a consumer resource that calls NativeShop, and readers of what
-- the shop logs and shows

local Fixture = require("support.fixture")

local Shop = {}

-- The consumer resource the tests call NativeShop as
Shop.CONSUMER = "shop"

-- The API file a consumer loads
Shop.API = "resources/native-shop/client/api.lua"

--- Gets the core's shared and client files, in manifest order. Its files block
--- lists files to send, not scripts to load.
---@return string[] files
function Shop.GetCoreFiles()
    local files = {}
    local inFiles = false
    -- The namespace file is listed for both sides: load it once
    local loaded = {}
    for line in io.lines("resources/native-shop/fxmanifest.lua") do
        if line:match("^files%s*{") then
            inFiles = true
        elseif line:match("^}") then
            inFiles = false
        end

        if line:match('"@native%-lib/client/init.lua"') then
            files[#files + 1] = "resources/native-lib/client/init.lua"
        end

        local file = line:match('^%s*"(client/[%w_/]+%.lua)",') or line:match('^%s*"(namespace%.lua)",') or line:match('^%s*"(shared/[%w_/]+%.lua)",')
        if file and not inFiles and not loaded[file] then
            loaded[file] = true
            files[#files + 1] = "resources/native-shop/" .. file
        end
    end

    return files
end

--- Starts native-lib's service, native-shop with its server side and the
--- consumer resource on a fresh mock. It leaves out mocks/lib.lua, whose UI
--- apps would take over the shop_menu app the shop's own mock runs.
---@return table Mock
function Shop.Start()
    for name in pairs(package.loaded) do
        if name == "mocks" or name:find("^mocks%.") then
            package.loaded[name] = nil
        end
    end

    local Mock = require("mocks")
    require("mocks.native_shop").Start(Mock, Shop.GetCoreFiles())
    Mock.start(Shop.CONSUMER, { Shop.API })
    return Mock
end

--- Calls body as the consumer, with its NativeShop.
---@param Mock table The mock.
---@param body function Gets NativeShop.
---@return any ... What body returns.
function Shop.Call(Mock, body)
    return Fixture.CallApi(Mock, Shop.CONSUMER, "NativeShop", body)
end

--- Asks the consumer's NativeShop whether the shop is open.
---@param Mock table The mock.
---@return boolean
function Shop.IsOpen(Mock)
    return Shop.Call(Mock, function(api)
        return api.IsOpen()
    end)
end

--- Closes the shop as the consumer and lets the close run.
---@param Mock table The mock.
function Shop.Close(Mock)
    Shop.Call(Mock, function(api)
        api.Close()
    end)
    Mock.ticks(2)
end

--- Checks whether any log line matches a pattern.
---@param Mock table The mock.
---@param pattern string A Lua pattern.
---@return boolean
function Shop.HasLog(Mock, pattern)
    for _, line in ipairs(Mock.log) do
        if line:find(pattern) then return true end
    end

    return false
end

--- Checks whether a value is the hash of a name, signed or unsigned.
---@param Mock table The mock.
---@param value integer?
---@param name string
---@return boolean
function Shop.IsHash(Mock, value, name)
    return value ~= nil and Mock.u32(value) == Mock.u32(Mock.joaat(name))
end

--- Gets the labels of the rows from the first on, joined by commas.
---@param Mock table The mock.
---@param count integer The rows to read.
---@return string labels
function Shop.GetRowLabels(Mock, count)
    local labels = {}
    for index = 0, count - 1 do
        labels[#labels + 1] = tostring(Mock.player.rowLabel(index))
    end

    return table.concat(labels, ",")
end

--- Runs frames, 6 when no count is given: enough for most changes to reach
--- the screen.
---@param Mock table The mock.
---@param count integer?
function Shop.Settle(Mock, count)
    Mock.ticks(count or 6)
end

--- Creates the general store as the consumer: "store", with a priced row, a
--- row that opens "store_tools" and a row that closes, and "store_tools" with
--- an options row and a plain row.
---@param Mock table The mock.
---@param log table Gets select = { item, data, index } and change = { value,
--- previous, option } from the rows' handlers.
---@return table store The "store" menu.
function Shop.CreateStore(Mock, log)
    return Shop.Call(Mock, function(api)
        local store = api.CreateMenu({
            id = "store",
            title = "General Store",
            subtitle = "Valentine",
            scene = "description",
            items = {
                {
                    id = "beans",
                    label = "Canned Beans",
                    description = "Restores a little health.",
                    price = { cash = 0.75 },
                    data = { sku = 12 },
                    onSelect = function(event)
                        log.select = {
                            item = event.item.id,
                            data = event.data and event.data.sku,
                            index = event.index,
                        }
                        event.item:Update({
                            label = "Canned Beans (bought)",
                            price = { text = "Owned" },
                        })
                    end,
                },
                { id = "tools", label = "Tools", opens = "store_tools" },
                { id = "leave", label = "Leave", onSelect = api.Close },
            },
        })
        api.CreateMenu({
            id = "store_tools",
            title = "Tools",
            scene = "menu",
            items = {
                {
                    id = "size",
                    label = "Size",
                    options = { "Small", "Medium", "Large" },
                    value = 2,
                    onChange = function(event)
                        log.change = {
                            value = event.value,
                            previous = event.previous,
                            option = event.option,
                        }
                    end,
                },
                { id = "plain", label = "Plain" },
            },
        })
        return store
    end)
end

-- The server file consumers load
Shop.SERVER_API = "resources/native-shop/server/api.lua"

-- The field the focused row's tooltip shows in
Shop.TOOLTIP = "GenericShop.Scene.ItemTooltip"

-- The field the focused row's description shows in
Shop.DESCRIPTION = "GenericShop.Scene.ItemDescription.Text"

-- The sound an error plays
Shop.ERROR_SOUND = "NAV_ERROR@HUD_SHOP_SOUNDSET"

--- Starts another consumer resource that loads the client API, plus a script
--- when given.
---@param Mock table The mock.
---@param name string The resource's name.
---@param source string? The script's source.
---@return table env The resource's globals.
function Shop.StartConsumer(Mock, name, source)
    if not source then return Mock.start(name, { Shop.API }) end

    local path = os.tmpname()
    local file = assert(io.open(path, "w"))
    file:write(source)
    file:close()
    local env = Mock.start(name, { Shop.API, path })
    os.remove(path)
    return env
end

--- Starts a consumer's server side, which loads the server API only.
---@param Mock table The mock.
---@param name string The resource's name.
---@return table env The server side's globals.
function Shop.StartServerSide(Mock, name)
    return Mock.startServer(name, { Shop.SERVER_API })
end

--- Calls body as another consumer, with its NativeShop.
---@param Mock table The mock.
---@param resource string The consumer.
---@param body function Gets NativeShop.
---@return any ... What body returns.
function Shop.CallAs(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeShop", body)
end

--- Gets the focused row's tooltip.
---@param Mock table The mock.
---@return string?
function Shop.ReadTooltip(Mock)
    return Mock.get(Shop.TOOLTIP)
end

--- Gets the label a prompt shows, or nil when it is hidden.
---@param Mock table The mock.
---@param name string The prompt, such as "select".
---@return string?
function Shop.GetPromptLabel(Mock, name)
    local prompt = Mock.player.prompt(name)
    return prompt and prompt.label
end

--- Checks whether a prompt shows enabled, or gets nil when it is hidden.
---@param Mock table The mock.
---@param name string The prompt, such as "select".
---@return boolean?
function Shop.IsPromptEnabled(Mock, name)
    local prompt = Mock.player.prompt(name)
    return prompt and prompt.enabled
end

--- Gets the text a row's stepper shows.
---@param Mock table The mock.
---@param index integer The row's 0-based index.
---@return string?
function Shop.GetStepperText(Mock, index)
    return Mock.text(Mock.player.row(index).uiItemStepperText)
end

--- Gets the last sound played, as "name@set".
---@param Mock table The mock.
---@return string?
function Shop.GetLastSound(Mock)
    return Mock.sounds[#Mock.sounds]
end

--- Replaces the on-screen keyboard with one the player types into: it shows
--- for some frames, then gives what keyboard.typed holds.
---@param Mock table The mock.
---@param frames integer? The frames it shows for; 3 when nil.
---@return table keyboard { typed, shown }, shown being the arguments the
--- last DisplayOnscreenKeyboard got.
function Shop.InstallKeyboard(Mock, frames)
    local globals = Mock.globals
    local keyboard = { typed = "", shown = {} }
    -- Frames left to type; nil while no keyboard is up
    local typing = nil
    globals.DisplayOnscreenKeyboard = function(...)
        keyboard.shown = { ... }
        typing = frames or 3
    end
    globals.UpdateOnscreenKeyboard = function()
        if not typing then return 3 end
        if typing == 0 then return 1 end

        typing = typing - 1
        return 0
    end
    globals.GetOnscreenKeyboardResult = function()
        typing = nil
        return keyboard.typed
    end
    globals.CancelOnscreenKeyboard = function()
        typing = nil
    end
    globals.NextOnscreenKeyboardResultWillDisplayUsingTheseFonts = function() end
    return keyboard
end

--- Types a text into the keyboard a prompt opens, then runs frames for the
--- shop to take it.
---@param Mock table The mock.
---@param keyboard table From Shop.InstallKeyboard.
---@param text string
---@param prompt string? The prompt; "select" when nil.
---@param frames integer? 10 when nil.
function Shop.Type(Mock, keyboard, text, prompt, frames)
    keyboard.typed = text
    Mock.player.press(prompt or "select")
    Mock.ticks(frames or 10)
end

--- Gets the core's client globals, for its Config and its Nav.
---@param Mock table The mock.
---@return table env
function Shop.GetCore(Mock)
    return Mock.resources["native-shop"].env
end

--- Counts the prompts of the shop's own prompt set that show, the extra
--- prompts menus and rows add.
---@param Mock table The mock.
---@return integer count
function Shop.CountExtraPrompts(Mock)
    local count = 0
    for _, prompt in ipairs(Mock.prompts) do
        if not prompt.deleted and prompt.mode then
            count = count + 1
        end
    end

    return count
end

--- Gets the logged warnings and debug warnings.
---@param Mock table The mock.
---@return string[]
function Shop.GetWarnings(Mock)
    local lines = {}
    for _, line in ipairs(Mock.log) do
        if line:find("Warning") or line:find("Debug:") then
            lines[#lines + 1] = line
        end
    end

    return lines
end

return Shop
