-- A gunsmith: a main menu of its own lists weapons on tabs; a weapon the player
-- does not have is bought there, and one they have opens its customization menus,
-- which the core builds from the item database (each row's itemDatabaseMenu names
-- the weapon's shop layout and menu). There, focusing a part tries it on the
-- weapon in the player's hands and Buy keeps it. Each Buy, Remove and Clean says
-- what it did on its row. /gunsmith opens it (the command is in config.lua)

local Customize <const> = ExampleGunsmith.Customize
local Config <const> = ExampleGunsmith.Config

-- The weapons on each tab, each with the item database shop layout of its
-- customization menus when it has one (ST_WEAPON_MOD_STORE in the item database
-- lists every weapon's). Weapons without one can only be bought
local TABS <const> = {
    {
        id = "revolvers",
        label = "Revolvers",
        weapons = {
            { "WEAPON_REVOLVER_CATTLEMAN", 0x8389A880 },
            { "WEAPON_REVOLVER_CATTLEMAN_MEXICAN" },
            { "WEAPON_REVOLVER_SCHOFIELD", 0x88E7C7DB },
            { "WEAPON_REVOLVER_DOUBLEACTION", 0xD00099F6 },
            { "WEAPON_REVOLVER_DOUBLEACTION_GAMBLER", 0x4B96FE4C },
            { "WEAPON_REVOLVER_LEMAT", 0x0E652D62 },
            { "WEAPON_REVOLVER_NAVY", 0x3F64A27D },
            { "WEAPON_REVOLVER_NAVY_CROSSOVER", 0x08B5596B },
        },
    },
    {
        id = "pistols",
        label = "Pistols",
        weapons = {
            { "WEAPON_PISTOL_VOLCANIC", 0x7EA0F99A },
            { "WEAPON_PISTOL_SEMIAUTO", 0xCA95EE6E },
            { "WEAPON_PISTOL_MAUSER", 0x72F8E319 },
            { "WEAPON_PISTOL_M1899" },
        },
    },
    {
        id = "repeaters",
        label = "Repeaters",
        weapons = {
            { "WEAPON_REPEATER_CARBINE", 0xAD431EDA },
            { "WEAPON_REPEATER_WINCHESTER", 0xA79ACA13 },
            { "WEAPON_REPEATER_HENRY", 0x5BEF6000 },
            { "WEAPON_REPEATER_EVANS", 0x6668CF91 },
        },
    },
    {
        id = "rifles",
        label = "Rifles",
        weapons = {
            { "WEAPON_RIFLE_VARMINT", 0x0237FA0B },
            { "WEAPON_RIFLE_SPRINGFIELD", 0x7C93D90B },
            { "WEAPON_RIFLE_BOLTACTION", 0x4EE518A2 },
            { "WEAPON_RIFLE_ELEPHANT", 0x02E22E2E },
            { "WEAPON_SNIPERRIFLE_ROLLINGBLOCK", 0x0254A370 },
            { "WEAPON_SNIPERRIFLE_CARCANO", 0xB5419A79 },
        },
    },
    {
        id = "shotguns",
        label = "Shotguns",
        weapons = {
            { "WEAPON_SHOTGUN_DOUBLEBARREL", 0x68926E83 },
            { "WEAPON_SHOTGUN_DOUBLEBARREL_EXOTIC", 0x4847AD53 },
            { "WEAPON_SHOTGUN_SAWEDOFF", 0x86F2D0C0 },
            { "WEAPON_SHOTGUN_PUMP", 0x146C0992 },
            { "WEAPON_SHOTGUN_REPEATING", 0x4A3759E1 },
            { "WEAPON_SHOTGUN_SEMIAUTO", 0x4B291573 },
        },
    },
    {
        id = "bows",
        label = "Bows",
        weapons = {
            { "WEAPON_BOW" },
            { "WEAPON_BOW_IMPROVED", 0x2AF174EE },
        },
    },
    {
        id = "melee",
        label = "Melee",
        weapons = {
            { "WEAPON_MELEE_KNIFE", 0xDF9345F9 },
            { "WEAPON_MELEE_KNIFE_RUSTIC" },
            { "WEAPON_MELEE_KNIFE_HORROR" },
            { "WEAPON_MELEE_KNIFE_JAWBONE" },
            { "WEAPON_MELEE_KNIFE_TRADER" },
            { "WEAPON_MELEE_MACHETE" },
            { "WEAPON_MELEE_MACHETE_COLLECTOR" },
            { "WEAPON_MELEE_MACHETE_HORROR" },
            { "WEAPON_MELEE_HATCHET" },
            { "WEAPON_MELEE_HATCHET_HUNTER" },
            { "WEAPON_MELEE_CLEAVER" },
            { "WEAPON_MELEE_HAMMER" },
        },
    },
    {
        id = "thrown",
        label = "Thrown",
        weapons = {
            { "WEAPON_THROWN_THROWING_KNIVES" },
            { "WEAPON_THROWN_TOMAHAWK" },
            { "WEAPON_THROWN_TOMAHAWK_ANCIENT" },
            { "WEAPON_THROWN_BOLAS" },
            { "WEAPON_THROWN_BOLAS_HAWKMOTH" },
            { "WEAPON_THROWN_BOLAS_INTERTWINED" },
            { "WEAPON_THROWN_BOLAS_IRONSPIKED" },
            { "WEAPON_THROWN_DYNAMITE" },
            { "WEAPON_THROWN_MOLOTOV" },
            { "WEAPON_THROWN_POISONBOTTLE" },
        },
    },
    {
        id = "tools",
        label = "Tools",
        weapons = {
            { "WEAPON_LASSO" },
            { "WEAPON_LASSO_REINFORCED" },
            { "WEAPON_FISHINGROD" },
            { "WEAPON_KIT_BINOCULARS" },
            { "WEAPON_KIT_BINOCULARS_IMPROVED" },
            { "WEAPON_KIT_CAMERA" },
            { "WEAPON_KIT_CAMERA_ADVANCED" },
            { "WEAPON_KIT_METAL_DETECTOR" },
            { "WEAPON_MELEE_LANTERN" },
            { "WEAPON_MELEE_DAVY_LANTERN" },
            { "WEAPON_MELEE_LANTERN_HALLOWEEN" },
            { "WEAPON_MOONSHINEJUG_MP" },
        },
    },
}

-- The menu of each weapon's layout that customizing it opens
local CUSTOMIZE_MENU <const> = "WEAPON_MOD_MENU"

local isTrue = Customize.IsTrue

--- Formats a hash as eight hex digits, as shop layouts name their entries.
---@param hash integer The hash.
---@return string id The hash's digits.
local function formatHashId(hash)
    return ("%08X"):format(hash & 0xFFFFFFFF)
end

--- Gets an item's name from the game, or its hash when the game has none.
---@param hash integer The item's hash.
---@return string name The item's label, or its hash's digits.
local function getItemName(hash)
    local info = NativeShop.GetItemDatabase(hash)
    return info and info.label or formatHashId(hash)
end

--- Checks whether the player has a weapon.
---@param weapon integer The weapon's hash.
---@return boolean
local function hasWeapon(weapon)
    return isTrue(HasPedGotWeapon(PlayerPedId(), weapon, 0, true))
end

--- Checks whether a weapon is the one in the player's hands.
---@param weapon integer The weapon's hash.
---@return boolean
local function isInHands(weapon)
    local _, held = GetCurrentPedWeapon(PlayerPedId(), true, 0, true)
    return held ~= nil and (held & 0xFFFFFFFF) == (weapon & 0xFFFFFFFF)
end

--- Gets the main menu's row for a weapon: one the player has opens its
--- customization menus from the item database, one they do not have is bought at
--- the game's price or the one in Config.prices.
---@param tab table The entry of TABS the weapon is on.
---@param name string The weapon's name.
---@param layout integer? Its customization layout, if it has one.
---@return table? row The weapon's row; nil for one with no price that the player
--- does not have.
local function getWeaponRow(tab, name, layout)
    -- Offer a weapon the player does not have for sale, when it has a price
    local weapon = joaat(name)
    local row = { id = tab.id .. "_" .. name, itemDatabase = name, tabs = { tab.id } }
    if not hasWeapon(weapon) then
        local info = NativeShop.GetItemDatabase(name)
        if not (info and info.price) then
            if not Config.prices[name] then return nil end

            row.price = { cash = Config.prices[name] }
        end

        row.tooltip = layout and "Buy it to customize it" or "Buy it"
        row.prompts = { select = "Buy" }
        row.data = { weapon = weapon }
        return row
    end

    -- Mark one they have, and let it open its customization menus
    local held = isInHands(weapon)
    row.owned = true
    row.equipped = held
    row.tooltip = held and "In your hands" or "You own this weapon"
    if not layout then return row end

    row.prompts = { select = "Customize" }
    row.itemDatabaseMenu = { layout = layout, menu = CUSTOMIZE_MENU }

    return row
end

--- Shapes a row of a customization menu: a weapon component offers Buy (or Remove
--- for a "None" row), and a palette starts on its first swatch.
---@param row table The row the core built.
---@param entry table The shop layout entry it is about.
---@return table row The row, shaped.
local function shapeCustomizeRow(row, entry)
    if row.data.action == "ACTION_CLEAN_WEAPON" then
        row.prompts = { select = "Clean" }
        return row
    end

    if row.palette then
        row.palette.value = 1
        row.prompts = { select = "Buy" }
        return row
    end

    if not entry.item or not Customize.IsComponent(entry) then return row end

    row.tooltip = "On your weapon while chosen; buy it to keep it"
    row.prompts = { select = entry.remove and "Remove" or "Buy" }
    return row
end

local tabs = {}
for _, tab in ipairs(TABS) do
    tabs[#tabs + 1] = { id = tab.id, label = tab.label }
end

NativeShop.CreateMenu({
    id = "store",
    title = "GUNSMITH",
    subtitle = "Weapons",
    scene = "weapon",
    tabs = tabs,
    items = function()
        Customize.weapon = nil
        local rows = {}
        for _, tab in ipairs(TABS) do
            for _, weapon in ipairs(tab.weapons) do
                rows[#rows + 1] = getWeaponRow(tab, weapon[1], weapon[2])
            end
        end

        return rows
    end,
    onSelect = function(event)
        local weapon = event.data and event.data.weapon
        if not weapon then return end

        GiveWeaponToPed(PlayerPedId(), weapon, Config.ammoCount, false, true, 0, false, 0.5, 1.0, `ADD_REASON_DEFAULT`, true, 0, false)
        print(("[ExampleGunsmith] Bought the %s."):format(getItemName(weapon)))

        -- The ped gets the weapon a moment after GiveWeaponToPed
        NativeShop.WaitFor(function()
            return hasWeapon(weapon)
        end, 2000)
        event.menu:Refresh()
        return true, "Bought"
    end,
    -- The customization menus the weapons open, built from the item database
    itemDatabaseMenus = {
        row = shapeCustomizeRow,
        onEnter = function(event)
            local from = event.linkedFrom.itemDatabase
            local weapon = type(from) == "string" and joaat(from) or from
            if Customize.weapon ~= weapon then
                Customize.Start(weapon)
            end
        end,
        onLeave = Customize.Restore,
        -- The game's actions on its customization menus, of which the gunsmith does the
        -- clean one
        onAction = function(event)
            if event.action ~= "ACTION_CLEAN_WEAPON" then return end

            local object = Citizen.InvokeNative(0x3B390A939AF0B5FC, PlayerPedId(), 0, Citizen.ResultAsInteger()) -- GET_CURRENT_PED_WEAPON_ENTITY_INDEX
            if not object or object == 0 then return end

            SetWeaponDegradation(object, 0.0)
            SetWeaponDamage(object, 0.0, false)
            SetWeaponDirt(object, 0.0, false)
            SetWeaponSoot(object, 0.0, false)
            print(("[ExampleGunsmith] Cleaned the %s."):format(getItemName(Customize.weapon)))
            return true, "Cleaned"
        end,
        onFocus = function(event)
            local entry = event.shopLayout
            if entry.item and Customize.IsComponent(entry) then
                Customize.Try(entry.page, entry)
            end
        end,
        onChange = function(event)
            local entry = event.shopLayout
            if event.data and event.data.swatches and entry.item then
                Customize.Try(entry.page, entry)
            end
        end,
        onSelect = function(event)
            local entry = event.shopLayout
            if not entry.item or not Customize.IsComponent(entry) then return end

            Customize.Buy(entry.page, entry)
            print(("[ExampleGunsmith] Put the %s on the %s."):format(getItemName(entry.item), getItemName(Customize.weapon)))
            return true, entry.remove and "Removed" or "Bought"
        end,
    },
})

NativeShop.AddEventHandler("close", function()
    Customize.Restore()
    Customize.weapon = nil
end)

NativeShop.RegisterCommand(Config.command, {
    help = "Opens the gunsmith",
    run = function()
        NativeShop.GetMenu("store"):Open({
            replace = true,
            allowWalking = true,
            orbitCamera = true,
        })
    end,
})
