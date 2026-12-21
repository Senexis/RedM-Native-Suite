fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-objectives"
description "The game's own objective line for any resource: the text at the bottom of the screen and the step dots above it"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Consumers load this file into their own resource:
--   client_script "@native-objectives/client/api.lua"
files {
    "client/api.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "client/config.lua",
    "client/render.lua",
    "client/state.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
