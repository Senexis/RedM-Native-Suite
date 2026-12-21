-- Loads native-lib into a resource's server side. In the resource's
-- fxmanifest.lua:
--     dependency "native-lib"
--     server_script "@native-lib/server/init.lua"
-- Everything lands in the NativeLib global; nothing else becomes a global

local source <const> = LoadResourceFile("native-lib", "shared/loader.lua")
if not source then
    error(("[%s] native-lib isn't installed or isn't started before this resource."):format(GetCurrentResourceName()), 0)
end

load(source, "@@native-lib/shared/loader.lua", "t")()("server")
