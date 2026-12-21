fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-shop"
description "The game's own shop UI for any resource: menus, items, details and prompts, all live"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

-- Consumers load these files into their own resource:
--   client_script "@native-shop/client/api.lua"
--   server_script "@native-shop/server/api.lua"
files {
    "stream/*.ytd",
    "client/api.lua",
    "locales/*.lua",
}

dependency "native-lib"

-- Order matters: a file can only alias modules (`local State <const> = NativeShop.State`) that are
-- loaded above it
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "client/config.lua",
    "client/util.lua",
    "client/enums/item_groups.lua",
    "client/enums/item_tags.lua",
    "client/enums/menu_types.lua",
    "client/enums/menu_view_flags.lua",
    "client/enums/page_flags.lua",
    "client/enums/shop_types.lua",
    "client/enums/ui_event_flags.lua",
    "client/enums/ui_events.lua",
    "client/player_settings.lua",
    "client/menu/swatches.lua",
    "client/menu/values.lua",
    "client/menu/fields/types.lua",
    "client/menu/fields/styles.lua",
    "client/menu/fields/details.lua",
    "client/menu/fields/prompts.lua",
    "client/menu/fields/keys.lua",
    "client/menu/scenes.lua",
    "client/item_database.lua",
    "client/hash_names.lua",
    "client/names/*.lua",
    "client/shop_layout.lua",
    "client/menu/texts.lua",
    "client/menu/state.lua",
    "client/menu/choices.lua",
    "client/menu/search.lua",
    "client/menu/filter.lua",
    "client/menu/sort.lua",
    "client/menu/list_states.lua",
    "client/menu/list.lua",
    "client/menu/events.lua",
    "client/menu/nav.lua",
    "client/menu/input.lua",
    "client/menu/results.lua",
    "client/menu/cooldowns.lua",
    "client/menu/spinner.lua",
    "client/menu/builds.lua",
    "client/menu/picks.lua",
    "client/menu/guards.lua",
    "client/menu/render.lua",
    "client/menu/toast.lua",
    "client/menu/launcher.lua",
    "client/card.lua",
    "client/keyboard.lua",
    "client/busy.lua",
    "client/interrupts.lua",
    "client/permissions.lua",
    "client/bridge.lua",
    "client/hooks.lua",
    -- The core uses its own API for the menus a resource's server sends, and its settings menu
    "client/api.lua",
    "client/server_menus.lua",
    "client/settings_menu.lua",
}

server_scripts {
    "@native-lib/server/init.lua",
    "namespace.lua",
    "server/translations.lua",
    "server/api.lua",
    "server/permissions.lua",
}
