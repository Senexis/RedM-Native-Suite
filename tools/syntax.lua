-- Compiles every Lua file of the repository, to catch a parse error in a file no
-- test loads (such as an example's server scripts). Run from the repo root:
--   lua5.4 tools/syntax.lua               check every file
--   lua5.4 tools/syntax.lua a.lua b.lua   check only these files
--
-- Each file goes through tests/mocks/cfxlua.lua first, which turns CfxLua's `name`
-- hashes into numbers without moving any line, so the line numbers match

package.path = "tests/?.lua;" .. package.path
local CfxLua = require("mocks.cfxlua")

--- Runs a shell command and returns its output lines.
---@param command string
---@return string[]
local function lines(command)
    local out = {}
    local pipe = assert(io.popen(command))
    for line in pipe:lines() do
        out[#out + 1] = line
    end

    pipe:close()
    return out
end

--- Reads a whole file.
---@param path string
---@return string
local function read(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("a")
    file:close()
    return source
end

local files = #arg > 0 and arg or lines('git ls-files "*.lua"')
local failed = 0
for _, path in ipairs(files) do
    local _, problem = load(CfxLua.toPlainLua(read(path)), "@" .. path, "t", {})
    if problem then
        failed = failed + 1
        print(problem)
    end
end

print(("%d files compiled, %d with errors"):format(#files, failed))
if failed > 0 then
    os.exit(1)
end
