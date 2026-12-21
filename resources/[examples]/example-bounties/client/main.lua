-- The bounty board example: a board beside Valentine's sheriff office, filled with
-- bounty posters (client/posters.lua). Walk up to it and the board shows on its
-- three poster props, one for each slot; at the board, the Bounty Board prompt
-- opens the board's own prompts through NativeBounties.Open. Each one the player
-- uses reaches this example as an event with the focused poster, and the example
-- does what Red Dead Online does:
--   pick (Choose Bounty Poster) takes the bounty: its poster comes off the board,
--   the next one hangs in its place, and the player hunts it; a legendary
--   bounty's poster stays up. One at a time: a second pick says who the player
--   already hunts
--   read (Read) reads the poster out in the translation overlay, through
--   NativeTranslate, with the camera on the poster, and goes back to the board
--   when the player closes it
--   change (Change Poster) turns the slot to another poster
--   legendary (Legendary Bounties) turns the last slot to the legendary bounties
-- /bounties_example done turns the bounty in, and /bounties_example reset hangs
-- every bounty again. Only the public APIs are used: NativeBounties from
-- @native-bounties/client/api.lua and NativeTranslate from
-- @native-translate/client/api.lua

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Prompts <const> = NativeLib.Prompts
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Feed <const> = NativeLib.Feed
local Config <const> = ExampleBounties.Config
local Posters <const> = ExampleBounties.Posters

-- The prompt that opens the board, on the control Red Dead Online uses for it
local USE_CONTROL <const> = "INPUT_CONTEXT_X"

-- How long standing a poster prop may take
local MODEL_TIMEOUT_MS <const> = 5000

-- The last slot, which holds the legendary bounties
local LAST_SLOT <const> = 3

-- What /bounties_example takes, for its usage line
local USAGE <const> = "/bounties_example [done | reset]"

---@class Place
---@field position vector3 Where the board stands.
---@field posters table[] Where each slot's poster prop stands: model, position
--- and headingDeg.
---@field props table<integer, integer> The poster props the board draws on, by
--- slot.
---@field spawned table<integer, boolean> The slots whose prop the example stood
--- itself.
---@field shown boolean Whether the example shows the board now.
---@field reading boolean Whether a poster is being read in the translation
--- overlay.
---@field prompt integer The Bounty Board prompt.
local Place = {
    position = Config.boardPosition,
    posters = Config.posters,
    props = {},
    spawned = {},
    shown = false,
    reading = false,
    prompt = Prompts.Create(USE_CONTROL, Text.GetText("prompt"), {
        press = true,
        enabled = false,
        visible = false,
    }),
}

--- Shows one of the example's notices at the top left.
---@param key string The notice's key in locales/en.lua.
---@param values table? Its placeholders' values.
local function notify(key, values)
    Feed.PostHelp(Text.GetText(key, values), Config.noticeMs)
end

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleBounties] " .. text)
end

-- ===================================================================
-- The Board's Props
-- ===================================================================

--- Takes away the props the example stood.
local function removeProps()
    for slot, prop in pairs(Place.props) do
        if Place.spawned[slot] and DoesEntityExist(prop) then
            DeleteEntity(prop)
        end
    end

    Place.props = {}
    Place.spawned = {}
end

--- Stands one slot's poster prop at its place.
---@param poster table Its place: model, position and headingDeg.
---@return integer? prop Nil when the model didn't load.
local function standProp(poster)
    local model = joaat(poster.model)
    RequestModel(model)
    if not Util.WaitFor(function()
        return Util.IsTrue(HasModelLoaded(model))
    end, MODEL_TIMEOUT_MS) then
        say(("The poster model '%s' did not load."):format(poster.model))
        return nil
    end

    local position = poster.position
    local prop = CreateObjectNoOffset(model, position.x, position.y, position.z, false, false, false)
    SetEntityHeading(prop, poster.headingDeg + 0.0)
    FreezeEntityPosition(prop, true)
    SetModelAsNoLongerNeeded(model)
    return prop
end

--- Finds each slot's poster prop on the map, or stands one where the map has
--- none, as each slot shows on its own model.
local function findProps()
    for slot, poster in ipairs(Place.posters) do
        local prop = Place.props[slot]
        if not prop or not DoesEntityExist(prop) then
            local position = poster.position
            local found = GetClosestObjectOfType(position.x, position.y, position.z, Config.posterSearchM + 0.0, joaat(poster.model), false, false, false)
            if found and found ~= 0 then
                Place.props[slot] = found
                Place.spawned[slot] = false
                say(("Found slot %d's poster prop %d."):format(slot, found))
            else
                Place.props[slot] = standProp(poster)
                Place.spawned[slot] = Place.props[slot] ~= nil
                if Place.props[slot] then
                    say(("Stood slot %d's poster prop %d at the board."):format(slot, Place.props[slot]))
                end
            end
        end
    end
