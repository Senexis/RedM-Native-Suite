-- A shop layout menu's view flags (_CATALOG_BOOK_SET_PLAYER_TYPE_VIEW_MENU_FLAGS)
-- The game hides a flagged menu unless the player is that sex or has it unlocked
-- Unlock is the unlock hash that shows it, and NOT_PC menus never show on PC

local Enum <const> = NativeLib.Enum

local MenuViewFlags = Enum.New({
    PLAYSTATION = 1,
    ULTIMATE_EDITION = 4,
    FEMALE_ONLY = 16,
    MALE_ONLY = 32,
    NOT_PC = 1 << 10,
    XMAS_2019 = 1 << 14,
    HALLOWEEN = 1 << 15,
    OUTLAW_PASS = 1 << 16,
})
NativeShop.MenuViewFlags = MenuViewFlags

MenuViewFlags:AddAttribute("Unlock", {
    PLAYSTATION = 0xAD4928ED,
    ULTIMATE_EDITION = 0x92DB01A7,
    XMAS_2019 = 0x5E4F3A64,
    HALLOWEEN = 0x7F8A7D7C,
    OUTLAW_PASS = 0x8612CEC6,
})
