-- The catalog's reads of the game's item database (ITEMDATABASE): an
-- itemDatabase item's brand, catalog description, Read lines and catalog
-- pictures. The reads are native-lib's (NativeLib.ItemDatabase); the pictures by
-- page layout are the catalog's own

local Util <const> = NativeLib.Util
local PageLayouts <const> = NativeLib.Enums.PageLayouts

---@class ItemDatabase
---@field dicts table<string, boolean> The icon dictionaries asked for, by name:
--- the library's.
local ItemDatabase = {
    dicts = NativeLib.ItemDatabase.dicts,
    Lookup = NativeLib.ItemDatabase.Lookup,
}
NativeCatalog.ItemDatabase = ItemDatabase

local ADVERT <const> = Util.ToUnsigned(`CI_CATEGORY_ADVERT`)

-- The texture dictionary of the catalog's pictures. An item's catalog dictionary
-- is the texture of its texture entry whose dictionary is this one, and in it
-- each page layout has a picture named after the layout
local ITEM_TEXTURES <const> = Util.ToUnsigned(`ITEM_TEXTURES`)

--- Checks whether an item has a catalog picture drawn for a page layout. On any
--- other layout its picture is stretched or misshapen.
---@param info table The item's item database data.
---@param layout string The game's layout id, such as "GRID_OF_4_LAYOUT_0".
---@return boolean
function ItemDatabase.HasLayoutPicture(info, layout)
    if not info or not info.catalogDict then return false end

    local wanted = Util.GetHash(layout)
    for _, texture in ipairs(info.textures) do
        if texture.type == wanted then return true end
    end

    return false
end

--- Gets the item's picture for a catalog page layout, found as the game's catalog
--- finds it. Adverts fall back to GRID_OF_4_LAYOUT_0, the rest to ITEM_MONEY.
---@param info table The item's item database data.
---@param layout string? The game's layout id, such as "GRID_OF_4_LAYOUT_0".
---@return table? image { dict, texture }, or nil when the item has no catalog
--- dictionary.
---@return boolean supported Whether the picture is drawn for that layout; when
--- not, it is the picture of another layout and may look stretched.
function ItemDatabase.GetCatalogImage(info, layout)
    if not info or not info.catalogDict then return nil, false end

    -- Find the texture entry of the layout
    local wanted = layout and Util.GetHash(layout)
    local found
    for _, texture in ipairs(info.textures) do
        if wanted and texture.type == wanted then
            found = texture
            break
        end
    end

    -- Fall back to the ITEM_TEXTURES entry
    local supported = found ~= nil
    if not found then
        for _, texture in ipairs(info.textures) do
            if texture.dict and Util.GetHash(texture.dict) == ITEM_TEXTURES then
                found = texture
                break
            end
        end
    end

    -- Name the picture after the entry's layout, else the fallback
    local name = found and PageLayouts:GetCatalog(found.type) and PageLayouts:GetName(found.type)
    if not name then
        name = info.category == ADVERT and "GRID_OF_4_LAYOUT_0" or "ITEM_MONEY"
    end

    return { info.catalogDict, name }, supported
end

--- Gets the item's catalog pictures for other resources: for each book layout the
--- game draws it for, the picture its slots show there.
---@param info table The item's item database data.
---@return table? pictures { dict, texture } by book layout name (grid4, single1,
--- ...); nil when the item has no catalog pictures.
function ItemDatabase.GetPictures(info)
    if not info or not info.catalogDict then return nil end

    local pictures = {}
    for name in pairs(NativeCatalog.Layouts.byName) do
        local image, supported = ItemDatabase.GetCatalogImage(info, NativeCatalog.Layouts.GetPicture(name))
        if supported then
            pictures[name] = image
        end
    end

    return pictures
end

--- Describes what the game gave for an item, as one line for debug warnings.
---@param info table The item's item database data.
---@return string text The description, on one line.
local function describe(info)
    local textures = {}
    for _, texture in ipairs(info.textures) do
        textures[#textures + 1] = ("%s/%s (type 0x%s)"):format(tostring(texture.dict), tostring(texture.texture), Util.ToHex(texture.type or 0))
    end

    local picture = ItemDatabase.GetCatalogImage(info, "GRID_OF_4_LAYOUT_0")
    return ("label %q, brand %q, catalog description %q, read lines: %d, textures: %s, catalog picture (grid4): %s"):format(tostring(info.label), tostring(info.brand), tostring(info.catalogDescription), #(info.readLines or {}), #textures > 0 and table.concat(textures, "; ") or "none", picture and (picture[1] .. "/" .. picture[2]) or "none")
end

--- Prints what the game gave for each of a catalog's item database items, and
--- the catalog picture each one shows, when debug warnings are on.
---@param catalog table The catalog.
function ItemDatabase.DumpCatalog(catalog)
    if not Util.IsDebug(catalog.owner) then return end

    -- Sort the item ids, so the lines come in the same order every time
    local ids = {}
    for id in pairs(catalog.items or {}) do
        ids[#ids + 1] = id
    end

    table.sort(ids, function(first, second)
        return tostring(first) < tostring(second)
    end)

    -- Print what the game gave for each item, or that it has no such item
    for _, id in ipairs(ids) do
        local entry = catalog.items[id]
        local info = entry.item.itemDatabase ~= nil and ItemDatabase.Lookup(entry.item.itemDatabase)
        if info then
            Util.DebugWarn(catalog.owner, ("The game gave this data for item '%s'."):format(tostring(id)), {
                { "Catalog", catalog.key },
                { "Game Data", describe(info) },
            })
        elseif entry.item.itemDatabase ~= nil then
            Util.DebugWarn(catalog.owner, ("The game has no item '%s' for the itemDatabase key."):format(tostring(entry.item.itemDatabase)), {
                { "Catalog", catalog.key },
                { "Item", tostring(id) },
            })
        end
    end
end
