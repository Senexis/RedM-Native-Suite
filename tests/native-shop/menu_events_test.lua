-- Integration tests for native-shop's event handlers and inline menus, run
-- against the mock: open, close, enter and prompt events, removing a handler,
-- and a row's inline menu with its parent as its path

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestMenuEvents = {}

function TestMenuEvents:setUp()
    self.mock = Shop.Start()
    self.log = {}
    self.menu = Shop.Call(self.mock, function(api)
        self.unsubscribers = {
            api.AddEventHandler("open", function(event)
                self.log.open = event.menu.id
            end),
            api.AddEventHandler("close", function(event)
                self.log.close = event.reason
            end),
            api.AddEventHandler("enter", function(event)
                self.log.enter = event.menu.id
            end),
            api.AddEventHandler("prompt", function(event)
                self.log.prompt = event.prompt
            end),
        }
        local menu = api.CreateMenu({
            id = "parent",
            title = "Parent",
            items = {
                {
                    id = "kid",
                    label = "Child",
                    menu = { title = "Inline", items = { { label = "Deep" } } },
                },
            },
        })
        menu:Open()
        return menu
    end)
    Shop.Settle(self.mock)
end

function TestMenuEvents:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Selects the inline menu's row as the player.
function TestMenuEvents:EnterInline()
    self.mock.player.press("select")
    Shop.Settle(self.mock, 8)
end

function TestMenuEvents:test_open_event_names_the_menu()
    lu.assertEquals(self.log.open, "parent")
end

function TestMenuEvents:test_row_with_an_inline_menu_opens_it()
    self:EnterInline()

    lu.assertEquals(self.mock.player.title(), "Inline")
end

function TestMenuEvents:test_enter_event_names_the_inline_menu_by_its_path()
    self:EnterInline()

    lu.assertEquals(self.log.enter, "parent.kid")
end

function TestMenuEvents:test_prompt_event_names_the_prompt()
    self:EnterInline()

    lu.assertEquals(self.log.prompt, "select")
end

function TestMenuEvents:test_close_event_gives_the_reason()
    Shop.Close(self.mock)

    lu.assertEquals(self.log.close, "script")
end

function TestMenuEvents:test_inline_menu_opened_by_id_has_its_parent_as_path()
    Shop.Close(self.mock)

    Shop.Call(self.mock, function(api)
        api.Open("parent.kid")
    end)
    Shop.Settle(self.mock)

    lu.assertEquals(self.mock.player.prompt("back").label, "Back")
end

function TestMenuEvents:test_removed_handlers_get_no_events()
    Shop.Call(self.mock, function()
        for _, unsubscribe in ipairs(self.unsubscribers) do
            unsubscribe()
        end
    end)
    self.log.close = nil

    Shop.Close(self.mock)

    lu.assertNil(self.log.close)
end

os.exit(lu.LuaUnit.run())
