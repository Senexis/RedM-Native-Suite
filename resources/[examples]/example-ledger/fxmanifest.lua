fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-ledger"
description "A camp's ledger as the story camps keep theirs, shown with native-ledger: the camp's contributions, its upgrades with their prices and restocks, and buying them from the camp's funds"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-ledger",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-ledger/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/camp.lua",
    "client/main.lua",
}
