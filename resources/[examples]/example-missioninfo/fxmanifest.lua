fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-missioninfo"
description "A mission briefing on the game's mission info screen, shown with native-missioninfo: a story mission's name, picture, description and player count, and a lobby with a start timer, a team count and a Ready Up prompt"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-missioninfo",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-missioninfo/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/briefing.lua",
    "client/main.lua",
}
