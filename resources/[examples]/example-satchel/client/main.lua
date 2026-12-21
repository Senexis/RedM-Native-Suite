-- The satchel example: gives the satchel a player inventory with every kind of
-- item (items the game's item database fills, items of the example's own, a
-- folder, a tab of its own), a Favorites tab, a horse, a stash with a capacity,
-- and makes each prompt do what it says: the stash's Take and Store move items
-- between the stash and the satchel, Favorite and Unfavorite mark the player's
-- items for the Favorites tab. Only the public API is used: NativeSatchel from
-- @native-satchel/client/api.lua and the library's Text and Feed

local Text <const> = NativeLib.Text
local Feed <const> = NativeLib.Feed
local Config <const> = ExampleSatchel.Config

-- The player's items: game items the item database fills, and the example's own
local PLAYER_ITEMS <const> = {
    -- Food, drink and remedies: eat, drink and use, with their effects. The bread's
    -- totalValue is the stack's worth, under its value on the shop's sell screen
    {
        id = "bread",
        count = 3,
        max = 10,
        itemDatabase = "CONSUMABLE_BREAD_CHUNK",
        value = 0.25,
        totalValue = 0.75,
        selectionLabel = "Offer for all:",
        selectionValue = 0.6,
    },
    { id = "peach", count = 2, itemDatabase = "CONSUMABLE_PEACH", value = 0.1 },
    { id = "whiskey", count = 1, itemDatabase = "CONSUMABLE_TENN_WHISKEY", value = 1.5 },
    { id = "tonic", count = 10, max = 10, itemDatabase = "CONSUMABLE_SPECIAL_TONIC_CRAFTED" },
    { id = "cigar", count = 4, itemDatabase = "CONSUMABLE_CIGAR" },
    { id = "cooked_meat", count = 1, itemDatabase = "CONSUMABLE_BIG_GAME_MEAT_COOKED" },

    -- Raw meat cooks, a carcass of high quality shows its stars, a legendary pelt its
    -- gold tint
    { id = "prime_beef", count = 2, itemDatabase = "PROVISION_PRIME_BEEF", value = 3 },
    {
        id = "wolf",
        count = 1,
        itemDatabase = "PROVISION_ANIMAL_CARCASS_WOLF_HIGH_QUALITY",
        value = 4.5,
    },
    {
        id = "beaver_pelt",
        count = 1,
        itemDatabase = "PROVISION_ROLE_NATURALIST_PELT_BEAVER_LEGENDARY_01",
        value = 75,
    },
    { id = "feather", count = 7, max = 10, itemDatabase = "PROVISION_BIRD_FEATHER_FLIGHT" },

    -- A small carcass breaks down, as the game's do
    { id = "squirrel", count = 2, itemDatabase = "PROVISION_ANIMAL_CARCASS_SQUIRREL_PERFECT" },
    { id = "necklace", count = 1, itemDatabase = "PROVISION_NECKLACE_GOLD", value = 25 },

    -- Cigarette cards, which the item database puts in their folder
    { id = "card_ace", count = 1, itemDatabase = "DOCUMENT_CARD_ACE_SWORDS", send = true },
    { id = "card_two", count = 1, itemDatabase = "DOCUMENT_CARD_TWO_SWORDS", send = true },
    { id = "card_three", count = 1, itemDatabase = "DOCUMENT_CARD_THREE_SWORDS", send = true },

    -- The example's own items, in the example's tab
    {
        id = "letter",
        count = 1,
        category = "example_quest",
        label = Text.GetText("letter.label"),
        description = Text.GetText("letter.description"),
        image = { "inventory_items", "generic_note" },
        use = "read",
        order = 1,
    },
    {
        id = "coin",
        count = 1,
        category = "example_quest",
        label = Text.GetText("coin.label"),
        description = Text.GetText("coin.description"),
        image = { "inventory_items_mp", "provision_coin_set" },
        quality = 3,
        special = true,
        use = Text.GetText("coin.use"),
        drop = true,
        order = 2,
    },
    {
        id = "lockpick",
        count = 5,
        max = 5,
        category = "example_quest",
        label = Text.GetText("lockpick.label"),
        description = Text.GetText("lockpick.description"),
        image = { "inventory_items", "consumable_lock_breaker" },
        drop = true,
        discard = true,
        value = 0.5,
        order = 3,
    },
    {
        id = "cabin_key",
        count = 1,
        folder = "example_keys",
        folderOnly = true,
        label = Text.GetText("keys.cabin"),
        description = Text.GetText("keys.cabinDescription"),
        equipped = true,
    },
    {
        id = "cellar_key",
        count = 1,
        folder = "example_keys",
        folderOnly = true,
        label = Text.GetText("keys.cellar"),
        description = Text.GetText("keys.cellarDescription"),
    },
}

