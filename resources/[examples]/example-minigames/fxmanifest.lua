fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-minigames"
description "Red Dead Online's table games, played in the example: poker against bots with blinds, bets, side pots, turns and the showdown, and dominoes and five finger fillet tables and the fillet prop's key icons, shown with native-minigames"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-minigames",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-minigames/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/cards.lua",
    "client/poker.lua",
    "client/dominoes.lua",
    "client/fillet.lua",
    "client/filletprop.lua",
    "client/main.lua",
}
