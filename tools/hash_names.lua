-- Writes resources/native-shop/client/names/catalog.lua from a dump of the game's
-- catalog (an XML file of the item database), so logs show the game's names for
-- item, category, tag, menu and page hashes. The file is for your own server only:
-- it is not part of the repository (.gitignore keeps it out). Run from the repo
-- root:
--   lua5.4 tools/hash_names.lua path/to/catalog_mp.xml

local source = arg[1]
if not source then
    io.stderr:write("usage: lua5.4 tools/hash_names.lua path/to/catalog.xml\n")
    os.exit(1)
end

-- Every element text that is a name: upper case letters, digits and underscores.
-- Hex hashes (0x...) are left out; they have no name to show
local names = {}
local seen = {}
for line in io.lines(source) do
    for name in line:gmatch(">([A-Z][A-Z0-9_]+)<") do
        if not seen[name] then
            seen[name] = true
            names[#names + 1] = name
        end
    end
end

table.sort(names)

os.execute("mkdir -p native-shop/client/names")
local out = assert(io.open("resources/native-shop/client/names/catalog.lua", "w"))
out:write("-- Written by tools/hash_names.lua from a catalog dump. Not part of the repository.\n")
out:write("HashNames.add({\n")
for _, name in ipairs(names) do
    out:write(('    "%s",\n'):format(name))
end

out:write("})\n")
out:close()
print(("wrote %d names to native-shop/client/names/catalog.lua"):format(#names))
