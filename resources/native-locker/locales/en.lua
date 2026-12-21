-- native-locker's own texts in English. The locker shows the game's texts
-- first; these are only read when the game has no text under the key, such as when
-- its text isn't loaded

return {
    -- The header, when the locker gives no title (WL_HEADER)
    title = "Weapon Locker",

    -- The filter tabs (WL_FILTER_*)
    tabs = {
        all = "All",
        locker = "Locker",
        horse = "Horse",
        equipped = "Equipped",
    },

    -- The footer's count of the weapons on a tab (WL_NUMBER_*)
    counts = {
        locker = "{count} stored in Weapon Locker",
        horse = "{count} stowed on your horse",
        equipped = "{count} equipped",
    },

    -- The row prompts (the game's equip texts are known only by hash)
    prompts = {
        sidearm = "Equip Sidearm",
        offhand = "Equip Off-Hand Sidearm",
        shoulder = "Equip to Shoulder",
        back = "Equip to Back",
        store = "Store in Locker",
        stow = "Stow on your horse",
    },

    -- The slots' names, for the ticker
    slots = {
        sidearm = "Sidearm",
        offhand = "Off-Hand Sidearm",
        shoulder = "Shoulder",
        back = "Back",
    },

    -- The line an empty tab shows
    empty = {
        locker = "You have no weapons in your locker.",
        horse = "You have no weapons on your horse.",
    },

    -- The ticker after equipping a weapon (WL_TICKER_EQUIPPED_TO)
    equippedTo = "{weapon} equipped to {slot}",
}
