-- The catalog example: the game's handheld catalog with every page layout, on
-- native-catalog, with shop menus of native-shop that its items open and customize
-- with. /catalog_example [section] opens it in the hand, /catalog_example counter
-- [section] on a counter in front of you, and /catalog_example shopkeeper
-- [section] in the hands of the nearest shopkeeper in the game's catalog scenario.
-- At a store counter with none, the example stands the store's shopkeeper there,
-- and Open opens the book. The example's menu (Catalog in the demos' Examples
-- menu) opens each of them too

---@class Example
---@field catalog table The example's catalog.
local Example = {}

-- How long the shop's app and the controls get to settle
local SETTLE_MS <const> = 500

-- An inventory icon for the items without a game item
local ITEM <const> = { "inventory_items", "consumable_pineapples_can" }

--- Prints a message to the F8 console, with its detail lines in the same print.
---@param message string A sentence, ending with a colon when details follow.
---@param details table? Detail lines: strings printed as they are.
local function say(message, details)
    local lines = { "[ExampleCatalog] " .. message }
    for _, detail in ipairs(details or {}) do
        lines[#lines + 1] = "  " .. tostring(detail)
    end

    print(table.concat(lines, "\n"))
end

--- Creates a game item laid out by the catalog, with its name, picture and price
--- from the game.
---@param name string The item's name in the game's item database.
---@return table item The catalog item's definition.
local function createGameItem(name)
    return { id = name:lower(), itemDatabase = name }
end

-- Tins fill the grid layouts in turn, 2 items under the game's cover advert, then
-- 4, then 4 again
local TINS <const> = {}
for _, name in ipairs({
    "CONSUMABLE_APRICOTS_CAN",
    "CONSUMABLE_BAKED_BEANS_CAN",
    "CONSUMABLE_PINEAPPLES_CAN",
    "CONSUMABLE_CORNEDBEEF_CAN",
    "CONSUMABLE_KIDNEYBEANS_CAN",
    "CONSUMABLE_PEACHES_CAN",
    "CONSUMABLE_PEAS_CAN",
}) do
    TINS[#TINS + 1] = createGameItem(name)
end

TINS[1].brand = "Bailey's"
TINS[2].brand = "Bailey's"

-- Fresh food opens with a page that is not full, with the section's picture as an
-- advert
local FRESH <const> = {}
for _, name in ipairs({
    "CONSUMABLE_APPLE",
    "CONSUMABLE_CARROT",
    "CONSUMABLE_CHEESE_WEDGE",
    "CONSUMABLE_CORN",
    "CONSUMABLE_JERKY",
    "CONSUMABLE_PEACH",
    "CONSUMABLE_PEAR",
    "CONSUMABLE_BREAD_ROLL",
    "CONSUMABLE_CRACKERS",
}) do
    FRESH[#FRESH + 1] = createGameItem(name)
end

-- One item for each kind of stamp. Owned, new, locked and the gold icon come from
-- the item's own keys, the rest from its stamps list
local STAMPS <const> = {
    {
        id = "owned",
        label = "Owned",
        brand = "Owned",
        description = "An item the player has.",
        image = ITEM,
        price = { cash = 5 },
        owned = true,
    },
    {
        id = "new",
        label = "New",
        brand = "New",
        description = "New until you look at it and move on.",
        image = ITEM,
        price = { cash = 5 },
        new = "unseen",
    },
    {
        id = "locked",
        label = "Locked",
        brand = "Lock",
        description = "A lock over the item.",
        image = ITEM,
        price = { cash = 5 },
        locked = true,
    },
    {
        id = "goldstamp",
        label = "Gold Only",
        brand = "Gold",
        description = "A gold price gets the gold icon.",
        image = ITEM,
        price = { gold = 1 },
    },
    {
        id = "onsale",
        label = "On Sale",
        brand = "Sale",
        description = "The game's sale stamp.",
        image = ITEM,
        price = { cash = 4, was = 5 },
        stamps = "sale",
    },
    {
        id = "several",
        label = "Sale & Best Value",
        brand = "Several",
        description = "Two stamps from the list, in different places.",
        image = ITEM,
        price = { cash = 5 },
        stamps = { "sale", "bestvalue" },
    },
    {
        id = "comingsoon",
        label = "Coming Soon",
        brand = "Soon",
        description = "The game's coming soon stamp.",
        image = ITEM,
        price = { cash = 5 },
        stamps = "comingsoon",
        enabled = false,
    },
    {
        id = "custom",
        label = "Custom Stamp",
        brand = "Custom",
        description = "A picture of your own in the sale stamp's place, tinted red.",
        image = ITEM,
        price = { cash = 5 },
        stamps = {
            {
                like = "sale",
                image = { "elements_stamps_icons", "STAMP_WISHLIST" },
                color = { 200, 40, 40, 255 },
            },
        },
    },
}

--- Creates a menu of Springfield attachments of one kind, where focusing a row
--- shows it on the rifle. Each row shows the rifle's weapon stats from the game,
--- and its price.
---@param title string The menu's title.
---@param rows table { label, component } each; the first is the one the rifle has.
---@return table menu The menu's definition.
local function createPartsMenu(title, rows)
    return {
        title = title,
        subtitle = "Springfield Rifle",
        scene = "weapon",
        items = function()
            local info = NativeShop.GetItemDatabase("WEAPON_RIFLE_SPRINGFIELD")
            local items = {}
            for index, row in ipairs(rows) do
                items[index] = {
                    label = row[1],
                    tooltip = "Shown on the rifle while focused",
                    component = row[2],
                    equipped = index == 1,
                    weaponStats = info and info.weaponStats,
                    price = index > 1 and { cash = 15 } or nil,
                }
            end

            return items
        end,
    }
end

-- At the counter, Select on the Springfield lifts it and opens this menu over it.
-- Each attachment shows on the rifle with the game's camera for it
local SPRINGFIELD <const> = NativeShop.CreateMenu({
    id = "catalog_springfield",
    title = "SPRINGFIELD RIFLE",
    subtitle = "Customize",
    items = {
        {
            label = "Sights",
            tooltip = "The camera moves to the sight",
            menu = createPartsMenu("SIGHTS", {
                { "Narrow Sight", "COMPONENT_RIFLE_SPRINGFIELD_SIGHT_NARROW" },
                { "Wide Sight", "COMPONENT_RIFLE_SPRINGFIELD_SIGHT_WIDE" },
            }),
        },
        {
            label = "Scopes",
            tooltip = "The camera moves to the scope",
            menu = createPartsMenu("SCOPES", {
                { "No Scope", false },
                { "Short Scope", "COMPONENT_RIFLE_SCOPE02" },
                { "Long Scope", "COMPONENT_RIFLE_SCOPE03" },
            }),
        },
        {
            label = "Stocks",
            tooltip = "The camera moves to the stock",
            menu = createPartsMenu("STOCKS", {
                { "Plain Stock", "COMPONENT_RIFLE_SPRINGFIELD_GRIP" },
                { "Ironwood Stock", "COMPONENT_RIFLE_SPRINGFIELD_GRIP_IRONWOOD" },
                { "Engraved Stock", "COMPONENT_RIFLE_SPRINGFIELD_GRIP_ENGRAVED" },
                { "Burled Stock", "COMPONENT_RIFLE_SPRINGFIELD_GRIP_BURLED" },
            }),
        },
    },
})

-- Single-item pages, with a weapon's own stats. Each weapon takes the template its
-- catalog picture is drawn for. At the counter, View lays each weapon on the
-- counter, and Select on the Springfield customizes it
local WEAPON_PAGES <const> = {}
for number, name in ipairs({
    "WEAPON_RIFLE_SPRINGFIELD",
    "WEAPON_RIFLE_BOLTACTION",
    "WEAPON_REPEATER_CARBINE",
    "WEAPON_REPEATER_WINCHESTER",
    "WEAPON_REVOLVER_SCHOFIELD",
}) do
    WEAPON_PAGES[number] = { layout = "single", item = createGameItem(name) }
end

WEAPON_PAGES[1].item.customize = SPRINGFIELD
WEAPON_PAGES[1].item.components = {
    "COMPONENT_RIFLE_SPRINGFIELD_SIGHT_NARROW",
    "COMPONENT_RIFLE_SPRINGFIELD_GRIP",
}

-- A bow, for the counter's bow view. The game only draws it for the grid of 4
WEAPON_PAGES[#WEAPON_PAGES + 1] = { layout = "grid4", items = { createGameItem("WEAPON_BOW") } }

-- Rifle ammo, after the weapons. The game sells it as AMMO_RIFLE, which has the
-- price and texts. Its box, AMMO_RIFLE_AMMOBOX, is the satchel item with the model
-- the counter can lay down, and has no price (the game maps each box to its
-- ammo). The page takes the ammo and the box's model. The game only
-- draws it for the grid of 4
local RIFLE_AMMO <const> = createGameItem("AMMO_RIFLE")
RIFLE_AMMO.model = "S_INV_RIFLEAMMO01X"
WEAPON_PAGES[#WEAPON_PAGES + 1] = { layout = "grid4", items = { RIFLE_AMMO } }

-- One item for each kind of price
local PRICES <const> = {
    {
        id = "plain",
        label = "Plain Price",
        brand = "Cash",
        description = "A price in dollars and cents.",
        image = ITEM,
        price = { cash = 12.5 },
    },
    {
        id = "cents",
        label = "Small Change",
        brand = "Cents",
        description = "A price below a dollar, in cents.",
        image = ITEM,
        price = { cash = 0.25 },
    },
    {
        id = "effects",
        label = "With Effects",
        brand = "Effects",
        description = "Effect icons in the item panel.",
        image = ITEM,
        price = { cash = 3 },
        effects = { health = 2, stamina = { level = 1, duration = 2 } },
    },
    {
        id = "ammo",
        label = "With Ammo",
        brand = "Ammo",
        description = "An ammo count in the item panel.",
        image = ITEM,
        price = { cash = 3 },
        ammo = { current = 12, max = 50, image = { "ammo_types", "bullet_normal" } },
    },
    {
        id = "sale",
        label = "On Sale",
        brand = "Was & Now",
        description = "The old price above the new one.",
        image = ITEM,
        price = { cash = 8, was = 12.5 },
    },
    {
        id = "gold",
        label = "Gold Bars",
        brand = "Gold",
        description = "A price in gold bars.",
        image = ITEM,
        price = { gold = 3 },
    },
    {
        id = "tokens",
        label = "With Tokens",
        brand = "Tokens",
        description = "A price in tokens next to the cash.",
        image = ITEM,
        price = { cash = 20, tokens = 2 },
    },
    {
        id = "rank",
        label = "Rank Locked",
        brand = "Rank",
        description = "A rank line under the price.",
        image = ITEM,
        price = { cash = 40, rank = 12 },
    },
    {
        id = "mail",
        label = "Mail Order",
        brand = "Mail",
        description = "The mailbox line in the item panel, with a rank badge in the price footer.",
        image = ITEM,
        price = { cash = 6, rank = 5 },
        mail = "1 in the mailbox",
    },
    {
        id = "text",
        label = "Out of Stock",
        brand = "Text",
        description = "A text in place of the price.",
        image = ITEM,
        price = { text = "Sold Out" },
        stamps = "soldout",
        enabled = false,
    },
    {
        id = "buy",
        label = "Hold to Buy",
        brand = "Buy",
        description = "Hold Buy: it sells out while you look.",
        image = ITEM,
        price = { cash = 150 },
        prompts = { select = false, buy = "Buy" },
        onBuy = function(event)
            event.item:Update({ price = { text = "Sold Out" }, enabled = false })
            say(("Bought '%s'."):format(event.item.id))
        end,
    },
}

-- A shop menu an item of the book opens. The book closes, and Back from the menu
-- opens it again
local HATS <const> = NativeShop.CreateMenu({
    id = "catalog_hats",
    title = "HATS",
    subtitle = "From the Catalog",
    scene = "description_price",
    items = {
        {
            label = "Cattleman Hat",
            tooltip = "Back opens the catalog again",
            price = { cash = 12, label = "Price" },
        },
        {
            label = "Bowler Hat",
            tooltip = "Back opens the catalog again",
            price = { cash = 8.5, label = "Price" },
        },
    },
})

Example.catalog = NativeCatalog.Create({
    id = "catalog",
    title = "Native Catalog",
    -- The game's catalog item opens this book too
    handheld = true,
    sections = {
        {
            id = "provisions",
            label = "Provisions",
            -- Provisions has sub-sections, so it gets a sub-index of its own
            image = { "header_provisions", "header_provisions" },
            sections = {
                {
                    id = "tins",
                    label = "Tins",
                    image = { "header_provisions", "header_provisions" },
                    layout = { "grid3", "grid4", "grid4" },
                    items = TINS,
                },
                {
                    id = "fresh",
                    label = "Fresh Food",
                    advert = { "catalog_interior", "Interior_Cover" },
                    items = FRESH,
                },
            },
        },
        {
            id = "weapons",
            label = "Weapons",
            image = { "header_weapons", "header_weapons" },
            pages = WEAPON_PAGES,
            -- At the counter, Buy on a weapon lifts it first
            prompts = { buy = "Buy" },
            onBuy = function(event)
                say(("Bought '%s'."):format(event.item.id))
            end,
        },
        {
            id = "horses",
            label = "Horses & Tack",
            image = { "header_horses", "header_horses" },
            pages = {
                {
                    layout = "horse",
                    item = {
                        id = "saddler",
                        label = "Kentucky Saddler",
                        subtitle = "Chestnut",
                        price = { cash = 150, tokens = 2 },
                        stats = {
                            { label = "Speed", value = 60, potential = 75 },
                            { label = "Acceleration", value = 55, potential = 70 },
                            { label = "Handling", value = 70 },
                        },
                    },
                },
                {
                    layout = "grid3b",
                    advert = { "catalog_interior", "Interior_Cover" },
                    items = {
                        createGameItem("CONSUMABLE_HORSE_STIMULANT"),
                        createGameItem("CONSUMABLE_HAYCUBE"),
                    },
                },
                -- The game draws the tonic both for a single page (the horse template) and for a
                -- grid slot
                { layout = "single", item = createGameItem("CONSUMABLE_POTENT_TONIC") },
                {
                    layout = "grid4",
                    items = {
                        { id = "potent_tonic_grid", itemDatabase = "CONSUMABLE_POTENT_TONIC" },
                    },
                },
            },
        },
        {
            id = "prices",
            label = "Prices",
            layout = "grid4",
            items = PRICES,
        },
        {
            id = "stamps",
            label = "Stamps",
            layout = "grid4",
            items = STAMPS,
        },
        {
            id = "menus",
            label = "Menus",
            layout = "grid4",
            items = {
                {
                    id = "hats",
                    label = "Hats",
                    brand = "Menu",
                    description = "Select opens a shop menu; Back from it opens the book here again.",
                    image = ITEM,
                    price = { text = "Styles" },
                    opens = HATS,
                },
            },
        },
        {
            id = "prompts",
            label = "Prompts",
            layout = "grid4",
            items = {
                {
                    id = "held",
                    label = "Held Select",
                    brand = "Prompts",
                    description = "Select is a hold here.",
                    image = ITEM,
                    price = { cash = 2 },
                    prompts = { select = { label = "Take", hold = true } },
                },
                {
                    id = "extra",
                    label = "Extra Prompt",
                    brand = "Prompts",
                    description = "An extra prompt of the item's own.",
                    image = ITEM,
                    price = { cash = 2 },
                    prompts = { gold = { label = "Gold", control = "INPUT_SHOP_CHANGE_CURRENCY" } },
                    onPrompt = function(event)
                        say(("Used prompt '%s' on '%s'."):format(event.prompt, tostring(event.item.id)))
                    end,
                },
                {
                    id = "noback",
                    label = "No Back",
                    brand = "Prompts",
                    description = "Back is hidden here and does nothing.",
                    image = ITEM,
                    price = { cash = 2 },
                    prompts = { back = false },
                },
            },
        },
        {
            id = "adverts",
            label = "Adverts",
            -- A title page goes on the left after an odd page count, so the right page before
            -- it is the game's blank note page
            image = { "catalog_interior", "Interior_Cover" },
            pages = {
                {
                    layout = "image",
                    item = {
                        id = "advert",
                        label = "The Book's Cover",
                        advert = { "catalog_interior", "Interior_Cover" },
                    },
                },
            },
        },
    },
    onCustomize = function(event)
        say(("Customization of '%s' %s."):format(tostring(event.item.id), event.open and "opened" or "closed"))
    end,
    onSelect = function(event)
        say(("Selected '%s' on page %d."):format(tostring(event.item.id), event.page))
    end,
    onTurn = function(event)
        say(("Turned to page %d (%s)."):format(event.page, tostring(event.section)))
    end,
    onClose = function(event)
        say(("The catalog closed (%s)."):format(event.reason))
        Example.LeaveKeeper()
    end,
})

--- Closes the shop when it is open, before a book opens.
local function closeShop()
    if not NativeShop.IsOpen() then return end

    NativeShop.Close()
    NativeShop.WaitFor(function()
        return not NativeShop.IsOpen()
    end, 5000)

    -- Let the shop's app and the player's controls settle before the book opens
    Wait(SETTLE_MS)
end

--- Opens the catalog, closing the shop first when it is open.
---@param section string? A section id to open at.
function Example.OpenCatalog(section)
    closeShop()
    local ok, failure = Example.catalog:Open({ section = section })
    if not ok then
        say("Could not open the catalog:", { tostring(failure) })
    end
end

-- The game's catalog shopkeeper scenario, for a counter with no shopkeeper near
local KEEPER_SCENARIO <const> = "WORLD_HUMAN_SHOPKEEPER_MP_CATALOG"

-- The scenario only lays its book on a counter, so the shopkeeper stands at a
-- store's own place for it. These are the stores whose shopkeeper reads the
-- catalog in the game
local KEEPER_COUNTERS <const> = {
    {
        name = "Armadillo General Store",
        model = `U_M_M_ARMGENERALSTOREOWNER_01`,
        at = { x = -3687.3, y = -2623.39, z = -14.43116, heading = -88.763 },
    },
    {
        name = "Annesburg Gunsmith",
        model = `U_M_M_ASBGUNSMITH_01`,
        at = { x = 2948.227, y = 1319.467, z = 43.82, heading = 70.72 },
    },
    {
        name = "Blackwater General Store",
        model = `U_M_O_BLWGENERALSTOREOWNER_01`,
        at = { x = -784.48, y = -1322.26, z = 42.89, heading = -180.0 },
    },
    {
        name = "Blackwater Tailor",
        model = `S_M_M_Tailor_01`,
        at = { x = -762.125, y = -1293.49, z = 42.836, heading = 0.545 },
    },
    {
        name = "Rhodes General Store",
        model = `U_M_M_RHDGENSTOREOWNER_01`,
        at = { x = 1329.608, y = -1294.375, z = 76.008, heading = 65.072 },
    },
    {
        name = "Rhodes Gunsmith",
        model = `U_M_M_RHDGUNSMITH_01`,
        at = { x = 1322.25, y = -1322.96, z = 76.89, heading = -14.919 },
    },
    {
        name = "Saint Denis Doctor",
        model = `CS_SDDOCTOR_01`,
        at = { x = 2721.171, y = -1231.66, z = 49.37, heading = 90.0 },
    },
    {
        name = "Saint Denis General Store",
        model = `U_M_M_NBXGENERALSTOREOWNER_01`,
        at = { x = 2824.745, y = -1319.45, z = 45.756, heading = -40.976 },
    },
    {
        name = "Saint Denis Gunsmith",
        model = `U_M_M_NBXGUNSMITH_01`,
        at = { x = 2716.682, y = -1287.071, z = 48.63645, heading = 25.17 },
    },
    {
        name = "Saint Denis Tailor",
        model = `S_M_M_Tailor_01`,
        at = { x = 2555.218, y = -1167.04, z = 52.684, heading = -179.717 },
    },
    {
        name = "Strawberry General Store",
        model = `U_M_M_StrGenStoreOwner_01`,
        at = { x = -1790.02, y = -388.29, z = 159.33, heading = 54.112 },
    },
    {
        name = "Tumbleweed General Store",
        model = `U_F_M_TUMGENERALSTOREOWNER_01`,
        at = { x = -5485.918, y = -2938.131, z = -1.401, heading = 130.601 },
    },
    {
        name = "Tumbleweed Gunsmith",
        model = `U_M_M_TUMGUNSMITH_01`,
        at = { x = -5506.569, y = -2963.89, z = -1.642, heading = 111.144 },
    },
    {
        name = "Valentine Doctor",
        model = `U_M_M_ValDoctor_01`,
        at = { x = -287.9, y = 804.15, z = 118.386, heading = -79.409 },
    },
    {
        name = "Valentine General Store",
        model = `U_M_M_VALGENSTOREOWNER_01`,
        at = { x = -324.0, y = 803.723, z = 116.882, heading = -90.0 },
    },
    {
        name = "Valentine Gunsmith",
        model = `U_M_M_ValGunsmith_01`,
        at = { x = -281.8048, y = 779.0587, z = 118.5, heading = -2.62 },
    },
    {
        name = "Wallace Station General Store",
        model = `U_M_M_WALGENERALSTOREOWNER_01`,
        at = { x = -1301.81, y = 393.48, z = 94.43, heading = 64.411 },
    },
}

-- How near the player must be to a store's counter for the demo to stand its
-- shopkeeper there
local KEEPER_RANGE_M <const> = 30.0

-- The scenario's book prop, by its place in the scenario
local KEEPER_BOOK <const> = "mp001_s_mp_catalogue01x_noanim_PH_R_HAND"

-- The prompt that opens the book of the shopkeeper the demo stood, once he has it
local OPEN_CONTROL <const> = `INPUT_FRONTEND_ACCEPT`

-- How far the player must walk from the shopkeeper the demo stood before he is
-- removed. The shopkeeper stays at his counter while the player is near, as the
-- game's own do
local KEEPER_LEAVE_DISTANCE_M <const> = 20.0

-- How long the shopkeeper the demo stood stays at most
local KEEPER_STAY_MS <const> = 600000

-- The shopkeeper the demo stood at a counter and his scenario point, removed once
-- the player leaves him
local spawnedKeeper = nil
local keeperPoint = nil

--- Gets the peds within 15 meters, nearest first.
---@return integer[] peds The peds, nearest first.
local function getNearbyPeds()
    local player = PlayerPedId()
    -- Collect the peds within 15 meters, with how far each is
    local origin = GetEntityCoords(player, true, false)
    local near = {}
    for _, ped in ipairs(GetGamePool("CPed")) do
        local distance = #(GetEntityCoords(ped, true, false) - origin)
        if ped ~= player and distance < 15.0 then
            near[#near + 1] = { ped = ped, distance = distance }
        end
    end

    table.sort(near, function(first, second)
        return first.distance < second.distance
    end)

    local peds = {}
    for _, entry in ipairs(near) do
        peds[#peds + 1] = entry.ped
    end

    return peds
end

--- Gets the store counter nearest the player, and how far it is.
---@return table counter An entry of KEEPER_COUNTERS.
---@return number distance The distance in meters.
local function getNearestCounter()
    local origin = GetEntityCoords(PlayerPedId(), true, false)
    local nearest = nil
    local distance = math.huge
    for _, counter in ipairs(KEEPER_COUNTERS) do
        local away = #(vector3(counter.at.x, counter.at.y, counter.at.z) - origin)
        if away < distance then
            nearest = counter
            distance = away
        end
    end

    return nearest, distance
end

--- Stands a store's shopkeeper at its counter on a point of the game's catalog
--- scenario, so the scenario lays its book on the counter.
---@param counter table An entry of KEEPER_COUNTERS.
---@return integer? ped The shopkeeper; nil when he could not be made.
---@return integer? point The scenario point he uses.
local function spawnKeeper(counter)
    RequestModel(counter.model, false)
    if not NativeShop.WaitFor(function()
        return HasModelLoaded(counter.model)
    end, 5000) then
        return nil
    end

    local at = counter.at
    local ped = CreatePed(counter.model, at.x, at.y, at.z, at.heading, false, false, false, false)
    SetModelAsNoLongerNeeded(counter.model)
    if not ped or ped == 0 then return nil end

    SetRandomOutfitVariation(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    -- Make the scenario point and put him to work on it
    local point = CreateScenarioPointHash(joaat(KEEPER_SCENARIO), at.x, at.y, at.z, at.heading, 0, 0, false)
    SetScenarioPointFlag(point, 23, true)
    Citizen.InvokeNative(0xA7479FB665361EDB, point, 0) -- _0xA7479FB665361EDB
    TaskUseScenarioPoint(ped, point, "", 0, true, false, KEEPER_SCENARIO, false, -1.0, false)

    return ped, point
end

--- Checks whether a shopkeeper holds the scenario's book.
---@param ped integer The shopkeeper.
---@return boolean
local function isHoldingBook(ped)
    local point = Citizen.InvokeNative(0xDF7993356F52359A, ped, true, Citizen.ResultAsInteger()) -- _GET_SCENARIO_POINT_PED_IS_USING
    if not point or point == -1 or not DoesScenarioPointExist(point) then return false end

    local prop = GetPropForScenarioPoint(point, KEEPER_BOOK)

    return prop ~= nil and prop ~= 0 and DoesEntityExist(prop)
end

--- Removes the shopkeeper the demo stood at the counter.
function Example.RemoveKeeper()
    if spawnedKeeper and DoesEntityExist(spawnedKeeper) then
        DeleteEntity(spawnedKeeper)
    end

    if keeperPoint and DoesScenarioPointExist(keeperPoint) then
        DeleteScenarioPoint(keeperPoint)
    end

    spawnedKeeper = nil
    keeperPoint = nil
end

--- Removes the shopkeeper the demo stood once the player walked away from him,
--- unless another book opened on him meanwhile.
function Example.LeaveKeeper()
    local keeper = spawnedKeeper
    if not keeper then return end

    CreateThread(function()
        NativeShop.WaitFor(function()
            if spawnedKeeper ~= keeper or not DoesEntityExist(keeper) then return true end
            if Example.catalog:IsOpen() or NativeShop.IsOpen() then return false end

            return #(GetEntityCoords(PlayerPedId(), true, false) - GetEntityCoords(keeper, true, false)) > KEEPER_LEAVE_DISTANCE_M
        end, KEEPER_STAY_MS)

        if spawnedKeeper == keeper then
            Example.RemoveKeeper()
        end
    end)
end

--- Lays the book on a counter in front of the player and opens it.
---@param section string? A section id to open at.
local function openCounterInFront(section)
    local ped = PlayerPedId()
    local coords = GetOffsetFromEntityInWorldCoords(ped, 0.0, 0.8, -0.05)
    local ok, failure = Example.catalog:Open({
        mode = "counter",
        at = vector4(coords.x, coords.y, coords.z, GetEntityHeading(ped)),
        section = section,
    })
    if not ok then
        say("Could not open the counter catalog:", { tostring(failure) })
    end
end

--- Opens the book of the nearest shopkeeper who has one.
---@param section string? A section id to open at.
---@return boolean opened Whether a shopkeeper's book opened.
local function openNearbyKeeperBook(section)
    for _, ped in ipairs(getNearbyPeds()) do
        if Example.catalog:Open({ mode = "counter", shopkeeper = ped, section = section }) then
            say(("Opened the book of shopkeeper %d."):format(ped))
            return true
        end
    end

    return false
end

--- Shows Open while a shopkeeper holds his book, and opens it when the player uses
--- the prompt, until it opens or he is gone.
---@param keeper integer The shopkeeper the example stood.
---@param section string? A section id to open at.
local function waitToOpenKeeperBook(keeper, section)
    local prompt = NativeLib.Prompts.Press(OPEN_CONTROL, "Open", {
        release = true,
        visible = false,
    })

    while spawnedKeeper == keeper and DoesEntityExist(keeper) do
        local ready = isHoldingBook(keeper)
        prompt:SetVisible(ready)
        prompt:SetEnabled(ready)
        if ready and prompt:IsDone() then
            prompt:SetVisible(false)
            local ok, failure = Example.catalog:Open({
                mode = "counter",
                shopkeeper = keeper,
                section = section,
            })
            if ok then
                break
            end

            say("Could not open the shopkeeper's catalog:", { tostring(failure) })
        end

        Wait(0)
    end

    prompt:Delete()
end

--- Stands the nearest store's shopkeeper at his counter, when the player is near
--- it, and opens his book once he holds it.
---@param section string? A section id to open at.
local function standKeeperAtCounter(section)
    Example.RemoveKeeper()
    local counter, distance = getNearestCounter()
    if distance > KEEPER_RANGE_M then
        say("No shopkeeper with a book is near. Not opening the catalog:", {
            ("Nearest Counter: %s"):format(counter.name),
            ("Distance: %d m"):format(math.floor(distance)),
        })
        return
    end

    spawnedKeeper, keeperPoint = spawnKeeper(counter)
    if not spawnedKeeper then
        say(("The %s's shopkeeper could not be stood at his counter."):format(counter.name))
        return
    end

    say(("Standing the %s's shopkeeper at his counter. Open shows once he holds his book."):format(counter.name))
    waitToOpenKeeperBook(spawnedKeeper, section)
end

--- Opens the catalog on a counter: in front of the player, or the book of the
--- nearest shopkeeper in the game's catalog scenario (one is stood in front of the
--- player when none is near).
---@param keeper boolean Whether to open a shopkeeper's book.
---@param section string? A section id to open at.
function Example.OpenCounter(keeper, section)
    closeShop()
    if not keeper then
        openCounterInFront(section)
    elseif not openNearbyKeeperBook(section) then
        standKeeperAtCounter(section)
    end
end

-- The ways the catalog opens, for /catalog_example
local MODES <const> = { handheld = true, counter = true, shopkeeper = true }

--- Opens the catalog in one of its ways.
---@param mode string "handheld", "counter" or "shopkeeper".
---@param section string? A section id to open at.
function Example.Open(mode, section)
    if mode == "handheld" then
        Example.OpenCatalog(section)
    else
        Example.OpenCounter(mode == "shopkeeper", section)
    end
end

-- The example's menu, "example-catalog:store" in the demos' Examples menu
NativeShop.CreateMenu({
    id = "store",
    title = "CATALOG",
    subtitle = "The Game's Catalog Book",
    scene = "menu",
    items = {
        {
            id = "handheld",
            label = "Handheld",
            prompts = { select = "Open" },
            description = "The game's handheld catalog, with every page layout; the shop closes first",
            tooltip = "Also /catalog_example",
            onSelect = function()
                Example.Open("handheld")
            end,
        },
        {
            id = "counter",
            label = "Counter",
            prompts = { select = "Open" },
            description = "The same catalog lying on a counter in front of you, under the game's counter camera",
            tooltip = "Also /catalog_example counter",
            onSelect = function()
                Example.Open("counter")
            end,
        },
        {
            id = "shopkeeper",
            label = "Shopkeeper's",
            prompts = { select = "Open" },
            description = "The book of the nearest shopkeeper in the game's catalog scenario; one is stood in front of you when none is near",
            tooltip = "Also /catalog_example shopkeeper",
            onSelect = function()
                Example.Open("shopkeeper")
            end,
        },
    },
})

RegisterCommand("catalog_example", function(_, arguments)
    -- A first word that names a way of opening is the mode, and the section follows
    -- it; otherwise the first word is the section
    if MODES[arguments[1]] then
        Example.Open(arguments[1], arguments[2])
    else
        Example.Open("handheld", arguments[1])
    end
end, false)
