fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-wanted"
description "Red Dead Online's wanted display, played in the example: a witness, a reported crime, the law's investigation and search, the bounty, the cooldown and the bounty hunter warning, shown with native-wanted without making the player wanted"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-wanted",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-wanted/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/steps.lua",
    "client/main.lua",
}
