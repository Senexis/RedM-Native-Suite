fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-rank"
description "A tour of native-rank: ranks set from the client and the server, XP that fills the bar, the top rank and a header of its own, using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-rank"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-rank/client/api.lua",
    "namespace.lua",
    "client/demos.lua",
}

server_scripts {
    "@native-rank/server/api.lua",
    "namespace.lua",
    "server/main.lua",
}
