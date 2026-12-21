-- The core's side of the API, with one export for each call api.lua makes. The
-- owner of a call is the resource that invoked it. A page's onClose is the
-- owner's function, so a call that fails once the owner stopped is dropped

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Overlay <const> = NativeTranslate.Overlay

exports("Open", function(page, options, onClose)
    local owner = Consumers.GetCaller()
    if type(page) ~= "table" then
        Util.Warn("A translation overlay page must be a table, so it doesn't open:", {
            { "Resource", owner },
        })
        return { ok = false, err = "bad page" }
    end

    options = type(options) == "table" and options or {}
    local id, reason = Overlay.Open(owner, page, {
        interrupts = options.interrupts,
        onClose = onClose,
    })

    return { ok = id ~= nil, id = id, err = reason }
end)

exports("Update", function(id, patch)
    local page = Overlay.current
    if not page or page.id ~= id or page.owner ~= Consumers.GetCaller() or type(patch) ~= "table" then
        return false
    end
    return Overlay.Update(id, patch)
end)

exports("Get", function(id, key)
    return Overlay.Get(id, key)
end)

exports("Close", function(id)
    if id == nil then
        -- Close only a page the caller opened
        local page = Overlay.current
        if not page or page.owner ~= Consumers.GetCaller() then return false end

        return Overlay.Close(page.id)
    end

    return Overlay.Close(id)
end)

exports("IsOpen", function(id)
    local page = Overlay.current
    if id == nil then return page ~= nil end
    return page ~= nil and page.id == id
end)

-- A resource's page goes when the resource does, and every page when this resource
-- stops
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Overlay.CloseNow("stop")
        return
    end

    local page = Overlay.current
    if page and page.owner == resource then
        -- Its onClose can't run any more
        page.onClose = nil
        Overlay.CloseNow("stop")
    end
end)
