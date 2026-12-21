fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-inspect"
description "The game's weapon inspect card, the weapon's name, its stat bars with their wear, its condition and a tip, with a setter for each of their properties"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load this file into their own resource:
--   client_script "@native-inspect/client/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the client's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/card.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
