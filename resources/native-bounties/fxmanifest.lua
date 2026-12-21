fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-bounties"
description "The game's own bounty board for any resource: the wanted posters and legendary bounty posters on the board's props, every field set by your resource, and the board's browse prompts as events"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load this file into their own resource:
--   client_script "@native-bounties/client/api.lua"
files {
    "client/api.lua",
    "locales/*.lua",
}

-- config.lua holds the client's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/board.lua",
    "client/browse.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
