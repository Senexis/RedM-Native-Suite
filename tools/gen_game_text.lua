-- Writes tests/mocks/game_text.lua, the game's text for every key the resources
-- show with NativeShop.GetGameText or Util.GetGameText, so the mock reads the same
-- text as the game. The game's text file itself stays out of the repo; only the
-- texts the code uses are written. Run from the repo root:
--   lua5.4 tools/gen_game_text.lua path/to/global.txt path/to/shop.txt

if not arg[1] then
    io.stderr:write("usage: lua5.4 tools/gen_game_text.lua path/to/global.txt [more text files]\n")
    os.exit(1)
end

local FOLDERS = {
    "resources/native-lib",
    "resources/native-shop",
    "resources/native-catalog",
    "resources/native-roles",
    "resources/[examples]",
}
local OUTPUT = "tests/mocks/game_text.lua"

--- Gets every key the resources pass to GetGameText, sorted.
---@return string[]
local function usedKeys()
    local found = {}
    for _, folder in ipairs(FOLDERS) do
        local files = assert(io.popen(("find %q -name '*.lua'"):format(folder)))
        for path in files:lines() do
            local file = assert(io.open(path, "r"))
            for key in file:read("a"):gmatch('GetGameText%(%s*"([%w_]+)"%s*%)') do
                found[key] = true
            end

            file:close()
        end

        files:close()
    end

    local keys = {}
    for key in pairs(found) do
        keys[#keys + 1] = key
    end

    table.sort(keys)
    return keys
end

--- Gets the game's texts by key, from every text file given.
---@return table<string, string>
local function readTexts()
    local texts = {}
    for _, source in ipairs(arg) do
        local file = assert(io.open(source, "r"))
        for line in file:lines() do
            local key, text = line:gsub("^\239\187\191", ""):gsub("\r$", ""):match("^([%w_]+) = (.*)$")
            if key then
                texts[key] = text
            end
        end

        file:close()
    end

    return texts
end

local texts = readTexts()
local lines = {
    "-- The game's text for each key the resources show with GetGameText. Written by",
    "-- tools/gen_game_text.lua; run it again after adding a key.",
    "",
    "return {",
}

for _, key in ipairs(usedKeys()) do
    local text = texts[key]
    if text then
        lines[#lines + 1] = ("    %s = %q,"):format(key, text)
    else
        io.stderr:write(("no text for %s\n"):format(key))
    end
end

lines[#lines + 1] = "}"
local file = assert(io.open(OUTPUT, "w"))
file:write(table.concat(lines, "\n"), "\n")
file:close()
print(("wrote %s"):format(OUTPUT))
