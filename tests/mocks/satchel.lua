-- Mocks of what the game's satchel needs: its texts, the items of
-- example-satchel in the item database with the tags the satchel reads, item
-- previews, HUD contexts, and the three lists the satchel's flow streams in once
-- the app has loaded, with the templates and sizes the satchel gives them

local Satchel = {}

-- The satchel's texts, from the game's SATCH text block
local TEXTS <const> = {
    SATCHEL_TITLE = "Satchel",
    SATCHEL_TIP_CAPACITY = "~1~ of ~2~",
    SATCHEL_TIP_CAPACITY_FULL = "~1~ of ~2~ (Full)",
    SATCHEL_TIP_INFINITE = "~1~",
    SATCHEL_TIP_UNIQUE = "Unique",
    SATCHEL_PROMPT_DISCARD_ALL = "Discard All",
    ENTRY_COUNTER = "~1~ of ~2~",
}

-- The lists the flow streams in, with room for their rows
local LIST_ROOMS <const> = {
    satchel_category_items = 11,
    satchel_menu_items = 448,
    satchel_list_items = 130,
}

-- The quality flag of the items that have one: the wolf is of high quality
local HIGH_QUALITY <const> = 1 << 29

-- _DATABINDING_READ_DATA_STRING_FROM_PARENT, which the satchel reads a row's
-- uiItemID with
local READ_STRING_FROM_PARENT <const> = 0x6323AD277C4A2AFB

--- Adds the items example-satchel names to the item database.
---@param Mock table The mock.
local function addItems(Mock)
    local joaat = Mock.joaat
    local tags = {
        consumable = joaat("CI_TAG_ITEM_CONSUMABLE"),
        eat = 89124942,
        drink = 238865292,
        provision = joaat("CI_TAG_CATEGORY_PROVISION"),
        remedy = joaat("CI_TAG_CATEGORY_REMEDY"),
        material = joaat("CI_TAG_CATEGORY_MATERIAL"),
        valuable = joaat("CI_TAG_CATEGORY_VALUABLE"),
        document = joaat("CI_TAG_CATEGORY_DOCUMENT"),
        meat = joaat("CI_TAG_ITEM_MEAT_ANIMAL"),
        breakdown = joaat("CI_TAG_ITEM_CAN_BREAKDOWN"),
        noDiscard = joaat("CI_TAG_ITEM_CANNOT_DISCARD"),
        legendary = joaat("CI_TAG_ITEM_QUALITY_LEGENDARY"),
        cards = joaat("CI_TAG_FOLDER_COLLECTOR_CARD_SWORDS"),
    }
    local food = { tags.consumable, tags.eat, tags.provision }
    local cards = { tags.cards, tags.document }

    -- Each item as { name, label, texture, tags, effects }
    local items = {
        {
            "CONSUMABLE_BREAD_CHUNK",
            "Bread",
            "consumable_bread",
            food,
            { { type = "EFFECT_HEALTH", value = 2, duration = 2 } },
        },
        { "CONSUMABLE_PEACH", "Peach", "consumable_peach", food },
        {
            "CONSUMABLE_TENN_WHISKEY",
            "Whiskey",
            "consumable_whiskey",
            { tags.consumable, tags.drink, tags.provision },
        },
        {
            "CONSUMABLE_SPECIAL_TONIC_CRAFTED",
            "Special Tonic",
            "consumable_tonic",
            { tags.consumable, tags.remedy },
        },
        {
            "CONSUMABLE_BIG_GAME_MEAT_COOKED",
            "Cooked Big Game Meat",
            "consumable_meat_big_game_cooked",
            food,
        },
        {
            "PROVISION_PRIME_BEEF",
            "Prime Beef",
            "provision_meat_prime_beef",
            { tags.meat, tags.provision },
        },
        {
            "PROVISION_BIRD_FEATHER_FLIGHT",
            "Flight Feather",
            "provision_feather",
            { tags.breakdown, tags.material },
        },
        {
            "PROVISION_NECKLACE_GOLD",
            "Gold Necklace",
            "provision_necklace",
            { tags.valuable, tags.noDiscard },
        },
        {
            "PROVISION_ROLE_NATURALIST_PELT_BEAVER_LEGENDARY_01",
            "Legendary Beaver Pelt",
            "provision_pelt",
            { tags.legendary, tags.material },
        },
        {
            "PROVISION_ANIMAL_CARCASS_WOLF_HIGH_QUALITY",
            "Wolf Carcass",
            "provision_wolf",
            { tags.material },
        },
        { "DOCUMENT_CARD_ACE_SWORDS", "Ace of Swords", "document_card_ace", cards },
        { "DOCUMENT_CARD_TWO_SWORDS", "Two of Swords", "document_card_two", cards },
        { "DOCUMENT_CARD_THREE_SWORDS", "Three of Swords", "document_card_three", cards },
    }

    for _, item in ipairs(items) do
        Mock.catalogue[item[1]] = {
            label = item[2],
            description = item[2] .. " description",
            dict = "inventory_items",
            texture = item[3],
            kind = "INVENTORY",
            tags = item[4],
            listTags = item[4],
            effects = item[5],
        }
    end
