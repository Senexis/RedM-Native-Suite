-- The minigames example's commands. /poker sits you at a poker table of bots,
-- /dominoes at a dominoes table and /fillet at five finger fillet, each shown on
-- native-minigames' table HUD through NativeMinigames from
-- @native-minigames/client/api.lua. A new game stops the one before. The games
-- are ExampleMinigames.Poker, .Dominoes and .Fillet (client/poker.lua,
-- client/dominoes.lua and client/fillet.lua). /filletprop is the fillet prop
-- screen's own example (client/filletprop.lua)

local Poker <const> = ExampleMinigames.Poker
local Dominoes <const> = ExampleMinigames.Dominoes
local Fillet <const> = ExampleMinigames.Fillet

-- What each command can do, for its usage line
local USAGE <const> = {
    poker = "/poker [set] | fold | call | raise | rules | leave",
    dominoes = "/dominoes [set] | rules | leave",
    fillet = "/fillet | rules | leave",
}

-- Each command's game
local GAMES <const> = {
    poker = Poker,
    dominoes = Dominoes,
    fillet = Fillet,
}

math.randomseed(GetSystemTime())

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleMinigames] " .. text)
end

--- Stops every game but one.
---@param keep table? The game to keep.
local function stopOthers(keep)
    for _, game in pairs(GAMES) do
        if game ~= keep and game.run > 0 then
            game.run = game.run + 1
        end
    end
end

--- Shows or hides the open table's rules menu.
local function toggleRules()
    local tableHandle = NativeMinigames.GetTable()
    if not tableHandle then return end

    local menu = tableHandle:GetMenu()
    menu:SetVisible(not menu:GetVisible())
end

--- Runs one of the commands.
---@param name string The command: "poker", "dominoes" or "fillet".
---@param arguments string[] Its arguments.
local function run(name, arguments)
    local game = GAMES[name]
    local action = arguments[1]
    local set = tonumber(action)
    if action == nil or set then
        stopOthers(game)
        game.Play(set and math.tointeger(set))
    elseif action == "leave" then
        game.Stop()
    elseif action == "rules" then
        toggleRules()
    elseif name == "poker" and (action == "fold" or action == "call" or action == "raise") then
        Poker.Act(action)
    else
        say(USAGE[name])
    end
end

for name in pairs(GAMES) do
    RegisterCommand(name, function(_, arguments)
        CreateThread(function()
            run(name, arguments)
        end)
    end, false)
end
