-- The native-shop fixture: starts the core as a server with one player runs
-- it, with native-lib's service first and the core's server side

local NativeShop = {}

-- The core's server files, which start along with its client side
local SERVER_FILES <const> = {
    "resources/native-lib/server/init.lua",
    "resources/native-shop/server/translations.lua",
    "resources/native-shop/server/api.lua",
    "resources/native-shop/server/permissions.lua",
}

--- Starts native-shop: native-lib's service unless it runs, the core's server
--- side, then the client files given.
---@param Mock table The mock, from require("mocks").
---@param files string[] The core's client files, relative to the repo root.
---@param start function? Starts a resource; Mock.start when nil.
---@return table env The core's client globals.
function NativeShop.Start(Mock, files, start)
    start = start or Mock.start

    -- The library's service runs before the core, as the core's manifest
    -- depends on it
    local library = Mock.resources["native-lib"]
    if not (library and library.started) then
        start("native-lib", { "resources/native-lib/service/client.lua" })
    end

    Mock.startServer("native-shop", SERVER_FILES)
    return start("native-shop", files)
end

--- Makes Mock.start start native-shop with NativeShop.Start, and every other
--- resource as before.
---@param Mock table The mock, from require("mocks").
function NativeShop.Install(Mock)
    local start = Mock.start
    Mock.start = function(name, files)
        if name == "native-shop" then return NativeShop.Start(Mock, files, start) end
        return start(name, files)
    end
end

return NativeShop
