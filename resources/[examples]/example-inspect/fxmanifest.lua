fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-inspect"
description "Red Dead Online's weapon inspect card, filled in the example: the held weapon's name, stats, wear, condition and cleaning tip, shown with native-inspect"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-inspect",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-inspect/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/weapon.lua",
    "client/main.lua",
}
