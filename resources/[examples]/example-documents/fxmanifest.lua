fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-documents"
description "A tour of native-documents: a journal spread with gang take totals and a newspaper edition with its dynamic articles, laid at the player's feet, and a newspaper flipped and read in native-translate's overlay, using only their public APIs"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-documents",
    "native-translate",
}

client_scripts {
    "@native-documents/client/api.lua",
    "@native-translate/client/api.lua",
    "namespace.lua",
    "client/main.lua",
}
