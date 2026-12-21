fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-tithing"
description "The game's own tithing panel for any resource: a line of text or the camp's supply levels, the camp's funds and the player's cash"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Consumers load this file into their own resource:
--   client_script "@native-tithing/client/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the resource's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/panel.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
