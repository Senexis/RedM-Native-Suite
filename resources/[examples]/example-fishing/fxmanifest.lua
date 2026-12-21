fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-fishing"
description "Red Dead Online's fish info card, filled in the example: the catch's weight and name over the fish's description, shown with native-fishing until the fish is kept or thrown back"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-fishing",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-fishing/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/fish.lua",
    "client/main.lua",
}
