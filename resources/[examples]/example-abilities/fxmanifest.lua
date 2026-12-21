fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-abilities"
description "Abilities example for native-abilities: buying, upgrading, ranks and XP decided on the server, saved in its KVP"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-abilities"

files {
    "locales/*.lua",
}

shared_scripts {
    "namespace.lua",
    "config.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-abilities/client/api.lua",
    "client/main.lua",
}

server_scripts {
    "@native-lib/server/init.lua",
    "@native-abilities/server/api.lua",
    "server/main.lua",
}
