fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-location"
description "Red Dead Online's location bar, run in the example: the place name the game picks from its regions, landmarks, water and districts, the time and temperature or a law warning under it, and when it shows, shown with native-location's bar"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-location",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-location/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/regions.lua",
    "client/places.lua",
    "client/volumes.lua",
    "client/location.lua",
    "client/main.lua",
}
