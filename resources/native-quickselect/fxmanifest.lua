fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-quickselect"
description "The game's own quick select wheels for any resource: weapon, item, horse and fishing wheel events, items in the item wheel, the horse panel and the fishing tackle"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load this file into their own resource:
--   client_script "@native-quickselect/client/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the wheels' settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/items.lua",
    "client/panels.lua",
    "client/wheel.lua",
    "client/bridge.lua",
}
