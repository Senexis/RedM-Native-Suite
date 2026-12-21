fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-translate"
description "The game's own translation overlay for any resource: a page of text the player reads over the game, as for a catalog item, a journal page, a newspaper or the poker hands"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Consumers load this file into their own resource:
--   client_script "@native-translate/client/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the resource's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/overlay.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
