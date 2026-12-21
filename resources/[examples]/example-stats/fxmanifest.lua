fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-stats"
description "A tour of native-stats: the stats screen and its pages opened directly, with live card lines, conditions, a temperature row and session stats added by builders, using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-stats"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-stats/client/api.lua",
    "namespace.lua",
    "client/main.lua",
}
