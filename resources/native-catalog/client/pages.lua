-- A catalog's pages: lays its sections out into page numbers and writes one
-- page's entry (DynamicCatalogItems.Page_<n>) for the UI. Page numbers are
-- 0-based, as in the game: page 0 is the cover, page 1 the index, then each
-- section, and spreads are even/odd pairs

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Databinding <const> = NativeLib.Natives.Databinding
local Format <const> = NativeLib.Format
local ItemDatabase <const> = NativeCatalog.ItemDatabase
local Layouts <const> = NativeCatalog.Layouts

local Pages = {}
NativeCatalog.Pages = Pages

Pages.ROOT = "DynamicCatalogItems"
Pages.LIST = "DynamicCatalogItems.DynamicCatalogItemsArray"

local COVER <const> = { "catalog_interior", "Interior_Cover" }
local INDEX_TEXTURE <const> = { "default_index", "default_index" }
local INDEX_DOUBLE_TEXTURE <const> = { "catalog_index_double", "catalog_index_double" }

-- The page an odd page count is filled with, as the game fills it
local NOTE_PAGE <const> = { "DEFAULT_NOTE_PAGE", "DEFAULT_NOTE_PAGE" }
local DEFAULT_LAYOUT <const> = "grid4"

-- The layout name that lets each item pick its single-item layout
-- (Pages.GetSingleLayout)
local SINGLE <const> = "single"
local SINGLE_LAYOUTS <const> = { "single1", "single2", "single3", "single4", "single5", "horse" }

--- Gets the path of a page's entry.
---@param number integer The page number.
---@param bottom boolean? Whether to get the bottom sheet's copy; each sheet has
--- its own, so the mouse is read only from the sheet in front.
---@return string path The entry's databinding path.
function Pages.GetPath(number, bottom)
    return ("%s.Page_%d%s"):format(Pages.ROOT, number, bottom and "_B" or "")
end

-- ===================================================================
-- Layout
-- ===================================================================

--- Gets the single-item layout an item's game data is drawn for: the first of
--- single1 to single5 and horse whose full-page picture the item has.
---@param item table? The catalog item.
---@return string? layout Nil when the item has no full-page picture.
function Pages.GetSingleLayout(item)
    local info = item and Pages.GetGameInfo(item)
    if not info then return nil end

    for _, name in ipairs(SINGLE_LAYOUTS) do
        if ItemDatabase.HasLayoutPicture(info, Layouts.GetPicture(name)) then return name end
    end

    return nil
end

--- Resolves a layout name to the one a page uses. A single-item page takes the
--- template its item's full-page picture is drawn for, else single1.
---@param name any The layout name the section gives.
---@param item table? The page's first item.
---@return any layout The layout name the page uses.
local function resolveLayout(name, item)
    if name ~= SINGLE and not Layouts.IsSingle(name) then return name end

    local info = item and Pages.GetGameInfo(item)
    if name ~= SINGLE and info and ItemDatabase.HasLayoutPicture(info, Layouts.GetPicture(name)) then
        return name
    end

    local own = Pages.GetSingleLayout(item)
    if own and name ~= SINGLE then
        Util.Trace(("Using layout '%s' instead of '%s', the one the item's picture is drawn for."):format(own, tostring(name)), {
            { "Item", tostring(item.id) },
        })
    end

    if own then
        return own
    elseif name == SINGLE then
        return SINGLE_LAYOUTS[1]
    end

    return name
end

--- Resolves the layout of a page, falling back to the default layout, with a
--- warning, when it does not exist.
---@param section table The catalog section.
---@param name any The layout name the section or page gives.
---@param item table? The page's first item.
---@return string layout The layout name the page uses.
local function getPageLayout(section, name, item)
    name = resolveLayout(name, item)
    if Layouts.Get(name) then return name end

    Util.Warn(("Layout '%s' does not exist. Using '%s' instead."):format(tostring(name), DEFAULT_LAYOUT), {
        { "Section", tostring(section.id) },
    })
    return DEFAULT_LAYOUT
end

