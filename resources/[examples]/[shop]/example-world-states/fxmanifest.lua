fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-world-states"
description "World states example for native-shop, after the game's online world state script"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-shop"

files {
    "locales/*.lua",
}

shared_scripts {
    "namespace.lua",
    "config.lua",
    "shared/entity_sets.lua",
    "shared/world_states.lua",
    "shared/states.lua",
}

client_scripts {
    "@native-shop/client/api.lua",
    "client/effects.lua",
    "client/map_elements.lua",
    "client/inspector.lua",
    "client/places.lua",
    "client/pieces.lua",
    "client/teleport.lua",
    "client/main.lua",
}

server_scripts {
    "@native-shop/server/api.lua",
    "server/main.lua",
}
