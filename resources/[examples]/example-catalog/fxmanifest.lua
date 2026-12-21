fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-catalog"
description "A tour of native-catalog: the game's catalog book with every page layout, in the hand, on a counter and in a shopkeeper's hands"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-shop",
    "native-catalog",
}

client_scripts {
    "@native-shop/client/api.lua",
    "@native-catalog/client/api.lua",
    "namespace.lua",
    "client/main.lua",
}
