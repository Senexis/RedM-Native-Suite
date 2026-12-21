-- Helpers for a resource that puts a piece of the game's UI on screen from a
-- worker thread: the HUD context the piece asks for, the worker that moves the
-- piece toward what was asked for, and the keys resources set on it

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text

---@class NativeLibScreens
local Screens = {}
NativeLib.Screens = Screens

--- Turns a HUD context on or off for a holder, once: a call that matches the state
--- the holder is in does nothing, as does one without a context.
---@param holder table The table that keeps the state, in its context field.
---@param name string? The context's name, such as "HUD_CTX_INSPECT_ITEM".
---@param enabled boolean Whether the context is on.
function Screens.SetHudContext(holder, name, enabled)
    if not name or holder.context == enabled then return end

    holder.context = enabled
    if enabled then
        EnableHudContext(Util.GetHash(name))
    else
        DisableHudContext(Util.GetHash(name))
    end
end

--- Starts a holder's worker in a thread unless it runs. A worker that fails prints
--- an error, and the holder can start it again.
---@param holder table The table that keeps the worker's state, in its busy field.
---@param work fun(holder: table) Moves the holder toward what was asked for.
---@param message string The error's sentence, ending with a colon.
---@param describe (fun(holder: table, reason: any): table)? Gets the error's
--- detail lines; the reason alone when nil.
function Screens.StartWork(holder, work, message, describe)
    if holder.busy then return end

    holder.busy = true
    CreateThread(function()
        local ok, reason = pcall(work, holder)
        if not ok then
            Util.Error(message, describe and describe(holder, reason) or { tostring(reason) })
        end

        holder.busy = false
    end)
end

--- Traces that a resource set one of a piece's keys.
---@param message string The trace's sentence, ending with a colon, such as "A card
--- key was set:".
---@param key string The key.
---@param value any The value; nil is the key going back to its default.
---@param resource string The resource that set it.
function Screens.TraceKeySet(message, key, value, resource)
    Util.Trace(message, {
        { "Key", key },
        { "Value", value == nil and "default" or Text.ToString(value) },
        { "Resource", resource },
    })
end

--- Sets one of a piece's owned keys, checking it, writes it when the piece shows
--- and traces it.
---@param keys NativeLibOwnedKeysInstance The piece's keys.
---@param message string The trace's sentence, ending with a colon, such as "A card
--- key was set:".
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@param write (fun(key: string))|false|nil Writes a key to the piece; false or
--- nil while the piece isn't shown, so nothing is written.
---@return boolean ok
---@return string? problem What was wrong, when the key or value was refused.
function Screens.SetKey(keys, message, key, value, resource, write)
    local ok, problem = keys:Set(key, value, resource)
    if not ok then return false, problem end

    if write then
        write(key)
    end

    Screens.TraceKeySet(message, key, value, resource)
    return true
end

--- Gives back every key a resource set on a piece, and writes each one when the
--- piece shows.
---@param keys NativeLibOwnedKeysInstance The piece's keys.
---@param resource string The resource.
---@param write (fun(key: string))|false|nil Writes a key to the piece; false or
--- nil while the piece isn't shown, so nothing is written.
function Screens.ForgetKeys(keys, resource, write)
    for _, key in ipairs(keys:Forget(resource)) do
        if write then
            write(key)
        end
    end
end
