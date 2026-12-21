fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-train-station"
description "Train station example for native-shop"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-shop"

files {
    "locales/*.lua",
}

client_scripts {
    "namespace.lua",
    "client/config.lua",
    "@native-shop/client/api.lua",
    "client/main.lua",
}
