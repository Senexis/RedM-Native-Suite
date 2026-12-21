fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-playermenu"
description "The game's Red Dead Online player menu, shown with native-playermenu: a sample camp with its flag, size and location, online options with their steppers and Jobs' playlists, printing what the player picks"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-playermenu",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-playermenu/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/main.lua",
}
