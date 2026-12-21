fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-missioninfo"
description "The game's mission info screen for any resource: a mission's name, picture, description and player count at the left of the screen, with a setter for each of its properties and the lobby's timers, team count and ready prompt"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load this file into their own resource:
--   client_script "@native-missioninfo/client/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the client's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/screen.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