-- The horse's saddlebags
local HORSE_ITEMS <const> = {
    { id = "oats", count = 4, itemDatabase = "CONSUMABLE_HORSE_REVIVER" },
    { id = "horse_beef", count = 1, itemDatabase = "PROVISION_PRIME_BEEF" },
}

-- A stash with room for 10. A stash item has the id of the same item in the
-- satchel, so Take and Store move between the two
local STASH_ITEMS <const> = {
    { id = "bread", count = 8, itemDatabase = "CONSUMABLE_BREAD_CHUNK" },
    { id = "whiskey", count = 2, itemDatabase = "CONSUMABLE_TENN_WHISKEY" },
    { id = "rabbit_pelt", count = 1, itemDatabase = "PROVISION_RABBIT_PELT_PRISTINE" },
}

-- The stash's capacity: its tab's slots, past which a new item can't go in
local STASH_SLOTS <const> = 10

-- What cooking an item gives
local COOKED <const> = {
    prime_beef = "cooked_meat",
}

-- The Favorites tab, which shows the player's items whose categories key lists it
local FAVORITES <const> = "example_favorites"

-- The player's favorite items, by id, for this session
local favorites = {}

-- The extra slot Favorite and Unfavorite are in on the player's items; nil while
-- they show none
local favoriteSlot = nil

--- Gets the keys that show an item's favorite state: the Favorites tab in its
--- categories, and Favorite or Unfavorite as a hold in the favorite slot.
---@param id string The item's id.
---@param clear any What a key it doesn't have is: NativeSatchel.unset for a patch.
---@return table keys
local function getFavoriteKeys(id, clear)
    local favorite = favorites[id] == true
    local keys = {
        categories = favorite and { FAVORITES } or clear,
        extra1 = clear,
        extra1Hold = clear,
        extra2 = clear,
        extra2Hold = clear,
    }
    if favoriteSlot then
        keys[favoriteSlot] = Text.GetText(favorite and "favorites.unfavorite" or "favorites.favorite")
        keys[favoriteSlot .. "Hold"] = true
    end

    return keys
end

--- Puts Favorite and Unfavorite in a slot on every item of the player's, or takes
--- them off.
---@param slot string? "extra1" or "extra2"; nil for none.
local function setFavoriteSlot(slot)
    favoriteSlot = slot
    for _, item in ipairs(NativeSatchel.GetItems("player")) do
        NativeSatchel.UpdateItem(item.id, getFavoriteKeys(item.id, NativeSatchel.unset))
    end
end

--- Gives the satchel every item again.
local function reset()
    NativeSatchel.SetItems(PLAYER_ITEMS)
    NativeSatchel.SetItems(HORSE_ITEMS, "horse")
    NativeSatchel.SetItems(STASH_ITEMS, "stash")
    setFavoriteSlot(favoriteSlot)
end

-- The example's tab and folder, the Favorites tab after Recent, and a tab for the
-- stash
NativeSatchel.AddCategory({
    id = "example_quest",
    inventory = "player",
    icon = "satchel_nav_valuables",
    title = Text.GetText("quest.title"),
    empty = { description = Text.GetText("quest.empty") },
})

NativeSatchel.AddFolder({
    id = "example_keys",
    category = "example_quest",
    label = Text.GetText("keys.label"),
    description = Text.GetText("keys.description"),
    image = { "inventory_items", "folder_kit_keychain" },
    order = 0,
})

NativeSatchel.AddCategory({
    id = FAVORITES,
    inventory = "player",
    after = "recent",
    icon = "satchel_nav_fire",
    title = Text.GetText("favorites.title"),
    description = Text.GetText("favorites.description"),
    empty = { description = Text.GetText("favorites.empty") },
})

