fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-satchel"
description "The game's own satchel UI for any resource: tabs, items, folders and their prompts"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load these files into their own resource:
--   client_script "@native-satchel/client/api.lua"
--   server_script "@native-satchel/server/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the satchel's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/layout.lua",
    "client/store.lua",
    "client/fill.lua",
    "client/view.lua",
    "client/render.lua",
    "client/satchel.lua",
    "client/bridge.lua",
}
