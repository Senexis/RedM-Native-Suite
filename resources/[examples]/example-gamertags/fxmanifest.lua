fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-gamertags"
description "Gamer tags over nearby peds and the player through NativeLib.GamerTag, with the talking icon, and a command that cycles the levels, icons and colours"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "client/tags.lua",
}
