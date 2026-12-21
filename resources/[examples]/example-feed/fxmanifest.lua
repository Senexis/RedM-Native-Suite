fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-feed"
description "A tour of the game's feeds through NativeLib.Feed: shards, game updates, mission names, reticle messages, transactions, every toast kind, rank-up toasts and sticky alerts"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "client/demos.lua",
    "client/test_feed.lua",
}
