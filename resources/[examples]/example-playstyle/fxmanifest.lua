fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-playstyle"
description "Red Dead Online's playstyles, run in the example: switching with delays, the passive flag, revoking on an attack and the server's state bag, shown with native-playstyle's icon"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-playstyle",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-playstyle/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/playstyle.lua",
    "client/main.lua",
}

server_scripts {
    "namespace.lua",
    "server/main.lua",
}
