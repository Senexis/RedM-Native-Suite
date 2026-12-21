fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-death"
description "Red Dead Online's death screen, played in the example: who killed the player and how, the kill cam, the kill and death tally, Parley, Press Charges and Feud, and the Respawn prompt that brings the player back nearby or at the camp, shown with native-death"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-death",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-death/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/causes.lua",
    "client/death.lua",
    "client/main.lua",
}
