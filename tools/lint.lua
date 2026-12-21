-- Lints the repository's Lua files with luacheck (.luacheckrc). Run from the repo
-- root:
--   lua5.4 tools/lint.lua               lint every file
--   lua5.4 tools/lint.lua a.lua b.lua   lint only these files
--
-- luacheck reads plain Lua, so each file goes through tests/mocks/cfxlua.lua
-- first, which turns CfxLua's `name` hashes into numbers without moving any line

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

--- Lists the files to lint: the given paths, or else every tracked Lua file. The
--- fxmanifest files are left out: they are declarative (see exclude_files in
--- .luacheckrc).
---@param paths string[] The command line's paths; none means every file.
---@return string[] files
local function listFiles(paths)
    local files = {}
    for _, path in ipairs(#paths > 0 and paths or lines("git ls-files '*.lua'")) do
        if not path:find("fxmanifest%.lua$") then
            files[#files + 1] = path
        end
    end

    return files
end

local files = listFiles(arg)

local failed = 0
for _, path in ipairs(files) do
    local luacheck = assert(io.popen(("luacheck - --filename %q --formatter plain --codes"):format(path), "w"))
    luacheck:write(CfxLua.toPlainLua(read(path)))
    if not luacheck:close() then
        failed = failed + 1
    end
end

print(("%d files checked, %d with warnings"):format(#files, failed))
if failed > 0 then
    os.exit(1)
end
