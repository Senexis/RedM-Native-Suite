fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "base-demos"
description "The base of the demos and examples: a tour of every native-shop feature, using only its public API, and the menu that opens every example"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-shop"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-shop/client/api.lua",
    "namespace.lua",
    "client/common.lua",
    "client/sample.lua",
    "client/scenes.lua",
    "client/panels.lua",
    "client/styles.lua",
    "client/tabs.lua",
    "client/prompts.lua",
    "client/values.lua",
    "client/keyboard.lua",
    "client/checks.lua",
    "client/marks.lua",
    "client/texts.lua",
    "client/navigation.lua",
    "client/steps.lua",
    "client/events.lua",
    "client/cards.lua",
    "client/goods.lua",
    "client/auto_search.lua",
    "client/bound.lua",
    "client/live.lua",
    "client/runtime.lua",
    "client/list_states.lua",
    "client/kept_rows.lua",
    "client/presets.lua",
    "client/items.lua",
    "client/examples.lua",
    "client/settings.lua",
    "client/about.lua",
    "client/main.lua",
}

server_scripts {
    "@native-shop/server/api.lua",
    "namespace.lua",
    "server/server_actions.lua",
    "server/server_menus.lua",
}
