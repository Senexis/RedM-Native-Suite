fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-huntmap"
description "A treasure hunt and Red Dead Online's legendary animal map on the game's hand-drawn map, shown with native-huntmap: the example picks the marked areas and what each one shows"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-huntmap",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-huntmap/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/hunts.lua",
    "client/main.lua",
}
