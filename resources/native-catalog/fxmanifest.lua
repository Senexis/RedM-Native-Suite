fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-catalog"
description "The game's own catalog book for any resource: handheld or on a shop counter, with its pages, prompts and weapon view"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

-- Other resources load this file into their own resource:
--   client_script "@native-catalog/client/api.lua"
files {
    "client/api.lua",
}

dependencies {
    "native-lib",
    "native-translate",
}

-- config.lua holds the catalog's settings, the library's among them. Read shows its text in
-- native-translate's overlay. native-shop is optional: the shop menus catalog items open and
-- customize with need it
client_scripts {
    "@native-lib/client/init.lua",
    "@native-translate/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/util.lua",
    "client/enums/book_anim_events.lua",
    "client/interrupts.lua",
    "client/item_database.lua",
    "client/busy.lua",
    "client/shop.lua",
    "client/layouts.lua",
    "client/pages.lua",
    "client/sheets.lua",
    "client/anims.lua",
    "client/focus.lua",
    "client/input.lua",
    "client/stamp_layouts.lua",
    "client/stamps.lua",
    "client/panel.lua",
    "client/cameras.lua",
    "client/counter.lua",
    "client/book.lua",
    "client/bridge.lua",
}
