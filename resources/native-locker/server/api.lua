-- Native Locker server API, loaded in any resource's server side with:
--     server_script "@native-locker/server/api.lua"
-- It defines the global NativeLocker on the server. A locker the server
-- opens sends every move the player asks for to the server: the handler set here
-- answers, in this resource, and moves the weapons it allows

if NativeLocker and NativeLocker.__serverApi then return end

-- The resource we talk to
local CORE <const> = "native-locker"

NativeLocker = { __serverApi = true }

--- Marks a text the game already has, by its text key, for a title or a weapon's
--- label.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text.
function NativeLocker.GetGameText(key)
    return { __nativeGameText = key }
end

--- Opens the weapon locker for a player, as NativeLocker.Open does on their
--- client. Every move in it asks this resource's move handler first.
---@param player integer The player's server id.
---@param definition table The client's Open definition.
---@return boolean sent False when the definition isn't a table.
function NativeLocker.OpenFor(player, definition)
    return exports[CORE]:OpenFor(player, definition)
end

--- Closes a player's locker, when the server opened it.
---@param player integer The player's server id.
function NativeLocker.CloseFor(player)
    exports[CORE]:CloseFor(player)
end

--- Moves weapons in a player's locker as a plan says, as the client's
--- NativeLocker.ApplyMoves does, when the server opened it.
---@param player integer The player's server id.
---@param moves table[] { id, place, slot? } for each weapon: a move's plan.
function NativeLocker.ApplyMovesFor(player, moves)
    exports[CORE]:ApplyMovesFor(player, moves)
end

--- Changes keys of one weapon of a player's locker (any but id), as the client's
--- weapon:Update does, when the server opened it.
---@param player integer The player's server id.
---@param id any The weapon's id.
---@param patch table The keys to change.
function NativeLocker.UpdateWeaponFor(player, id, patch)
    exports[CORE]:UpdateWeaponFor(player, id, patch)
end

--- Sets the handler that answers every move in the lockers this resource opens; nil
--- removes it, and without one nothing moves. It moves what it allows with
--- ApplyMovesFor, or returns false and a reason to refuse, and may wait.
---@param handler fun(player: integer, move: table): boolean, any?
function NativeLocker.SetMoveHandler(handler)
    exports[CORE]:SetMoveHandler(handler)
end
