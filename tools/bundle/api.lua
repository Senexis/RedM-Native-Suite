-- Loads native suite APIs into a resource, from the all-in-one bundle. The bundle
-- provides every suite resource's name, so "@native-shop/client/api.lua" in a
-- resource's manifest runs this file (the bundle's client/api.lua) instead, and so
-- does every other API include. It reads which APIs the resource's manifest lists
-- for this side and runs each one from its folder in the bundle, once.
-- tools/bundle.lua builds a client and a server copy from this file

local BUNDLE <const> = "native-suite"
local SIDE <const> = "client"

-- Each API's folder in the bundle and the global it makes, by resource
local APIS <const> = {}

local resource = GetCurrentResourceName()
local pattern = "^@([^/]+)/" .. SIDE .. "/api%.lua$"

for _, key in ipairs({ "shared_script", SIDE .. "_script" }) do
    for index = 0, GetNumResourceMetadata(resource, key) - 1 do
        local name = (GetResourceMetadata(resource, key, index) or ""):match(pattern)
        local api = name and APIS[name]

        -- Run each listed API once, though every one of them runs this file
        if api and rawget(_G, api.global) == nil then
            local path = ("%s%s/api.lua"):format(api.folder, SIDE)
            local source = LoadResourceFile(name, path) or LoadResourceFile(BUNDLE, path)
            if not source then
                error(("[NativeSuite] Error: The bundle has no %s API for '%s'. Is %s started before this resource?"):format(SIDE, name, BUNDLE), 0)
            end

            load(source, ("@@%s/%s/api.lua"):format(name, SIDE), "t")()
        end
    end
end
