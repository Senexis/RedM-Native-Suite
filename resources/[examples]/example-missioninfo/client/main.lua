-- The mission info example: /missioninfo shows a mission briefing on the game's
-- mission info screen, or hides it when it shows, as the game's Show Info prompt
-- does. /missioninfo lobby shows the lobby's panel too, with a start timer that
-- closes the screen when it runs out and a Ready Up prompt. /missioninfo set
-- changes one key of the screen, to try each of them, until the screen closes;
-- clear gives one to native-missioninfo's default, and reset back to the
-- briefing's. The value long is a long built-in text, longer than a chat line
-- can hold. The briefing is ExampleMissioninfo.Briefing (client/briefing.lua);
-- native-missioninfo only shows the screen, through NativeMissionInfo from
-- @native-missioninfo/client/api.lua

local Text <const> = NativeLib.Text
local Briefing <const> = ExampleMissioninfo.Briefing

-- What /missioninfo can do, for its usage line
local USAGE <const> = "/missioninfo [lobby] | set <key> <value|long> | clear <key> | reset <key>"

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleMissioninfo] " .. text)
end

--- Reads a value typed after /missioninfo set: true, false, a whole number, a
--- picture as dict/texture, long (the example's long text), or any other text.
---@param arguments string[] The value's words.
---@return any value
local function readValue(arguments)
    local text = table.concat(arguments, " ")
    if text == "true" then return true end
    if text == "false" then return false end
    if text == "long" then return Text.GetText("test.long") end
    if math.tointeger(tonumber(text)) then return math.tointeger(tonumber(text)) end

    local dict, texture = text:match("^([%w_]+)/([%w_]+)$")
    if dict then return { dict, texture } end
    return text
end

--- Runs one /missioninfo action.
---@param arguments string[] The command's arguments.
local function run(arguments)
    local action = arguments[1]
    if action == nil or action == "lobby" then
        Briefing.Toggle(action == "lobby")
    elseif action == "set" and arguments[2] and arguments[3] then
        if Briefing.Override(arguments[2], readValue({ table.unpack(arguments, 3) })) then
            say(("Set %s, until the screen closes."):format(arguments[2]))
        end
    elseif action == "clear" and arguments[2] then
        if Briefing.Override(arguments[2], NativeMissionInfo.unset) then
            say(("Gave %s to native-missioninfo's default, until the screen closes."):format(arguments[2]))
        end
    elseif action == "reset" and arguments[2] then
        if Briefing.Reset(arguments[2]) then
            say(("Gave %s back to the briefing's value."):format(arguments[2]))
        end
    else
        say(USAGE)
    end
end

RegisterCommand("missioninfo", function(_, arguments)
    CreateThread(function()
        run(arguments)
    end)
end, false)
