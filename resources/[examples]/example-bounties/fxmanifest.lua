fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-bounties"
description "Red Dead Online's bounty board, played in the example: a board beside Valentine's sheriff office with bounty posters, legendary bounties and the advert, where picking a poster takes the bounty, shown with native-bounties"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-bounties",
    "native-translate",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-bounties/client/api.lua",
    "@native-translate/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/posters.lua",
    "client/main.lua",
}
