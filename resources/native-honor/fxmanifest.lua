fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-honor"
description "The game's own honor bar for any resource: the icon that moves from bad to good honor"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load these files into their own resource:
--   client_script "@native-honor/client/api.lua"
--   server_script "@native-honor/server/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the bar's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/honor.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
