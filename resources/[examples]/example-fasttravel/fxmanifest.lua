fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-fasttravel"
description "Fast travel example for native-fasttravel: every train station with fares by distance, the region filter, the player's cash, a bounty, a refused route, a move the resource makes itself, and every menu event"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-fasttravel"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-fasttravel/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/main.lua",
}
