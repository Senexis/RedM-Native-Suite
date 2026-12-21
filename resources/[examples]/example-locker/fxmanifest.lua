fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-locker"
description "A tour of native-locker: a sample locker opened by the client and one the server decides, using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-locker"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-locker/client/api.lua",
    "namespace.lua",
    "client/demos.lua",
}

server_scripts {
    "@native-locker/server/api.lua",
    "namespace.lua",
    "server/main.lua",
}
