fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-crafting"
description "The game's own crafting menu for any resource: recipes, ingredients, effects and crafts the resource decides"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Other resources load these files into their own resource:
--   client_script "@native-crafting/client/api.lua"
--   server_script "@native-crafting/server/api.lua"
files {
    "client/api.lua",
}

-- config.lua holds the menu's settings, the library's among them
client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "config.lua",
    "client/recipes.lua",
    "client/render.lua",
    "client/prompts.lua",
    "client/crafting.lua",
    "client/bridge.lua",
}
