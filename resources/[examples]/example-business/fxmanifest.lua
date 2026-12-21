fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-business"
description "A tour of native-business: the trader, stew pot and moonshine boards with sample stock, short plays that run a business, and the trader's menu over a small running business, using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-business"

client_scripts {
    "@native-business/client/api.lua",
    "namespace.lua",
    "client/demos.lua",
    "client/trader.lua",
}
