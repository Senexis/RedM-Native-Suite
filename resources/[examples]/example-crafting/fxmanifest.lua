fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-crafting"
description "Crafting example for native-crafting: a campfire with every kind of recipe and crafts that take a moment"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-crafting"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-crafting/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/main.lua",
}
