-- The core's side of the API, with one export for each call api.lua makes. The
-- owner of a call is the resource that invoked it. A document's onClose is the
-- owner's function, so a call that fails once the owner stopped is dropped

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Document <const> = NativeDocuments.Document

exports("Open", function(document, options, onClose, onRead)
    local owner = Consumers.GetCaller()
    if type(document) ~= "table" then
        Util.Warn("A document must be a table, so it doesn't open:", {
            { "Resource", owner },
        })
        return { ok = false, err = "bad document" }
    end

    options = type(options) == "table" and options or {}
    local id, reason = Document.Open(owner, document, {
        entity = options.entity,
        read = options.read,
        interrupts = options.interrupts,
        onClose = onClose,
        onRead = onRead,
    })

    return { ok = id ~= nil, id = id, err = reason }
end)

exports("Update", function(id, patch)
    local current = Document.current
    if not current or current.id ~= id or current.owner ~= Consumers.GetCaller() or type(patch) ~= "table" then
        return false
    end
    return Document.Update(id, patch)
end)

exports("Get", function(id, key)
    return Document.Get(id, key)
end)

exports("GetObject", function(id)
    return Document.GetObject(id)
end)

exports("Close", function(id)
    if id == nil then
        -- Close only a document the caller opened
        local current = Document.current
        if not current or current.owner ~= Consumers.GetCaller() then return false end

        return Document.Close(current.id)
    end

    return Document.Close(id)
end)

exports("IsOpen", function(id)
    local current = Document.current
    if id == nil then return current ~= nil end
    return current ~= nil and current.id == id
end)

-- A resource's document goes when the resource does, and every document when
-- this resource stops
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Document.CloseNow("stop")
        return
    end

    local current = Document.current
    if current and current.owner == resource then
        -- Its onClose can't run any more
        current.onClose = nil
        Document.CloseNow("stop")
    end
end)
