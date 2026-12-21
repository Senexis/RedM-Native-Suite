-- The resource's settings. The boards themselves aren't config: resources make
-- them with NativeLeaderboard.Create

local Config = {}
NativeLeaderboard.Config = Config

-- The key a board with hold = true shows its standings on while it is held, as Red
-- Dead Online shows the leaderboard during a match. It is the control that keeps
-- reading held while the standings are open
Config.holdControl = "INPUT_SELECT_RADAR_MODE"

-- The game's controls on the same key that are turned off while the hold key shows
-- the standings, since holding it also switches the radar's display
Config.holdBlocks = { "INPUT_HUD_SPECIAL" }

-- The keys that close the standings, which have no Back of their own. They are
-- turned off while the standings show, so Esc doesn't open the pause menu
Config.closeControls = {
    "INPUT_FRONTEND_CANCEL",
    "INPUT_FRONTEND_PAUSE",
    "INPUT_FRONTEND_PAUSE_ALTERNATE",
}

-- The game's controls turned off while a screen a script opened shows, as its
-- end-of-match flow does; the pause menu is closed at once there too
Config.blockedControls = {
    "INPUT_MAP",
    "INPUT_OPEN_SATCHEL_MENU",
    "INPUT_OPEN_WHEEL_MENU",
}

-- The controls that move a board's cursor up and down the player rows while its
-- list shows (a board with cursor = true). An axis moves one row each time it
-- goes past half way, down positive; up and down are presses. Each control is
-- turned off while it is read. The mouse wheel can't move the cursor
Config.cursorControls = {
    axes = { "INPUT_MULTIPLAYER_LEADERBOARD_SCROLL_UD" },
    up = { "INPUT_FRONTEND_UP" },
    down = { "INPUT_FRONTEND_DOWN" },
}

-- The game's controls turned off while a board's cursor can move: the weapon
-- wheel, and what the mouse wheel does on foot (weapon switching, the scope's
-- zoom and iron sights)
Config.cursorBlocks = {
    "INPUT_OPEN_WHEEL_MENU",
    "INPUT_RADIAL_MENU_SLOT_NAV_NEXT",
    "INPUT_RADIAL_MENU_SLOT_NAV_PREV",
    "INPUT_RADIAL_MENU_SLOT_NAV_NEXT_ALTERNATE",
    "INPUT_RADIAL_MENU_SLOT_NAV_PREV_ALTERNATE",
    "INPUT_SELECT_NEXT_WEAPON",
    "INPUT_SELECT_PREV_WEAPON",
    "INPUT_NEXT_WEAPON",
    "INPUT_PREV_WEAPON",
    "INPUT_SNIPER_ZOOM",
    "INPUT_SNIPER_ZOOM_IN_ONLY",
    "INPUT_SNIPER_ZOOM_OUT_ONLY",
    "INPUT_IRON_SIGHT",
}

-- The sounds the screens play: { name, soundSet }, or false for none. The
-- standings play show and hide; the results play accept and the votes. A cursor's
-- step plays move, the shop menus' step sound
Config.sounds = {
    show = { "Leaderboard_Show", "MP_Leaderboard_Sounds" },
    hide = { "Leaderboard_Hide", "MP_Leaderboard_Sounds" },
    accept = { "enter", "RDRO_Winners_Screen_Sounds" },
    like = { "like", "RDRO_Winners_Screen_Sounds" },
    dislike = { "dislike", "RDRO_Winners_Screen_Sounds" },
    move = { "NAV_DOWN", "HUD_SHOP_SOUNDSET" },
}

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("none", {
    pause = true,
    app = true,
    fade = "close",
})
