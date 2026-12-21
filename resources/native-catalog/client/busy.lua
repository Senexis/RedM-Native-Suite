-- The book is busy while a handler that makes it busy runs (such as a Buy's): its
-- item prompts gray out until the handler returns

---@class Busy
---@field list table<integer, string> The resource of each busy handler that has
--- not returned, by token.
---@field serial integer The last token handed out.
local Busy = {
    list = {},
    serial = 0,
}
NativeCatalog.Busy = Busy

--- Starts a busy for a handler.
---@param owner string The handler's resource.
---@return integer serial The token the handler's resource hands back once the
--- handler returns.
function Busy.Start(owner)
    Busy.serial = Busy.serial + 1
    Busy.list[Busy.serial] = owner
    return Busy.serial
end

--- Ends a busy once its handler has returned.
---@param serial integer The busy's token.
function Busy.Finish(serial)
    Busy.list[serial] = nil
end

--- Checks whether the book is busy: one of its busy handlers still runs.
---@return boolean
function Busy.IsBusy()
    return next(Busy.list) ~= nil
end

--- Ends every busy, once the book closes.
function Busy.EndAll()
    Busy.list = {}
end

-- A resource that stops never ends its busies, so we end them
AddEventHandler("onResourceStop", function(name)
    for serial, owner in pairs(Busy.list) do
        if owner == name then
            Busy.list[serial] = nil
        end
    end
end)