--- Splits a section's items over pages of its layout, or a repeating list of
--- layouts.
---@param section table The catalog section.
---@return table[] pages Each { layout, items, advert }.
local function splitSection(section)
    local pages = {}
    local layouts = section.layout
    if type(layouts) ~= "table" then
        layouts = { layouts or DEFAULT_LAYOUT }
    end

    local items = section.items or {}
    local position = 1
    local turn = 0

    -- Put a non-full title's picture in the advert cell of the first page, the game's
    -- 1 by 2 grid
    if section.advert then
        pages[1] = { layout = "grid3", items = { items[1], items[2] }, advert = section.advert }
        position = 3
    end

    local advert = section.advert or COVER
    while position <= #items do
        turn = turn + 1
        local name = getPageLayout(section, layouts[(turn - 1) % #layouts + 1], items[position])
        local page = { layout = name, items = {} }
        for _, slot in ipairs(Layouts.GetItemSlots(name)) do
            page.items[slot] = items[position]
            position = position + 1
        end

        if Layouts.HasAdvert(name) then
            page.advert = advert
        end

        pages[#pages + 1] = page
    end

    return pages
end

--- Gets the pages a section lays out by hand.
---@param section table The catalog section, with pages.
---@return table[] pages Each { layout, items, picture, advert }.
local function getHandPages(section)
    local pages = {}
    for _, definition in ipairs(section.pages) do
        local listed = definition.items or { definition.item }
        local name = getPageLayout(section, definition.layout, listed[1])
        -- Put the items in the layout's slots, leaving out what does not fit
        local items = {}
        for position, slot in ipairs(Layouts.GetItemSlots(name)) do
            items[slot] = listed[position]
        end

        if #listed > #Layouts.GetItemSlots(name) then
            Util.Warn(("A '%s' page holds %d items. Leaving the rest out."):format(name, #Layouts.GetItemSlots(name)), {
                { "Section", tostring(section.id) },
            })
        end

        local advert = definition.advert
        if advert == nil and Layouts.HasAdvert(name) then
            advert = COVER
        end

        pages[#pages + 1] = {
            layout = name,
            items = items,
            picture = definition.image,
            advert = advert,
        }
    end

    return pages
end

--- Checks whether a section is shown.
---@param section table The catalog section.
---@return boolean
local function isVisible(section)
    return section.visible ~= false
end

--- Gets a section's visible sub-sections.
---@param section table The catalog section.
---@return table[]? children Nil when it has none.
function Pages.GetChildren(section)
    if type(section.sections) ~= "table" then return nil end

    local children = {}
    for _, child in ipairs(section.sections) do
        if isVisible(child) then
            children[#children + 1] = child
        end
    end

    return children[1] and children or nil
end

--- Adds a page after the last one.
---@param pages table The pages being laid out.
---@param page table The page.
---@return integer number The page's number.
local function addPage(pages, page)
    pages[pages.n] = page
    pages.n = pages.n + 1
    return pages.n - 1
end

--- Adds a blank page after an odd page count, so the next page is a left page.
---@param pages table The pages being laid out.
local function fillToLeftPage(pages)
    if pages.n % 2 == 1 then
        addPage(pages, {
            kind = "blank",
            layout = "image",
            picture = NOTE_PAGE,
            section = pages[pages.n - 1].section,
            items = {},
        })
    end
end

--- Adds a section's pages after the last one, noting where each item is.
---@param catalog table The catalog.
---@param pages table The pages being laid out.
---@param section table The catalog section.
local function addItemPages(catalog, pages, section)
    local sectionPages = section.pages and getHandPages(section) or splitSection(section)
    for _, page in ipairs(sectionPages) do
        page.kind = "items"
        page.section = section
        local number = addPage(pages, page)
        section.firstPage = section.firstPage or number
        for slot, item in pairs(page.items) do
            if type(item) == "table" and item.id ~= nil then
                catalog.where[item.id] = { page = number, slot = slot }
            end
        end
    end
end

--- Lays out one section: its title page, then its pages, or its sub-index spread
--- and its sub-sections.
---@param catalog table The catalog.
---@param pages table The pages being laid out.
---@param section table The catalog section.
---@param depth integer 0 for a top-level section, 1 for a sub-section.
local function layOutSection(catalog, pages, section, depth)
    section.firstPage = nil
    section.indexPage = nil
    if not isVisible(section) then return end

    -- Lay out a section with sub-sections as a title page, a sub-index and the
    -- sub-sections
    local children = depth == 0 and Pages.GetChildren(section) or nil
    if children then
        fillToLeftPage(pages)
        section.firstPage = addPage(pages, {
            kind = "title",
            layout = "image",
            picture = section.image or COVER,
            section = section,
            items = {},
        })
        section.indexPage = addPage(pages, {
            kind = "index",
            parent = section,
            section = section,
            items = {},
        })
        for _, child in ipairs(section.sections) do
            layOutSection(catalog, pages, child, depth + 1)
        end

        return
    end

    -- Give a section with an image its title page, on a left page
    if section.image then
        fillToLeftPage(pages)
        section.firstPage = addPage(pages, {
            kind = "title",
            layout = "image",
            picture = section.image,
            section = section,
            items = {},
        })
    end

    addItemPages(catalog, pages, section)
end

--- Lays a catalog's sections out into pages. Also sets each visible section's
--- first page and each item's page and slot (catalog.where).
---@param catalog table The catalog.
---@return table pages 0-based, count as n; each { kind, layout, items, section,
--- picture, parent }, kind cover, index, title, items or blank.
function Pages.LayOut(catalog)
    local pages = { n = 0 }
    addPage(pages, {
        kind = "cover",
        layout = "image",
        picture = catalog.cover or COVER,
        items = {},
    })
    addPage(pages, { kind = "index", items = {} })

    -- The page and slot of each item, by item id
    catalog.where = {}

    for _, section in ipairs(catalog.sections) do
        layOutSection(catalog, pages, section, 0)
    end

    fillToLeftPage(pages)
    return pages
end

--- Gets the rows of an index page: the visible sections with pages that it lists,
--- in order. The main index lists the top-level sections, a sub-index its section's
--- sub-sections.
---@param catalog table The catalog.
---@param number integer? The index page; the main index when nil.
---@return table[] sections The sections the rows list.
function Pages.GetIndexRows(catalog, number)
    local page = number and catalog.pages and catalog.pages[number]
    local parent = page and page.kind == "index" and page.parent or nil
    local rows = {}
    for _, section in ipairs(parent and parent.sections or catalog.sections) do
        if section.firstPage and #rows < Layouts.INDEX_ROWS then
            rows[#rows + 1] = section
        end
    end

    return rows
end

--- Gets the section a page belongs to.
---@param catalog table The catalog.
---@param number integer The page number.
---@return table? section Nil for the cover and the main index.
function Pages.GetSection(catalog, number)
    local page = catalog.pages[number]
    return page and page.section or nil
end

--- Gets the template a page is inserted with.
---@param catalog table The catalog.
---@param number integer The page number.
---@return string? template Nil for a page that does not exist.
function Pages.GetTemplate(catalog, number)
    local page = catalog.pages[number]
    if not page then return nil end

    if page.kind == "index" then
        return #Pages.GetIndexRows(catalog, number) > Layouts.INDEX_COLUMN and "content_page_double" or "content_page_single"
    end

    return Layouts.Get(page.layout).template
end

--- Gets the focusable slots of a page: { col, row, wide, slot } for each slot with
--- an item, or one per row on the index page.
---@param catalog table The catalog.
---@param number integer The page number.
---@return table[] slots The slots, empty for a page without items.
function Pages.GetFocusSlots(catalog, number)
    local page = catalog.pages[number]
    local slots = {}
    if not page then return slots end

    -- Give an index page one slot per row, in one or two columns
    if page.kind == "index" then
        local rows = #Pages.GetIndexRows(catalog, number)
        local perColumn = rows > Layouts.INDEX_COLUMN and math.ceil(rows / 2) or Layouts.INDEX_COLUMN
        for row = 1, rows do
            slots[#slots + 1] = {
                col = (row - 1) // perColumn,
                row = (row - 1) % perColumn,
                slot = row,
            }
        end

        return slots
    end

    if page.kind ~= "items" then return slots end

    for slotIndex, slot in ipairs(Layouts.Get(page.layout).slots) do
        if type(page.items[slotIndex]) == "table" then
            slots[#slots + 1] = {
                col = slot.col,
                row = slot.row,
                wide = slot.wide,
                slot = slotIndex,
            }
        end
    end

    return slots
end

-- ===================================================================
-- Values
-- ===================================================================

-- Keys the catalog reads from other item database fields than menus do: its
-- description is the item's catalog description, else its description
local CATALOG_FIELDS <const> = {
    catalogDescription = { own = "description", fields = { "catalogDescription", "description" } },
}

--- Gets an item's value for a key: its own, else the game's item database value.
--- catalogDescription falls back to the catalog description, then description.
---@param item table The catalog item.
---@param key string The key.
---@return any value Nil when neither the item nor the game has one.
function Pages.GetValue(item, key)
    local catalogField = CATALOG_FIELDS[key]
    local own = catalogField and catalogField.own or key
    if item[own] ~= nil then return item[own] end

    local info = Pages.GetGameInfo(item)
    if not info then return nil end

    if key == "stats" then
        return info.weaponStats and Pages.GetWeaponStats(info.weaponStats) or nil
    end

    if catalogField then
        for _, field in ipairs(catalogField.fields) do
            if info[field] ~= nil then return info[field] end
        end

        return nil
    end

    return info[key]
end

--- Gets the game's item database data of an item.
---@param item table The catalog item.
---@return table? info Nil without an itemDatabase key, or when the game has no
--- such item.
function Pages.GetGameInfo(item)
    if item.itemDatabase == nil then return nil end

    return ItemDatabase.Lookup(item.itemDatabase) or nil
end

-- How long a catalog picture dictionary may take to load before the item's
-- inventory icon shows instead, as long as the book waits for a spread's images
-- when it opens
local CATALOG_LOAD_MS <const> = 1000

-- When each catalog picture dictionary was first asked for, by dictionary
local catalogRequests = {}

--- Checks whether a catalog picture dictionary failed to load in time, asking for
--- it the first time. A loaded one restarts its timer once released, so a page
--- coming back to it waits again; one that does not exist fails at once.
---@param dict string The texture dictionary.
---@return boolean
local function isCatalogMissing(dict)
    if not Bind.DoesDictExist(dict) then return true end

    if Bind.IsDictReady(dict) then
        catalogRequests[dict] = nil
        return false
    end

    catalogRequests[dict] = catalogRequests[dict] or { since = GetGameTimer() }
    return GetGameTimer() - catalogRequests[dict].since > CATALOG_LOAD_MS
end

--- Checks whether a catalog picture dictionary has run out of time to load since
--- the last call, so the pages showing it switch to the inventory icon.
---@return boolean
function Pages.HasCatalogTimedOut()
    local any = false
    for dict, request in pairs(catalogRequests) do
        if not request.timedOut and GetGameTimer() - request.since > CATALOG_LOAD_MS and not Bind.IsDictReady(dict) then
            request.timedOut = true
            any = true
        end
    end

    return any
end

-- The item database keys and picture sizes we have warned about, as "key|picture"
local unsupported = {}

--- Warns once per item and picture size that the game has no catalog picture of the
--- item of that size, so it shows a picture of another size, which may look
--- stretched.
---@param item table The catalog item.
---@param picture string The game's layout id of the picture, such as
--- "GRID_OF_4_LAYOUT_0".
local function warnUnsupported(item, picture)
    local key = ("%s|%s"):format(tostring(item.itemDatabase), picture)
    if unsupported[key] then return end

    unsupported[key] = true
    Util.Warn("The item has no catalog picture of this size. Showing another, which may look stretched.", {
        { "Item", tostring(item.id) },
        { "Item Database", tostring(item.itemDatabase) },
        { "Picture", picture },
    })
end

--- Gets an item's picture in a page slot: its own image, else the game's catalog
--- picture of the slot's size, else (also when that picture's dictionary does not
--- load) the game's inventory icon.
---@param item table The catalog item.
---@param picture string? The slot's picture, as Layouts names it (slot.picture).
---@return any image Nil when the item has no image and no game data.
function Pages.GetImage(item, picture)
    if item.image ~= nil then return item.image end

    local info = Pages.GetGameInfo(item)
    if not info then return nil end

    local catalogImage, supported = ItemDatabase.GetCatalogImage(info, picture)
    if catalogImage and not supported and picture and picture ~= "ADVERT_FULLPAGE" then
        warnUnsupported(item, picture)
    end

    if catalogImage and not isCatalogMissing(catalogImage[1]) then return catalogImage end

    return info.image
end

local WEAPON_STATS <const> = {
    { key = "power", label = "SHOP_WEAPON_STAT_DAMAGE" },
    { key = "range", label = "SHOP_WEAPON_STAT_RANGE" },
    { key = "fireRate", label = "SHOP_WEAPON_STAT_FIRERATE" },
    { key = "reload", label = "SHOP_WEAPON_STAT_RELOAD" },
    { key = "accuracy", label = "SHOP_WEAPON_STAT_ACCURACY" },
}

--- Gets weapon stats from the item database as catalog stat bars.
---@param weaponStats table The item database's weapon stats.
---@return table[] stats Each { label, value }.
function Pages.GetWeaponStats(weaponStats)
    local stats = {}
    for _, stat in ipairs(WEAPON_STATS) do
        local value = weaponStats[stat.key]
        if type(value) == "table" then
            value = value.value
        end

        stats[#stats + 1] = { label = Util.GetGameText(stat.label), value = value or 0 }
    end

    return stats
end

--- Formats a cash amount as its text, its dollars and its cents.
---@param amount number The amount in dollars.
---@return string text The amount as the game shows it.
---@return string dollars The whole dollars.
---@return string cents The cents, two digits.
local function formatAmount(amount)
    local dollars, cents = Format.SplitMoneyTexts(amount)
    return Format.GetGameNumber("CASH_STRING", Format.ToCents(amount)) or "", dollars, cents
end

--- Formats the old price the game shows beside a sale price.
---@param price table The item's price, with a numeric `was`.
---@return string text
local function formatWas(price)
    local was = type(price.gold) == "number" and tostring(math.floor(price.was)) or formatAmount(price.was)
    local text = Util.GetGameString("CAT_OLD_PRICE", "WAS ~1$~")
        :gsub("~1%$~", function()
            return was
        end)
        :gsub("~1~", function()
            return was
        end)
    return text
end

--- Lets the fields a price names itself win over the ones worked out from its
--- amounts.
---@param shown table The formatted price, changed in place.
---@param price table The item's price.
local function applyOwnFields(shown, price)
    if price.dollars ~= nil then
        shown.dollars = Util.GetTextString(price.dollars)
    end

    if price.cents ~= nil then
        shown.cents = Util.GetTextString(price.cents)
    end

    if price.symbol ~= nil then
        shown.symbol = price.symbol == true
    end

    if price.wasText ~= nil then
        shown.was = Util.GetTextString(price.wasText)
    end

    if price.rankText ~= nil then
        shown.rank = Util.GetTextString(price.rankText)
    end

    if price.label ~= nil then
        shown.label = Util.GetTextString(price.label)
    elseif shown.text ~= "" and price.text == nil then
        shown.label = Util.GetGameString("SHOP_PRICE", "Price")
    end
end

--- Formats a price as the catalog shows it.
---@param price table? The item's price.
---@return table shown { text, dollars, cents, symbol, was, tokens, rank, label }
function Pages.FormatPrice(price)
    local shown = {
        text = "",
        dollars = "",
        cents = "",
        symbol = false,
        was = "",
        tokens = nil,
        rank = "",
        label = "",
    }
    if type(price) ~= "table" then return shown end

    -- Work the amounts out
    if price.text ~= nil then
        shown.text = Util.GetTextString(price.text)
        shown.dollars = shown.text
    elseif type(price.gold) == "number" then
        shown.text = tostring(math.floor(price.gold))
        shown.dollars = shown.text
    elseif type(price.cash) == "number" then
        shown.text, shown.dollars, shown.cents = formatAmount(price.cash)
        shown.symbol = true
    end

    if type(price.was) == "number" then
        shown.was = formatWas(price)
    end

    if type(price.tokens) == "number" and price.tokens > 0 then
        shown.tokens = tostring(math.floor(price.tokens))
    end

    local rank = NativeLib.Details.ReadRank(price.rank)
    if rank then
        shown.rank = ("RANK %d"):format(math.floor(rank))
    end

    applyOwnFields(shown, price)
    return shown
end

-- ===================================================================
-- Writing
-- ===================================================================

--- Writes a picture's dictionary and texture as strings, as the game does, or empty
--- strings for none.
---@param writer table The container's writer.
---@param dictField string The field for the texture dictionary.
---@param textureField string The field for the texture.
---@param image any The picture.
local function writePicture(writer, dictField, textureField, image)
    local dict, texture = Util.ReadImage(image)
    if dict and not Bind.IsDictReady(dict) then
        dict = nil
    end

    writer:WriteRaw(dictField, dict or "")
    writer:WriteRaw(textureField, dict and texture or "")
end

--- Writes up to six stat bars under an item.
---@param writer table The item container's writer.
---@param stats table[]? The stats, each { label, value, potential }.
local function writeStats(writer, stats)
    for index = 0, 5 do
        local stat = type(stats) == "table" and stats[index + 1] or nil
        local child = writer:GetChild("stat" .. index)
        local value = stat and Util.Clamp(tonumber(stat.value) or 0, 0, 100) or 0
        local potential = stat and Util.Clamp(tonumber(stat.potential) or 0, 0, 100) or 0
        child:WriteLabel("statLabel", stat and stat.label or nil)
        child:WriteInt("invertedCurrentStat", 100 - value)
        child:WriteInt("invertedPotentialStat", potential > 0 and 100 - potential or 0)
    end
end

--- Writes one item into its slot's container.
---@param writer table The Item<k> container.
---@param slot table The layout's slot.
---@param item table? The catalog item; nil for an empty slot.
---@param selected boolean Whether the item is focused.
local function writeItem(writer, slot, item, selected)
    item = item or {}

    local price = Pages.FormatPrice(Pages.GetValue(item, "price"))
    local label = Util.GetTextString(Pages.GetValue(item, "label"))
    local image = Pages.GetImage(item, slot.picture)

    writer:WriteBool("IsSelected", selected)
    if Bind.fields[writer:GetPath("Hovered")] == nil then
        writer:WriteBool("Hovered", false)
    end

    -- The template's lines no game page fills, and the inspection camera's request
    writer:WriteRaw("Debug", Util.GetTextString(item.debug or nil))
    writer:WriteRaw("ItemSelection", Util.GetTextString(item.selection or nil))
    writer:WriteBool("IsFocused", item.inspect == true)

    if slot.kind == "advert" or (slot.kind == "image" and item.advert) then
        writePicture(writer, "AdvertTextureDictionary", "AdvertTextureName", item.advert or image)
        writer:WriteRaw("TextureDictionary", "")
        writer:WriteRaw("TextureName", "")
    else
        writePicture(writer, "TextureDictionary", "TextureName", image)
    end

    if slot.kind == "grid" then
        writer:WriteRaw("Header", Util.GetTextString(Pages.GetValue(item, "brand")))
        writer:WriteRaw("SubHeader", label)
        writer:WriteRaw("Description", Util.GetTextString(Pages.GetValue(item, "catalogDescription")))
        writer:WriteRaw("ItemPrice", price.text)
        -- Move the price label up to the rank line when a lock stamp sits on it, as the
        -- game does, unless the rank line shows the rank
        local covered = NativeCatalog.Stamps.HasLabelStamp(item)
        writer:WriteRaw("PriceLabel", covered and "" or price.label)
        writer:WriteRaw("ItemOldPrice", price.tokens and price.was ~= "" and (price.was .. " |") or price.was)
        writer:WriteBool("ItemTokenVisible", price.tokens ~= nil)
        writer:WriteRaw("ItemTokenPrice", price.tokens or "")
        writer:WriteRaw("ItemRank", (covered and price.rank == "") and price.label or price.rank)
    elseif slot.kind == "single" then
        writer:WriteRaw("ItemName", label)
        writer:WriteBool("ItemDollarSymbolVisible", price.symbol)
        writer:WriteRaw("ItemPriceDollar", price.dollars)
        writer:WriteRaw("ItemPriceCents", price.cents)
        writer:WriteRaw("ItemOldPrice", price.was)
        writer:WriteRaw("ItemRank", price.rank)
        writeStats(writer, Pages.GetValue(item, "stats"))
        if slot.horse then
            writer:WriteRaw("ItemSubHeader", Util.GetTextString(item.subtitle))
            writer:WriteBool("ItemTokenVisible", price.tokens ~= nil)
            writer:WriteRaw("ItemTokenPrice", price.tokens or "")
        end
    elseif slot.kind == "image" then
        writer:WriteRaw("ItemName", label)
    end
end

--- Asks for the texture dictionaries a page shows.
---@param catalog table The catalog.
---@param number integer The page number.
---@return table<string, true> dicts The dictionaries asked for.
function Pages.RequestTextures(catalog, number)
    local dicts = {}
    local page = catalog.pages[number]
    if not page then return dicts end

    --- Asks for an image's texture dictionary.
    ---@param image any The image.
    local function requestImage(image)
        local dict = Util.ReadImage(image)
        if dict then
            Bind.IsDictReady(dict)
            dicts[dict] = true
        end
    end

    requestImage(page.picture)
    requestImage(page.advert)
    if page.kind == "index" then
        requestImage(INDEX_TEXTURE)
        requestImage(INDEX_DOUBLE_TEXTURE)
    end

    local slots = Layouts.Get(page.layout) and Layouts.Get(page.layout).slots or {}
    for slotIndex, item in pairs(page.items) do
        if type(item) == "table" then
            requestImage(Pages.GetImage(item, slots[slotIndex] and slots[slotIndex].picture))
            requestImage(item.advert)
        end
    end

    return dicts
end

--- Writes the index page.
---@param catalog table The catalog.
---@param number integer The page number.
---@param focus integer? The focused row.
---@param bottom boolean Whether to write the bottom sheet's copy.
local function writeIndex(catalog, number, focus, bottom)
    local base = Pages.GetPath(number, bottom)
    local page = Bind.CreateWriter(base .. ".Page")
    local rows = Pages.GetIndexRows(catalog, number)
    local double = #rows > Layouts.INDEX_COLUMN
    local texture = double and INDEX_DOUBLE_TEXTURE or INDEX_TEXTURE
    writePicture(page, "TextureDictionary", "TextureName", texture)
    local header = Util.GetTextString(catalog.title or Util.GetGameString("CAT_HEADER", "Wheeler, Rawson & Co."))
    local parent = catalog.pages[number].parent
    if parent then
        header = header .. " - " .. Util.GetTextString(parent.label)
    end

    page:WriteRaw("PageHeader", header)
    page:WriteRaw("PageTitle", Util.GetTextString(catalog.indexTitle or Util.GetGameString("CAT_TABLE_CONTENTS", "Table of Contents")))

    -- Clear the two row lists the first time the page is written
    local perColumn = double and math.ceil(#rows / 2) or Layouts.INDEX_COLUMN
    local listPaths = {
        base .. ".Page.ContentPageItemsList0",
        base .. ".Page.ContentPageItemsList1",
    }
    catalog.indexBuilt = catalog.indexBuilt or {}
    local built = catalog.indexBuilt[base]
    if not built then
        for _, listPath in ipairs(listPaths) do
            Bind.MarkList(listPath)
            Bind.ClearList(listPath)
        end
    end

    -- Write each row, inserting it into its column's list the first time
    for row, section in ipairs(rows) do
        local rowPath = ("%s.Page.ContentPageItemsData.Item%d"):format(base, row - 1)
        local writer = Bind.CreateWriter(rowPath)
        local column = (row - 1) // perColumn
        local isLast = row == #rows or (row % perColumn) == 0
        writer:WriteRaw("Text", Util.GetTextString(section.label))
        writer:WriteBool("Selected", focus == row)
        writer:WriteBool("Divider", not isLast)
        if Bind.fields[writer:GetPath("Hovered")] == nil then
            writer:WriteBool("Hovered", false)
        end

        if not built then
            Bind.Insert(listPaths[column + 1], rowPath, "content_page_list_item", (row - 1) % perColumn)
        end
    end

    catalog.indexBuilt[base] = true
end

--- Writes one sheet's copy of a page's entry.
---@param catalog table The catalog.
---@param number integer The page number.
---@param focus integer? The focused slot.
---@param bottom boolean Whether to write the bottom sheet's copy.
local function writeCopy(catalog, number, focus, bottom)
    local page = catalog.pages[number]
    local base = Pages.GetPath(number, bottom)
    if page.kind == "index" then
        writeIndex(catalog, number, focus, bottom)
        return
    end

    local section = Pages.GetSection(catalog, number)
    local header = Util.GetTextString(catalog.title or Util.GetGameString("CAT_HEADER", "Wheeler, Rawson & Co."))
    if section then
        header = header .. " - " .. Util.GetTextString(section.label)
    end

    Bind.CreateWriter(base .. ".Page"):WriteRaw("PageHeader", header)

    -- Write a page without items as its picture
    local layout = Layouts.Get(page.layout)
    if page.kind ~= "items" then
        local writer = Bind.CreateWriter(base .. ".Item0")
        writePicture(writer, "TextureDictionary", "TextureName", page.picture)
        writer:WriteRaw("ItemName", "")
        writer:WriteBool("IsSelected", false)
        return
    end

    -- Write each slot's item, where an advert slot is a picture with nothing to focus
    for slotIndex, slot in ipairs(layout.slots) do
        local item = page.items[slotIndex]
        if slot.kind == "advert" then
            item = { advert = page.advert }
        end

        writeItem(Bind.CreateWriter(("%s.Item%d"):format(base, slotIndex - 1)), slot, item, focus == slotIndex)
    end
end

--- Writes a page's entry, both sheets' copies. Writing again only changes what
--- changed.
---@param catalog table The catalog.
---@param number integer The page number.
---@param focus integer? The focused slot on this page (index row on the index
--- page).
function Pages.Write(catalog, number, focus)
    if not catalog.pages[number] then return end

    writeCopy(catalog, number, focus, false)
    writeCopy(catalog, number, focus, true)
end

--- Removes a page's entry and everything cached under it.
---@param catalog table The catalog.
---@param number integer The page number.
function Pages.Release(catalog, number)
    for _, bottom in ipairs({ false, true }) do
        local path = Pages.GetPath(number, bottom)
        Bind.Remove(path)
        if catalog.indexBuilt then
            catalog.indexBuilt[path] = nil
        end
    end
end

--- Checks whether the UI marks a slot of a page as hovered by the mouse.
---@param catalog table The catalog.
---@param number integer The page number.
---@param slot integer The slot, or the row on an index page.
---@param bottom boolean Whether to read the bottom sheet's copy.
---@return boolean
function Pages.IsHovered(catalog, number, slot, bottom)
    local page = catalog.pages[number]
    if not page then return false end

    local base = Pages.GetPath(number, bottom)
    local path
    if page.kind == "index" then
        path = ("%s.Page.ContentPageItemsData.Item%d"):format(base, slot - 1)
    else
        path = ("%s.Item%d"):format(base, slot - 1)
    end

    local handle = Bind.containers[path]
    if not Bind.IsValid(handle) then return false end

    return Databinding.ReadDataBoolFromParent(handle, "Hovered")
end
