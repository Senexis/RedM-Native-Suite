-- The game's own shop menus, from its item database
-- A shop layout (such as ST_GUNSMITH or a weapon's ST_WEAPON_MOD_STORE layout) is
-- a tree of menus, each with a scene type, sub-menus and pages of items
-- An item can link to a menu of another layout, as a gunsmith's weapons link to
-- their own customization layouts
-- A whole layout is read into a plain table, walking it the way the game's shop
-- scripts do

local Util <const> = NativeLib.Util
local DataView <const> = NativeLib.DataView
local TagTypes <const> = NativeLib.Enums.TagTypes
local PageLayouts <const> = NativeLib.Enums.PageLayouts
local Scenes <const> = NativeShop.Scenes
local MenuTypes <const> = NativeShop.MenuTypes
local HashNames <const> = NativeShop.HashNames
local ItemGroups <const> = NativeShop.ItemGroups
local ItemTags <const> = NativeShop.ItemTags
local PageFlags <const> = NativeShop.PageFlags
local MenuViewFlags <const> = NativeShop.MenuViewFlags

---@class ShopLayout
---@field cache table<string, table|false> Each layout read so far, by its hash in
--- hex.
local ShopLayout = { cache = {} }
NativeShop.ShopLayout = ShopLayout

-- Bounds on what one layout reads, so a broken layout cannot stall the game
local MAX_MENUS <const> = 256
local MAX_PAGES <const> = 64
local MAX_ITEMS <const> = 256

-- The fewest 8-byte slots a struct buffer gets. We don't know every struct's full
-- size, and a native that writes past the buffer's end crashes the game, so we
-- leave plenty to spare
local MIN_SLOTS <const> = 64

-- The scene each menu type shows, since menu types are the game's scene keys
-- Three keys open a screen another scene already shows
local scenes = {}
for name, scene in pairs(Scenes.list) do
    scenes[Util.GetHash(scene.key)] = name
end

scenes[MenuTypes.ITEM_LIST_COLOUR_PALETTE_COMBO] = "palette"
scenes[Util.ToUnsigned(`REGION_LIST`)] = "description"
scenes[MenuTypes.RECEIVE_MAIL_MANAGEMENT] = "description"
MenuTypes:AddAttribute("Scene", scenes)

--- Reads a struct buffer of 8-byte slots, filled by a native that returns whether
--- it did.
---@param slots integer How many slots the struct has.
---@param fill fun(buffer: string): any Calls the native with the buffer.
---@return DataView? buffer Nil when the native failed.
local function readStruct(slots, fill)
    local buffer = DataView.ArrayBuffer(math.max(slots, MIN_SLOTS) * 8)
    if not Util.IsTrue(fill(buffer:Buffer())) then return nil end
    return buffer
end

--- Reads one field of a struct buffer: the low 4 bytes of a 0-based slot.
---@param buffer DataView The struct buffer.
---@param slot integer The 0-based slot.
---@return integer value
local function readField(buffer, slot)
    return buffer:GetInt32(slot * 8) or 0
end

--- Checks whether a link field names something. The game writes 0 or -1 for none.
---@param value integer? The field's value.
---@return boolean
local function isNamed(value)
    return type(value) == "number" and value ~= 0 and value ~= -1
end

--- Gets what the item database says about one page item: whether the game knows it,
--- whether it is a bundle, its group and category, and whether choosing it removes
--- a weapon component (the "None" rows).
---@param hash integer The item's hash.
---@return table facts
local function getItemFacts(hash)
    local facts = { valid = Util.IsTrue(ItemdatabaseIsKeyValid(hash, 0)) }

    Util.Trace(("Reading the facts of item '%s'."):format(HashNames.GetName(hash)))
    facts.bundle = Util.IsTrue(ItemdatabaseIsBundleValid(hash, 2))
    if not facts.valid then return facts end

    local info = readStruct(3, function(buffer)
        return Citizen.InvokeNative(0xFE90ABBCBFDC13B2, hash, buffer) -- ITEMDATABASE_FILLOUT_ITEM_INFO
    end)
    if info then
        facts.category = Util.ToUnsigned(readField(info, 1))
        facts.groupHash = Util.ToUnsigned(readField(info, 2))
        facts.group = ItemGroups:GetName(facts.groupHash)
    end

    facts.remove = Util.IsTrue(ItemdatabaseDoesItemHaveTag(hash, ItemTags.CI_TAG_REMOVE_COMPONENT, TagTypes.TAG_ITEM_PROPERTY))
    return facts
end

--- Reads one item of a page, with the menu it links to.
---@param layout integer The layout's hash.
---@param pageKey integer The page's key.
---@param itemIndex integer The item's 0-based index on the page.
---@return table? item Nil when the page has no named item there.
local function readPageItem(layout, pageKey, itemIndex)
    local ok, itemKey, menuLink, layoutLink = Citizen.InvokeNative(0xF32BEF578B3DBAE8, layout, pageKey, itemIndex, Citizen.PointerValueIntInitialized(0), Citizen.PointerValueIntInitialized(0), Citizen.PointerValueIntInitialized(0), Citizen.ReturnResultAnyway()) -- _ITEMDATABASE_GET_SHOP_LAYOUT_PAGE_ITEM_KEY
    if not Util.IsTrue(ok) or not isNamed(itemKey) then return nil end

    local item = getItemFacts(itemKey)
    item.item = itemKey
    item.id = Util.ToHex(itemKey)
    if isNamed(menuLink) then
        item.link = {
            menu = menuLink,
            layout = isNamed(layoutLink) and layoutLink or layout,
        }
    end

    return item
end

--- Reads a page: its label, flags and items. The game names the filter tab after
--- the page key's text, or "All", "Color" or "Pattern" by its flags.
---@param layout integer The layout's hash.
---@param pageKey integer The page's key.
---@return table? page Nil when the layout has no such page.
local function readPage(layout, pageKey)
    Util.Trace(("Reading page '%s'."):format(HashNames.GetName(pageKey)))
    local info = readStruct(4, function(buffer)
        return Citizen.InvokeNative(0xB347C100DF0C9B7F, layout, pageKey, buffer) -- _ITEMDATABASE_GET_SHOP_LAYOUT_PAGE_INFO_BY_KEY
    end)
    if not info then return nil end

    local flags = readField(info, 2)
    local layoutHash = Util.ToUnsigned(readField(info, 1))
    local page = {
        key = pageKey,
        id = Util.ToHex(pageKey),
        layout = PageLayouts:GetName(layoutHash),
        layoutHash = layoutHash,
        flags = flags,
        all = flags & PageFlags.ALL ~= 0,
        label = Util.GetGameString(pageKey),
        items = {},
    }

    -- Name the filter tab by the page's flags, as the game does
    if flags & PageFlags.ALL ~= 0 then
        page.label = Util.GetGameString(0x29F0D001) -- "All"
    elseif flags & PageFlags.COLOR ~= 0 then
        page.label = Util.GetGameString(0x2668583C) -- "Color"
    elseif flags & PageFlags.PATTERN ~= 0 then
        page.label = Util.GetGameString(0x377E0D1E) -- "Pattern"
    end

    -- Read its items
    local itemCount = readField(info, 3)
    for itemIndex = 0, math.min(itemCount, MAX_ITEMS) - 1 do
        Util.Trace(("Reading item %d of page '%s'."):format(itemIndex, page.id))
        local item = readPageItem(layout, pageKey, itemIndex)
        if item then
            table.insert(page.items, item)
        end
    end

    return page
end

--- Reads a menu from its info struct, then its pages and its sub-menus (depth
--- first), into result.menus. A menu reached twice is read once.
---@param result table The layout being read.
---@param info DataView The menu's info struct.
local function readMenu(result, info)
    local layout = result.key
    local key = readField(info, 0)
    local id = Util.ToHex(key)
    if result.menus[id] or result.count >= MAX_MENUS then return end

    local typeHash = Util.ToUnsigned(readField(info, 1))
    local menu = {
        key = key,
        id = id,
        label = Util.GetGameString(key),
        type = typeHash,
        typeLabel = Util.GetGameString(typeHash),
        scene = MenuTypes:GetScene(typeHash),
        untyped = typeHash == 0 or typeHash == MenuTypes.MENU_TYPE_NONE,
        description = Util.GetGameString(readField(info, 2)),
        hidden = readField(info, 4) ~= 0,
        flags = readField(info, 3),
        pages = {},
        children = {},
    }
    result.menus[id] = menu
    result.count = result.count + 1
    Util.Trace(("Reading menu '%s'."):format(HashNames.GetName(key)))

    local pageCount = readField(info, 5)
    for pageIndex = 0, math.min(pageCount, MAX_PAGES) - 1 do
        local ok, pageKey = Citizen.InvokeNative(0x9A60570657A7B635, layout, key, pageIndex, Citizen.PointerValueIntInitialized(0), Citizen.ReturnResultAnyway()) -- _ITEMDATABASE_GET_SHOP_LAYOUT_MENU_PAGE_KEY
        local page = Util.IsTrue(ok) and isNamed(pageKey) and readPage(layout, pageKey)
        if page then
            table.insert(menu.pages, page)
        end
    end

    local childCount = readField(info, 6)
    for childIndex = 0, math.min(childCount, MAX_MENUS) - 1 do
        Util.Trace(("Reading sub-menu %d of menu '%s'."):format(childIndex, id))
        local child = readStruct(7, function(buffer)
            return Citizen.InvokeNative(0xF04247092F193B75, layout, key, childIndex, buffer) -- _ITEMDATABASE_GET_SHOP_LAYOUT_MENU_INFO_BY_INDEX
        end)
        local childKey = child and readField(child, 0)
        if isNamed(childKey) then
            -- Read the child's own info by its id, as the game's shop moves into it
            local childInfo = readStruct(7, function(buffer)
                return Citizen.InvokeNative(0xD66114469978B55B, layout, childKey, buffer) -- _ITEMDATABASE_GET_SHOP_LAYOUT_MENU_INFO_BY_ID
            end) or child
            table.insert(menu.children, Util.ToHex(childKey))
            readMenu(result, childInfo)
        end
    end
end

--- Reads a whole layout: its root menus and every menu under them, their pages and
--- items.
---@param layout integer The layout's hash.
---@return table|false result False when the game has no such layout.
local function readLayout(layout)
    Util.Trace(("Checking whether shop layout '%s' is valid."):format(HashNames.GetName(layout)))
    if not Util.IsTrue(ItemdatabaseIsShopLayoutKeyValid(layout)) then return false end

    Util.Trace(("Reading the info of shop layout '%s'."):format(HashNames.GetName(layout)))
    local info = readStruct(4, function(buffer)
        return Citizen.InvokeNative(0x66A6D76B6BB999B4, layout, buffer) -- _ITEMDATABASE_GET_SHOP_LAYOUT_INFO
    end)
    if not info then return false end

    local result = { key = layout, id = Util.ToHex(layout), roots = {}, menus = {}, count = 0 }
    local rootCount = readField(info, 2)
    Util.Trace(("Shop layout '%s' has %d root menus."):format(result.id, rootCount))
    for rootIndex = 0, math.min(rootCount, MAX_MENUS) - 1 do
        Util.Trace(("Reading root menu %d."):format(rootIndex))
        local root = readStruct(7, function(buffer)
            return Citizen.InvokeNative(0x86FCB565CCA0CFA7, layout, rootIndex, buffer) -- _ITEMDATABASE_GET_SHOP_LAYOUT_ROOT_MENU_INFO
        end)
        local rootKey = root and readField(root, 0)
        if isNamed(rootKey) then
            table.insert(result.roots, Util.ToHex(rootKey))
            readMenu(result, root)
        end
    end

    return result
end

--- Checks whether one view flag lets the game show its menu or page to the player
--- now.
---@param flags table MenuViewFlags or PageFlags.
---@param flag integer The flag.
---@return boolean
local function isFlagShown(flags, flag)
    if flags == MenuViewFlags then
        local male = Util.IsTrue(IsPedMale(PlayerPedId()))
        if flag == MenuViewFlags.NOT_PC then return false end
        if flag == MenuViewFlags.FEMALE_ONLY then return not male end
        if flag == MenuViewFlags.MALE_ONLY then return male end
    end

    local unlock = flags:GetUnlock(flag)
    return not unlock or Util.IsTrue(UnlockIsUnlocked(unlock))
end

--- Checks whether the game shows a shop layout menu or page to the player now, by
--- its flags: menus only for the player's sex, platform and unlocked content
--- (MenuViewFlags), pages only with their expansion unlocked (PageFlags).
---@param flags integer The menu's or page's flags.
---@param page boolean? Whether they are a page's flags.
---@return boolean
function ShopLayout.IsShown(flags, page)
    local known = page and PageFlags or MenuViewFlags
    for flag in pairs(known:GetCases()) do
        if (flags or 0) & flag ~= 0 and not isFlagShown(known, flag) then return false end
    end

    return true
end

--- Gets a shop layout, read once and cached. The result is { key, id, roots,
--- menus = { [id] = menu } }, each menu holding its pages and their items.
---@param layout string|integer The layout's name or hash.
---@return table|false result False when the game has no such layout.
function ShopLayout.Get(layout)
    local hash = joaat(layout)
    local id = Util.ToHex(hash)
    if ShopLayout.cache[id] == nil then
        ShopLayout.cache[id] = readLayout(hash)
    end

    return ShopLayout.cache[id]
end
