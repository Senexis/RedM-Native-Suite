fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-documents"
description "The game's documents drawn on their props: the player journal's picture spreads with the gang take totals, a newspaper edition with its dynamic articles, and wanted posters on a poster prop"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Consumers load this file into their own resource:
--   client_script "@native-documents/client/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the resource's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/document.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
