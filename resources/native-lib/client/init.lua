-- Loads native-lib into a resource's client side. In the resource's
-- fxmanifest.lua:
--     dependency "native-lib"
--     client_script "@native-lib/client/init.lua"
-- Everything lands in the NativeLib global; nothing else becomes a global

local source <const> = LoadResourceFile("native-lib", "shared/loader.lua")
if not source then
    -- native-lib is started without its files on this client: dep_guard.lua reports
    -- that
    if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
        return
    end

    error(("[%s] native-lib isn't installed or isn't started before this resource."):format(GetCurrentResourceName()), 0)
end

load(source, "@@native-lib/shared/loader.lua", "t")()("client")