NativeSatchel.AddCategory({
    id = "example_stash",
    inventory = "stash",
    show = "all",
    icon = "satchel_nav_loot",
    title = Text.GetText("stash.title"),
    description = Text.GetText("stash.description"),
    empty = { description = Text.GetText("stash.empty") },
    locked = { description = Text.GetText("stash.locked") },
    slots = STASH_SLOTS,
})

favoriteSlot = Config.favoriteSlot
reset()

-- Using an item takes one, but reading and the coin don't: the coin says how it
-- landed
NativeSatchel.AddEventHandler("use", function(event)
    if event.item == "coin" then
        local side = math.random(2) == 1 and "coin.heads" or "coin.tails"
        NativeSatchel.UpdateItem("coin", { tip = Text.GetText(side) })
    elseif event.prompt ~= "read" then
        NativeSatchel.ChangeCount(event.item, -1, event.inventory)
    end
end)

-- Holding breaks an item down or cooks it
NativeSatchel.AddEventHandler("hold", function(event)
    NativeSatchel.ChangeCount(event.item, -1, event.inventory)
    local cooked = event.prompt == "cook" and COOKED[event.item]
    if cooked then
        NativeSatchel.ChangeCount(cooked, 1, event.inventory)
    end
end)

-- Dropping takes one; discarding and sending take them all
NativeSatchel.AddEventHandler("drop", function(event)
    NativeSatchel.ChangeCount(event.item, -1, event.inventory)
end)

NativeSatchel.AddEventHandler("discard", function(event)
    NativeSatchel.SetCount(event.item, 0, event.inventory)
end)

NativeSatchel.AddEventHandler("send", function(event)
    NativeSatchel.SetCount(event.item, 0, event.inventory)
end)

-- Where Take (on the stash's items) and Store (on the player's) move an item from
-- and to, by the inventory it is in
local MOVES <const> = {
    stash = { from = "stash", to = "player" },
    player = { from = "player", to = "stash" },
}

-- The satchel's extra prompt slots: Z and X on a keyboard
local EXTRA_SLOTS <const> = { extra1 = true, extra2 = true }

--- Counts the stash's slots in use: its items the player can see, the items of a
--- folder taking one slot together, as its tile does.
---@return integer used
---@return table<string, boolean> folders The folders that hold one of its items.
local function countStashSlots()
    local used = 0
    local folders = {}
    for _, item in ipairs(NativeSatchel.GetItems("stash")) do
        if item.count > 0 then
            if not item.folder then
                used = used + 1
            elseif not folders[item.folder] then
                folders[item.folder] = true
                used = used + 1
            end
        end
    end

    return used, folders
end

--- Gets why one of an item can't move, as a text key: the stash has no free slot
--- for a new item, or the player carries the most they can.
---@param move table The move, from MOVES.
---@param source table The item it moves from.
---@param target table? The item where it goes.
---@return string? key Nil when it can move.
local function getRefusal(move, source, target)
    local count = target and target.count or 0
    if move.to == "stash" and count == 0 then
        local used, folders = countStashSlots()
        if used >= STASH_SLOTS and not (source.folder and folders[source.folder]) then
            return "stash.full"
        end
    end
    if move.to == "player" and target and target.max and count >= target.max then
        return "stash.carryFull"
    end
    return nil
end

--- Makes the item one moved into an inventory where it has none: a copy with a
--- count of 1, in its folder there too. In the stash it has no carry limit, no
--- equipped tick and no favorite state; in the satchel it gets its favorite keys.
---@param source table The item it moved from.
---@param to string The inventory.
---@return table item
local function newMovedItem(source, to)
    local item = source
    item.count = 1
    if to == "stash" then
        item.max = nil
        item.maxCount = nil
        item.equipped = nil
        item.categories = nil
        item.extra1 = nil
        item.extra1Hold = nil
        item.extra2 = nil
        item.extra2Hold = nil
        return item
    end

    for key, value in pairs(getFavoriteKeys(item.id, nil)) do
        item[key] = value
    end

    return item
end

-- The extra slot Take and Store are in for the open stash; nil while it isn't
local moveSlot = nil

