fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-shelf"
description "The Valentine general store's shelves, stocked and priced with native-shelf: Buy, Steal and Examine prompts on its goods, the examine card's price footer and ammo line, and what the player takes printed"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-shelf",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-shelf/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/main.lua",
}
