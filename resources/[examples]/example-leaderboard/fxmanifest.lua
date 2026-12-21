fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-leaderboard"
description "A tour of native-leaderboard: free-for-all and team standings, a live match with the mini leaderboard and the hold key, and the results screen, using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-leaderboard"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-leaderboard/client/api.lua",
    "namespace.lua",
    "client/main.lua",
}
