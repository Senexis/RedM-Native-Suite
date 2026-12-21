fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-camera"
description "Red Dead Online's camera display, filled in the example: the camera roll's photos over its room and the photo mode's filter and intensity, shown with native-camera"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependencies {
    "native-lib",
    "native-camera",
}

files {
    "locales/*.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "@native-camera/client/api.lua",
    "namespace.lua",
    "config.lua",
    "client/main.lua",
}
