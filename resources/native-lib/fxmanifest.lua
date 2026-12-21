fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-lib"
description "The shared library of the native suite: the game's UI plumbing, texts, formats and server calls for every suite resource"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

-- Consumers load the library into their own resource:
--   dependency "native-lib"
--   client_script "@native-lib/client/init.lua"
--   server_script "@native-lib/server/init.lua"
-- The modules are not listed as scripts: client/init.lua and server/init.lua load them through
-- shared/loader.lua, in the order shared/files.lua gives
files {
    "client/*.lua",
    "client/natives/*.lua",
    "shared/*.lua",
    "shared/enums/*.lua",
    "locales/*.lua",
}

-- The service runs once per player for the whole suite and keeps the picks (language, units,
-- settings) that every resource's copy of the library reads
client_scripts {
    "service/client.lua",
}
