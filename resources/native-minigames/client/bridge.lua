-- The core's side of the API, with one export for each call api.lua makes. Every
-- call is made as the calling resource: the table it opens is its own

local Consumers <const> = NativeLib.Consumers
local Table <const> = NativeMinigames.Table
local Fillet <const> = NativeMinigames.Fillet

Consumers.AddExports()

exports("Open", function(game, set)
    return Table.Open(game, set, Consumers.GetCaller())
end)

exports("Close", function()
    local session = Table.session
    if not session or session.owner ~= Consumers.GetCaller() then return false end

    Table.Close()
    return true
end)

exports("GetOpen", function()
    local session = Table.session
    if not session then return nil end
    return { game = session.game, set = session.set, owner = session.owner }
end)

exports("GetLimits", function()
    return Table.GetLimits()
end)

exports("SetKey", function(id, key, value)
    return Table.Set(id, key, value, Consumers.GetCaller())
end)

exports("GetKey", function(id, key)
    return Table.Get(id, key)
end)

exports("OpenFillet", function(entity)
    return Fillet.Open(entity, Consumers.GetCaller())
end)

exports("CloseFillet", function()
    local session = Fillet.session
    if not session or session.owner ~= Consumers.GetCaller() then return false end

    Fillet.Close()
    return true
end)

exports("GetOpenFillet", function()
    local session = Fillet.session
    if not session then return nil end
    return { entity = session.entity, owner = session.owner }
end)

exports("SetFilletKey", function(index, key, value)
    return Fillet.Set(index, key, value, Consumers.GetCaller())
end)

exports("GetFilletKey", function(index, key)
    return Fillet.Get(index, key)
end)

-- A resource's table and prop screen close when the resource stops; both go off
-- the screen when this resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Table.Close()
        Fillet.Close()
        return
    end

    Consumers.Forget(resource)
    Table.Forget(resource)
    Fillet.Forget(resource)
end)
