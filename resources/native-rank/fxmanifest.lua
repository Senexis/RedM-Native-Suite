fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-rank"
description "The game's own rank bar for any resource: the player's rank and XP at the top left of the weapon wheel"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load these files into their own resource:
--   client_script "@native-rank/client/api.lua"
--   server_script "@native-rank/server/api.lua"
files {
    "client/api.lua",
}

-- shared/ runs on both sides, after the library, which each side loads on its
-- own. config.lua holds the client's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "shared/values.lua",
    "client/bar.lua",
    "client/bridge.lua",
    "client/commands.lua",
}

server_scripts {
    "@native-lib/server/init.lua",
    "namespace.lua",
    "shared/values.lua",
    "server/main.lua",
}
