fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-lobby"
description "A tour of native-lobby: a team shootout's lobby with sample players who ready up, teams to join, game options, outfits and a start countdown, using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lobby"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-lobby/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/main.lua",
}
