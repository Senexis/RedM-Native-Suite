fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-quickselect"
description "Quick select example for native-quickselect: food and horse treats in the item wheel, a named horse, the fishing tackle, a block, and every wheel event"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-quickselect"

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-quickselect/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/main.lua",
    "client/test_quickselect.lua",
}
