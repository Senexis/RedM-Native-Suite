-- Native Leaderboard API, loaded in any resource with:
--     client_script "@native-leaderboard/client/api.lua"
-- It defines the global NativeLeaderboard in that resource. Boards are copied into
-- native-leaderboard, but functions stay here: onAction is kept by board id, and
-- native-leaderboard calls our dispatcher when one of our boards has an action.
-- Call Open from a thread: it waits for the game to launch the leaderboard

if NativeLeaderboard and NativeLeaderboard.__api then return end

-- The core resource we talk to
local CORE <const> = "native-leaderboard"

NativeLeaderboard = { __api = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeLeaderboard] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeLeaderboard",
    namespace = NativeLeaderboard,
})
local getCore <const> = helpers.GetCore
local printError <const> = helpers.PrintError
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local registerWithCore <const> = helpers.Register

--- Clears a key of a row patch or of the results, so the game's rules work it out
--- again, as in `board:SetRow(1, { rankVisible = NativeLeaderboard.unset })`.
NativeLeaderboard.unset = { __nativeLeaderboardUnset = true }

---@class Board
---@field id integer The board's id in the core.
local Board = {}

-- The onAction handler of this resource's board, and the board object, by board id
local handlers = {}
local boards = {}

local BoardMetatable <const> = { __index = createDynamicIndex(Board) }

--- Copies parts for the core: functions stay here.
---@param parts table The definition or the parts.
---@return table copy
local function toCore(parts)
    local copy = {}
    for key, value in pairs(parts) do
        if type(value) ~= "function" then
            copy[key] = value
        end
    end

    return copy
end

--- Marks a text the game already has, by its text key, for any text of a board.
---@param key string The game's text key.
---@return table text A game text.
function NativeLeaderboard.GetGameText(key)
    return { __nativeGameText = key }
end

--- Makes the leaderboard, replacing the one before (this resource's or another's).
--- It shows when it is opened, while the player holds the leaderboard key (hold),
--- or in the HUD (mini).
---@param definition table The board's parts, such as title, rows and onAction.
---@return Board? board Nil when the board can't be made.
function NativeLeaderboard.Create(definition)
    if type(definition) ~= "table" then return nil end

    local id = getCore():Create(toCore(definition))
    if not id then return nil end

    local board = setmetatable({ id = id }, BoardMetatable)
    handlers = { [id] = definition.onAction }
    boards = { [id] = board }
    return board
end

--- Removes the board this resource made. Another resource's board stays.
---@return boolean removed
function NativeLeaderboard.Remove()
    return getCore():Remove(nil) == true
end

--- Checks whether a board's screen is open, and which.
---@return boolean open
---@return string? screen "standings" or "results".
function NativeLeaderboard.IsOpen()
    return getCore():IsOpen(nil)
end

--- Turns debug mode on or off for this resource's calls: warnings about definitions
--- and calls.
---@param on boolean
function NativeLeaderboard.SetDebug(on)
    getCore():SetDebug(on == true)
end

--- Merges parts into the board: rows replaces every row, results merges by key, a
--- part set to false clears it.
---@param parts table Any of the board's parts.
---@return boolean ok False when this board was replaced or removed.
function Board:Update(parts)
    if type(parts) ~= "table" then return false end

    if parts.onAction ~= nil then
        handlers[self.id] = parts.onAction or nil
    end

    return getCore():Update(self.id, toCore(parts)) == true
end

--- Sets one part, or several with a table. Same as board:Set<Part>(value) and
--- board:Update(table).
---@param key string|table The part, or a table of part -> new value.
---@param value any Its new value; false clears the part.
---@return boolean ok
function Board:Set(key, value)
    if type(key) == "table" then return self:Update(key) end
    return self:Update({ [key] = value })
end

--- Gets a copy of one part as the board has it. Same as board:Get<Part>().
---@param key string The part.
---@return any value Nil for a part the board doesn't have, or an old board.
function Board:Get(key)
    if key == "onAction" then return handlers[self.id] end
    return getCore():Get(self.id, key)
end

--- Replaces every row.
---@param rows table[] The rows: teams, players and blanks.
---@return boolean ok
function Board:SetRows(rows)
    return self:Update({ rows = rows })
end

--- Merges keys into one row, or removes it.
---@param id any The row's id.
---@param patch table|false The keys to change, or false to remove the row.
---@return boolean ok False when the board or the row is gone.
function Board:SetRow(id, patch)
    return getCore():SetRow(self.id, id, patch) == true
end

--- Opens one of the board's screens. Call it from a thread.
---@param screen string? "standings" (by default) or "results".
---@param options table? interrupts over the board's.
---@return boolean ok
---@return string? reason Why it didn't open, such as "open" or "busy".
function Board:Open(screen, options)
    return getCore():Open(self.id, screen, options)
end

--- Closes the board's screen. The board stays.
---@return boolean ok False when none of its screens is open.
function Board:Close()
    return getCore():Close(self.id) == true
end

--- Shows or hides the list over the results.
---@param shown boolean
---@return boolean ok
function Board:Reveal(shown)
    return getCore():Reveal(self.id, shown == true) == true
end

--- Gets the player's vote on the results.
---@return string? vote "like", "dislike" or nil.
function Board:GetVote()
    return getCore():GetVote(self.id)
end

--- Checks whether one of the board's screens is open, and which.
---@return boolean open
---@return string? screen "standings" or "results".
function Board:IsOpen()
    return getCore():IsOpen(self.id)
end

--- Removes the board: closes its screen, hides the mini leaderboard and clears what
--- it wrote.
---@return boolean ok False when it was already replaced or removed.
function Board:Remove()
    handlers[self.id] = nil
    return getCore():Remove(self.id) == true
end

--- Runs what native-leaderboard asks of this resource: one of our boards' actions.
---@param message table { call = "action", id, action, row }.
---@return any result False when onAction returned false.
local function dispatch(message)
    if message.call ~= "action" then return nil end

    local handler = handlers[message.id]
    if message.action == "replaced" then
        handlers[message.id] = nil
    end

    if not handler then return nil end

    local ok, result = pcall(handler, message.action, boards[message.id], message.row)
    if not ok then
        printError("A board's onAction", result)
        return nil
    end

    return result
end

--- Registers our dispatcher with native-leaderboard.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE then
        register()
    end
end)

register()
