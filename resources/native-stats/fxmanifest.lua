fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-stats"
description "The game's own player stats screen for any resource: the player and horse pages with their cards, rows and info boxes, filled from the game and from other resources; plus the pause menu's flags, the story Total Completion page and the benchmark overlay"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load these files into their own resource:
--   client_script "@native-stats/client/api.lua"
--   server_script "@native-stats/server/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the resource's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/pages.lua",
    "client/datastore.lua",
    "client/render.lua",
    "client/screen.lua",
    "client/flags.lua",
    "client/completion.lua",
    "client/benchmark.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
