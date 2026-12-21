fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-emotes"
description "The game's own emote wheel for any resource: every field of it set by your resource, every press an event"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Consumers load this file into their own resource:
--   client_script "@native-emotes/client/api.lua"
files {
    "client/api.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "client/config.lua",
    "client/categories.lua",
    "client/emotes.lua",
    "client/slots.lua",
    "client/checks.lua",
    "client/wheel.lua",
    "client/bridge.lua",
    "client/commands.lua",
}
