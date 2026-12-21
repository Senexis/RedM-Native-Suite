fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "example-prompts"
description "Every prompt mode of NativeLib.Prompts, one command per test step: press, holds, mashes, contexts, groups, tabs and cleanup"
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
    "client/prompts.lua",
}
