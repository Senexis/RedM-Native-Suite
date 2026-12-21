-- The API reference pages of native-lib: which modules of its files go on each
-- page, and how a call is written there. tools/gen_api_docs.lua reads this

--- Gets a module table of one of the library's files, called as NativeLib.<name>.
---@param name string The module's table, such as App.
---@param source string The file that defines it.
---@param heading string? Its heading on the page; the module's name when left out.
---@return table
local function module(name, source, heading)
    return {
        name = name,
        call = "NativeLib." .. name .. ".",
        separator = ".",
        heading = heading or ("NativeLib." .. name),
        source = "resources/native-lib/" .. source,
    }
end

--- Gets a table of the UI natives layer, called as NativeLib.Natives.<name>.
---@param name string The table, such as UiApps.
---@param file string Its file in client/natives/, without .lua.
---@return table
local function native(name, file)
    return {
        name = name,
        call = "NativeLib.Natives." .. name .. ".",
        separator = ".",
        heading = "NativeLib.Natives." .. name,
        source = "resources/native-lib/client/natives/" .. file .. ".lua",
    }
end

return {
    -- The resource's folder in docs/site/
    path = "lib",
    pages = {
        {
            file = "native-lib.md",
            title = "NativeLib",
            intro = {
                "The global `NativeLib` table that `@native-lib/client/init.lua` and `@native-lib/server/init.lua`",
                "define in your resource, and the modules every side has. See [Building on the Library](/lib/building/overview).",
            },
            tables = {
                {
                    name = "NativeLib",
                    call = "NativeLib.",
                    separator = ".",
                    heading = "NativeLib",
                    source = "resources/native-lib/shared/lib.lua",
                },
                module("Util", "shared/util.lua"),
                module("Enum", "shared/enum.lua"),
                {
                    name = "Registry",
                    call = "enum:",
                    separator = ":",
                    heading = "Enums",
                    source = "resources/native-lib/shared/enum.lua",
                },
                module("DataView", "shared/dataview.lua"),
                module("Records", "shared/records.lua"),
            },
        },
        {
            file = "texts.md",
            title = "Texts & Formats",
            intro = {
                "Game texts, each resource's own translations, and numbers in the player's language and units.",
                "See [Texts & Translations](/lib/building/texts).",
            },
            tables = {
                module("Text", "shared/text.lua"),
                module("Keys", "shared/keys.lua"),
                module("Translations", "shared/translations.lua"),
                module("Format", "client/format.lua"),
            },
        },
        {
            file = "ui.md",
            title = "UI Apps & Databinding",
            intro = {
                "The game's UI apps, flow blocks and state machines, the databinding tree the UI files read,",
                "UI event channels, prompts, the feed and the helpers of a piece of UI a worker thread puts on screen. Client only.",
            },
            tables = {
                module("App", "client/app.lua"),
                module("AppSession", "client/app_session.lua"),
                {
                    name = "Session",
                    call = "session:",
                    separator = ":",
                    heading = "App Sessions",
                    source = "resources/native-lib/client/app_session.lua",
                },
                module("Holds", "client/holds.lua"),
                module("Flow", "client/flow.lua"),
                module("Bind", "client/bind.lua"),
                {
                    name = "Writer",
                    call = "writer:",
                    separator = ":",
                    heading = "Writers",
                    source = "resources/native-lib/client/bind.lua",
                },
                module("UiEvents", "client/ui_events.lua"),
                module("Prompts", "client/prompts.lua"),
                module("Feed", "client/feed.lua"),
                module("GamerTag", "client/gamer_tag.lua"),
                module("Screens", "client/screens.lua"),
                module("LargeImage", "client/large_image.lua"),
                {
                    name = "Image",
                    call = "image:",
                    separator = ":",
                    heading = "Large Pictures",
                    source = "resources/native-lib/client/large_image.lua",
                },
            },
        },
        {
            file = "natives.md",
            title = "UI Natives",
            intro = {
                "The game's UI natives, one function per native: UI apps, UI events, flow blocks and state machines,",
                "the feeds, the pause menu's log, databinding and the MP gamer tags. Every suite resource calls these natives through",
                "this layer. Each entry names the native it calls. Client only. See [UI Natives](/lib/building/natives).",
            },
            tables = {
                native("UiApps", "ui_apps"),
                native("UiEvents", "ui_events"),
                native("UiStateMachine", "ui_state_machine"),
                native("UiFeed", "ui_feed"),
                native("UiStickyFeed", "ui_sticky_feed"),
                native("UiLog", "ui_log"),
                native("UiPrompt", "ui_prompt"),
                native("GamerTag", "gamer_tag"),
                native("Databinding", "databinding"),
            },
        },
        {
            file = "game.md",
            title = "Game Data",
            intro = {
                "The game's item database, the player's game inventory and the game's event queue. Client only.",
            },
            tables = {
                module("ItemDatabase", "client/item_database.lua"),
                module("Inventory", "client/inventory.lua"),
                module("GameEvents", "client/game_events.lua"),
            },
        },
        {
            file = "resources.md",
            title = "Interrupts, Settings & Consumers",
            intro = {
                "What a suite resource shares with the others on the client: the interrupts, the player's",
                "settings, the shared watch loop, server calls, the resources that use its API and the keys they set.",
            },
            tables = {
                module("Interrupts", "client/interrupts.lua"),
                module("Settings", "client/settings.lua"),
                module("Watches", "client/watches.lua"),
                module("Server", "client/server.lua", "NativeLib.Server (Client)"),
                module("Consumers", "client/consumers.lua"),
                module("OwnedKeys", "shared/owned_keys.lua"),
                {
                    name = "Instance",
                    call = "keys:",
                    separator = ":",
                    heading = "Owned Key Sets",
                    source = "resources/native-lib/shared/owned_keys.lua",
                },
                module("ApiHelpers", "shared/api_helpers.lua"),
            },
        },
        {
            file = "server.md",
            title = "NativeLib (Server)",
            intro = {
                "The server side's own module: the callbacks that `NativeLib.Server.Request` on a client calls.",
                "See [Server Calls](/lib/building/server-calls).",
            },
            tables = {
                module("Server", "server/server.lua"),
            },
        },
    },
}