end

--- Installs the satchel mocks into the mock's globals. The game table it
--- returns keeps what they were given, and streams the lists in and out.
---@param Mock table The mock, with tests/mocks/lib.lua installed.
---@return table game { previews, contexts, streamed, templates, sizes,
--- sizeWrites, Stream, Unstream }: previews { item, kind } or { stop }, contexts
--- by unsigned hash, streamed list handles by path, templates by list and
--- index, sizes by list.
function Satchel.Install(Mock)
    local globals = Mock.globals
    local u32 = Mock.u32
    local game = {
        previews = {},
        contexts = {},
        streamed = {},
        templates = {},
        sizes = {},
        sizeWrites = 0,
    }

    for key, text in pairs(TEXTS) do
        globals.AddTextEntry(key, text)
    end

    addItems(Mock)

    globals.InventoryIsInventoryItemFlagEnabled = function(item, flag)
        return u32(item) == u32(Mock.joaat("PROVISION_ANIMAL_CARCASS_WOLF_HIGH_QUALITY")) and flag == HIGH_QUALITY
    end

    globals.ItemdatabaseIsOverpoweredItem = function()
        return false
    end

    globals.StartItemPreview = function(item, kind)
        game.previews[#game.previews + 1] = { item = u32(item), kind = kind }
    end

    globals.StopItemPreview = function()
        game.previews[#game.previews + 1] = { stop = true }
    end

    globals.EnableHudContext = function(context)
        game.contexts[u32(context)] = true
    end

    globals.DisableHudContext = function(context)
        game.contexts[u32(context)] = nil
    end

    --- Makes the lists, as the flow does once the app has loaded.
    function game.Stream()
        for path, room in pairs(LIST_ROOMS) do
            local handle = globals.DatabindingAddDataContainerFromPath("", path)
            for index = 0, room - 1 do
                globals.DatabindingAddDataContainer(handle, tostring(index))
            end

            game.streamed[path] = handle
            game.templates[handle] = {}
        end
    end

    --- Takes the lists away, as the app closing does.
    function game.Unstream()
        for path, handle in pairs(game.streamed) do
            globals.DatabindingRemoveDataEntry(handle)
            game.streamed[path] = nil
        end
    end

    globals.DatabindingGetDataContainerFromPath = function(path)
        return game.streamed[path] or 0
    end

    globals.DatabindingGetDataContainerFromChildIndex = function(list, index)
        local record = Mock.databinding.entries[list]
        return record and record.valid and record.children[tostring(index)] or 0
    end

    globals.DatabindingSetTemplatedUiItemHashAlias = function(list, index, template)
        game.templates[list] = game.templates[list] or {}
        game.templates[list][index] = template
    end

    globals.DatabindingSetTemplatedUiItemListSize = function(list, size)
        game.sizes[list] = size
        game.sizeWrites = game.sizeWrites + 1
    end

    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash == READ_STRING_FROM_PARENT then
            local parent, name = ...
            local record = Mock.databinding.entries[parent]
            local field = record and record.valid and record.fields[name]
            return field and field.value or nil
        end

        return invoke(nativeHash, ...)
    end

    globals.Citizen.ResultAsString = function()
        return nil
    end

    return game
end

return Satchel
