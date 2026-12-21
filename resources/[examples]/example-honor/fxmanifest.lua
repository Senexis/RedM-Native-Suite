fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-honor"
description "A tour of native-honor: levels, held and timed shows, a walk along the bar and honor points from the server, using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-honor"

client_scripts {
    "@native-lib/client/init.lua",
    "@native-honor/client/api.lua",
    "namespace.lua",
    "client/demos.lua",
}

server_scripts {
    "@native-honor/server/api.lua",
    "namespace.lua",
    "server/points.lua",
}
