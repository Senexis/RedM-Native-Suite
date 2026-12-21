fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"

name "native-hud"
description "The game's own multiplayer match HUD for any resource: timer, scores, tug bar, meters, avatars, the 3-2-1 countdown, the countdown circle, the capitale counter, the score stack, the bait counter and the match screens (countdown splash, intros, winner, MVP, loading card, corona title)"
author "Senexis"
repository "https://github.com/Senexis/RedM-Native-Suite"
version "1.2.0"

dependency "native-lib"

-- Consumers load this file into their own resource:
--   client_script "@native-hud/client/api.lua"
files {
    "client/api.lua",
}

client_scripts {
    "@native-lib/client/init.lua",
    "namespace.lua",
    "client/config.lua",
    "client/hud_entries.lua",
    "client/state.lua",
    "client/render.lua",
    "client/screen.lua",
    "client/overlays.lua",
    "client/timer.lua",
    "client/bait.lua",
    "client/bridge.lua",
    "client/stack.lua",
    "client/commands.lua",
    "client/test_matchscreens.lua",
    "client/test_circle.lua",
    "client/test_bait.lua",
}
