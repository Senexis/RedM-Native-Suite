-- Loads the library into the Lua state of the resource that runs this file: reads
-- each module file of native-lib with LoadResourceFile and runs it, in the order
-- shared/files.lua gives. client/init.lua and server/init.lua run it with their
-- side

local LIBRARY <const> = "native-lib"

--- Reads and runs one of the library's files.
---@param path string The file's path in native-lib.
---@return any result What the file returned.
local function run(path)
    local source = LoadResourceFile(LIBRARY, path)
    if not source then
        error(("[%s] native-lib is missing %s. Is native-lib started before this resource?"):format(GetCurrentResourceName(), path), 0)
    end

    local chunk, reason = load(source, ("@@%s/%s"):format(LIBRARY, path), "t")
    if not chunk then
        error(reason, 0)
    end
    return chunk()
end

--- Loads every module for one side, unless this resource already has the library.
---@param side string "client" or "server".
return function(side)
    if NativeLib then return end

    local files = run("shared/files.lua")
    for _, path in ipairs(files.shared) do
        run(path)
    end

    for _, path in ipairs(files[side]) do
        run(path)
    end
end
