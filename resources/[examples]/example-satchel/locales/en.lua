-- The satchel example's own texts: only what the game has no text for

return {
    letter = {
        label = "A Letter from Home",
        description = "Folded many times over. The ink has run where the rain got to it.",
    },
    coin = {
        label = "Lucky Coin",
        description = "An old silver dollar, worn smooth on one side.",
        use = "Flip",
        heads = "Heads",
        tails = "Tails",
    },
    lockpick = {
        label = "Lockpick",
        description = "A thin bent wire. It won't last long.",
    },
    keys = {
        label = "Keys",
        description = "Keys to doors you may want to open again.",
        cabin = "Cabin Key",
        cabinDescription = "Opens the trapper's cabin.",
        cellar = "Cellar Key",
        cellarDescription = "Opens the cellar under the saloon.",
    },
    folderTest = {
        z = "Test Z",
        x = "Test X",
        zPressed = "Test Z pressed on the Keys folder.",
        xPressed = "Test X pressed on the Keys folder.",
    },
    quest = {
        title = "Quest",
        empty = "Nothing for your journey yet.",
    },
    favorites = {
        title = "Favorites",
        description = "The items you marked as favorites.",
        empty = "Mark items as favorites to find them here.",
        favorite = "Favorite",
        unfavorite = "Unfavorite",
    },
    stash = {
        title = "Stash",
        description = "Holds what you leave behind.",
        empty = "Your stash is empty.",
        locked = "Buy more stash space to use this slot.",
        take = "Take",
        store = "Store",
        full = "Your stash is full.",
        carryFull = "You can't carry any more of that.",
    },
}
