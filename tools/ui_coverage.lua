-- Lists the lines in resources/ that write a UI datastore field and that no test
-- runs. Record the lines first, then report:
--   lua5.4 tests/run.lua --coverage coverage.txt
--   lua5.4 tools/ui_coverage.lua coverage.txt [--strict] [files...]
-- Without files it reads the client-side Lua of `git ls-files resources`;
-- --strict exits 1 on a gap

local coverageFile = arg[1]
if not coverageFile then
    io.stderr:write("usage: lua5.4 tools/ui_coverage.lua <coverage file> [--strict] [files...]\n")
    os.exit(2)
end

local strict = false
local files = {}
for index = 2, #arg do
    if arg[index] == "--strict" then
        strict = true
    else
        files[#files + 1] = arg[index]
    end
end

if #files == 0 then
    local list = assert(io.popen("git ls-files resources"))
    for path in list:lines() do
        -- Server scripts never reach the client datastore
        local client = not path:find("/server/") and not path:find("fxmanifest%.lua$")
        if path:find("%.lua$") and client then
            files[#files + 1] = path
        end
    end
    list:close()
end

local hits = {}
for line in io.lines(coverageFile) do
    hits[line] = true
end

-- Calls that write a field; a line defining one of these is no write. The
-- set( and setText( helpers are bare locals, so x.set( and x:set( don't count
local WRITES <const> = {
    "Bind%.Set%(",
    "Bind%.ForceSet%(",
    ":Write%u%a*%(",
    "%f[%w_.:]set%(",
    "%f[%w_.:]setText%(",
    "Databinding%a*AddData%a*%(",
    "Databinding%a*WriteData%a*%(",
}

--- Tells whether a source line writes a datastore field.
---@param text string
---@return boolean
local function writesField(text)
    if text:find("^%s*%-%-") or text:find("function") then return false end
    for _, pattern in ipairs(WRITES) do
        if text:find(pattern) then return true end
    end
    return false
end

local total = 0
local missed = 0
local byFile = {}
for _, path in ipairs(files) do
    local number = 0
    for text in io.lines(path) do
        number = number + 1
        if writesField(text) then
            total = total + 1
            if not hits[path .. ":" .. number] then
                missed = missed + 1
                byFile[path] = byFile[path] or {}
                table.insert(byFile[path], ("%d: %s"):format(number, text:gsub("^%s+", "")))
            end
        end
    end
end

local paths = {}
for path in pairs(byFile) do
    paths[#paths + 1] = path
end
table.sort(paths)

for _, path in ipairs(paths) do
    print(("%s (%d)"):format(path, #byFile[path]))
    for _, entry in ipairs(byFile[path]) do
        print("  " .. entry)
    end
end

print(("%d of %d field writes run in a test (%.1f%%)"):format(total - missed, total, total > 0 and (total - missed) * 100 / total or 100))
if strict and missed > 0 then
    os.exit(1)
end
