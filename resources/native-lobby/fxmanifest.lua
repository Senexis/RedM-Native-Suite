fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-lobby"
description "The game's own pre-match lobby menu for any resource: the title and timers, teams and players, game details and options, outfits, the stable, loadout, purchases, mission vote and invites pages, and the ready up and leave prompts, with a setter for each property"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load these files into their own resource:
--   client_script "@native-lobby/client/api.lua"
files {
    "client/api.lua",
    "locales/*.lua",
}

-- config.lua holds the lobby's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/elements.lua",
    "client/render.lua",
    "client/lobby.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
