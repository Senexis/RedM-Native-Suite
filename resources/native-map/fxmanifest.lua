fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-map"
description "The game's own pause map for any resource: blip cards, zone tags, the footer, and opening the map on a point"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load this file into their own resource:
--   client_script "@native-map/client/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the map's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/card_types.lua",
    "client/zones.lua",
    "client/store.lua",
    "client/render.lua",
    "client/map.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
