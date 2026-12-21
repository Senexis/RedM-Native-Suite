fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-hub"
description "A tour of native-hub: a rewards tile with a rank, sample coupons with locks, stars, timers and footers, and coupons used from their hold prompt, using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-hub"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-hub/client/api.lua",
    "namespace.lua",
    "client/demos.lua",
}
