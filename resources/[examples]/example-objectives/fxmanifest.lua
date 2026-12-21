fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-objectives"
description "A tour of native-objectives: a plain objective, steps with their own texts, a step back, and a timed line, using only its public API"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-objectives"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-objectives/client/api.lua",
    "namespace.lua",
    "client/demos.lua",
    "client/test_objectives.lua",
}
