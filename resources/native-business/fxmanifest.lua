fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-business"
description "The game's own Red Dead Online business HUDs and the trader's menu for any resource: the trader's materials and goods, the camp stew pot, the moonshiner's mash, flavor and bottles, and the butcher table's menu"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Consumers load this file into their own resource:
--   client_script "@native-business/client/api.lua"
files {
    "client/api.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "client/config.lua",
    "client/enums/stew_qualities.lua",
    "client/enums/flavors.lua",
    "client/businesses.lua",
    "client/state.lua",
    "client/render.lua",
    "client/trader_menu.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
