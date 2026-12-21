fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-camera"
description "The game's camera display, the camera roll line and the four photo mode lines the HUD shows while the player holds a camera, with a setter for each of their properties"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load this file into their own resource:
--   client_script "@native-camera/client/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the client's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/display.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
