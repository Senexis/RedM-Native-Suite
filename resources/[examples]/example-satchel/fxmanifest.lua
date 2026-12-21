fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-satchel"
description "Satchel example for native-satchel: a player inventory with every kind of item, a horse, a stash and a shop's sell screen"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-satchel"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-satchel/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/main.lua",
}
