fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-hud"
description "A tour of native-hud: every layout with sample parts, short race, match and tug plays, the countdown circle, the capitale counter, the score stack, the bait counter, and the match screens (countdown splash, transition screens, corona title), using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-hud"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-hud/client/api.lua",
    "namespace.lua",
    "client/bait.lua",
    "client/stack.lua",
    "client/demos.lua",
}