end

-- ===================================================================
-- Browsing
-- ===================================================================

--- Opens the board's prompts, focused on a slot, lighting the focused slot's prop.
---@param slot integer? The slot to focus.
local function openBoard(slot)
    local entities = {}
    for propSlot, prop in pairs(Place.props) do
        entities[propSlot] = prop
    end

    local ok, reason = NativeBounties.Open({ focus = slot, entities = entities })
    if not ok then
        say(("The board's prompts did not open: %s."):format(tostring(reason)))
    end
end

-- Choose Bounty Poster takes the bounty, one at a time
NativeBounties.AddEventHandler("pick", function(event)
    say(("Pick: slot %s, %s."):format(tostring(event.slot), event.poster and event.poster.id or "nothing"))
    if Posters.hunting then
        notify("notice.busy", { name = Posters.GetName(Posters.hunting) })
        return
    end

    local bounty = Posters.Take(event.slot)
    if not bounty then return end

    NativeBounties.Close("pick")
    notify("notice.accepted", { name = Posters.GetName(bounty) })
end)

-- Read reads the poster out in the translation overlay, then goes back to the
-- board on the same poster
NativeBounties.AddEventHandler("read", function(event)
    local rows = Posters.GetRows(event.slot)
    if not rows then return end

    -- The camera stays on the poster while it's read, and blends back to the board
    -- when the board opens again
    Place.reading = true
    NativeBounties.Close("read", { keepCamera = true })
    local page = NativeTranslate.Open({ layout = "generic", rows = rows }, {
        onClose = function()
            Place.reading = false
            openBoard(event.slot)
        end,
    })

    if not page then
        Place.reading = false
        openBoard(event.slot)
    end
end)

-- Change Poster turns the slot to another poster
NativeBounties.AddEventHandler("change", function(event)
    Posters.Change(event.slot, event.direction)
end)

-- Legendary Bounties turns the last slot to the legendary bounties
NativeBounties.AddEventHandler("legendary", function()
    Posters.ShowLegendary()
    NativeBounties.SetFocus(LAST_SLOT)
    notify("notice.legendary")
end)

-- The focus and the close only print to the F8 console
NativeBounties.AddEventHandler("focus", function(event)
    say(("Focus: slot %s, %s."):format(tostring(event.slot), event.poster and event.poster.id or "nothing"))
end)

NativeBounties.AddEventHandler("close", function(event)
    say(("The board's prompts closed: %s."):format(event.reason))
end)

-- ===================================================================
-- The Player at the Board
-- ===================================================================

--- Runs one check of the player at the board: shows the board near it, the Bounty
--- Board prompt at it, and opens the board when the prompt is used.
---@return boolean near Whether the player is near the board.
local function checkPlayer()
    local distance = #(GetEntityCoords(PlayerPedId()) - Place.position)
    local near = distance <= Config.showDistanceM
    if near ~= Place.shown then
        Place.shown = near
        if near then
            NativeBounties.Show()
            findProps()
        else
            NativeBounties.Hide()
        end
    end

    -- Show the prompt at the board while its own prompts are shut
    local open = NativeBounties.IsOpen()
    local usable = near and distance <= Config.useDistanceM and not open and not Place.reading
    UiPrompt.SetVisible(Place.prompt, usable)
    UiPrompt.SetEnabled(Place.prompt, usable)
    if usable and UiPrompt.HasStandardModeCompleted(Place.prompt) then
        openBoard(1)
    elseif open and distance > Config.useDistanceM then
        NativeBounties.Close("distance")
    end

    return near
end

CreateThread(function()
    RequestImap(joaat(Config.boardImap))
    Posters.Fill()
    while true do
        local waitMs = Config.checkIntervalMs
        if checkPlayer() then
            waitMs = 0
        end

        Wait(waitMs)
    end
end)

-- ===================================================================
-- The Command
-- ===================================================================

RegisterCommand(Config.command, function(_, arguments)
    local action = arguments[1]
    if action == "done" then
        if not Posters.hunting then
            notify("notice.nothing")
            return
        end

        notify("notice.turnedIn", { name = Posters.GetName(Posters.hunting) })
        Posters.hunting = nil
    elseif action == "reset" then
        Posters.hunting = nil
        Posters.Fill()
        say("Hung every bounty again.")
    else
        say(USAGE)
    end
end, false)

-- The props the example stood and its prompt go with it
AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end

    removeProps()
    Prompts.Delete(Place.prompt)
end)
