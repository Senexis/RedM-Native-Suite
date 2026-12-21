fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-playermenu"
description "The game's Red Dead Online player menu for any resource: the root page, camp, stables, online options, jobs, Quick Join, emotes, walk styles and gun spinning pages, with a setter for each property and an event for each row the player picks or stepper they turn"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load this file into their own resource:
--   client_script "@native-playermenu/client/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the client's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/pages.lua",
    "client/menu.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
