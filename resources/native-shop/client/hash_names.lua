-- The game's names for its item database hashes, for logs
-- We know the names of our enums in client/enums/ (menu types, page layouts,
-- texture and tag types, item tags and groups, shop types)
-- We know any other name (items, categories, menu and page keys) only when a names
-- file in client/names/ adds it
-- tools/hash_names.lua writes one from a catalog dump, for your own use only, as
-- it is not part of the repository

local Enum <const> = NativeLib.Enum
local Util <const> = NativeLib.Util
local PageFlags <const> = NativeShop.PageFlags
local MenuViewFlags <const> = NativeShop.MenuViewFlags

---@class HashNames
---@field names string[] The names that names files added.
---@field byHash table<integer, string>? Each added name by its unsigned hash,
--- built when first needed.
local HashNames = { names = {}, byHash = nil }
NativeShop.HashNames = HashNames

--- Adds names the logs can show for their hashes.
---@param names string[] The names to add.
function HashNames.Add(names)
    for _, name in ipairs(names) do
        table.insert(HashNames.names, name)
    end

    HashNames.byHash = nil
end

--- Gets the name of a hash, or the hash as 0x and eight hex digits when no name is
--- known.
---@param hash integer? The hash. Nil and 0 read as "none".
---@return string name
function HashNames.GetName(hash)
    if not hash or hash == 0 then return "none" end

    for _, enum in ipairs(Enum.all) do
        local name = enum:GetName(hash)
        if name then return name end
    end

    if not HashNames.byHash then
        HashNames.byHash = {}
        for _, name in ipairs(HashNames.names) do
            HashNames.byHash[Util.ToUnsigned(joaat(name))] = name
        end
    end

    return HashNames.byHash[Util.ToUnsigned(hash)] or ("0x%08X"):format(Util.ToUnsigned(hash))
end

--- Gets the names of a list of hashes, or of { tag, type } pairs, joined with
--- commas.
---@param hashes table The hashes, or { tag, type } pairs.
---@return string names The names, or "none" for an empty list.
function HashNames.GetNames(hashes)
    local names = {}
    for _, hash in ipairs(hashes) do
        names[#names + 1] = HashNames.GetName(type(hash) == "table" and (hash.tag or hash[1]) or hash)
    end

    return #names > 0 and table.concat(names, ", ") or "none"
end

--- Gets the names of a menu's or page's flags, joined with "|", with any unknown
--- bits as a number.
---@param flags integer The flags.
---@param page boolean? Whether they are a page's flags (else a menu's).
---@return string names
function HashNames.GetFlagNames(flags, page)
    return (page and PageFlags or MenuViewFlags):GetFlagNames(flags or 0)
end
