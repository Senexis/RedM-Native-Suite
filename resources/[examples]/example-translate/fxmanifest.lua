fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-translate"
description "A tour of native-translate: a letter, a catalog item, a journal page and a newspaper in the game's translation overlay, using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-translate"

client_scripts {
    "@native-translate/client/api.lua",
    "namespace.lua",
    "client/main.lua",
}
