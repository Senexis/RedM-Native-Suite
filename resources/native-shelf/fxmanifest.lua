fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-shelf"
description "The game's store shelves: the prompts on a shelf item (its price, Buy, Steal and Examine) and the examine card's ammo line and price footer, every key set by your resources"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load this file into their own resource:
--   client_script "@native-shelf/client/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the client's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/items.lua",
    "client/shelf.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
