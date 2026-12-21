fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-locker"
description "The game's own weapon locker for any resource: the player's guns and bows, where each one is, and the prompts that equip, store and stow them"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load these files into their own resource:
--   client_script "@native-locker/client/api.lua"
--   server_script "@native-locker/server/api.lua"
files {
    "client/api.lua",
    "locales/*.lua",
}

-- config.lua holds the locker's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/weapons.lua",
    "client/render.lua",
    "client/locker.lua",
    "client/bridge.lua",
    "client/commands.lua",
}

server_scripts {
    "@native-lib/server/init.lua",
    "namespace.lua",
    "server/main.lua",
}
