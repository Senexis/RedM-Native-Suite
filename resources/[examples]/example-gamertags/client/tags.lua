-- The gamer tags example: /gamertags shows a tag over the player and every ped
-- within range through NativeLib.GamerTag, and takes them off again. Which peds
-- get one, how far away and the speaker icon while a player talks are decided
-- here, as the library only keeps the tags it is given alive. The other
-- subcommands (level, icon, colour, type, big, posse, revive) change the look
-- of every tag so each value can be seen in game; each cycles through its known
-- values when given none

local Text <const> = NativeLib.Text
local GamerTag <const> = NativeLib.GamerTag

-- How far from the player a ped gets a tag, how many peds that are not players
-- get one, and how often the tags are checked
local RANGE_M <const> = 30.0
local MAX_PEDS <const> = 8
local CHECK_MS <const> = 250

-- The icon and the colour a talking player's tag gets, as txAdmin sets them
local TALKING_ICON <const> = "SPEAKER"
local TALKING_COLOUR <const> = "COLOR_YELLOWSTRONG"

-- The values each subcommand cycles through; false is "none", the game's default
local LEVELS <const> = { 0, 1, 2, 3 }
local ICONS <const> = {
    false,
    "GENERIC_PLAYER",
    "POSSE_LEADER",
    "REVIVE",
    "DEADEYE",
    "PLAYER_HORSE",
    "PLAYER_HORSE_TEMP",
    "GENERIC_OBJECTIVE",
}
local COLOURS <const> = {
    false,
    "COLOR_WHITE",
    "COLOR_FRIENDLY",
    "COLOR_POSSE_ENEMY",
    "COLOR_POSSE_NEUTRAL",
    "COLOR_NOTORIETY_LOW",
    "COLOR_NOTORIETY_HIGH",
    "COLOR_WINNING_PLAYER",
}
local TYPES <const> = {
    false,
    "GENERIC_PLAYER",
    "DEADDROP",
    "HOTPROPERTY",
    "MINIGAMES",
}
local REVIVES <const> = { true, false }

-- The text a big text or a posse name subcommand gives to show a sample, and the
-- argument that clears one
local SAMPLE_TEXT <const> = "Sample"
local NONE <const> = "none"

---@class ExampleGamerTagsState
---@field enabled boolean Whether the tags show.
---@field running boolean Whether the thread that keeps them runs.
---@field includeSelf boolean Whether the player's own ped gets a tag.
---@field forceTalking boolean Whether every tag shows the talking icon, to see it
--- without a second player.
---@field look table The look every tag takes: level, topIcon, colour, type,
--- bigText, posseName and revive.
---@field version integer Counts the changes of the look.
---@field tags table<integer, table> Each ped's tag: its id, the look version, the
--- level and the talking state it was set to.
local State = {
    enabled = false,
    running = false,
    includeSelf = true,
    forceTalking = false,
    look = {
        level = 3,
        topIcon = false,
        colour = false,
        type = false,
        bigText = "",
        posseName = "",
    },
    version = 0,
    tags = {},
}

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleGamerTags] " .. text)
end

--- Gets a value as the console shows it.
---@param value any
---@return string text
local function describe(value)
    if value == false or value == nil or value == "" then return NONE end
    return tostring(value)
end

-- ===================================================================
-- Candidates
-- ===================================================================

--- Gets whether a player talks, or whether the example fakes it.
---@param player integer The player index.
---@return boolean talking
local function isTalking(player)
    return State.forceTalking or MumbleIsPlayerTalking(player) == true
end

