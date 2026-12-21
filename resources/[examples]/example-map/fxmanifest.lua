fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-map"
description "Map example for native-map: blips with a card of every kind, the game's town card, a job card with a prompt, and zone tags"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-map"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-map/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/main.lua",
}
