fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-abilities"
description "The game's own ability card UI: a loadout, a card browser and upgrades, every card and slot set by your resources"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load these files into their own resource:
--   client_script "@native-abilities/client/api.lua"
--   server_script "@native-abilities/server/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the client's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/cards.lua",
    "client/state.lua",
    "client/render.lua",
    "client/events.lua",
    "client/app.lua",
    "client/bridge.lua",
}
