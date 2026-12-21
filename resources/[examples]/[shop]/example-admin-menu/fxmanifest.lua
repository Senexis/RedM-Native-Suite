fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-admin-menu"
description "Admin menu example for native-shop: players, moderation, reports, world, server and developer tools"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-shop",
}

files {
    "locales/*.lua",
}

shared_scripts {
    "namespace.lua",
    "config.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-shop/client/api.lua",
    "client/common.lua",
    "client/data.lua",
    "client/actions.lua",
    "client/toggles.lua",
    "client/tools.lua",
    "client/world.lua",
    "client/spectate.lua",
    "client/models.lua",
    "client/menus/picker.lua",
    "client/menus/self.lua",
    "client/menus/teleport.lua",
    "client/menus/vehicle.lua",
    "client/menus/world.lua",
    "client/menus/developer.lua",
    "client/menus/players.lua",
    "client/menus/moderation.lua",
    "client/menus/reports.lua",
    "client/menus/server.lua",
    "client/menus/spectate.lua",
    "client/menus/main.lua",
}

server_scripts {
    "@native-shop/server/api.lua",
    "server/common.lua",
    "server/players.lua",
    "server/moderation.lua",
    "server/reports.lua",
    "server/world.lua",
}