--- Moves one of the focused item between the stash and the satchel, for Take and
--- Store in the slot of the open stash.
---@param slot string The extra slot used: "extra1" or "extra2".
---@param event table
local function onMove(slot, event)
    local move = MOVES[event.inventory]
    if slot ~= moveSlot or not move then return end

    local source = NativeSatchel.GetItem(event.item, move.from)
    if not source or source.count <= 0 then return end

    local target = NativeSatchel.GetItem(event.item, move.to)
    local refusal = getRefusal(move, source, target)
    if refusal then
        Feed.PostHelp(Text.GetText(refusal), Config.noticeMs)
        return
    end

    NativeSatchel.ChangeCount(event.item, -1, move.from)
    if target then
        NativeSatchel.ChangeCount(event.item, 1, move.to)
    else
        NativeSatchel.AddItem(newMovedItem(source, move.to), move.to)
    end
end

--- Marks or unmarks one of the player's items as a favorite, for Favorite and
--- Unfavorite in the favorite slot. The Favorites tab and the prompt's label
--- follow.
---@param slot string The extra slot used: "extra1" or "extra2".
---@param event table
local function onFavorite(slot, event)
    if slot ~= favoriteSlot or event.inventory ~= "player" then return end

    favorites[event.item] = not favorites[event.item] or nil
    NativeSatchel.UpdateItem(event.item, getFavoriteKeys(event.item, NativeSatchel.unset))
end

-- The test prompts "/satchel_example foldertest" puts on the Keys folder's tile,
-- and the notice each posts
local FOLDER_TESTS <const> = {
    extra1 = { label = "folderTest.z", notice = "folderTest.zPressed" },
    extra2 = { label = "folderTest.x", notice = "folderTest.xPressed" },
}

--- Puts the test prompts on the Keys folder's tile, or takes them off.
---@param on boolean
local function setFolderTest(on)
    local keys = {}
    for slot, test in pairs(FOLDER_TESTS) do
        keys[slot] = on and Text.GetText(test.label) or NativeSatchel.unset
    end

    NativeSatchel.UpdateFolder("example_keys", keys)
end

for slot in pairs(EXTRA_SLOTS) do
    NativeSatchel.AddEventHandler(slot, function(event)
        if event.folder then
            Feed.PostHelp(Text.GetText(FOLDER_TESTS[slot].notice), Config.noticeMs)
            return
        end

        onMove(slot, event)
        onFavorite(slot, event)
    end)
end

NativeSatchel.AddEventHandler("close", function()
    moveSlot = nil
end)

--- Makes the stash's open: with the player's tabs, as the game hides the tab bar of
--- a satchel with one tab, Take on the stash's items and Store on the player's.
---@param slot string The extra slot of Take and Store.
---@return table options
local function getStashOptions(slot)
    return {
        inventories = { "player", "stash" },
        category = "example_stash",
        prompts = {
            stash = { [slot] = Text.GetText("stash.take") },
            player = { [slot] = Text.GetText("stash.store") },
        },
    }
end

-- What the other commands open
local OPENS <const> = {
    horse = { inventories = { "player", "horse" }, category = "horse" },
    shop = { mode = "shop" },
}

RegisterCommand(Config.command, function(_, arguments)
    if arguments[1] == "reset" then
        reset()
        return
    end

    -- "/satchel_example foldertest" opens it with test prompts on the Keys folder's
    -- tile
    setFolderTest(arguments[1] == "foldertest")

    -- "/satchel_example stash extra2" puts Take and Store in the other slot
    local options = OPENS[arguments[1]]
    local slot = nil
    if arguments[1] == "stash" then
        slot = Config.moveSlot
        if EXTRA_SLOTS[arguments[2]] then
            slot = arguments[2]
        end

        options = getStashOptions(slot)
    end

    -- Favorite and Unfavorite take the slot Take and Store leave free; a shop's sell
    -- screen shows neither
    local favorite = Config.favoriteSlot
    if favorite == slot then
        favorite = slot == "extra1" and "extra2" or "extra1"
    end
    if options and options.mode == "shop" then
        favorite = nil
    end
    setFavoriteSlot(favorite)

    CreateThread(function()
        local ok, reason = NativeSatchel.Open(options)
        if ok then
            moveSlot = slot
        else
            print(("[ExampleSatchel] The satchel didn't open: %s"):format(tostring(reason)))
        end
    end)
end, false)