--- Gets the peds that may get a tag: the player, the other players and the
--- nearest peds that are not players.
---@return table[] candidates Each: ped, name, talking and distance.
local function findCandidates()
    local origin = GetEntityCoords(PlayerPedId())
    local own = PlayerId()
    local candidates = {}
    local taken = {}

    --- Adds a ped to the candidates once.
    local function add(ped, name, talking)
        if taken[ped] then return end

        taken[ped] = true
        candidates[#candidates + 1] = {
            ped = ped,
            name = name,
            talking = talking,
            distance = #(GetEntityCoords(ped) - origin),
        }
    end

    if State.includeSelf then
        add(PlayerPedId(), GetPlayerName(own), isTalking(own))
    end

    for _, player in ipairs(GetActivePlayers()) do
        if player ~= own then
            local name = Text.Translate("tag.player", {
                id = GetPlayerServerId(player),
                name = GetPlayerName(player),
            })
            add(GetPlayerPed(player), name, isTalking(player))
        end
    end

    local peds = {}
    for _, ped in ipairs(GetGamePool("CPed")) do
        if not IsPedAPlayer(ped) and not taken[ped] and #(GetEntityCoords(ped) - origin) <= RANGE_M then
            peds[#peds + 1] = ped
        end
    end

    table.sort(peds, function(first, second)
        return #(GetEntityCoords(first) - origin) < #(GetEntityCoords(second) - origin)
    end)

    for index = 1, math.min(#peds, MAX_PEDS) do
        add(peds[index], Text.Translate("tag.ped", { id = peds[index] }), false)
    end

    return candidates
end

-- ===================================================================
-- Tags
-- ===================================================================

--- Gets the colour a tag takes: yellow while its player talks, else the look's.
---@param talking boolean
---@return string|false colour
local function getColour(talking)
    if talking then return TALKING_COLOUR end
    return State.look.colour
end

--- Gets the icon beside the name: the speaker while the player talks, else none.
---@param talking boolean
---@return string|false icon
local function getSecondaryIcon(talking)
    if talking then return TALKING_ICON end
    return false
end

--- Gets the options of a new tag: the look, the name and the talking icon.
---@param candidate table The candidate.
---@param level integer The level the tag starts at.
---@return table options
local function getNewOptions(candidate, level)
    local options = {}
    for field, value in pairs(State.look) do
        options[field] = value
    end

    options.name = candidate.name
    options.secondaryIcon = getSecondaryIcon(candidate.talking)
    options.colour = getColour(candidate.talking)
    options.level = level
    return options
end

--- Gets the fields of a tag that changed since it was last set: the level, the
--- whole look when it changed, and the talking icon, which a level change clears.
---@param tag table The tag.
---@param candidate table The candidate.
---@param level integer The level the tag should be at.
---@return table options The fields to set; empty when nothing changed.
local function getChanges(tag, candidate, level)
    local options = {}
    if tag.version ~= State.version then
        for field, value in pairs(State.look) do
            options[field] = value
        end

        options.colour = getColour(candidate.talking)
    elseif tag.talking ~= candidate.talking then
        options.colour = getColour(candidate.talking)
    end

    if tag.talking ~= candidate.talking or tag.version ~= State.version or tag.level ~= level then
        options.secondaryIcon = getSecondaryIcon(candidate.talking)
    end

    if tag.version ~= State.version or tag.level ~= level then
        options.level = level
    end

    return options
end

--- Shows a tag over a candidate when it has none, or sets what changed.
---@param candidate table The candidate.
local function sync(candidate)
    local level = candidate.distance <= RANGE_M and State.look.level or 0
    local tag = State.tags[candidate.ped]

    if not tag then
        local id = GamerTag.Show(candidate.ped, getNewOptions(candidate, level))
        if id then
            State.tags[candidate.ped] = {
                id = id,
                version = State.version,
                level = level,
                talking = candidate.talking,
            }
        end

        return
    end

    local changes = getChanges(tag, candidate, level)
    if next(changes) and not GamerTag.Update(tag.id, changes) then
        State.tags[candidate.ped] = nil
        return
    end

    tag.version = State.version
    tag.level = level
    tag.talking = candidate.talking
end

--- Removes the tags of peds that are no candidate any more, such as a ped that
--- despawned or a player that left.
---@param candidates table[] The candidates now.
local function dropStale(candidates)
    local present = {}
    for _, candidate in ipairs(candidates) do
        present[candidate.ped] = true
    end

    for ped, tag in pairs(State.tags) do
        if not present[ped] then
            GamerTag.Remove(tag.id)
            State.tags[ped] = nil
        end
    end
end

--- Checks every tag once.
local function checkTags()
    local candidates = findCandidates()
    for _, candidate in ipairs(candidates) do
        sync(candidate)
    end

    dropStale(candidates)
end

--- Runs the checks while the tags show.
local function run()
    if State.running then return end

    State.running = true
    CreateThread(function()
        while State.enabled do
            checkTags()
            Wait(CHECK_MS)
        end

        State.running = false
    end)
end

--- Shows the tags.
local function enable()
    State.enabled = true
    run()
end

--- Takes the tags off.
local function disable()
    State.enabled = false
    GamerTag.RemoveAll()
    State.tags = {}
end

-- ===================================================================
-- Commands
-- ===================================================================

--- Gets the next value of a list after the current one.
---@param list any[] The values.
---@param current any The current value.
---@return any next
local function cycle(list, current)
    for index, value in ipairs(list) do
        if value == current then return list[index % #list + 1] end
    end

    return list[1]
end

--- Sets one field of the look and has every tag take it.
---@param field string The look's field.
---@param value any The new value.
local function setLook(field, value)
    State.look[field] = value
    State.version = State.version + 1
    say(("%s: %s"):format(field, describe(value)))
end

--- Gets a look's next value: the argument when given ("none" is false), else the
--- next of the list.
---@param field string The look's field.
---@param list any[] The values the field cycles through.
---@param argument string? The argument after the subcommand.
---@return any value
local function pick(field, list, argument)
    if argument == nil then return cycle(list, State.look[field]) end
    if argument == NONE then return false end
    return argument
end

--- Gets the text the arguments after the subcommand make, "" for none.
---@param arguments string[] The command's arguments.
---@return string text
local function toText(arguments)
    local text = table.concat(arguments, " ", 2)
    if text == "" then return SAMPLE_TEXT end
    if text == NONE then return "" end
    return text
end

-- The subcommands that change the look, by name, each given the command's
-- arguments
local LOOK_COMMANDS <const> = {
    level = function(arguments)
        local level = tonumber(arguments[2])
        if arguments[2] and not (level and level >= 0 and level <= 3) then
            say("level takes 0 to 3")
            return
        end

        setLook("level", level and math.floor(level) or cycle(LEVELS, State.look.level))
    end,
    icon = function(arguments)
        setLook("topIcon", pick("topIcon", ICONS, arguments[2]))
    end,
    colour = function(arguments)
        setLook("colour", pick("colour", COLOURS, arguments[2]))
    end,
    type = function(arguments)
        setLook("type", pick("type", TYPES, arguments[2]))
    end,
    big = function(arguments)
        setLook("bigText", toText(arguments))
    end,
    posse = function(arguments)
        setLook("posseName", toText(arguments))
    end,
    revive = function()
        setLook("revive", cycle(REVIVES, State.look.revive))
    end,
}

-- The other subcommands, by name
local COMMANDS <const> = {
    on = enable,
    off = disable,
    self = function()
        State.includeSelf = not State.includeSelf
        say("self: " .. tostring(State.includeSelf))
    end,
    talk = function()
        State.forceTalking = not State.forceTalking
        say("talk: " .. tostring(State.forceTalking))
    end,
    clear = function()
        GamerTag.RemoveAll()
        State.tags = {}
    end,
    status = function()
        say(("tags %s, self %s, talk %s"):format(State.enabled and "on" or "off", tostring(State.includeSelf), tostring(State.forceTalking)))
        for _, field in ipairs({
            "level",
            "topIcon",
            "colour",
            "type",
            "bigText",
            "posseName",
            "revive",
        }) do
            say(("%s: %s"):format(field, describe(State.look[field])))
        end
    end,
}

RegisterCommand("gamertags", function(_, arguments)
    local name = arguments[1]
    if name == nil then
        if State.enabled then
            disable()
        else
            enable()
        end
        return
    end

    local handler = LOOK_COMMANDS[name] or COMMANDS[name]
    if handler then
        handler(arguments)
        return
    end

    say("/gamertags: on or off; level, icon, colour, type, revive: cycle or set the look; big, posse: set a text (none clears it);")
    say("self: the player's own tag; talk: fake the talking icon; clear: remove every tag; status: the settings")
end, false)
