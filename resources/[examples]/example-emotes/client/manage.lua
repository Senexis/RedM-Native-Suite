-- The wheel's Manage prompt: a native-shop menu laid out as the game's own Emotes
-- menu (the Player Menu's PM_EMOTES): a row for each slot, telling its favorite,
-- and in each slot a row for each emote. Select equips an emote (puts it in the
-- wheel) or unequips it, Option favors or unfavors it, as the game's Favor Emote
-- does: a tick marks an equipped emote, the wheel's own star the favorite. Gun
-- Spinning is the game's menu of the same name: turn it off, or equip up to four
-- of its six tricks. The game's texts are used where the game has them loaded,
-- else ours

local Text <const> = NativeLib.Text
local GunSpins <const> = ExampleEmotes.GunSpins

-- The slots, in the wheel's order, with the game's name for each and our own words
local SLOTS <const> = {
    {
        category = "actions",
        name = "EMOTE_CATEGORY_NAME_ACTIONS",
        fallback = "Actions",
        kind = "Action",
    },
    {
        category = "taunts",
        name = "EMOTE_CATEGORY_NAME_ANTAGONIZE",
        fallback = "Taunts",
        kind = "Taunt",
    },
    {
        category = "reactions",
        name = "EMOTE_CATEGORY_NAME_REACTIONS",
        fallback = "Reactions",
        kind = "Reaction",
    },
    {
        category = "greets",
        name = "EMOTE_CATEGORY_NAME_GREET",
        fallback = "Greets",
        kind = "Greet",
    },
}

-- The game's gun spinning tricks, in the order GunSpins numbers them, with
-- their names and descriptions
local TRICKS <const> = {
    {
        name = "KIT_EMOTE_TWIRL_GUN_VAR_A",
        fallback = "Reverse Spin",
        description = "PLAYER_GUNSPIN_REVERSE_SPIN_DESC",
    },
    {
        name = "KIT_EMOTE_TWIRL_GUN_VAR_B",
        fallback = "Spin Up",
        description = "PLAYER_GUNSPIN_SPIN_UP_DESC",
    },
    {
        name = "KIT_EMOTE_TWIRL_GUN_VAR_C",
        fallback = "Reverse Spin Up",
        description = "PLAYER_GUNSPIN_REVERSE_SPIN_UP_DESC",
    },
    {
        name = "KIT_EMOTE_TWIRL_GUN_VAR_D",
        fallback = "Alternating Flips",
        description = "PLAYER_GUNSPIN_ALT_FLIPS_DESC",
    },
    {
        name = "KIT_EMOTE_TWIRL_GUN_VAR_E",
        fallback = "Shoulder Toss",
        description = "PLAYER_GUNSPIN_SHOULDER_TOSS_DESC",
    },
    {
        name = "KIT_EMOTE_TWIRL_GUN_VAR_F",
        fallback = "Figure Eight",
        description = "PLAYER_GUNSPIN_FIGURE_EIGHT_DESC",
    },
}

-- The star the wheel marks its favorite with
local FAVORITE_ICON <const> = { "multiwheel_emotes", "EMOTE_FAVORITE" }

--- Gets a game text when the game has it, else ours.
---@param key string The game's text key.
---@param fallback string Our text.
---@return string text
local function gameText(key, fallback)
    return Text.GetGameString(key, fallback)
end

--- Gets the name and description an emote shows: its own, or the game's for its kit
--- emote, as the wheel shows them.
---@param definition table The emote's definition.
---@return string label
---@return string? description
local function getTexts(definition)
    if not definition.emote then return definition.label, definition.description end

    local description = nil
    for _, suffix in ipairs({ "_DESC", "_DESCRIPTION" }) do
        description = Text.GetGameString(definition.emote .. suffix, nil)
        if description then
            break
        end
    end

    return gameText(definition.emote, definition.id), description
end

--- Gets this example's emote definitions in a slot.
---@param category string The slot's category.
---@return table[] definitions
local function getSlotDefinitions(category)
    local definitions = {}
    for _, definition in ipairs(ExampleEmotes.definitions) do
        if definition.category == category then
            definitions[#definitions + 1] = definition
        end
    end

    return definitions
end

--- Gets the line under a slot's row: its favorite.
---@param slot table The slot.
---@return string line
local function getFavoriteLine(slot)
    local favorite = ExampleEmotes.GetFavorite(slot.category)
    if favorite then
        local definition = ExampleEmotes.GetDefinition(favorite)
        if definition then
            local label = getTexts(definition)
            return ("Your favorite %s is %s."):format(slot.kind, label)
        end
    end

    return ("You have no favorite %s."):format(slot.kind)
end

--- Builds a slot's rows: each emote, ticked while equipped, starred while the
--- favorite.
---@param category string The slot's category.
---@return table[] items
local function buildSlot(category)
    local items = {}
    for _, definition in ipairs(getSlotDefinitions(category)) do
        local id = definition.id
        local equipped = ExampleEmotes.IsEquipped(id)
        local favored = equipped and ExampleEmotes.GetFavorite(category) == id
        local label, description = getTexts(definition)
        items[#items + 1] = {
            id = id,
            label = label,
            description = description,
            tooltip = "You can favor one Emote per Emote type.",
            equipped = equipped and not favored,
            icon = favored and FAVORITE_ICON or nil,
            prompts = {
                select = equipped and "Unequip" or gameText("SHOP_EQUIP", "Equip"),
                option = favored and "Unfavor" or "Favor",
            },
            onSelect = function(event)
                ExampleEmotes.SetEquipped(id, not equipped)
                event.menu:Refresh()
            end,
            onOption = function(event)
                if not favored and not equipped then
                    ExampleEmotes.SetEquipped(id, true)
                end

                ExampleEmotes.SetFavorite(category, (not favored) and id or nil)
                event.menu:Refresh()
            end,
        }
    end

    return items
end

--- Finds the slot that holds a trick; -1 finds the first free slot.
---@param equipped integer[] The trick in each slot, -1 for none.
---@param value integer The trick's value.
---@return integer? slot Nil when no slot holds it.
local function findTrickSlot(equipped, value)
    for slot, trick in ipairs(equipped) do
        if trick == value then return slot end
    end

    return nil
end

--- Builds the gun spinning rows: on or off, then each trick, ticked while
--- equipped. Select equips a trick in the first free slot, or unequips it.
---@return table[] items
local function buildTricks()
    local on = GunSpins.IsEnabled()
    local items = {
        {
            id = "spinning",
            label = "Gun Spinning",
            description = "Spin your guns with the game's own controls.",
            tooltip = "Off: your guns are never spun.",
            toggle = true,
            value = on,
            onChange = function(event)
                GunSpins.SetEnabled(event.value)
                event.menu:Refresh()
            end,
        },
    }

    local equipped = GunSpins.GetTricks()
    local free = findTrickSlot(equipped, -1)
    for index, trick in ipairs(TRICKS) do
        local value = index - 1
        local slot = findTrickSlot(equipped, value)
        items[#items + 1] = {
            id = trick.name,
            label = gameText(trick.name, trick.fallback),
            description = Text.GetGameString(trick.description, nil),
            tooltip = "Equip up to four tricks; each spin control plays one.",
            enabled = on,
            equipped = slot ~= nil,
            prompts = {
                select = {
                    label = slot and "Unequip" or gameText("SHOP_EQUIP", "Equip"),
                    enabled = on and (slot ~= nil or free ~= nil),
                    reason = on and "Unequip a trick first: four are equipped" or "Gun Spinning is off",
                },
            },
            onSelect = function(event)
                if slot then
                    equipped[slot] = -1
                else
                    equipped[free] = value
                end

                GunSpins.SetTricks(equipped)
                event.menu:Refresh()
            end,
        }
    end

    return items
end

local rootItems = {}
for _, slot in ipairs(SLOTS) do
    local menuId = "emotes_" .. slot.category
    local name = gameText(slot.name, slot.fallback)
    NativeShop.CreateMenu({
        id = menuId,
        title = "EMOTES",
        subtitle = name,
        items = function()
            return buildSlot(slot.category)
        end,
    })

    rootItems[#rootItems + 1] = {
        id = slot.category,
        label = name,
        tooltip = function()
            return getFavoriteLine(slot)
        end,
        opens = menuId,
    }
end

NativeShop.CreateMenu({
    id = "emotes_gun_spinning",
    title = "GUN SPINNING",
    subtitle = "Equip up to Four Tricks",
    items = buildTricks,
})

rootItems[#rootItems + 1] = {
    id = "gun_spinning",
    label = "Gun Spinning",
    tooltip = "Turn gun spinning off, or pick its tricks.",
    opens = "emotes_gun_spinning",
}

NativeShop.CreateMenu({
    id = "emotes_manage",
    title = "EMOTES",
    subtitle = "Change Your Default Emotes",
    items = function()
        return rootItems
    end,
})

-- The wheel closes when Manage is pressed
NativeEmotes.AddEventHandler("manage", function()
    NativeShop.Open("emotes_manage")
end)
