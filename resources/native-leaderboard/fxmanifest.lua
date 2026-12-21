fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-leaderboard"
description "The game's own match leaderboard for any resource: standings, the results screen and the HUD's mini leaderboard"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Consumers load this file into their own resource:
--   client_script "@native-leaderboard/client/api.lua"
files {
    "client/api.lua",
    "locales/*.lua",
}

-- config.lua holds the leaderboard's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/state.lua",
    "client/render.lua",
    "client/screen.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
