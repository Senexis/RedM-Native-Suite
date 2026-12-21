-- The map example: puts five blips around the player, each with a card of another
-- kind (a mission, a job, a player, a race with a prompt and stickers, and the
-- game's own card for Valentine), tags Valentine and the Heartlands, and opens the
-- map on them. Only the public API is used: NativeMap from
-- @native-map/client/api.lua, and the library's Text and Feed for the example's
-- texts and its notice

local Text <const> = NativeLib.Text
local Feed <const> = NativeLib.Feed
local Config <const> = ExampleMap.Config

-- The style every blip of the example has
local BLIP_STYLE <const> = `BLIP_STYLE_SHOP`

-- Valentine, where its card's blip goes and where "/map_example valentine" opens
-- the map
local VALENTINE <const> = vector3(-281.0, 790.0, 118.0)

-- How far from the player the other blips go, and how far the map shows around
-- them
local SPREAD_M <const> = 60.0
local RADIUS_M <const> = 120.0

-- The blips the example made, by name
local blips = {}

-- How often the mine's card opened, which its description counts
local mineLooks = 0

--- Makes a blip with a sprite and a name. The map's index lists blips by name and
--- groups unnamed ones of a sprite into one unnamed row.
---@param coords vector3 Where it goes.
---@param sprite integer The sprite's hash.
---@param name string The name the index and the blip's tooltip show.
---@return integer blip
local function addBlip(coords, sprite, name)
    local blip = BlipAddForCoords(BLIP_STYLE, coords.x, coords.y, coords.z)
    SetBlipSprite(blip, sprite, true)
    SetBlipName(blip, name)
    return blip
end

--- Gets a point around the player, at an angle.
---@param origin vector3 The player's position.
---@param angleDeg number The angle, in degrees.
---@return vector3 coords
local function around(origin, angleDeg)
    local angle = math.rad(angleDeg)
    return vector3(origin.x + math.cos(angle) * SPREAD_M, origin.y + math.sin(angle) * SPREAD_M, origin.z)
end

--- Puts the example's blips on the map with their cards, and tags the zones.
local function place()
    if next(blips) then return end

    local origin = GetEntityCoords(PlayerPedId())

    -- A mission card: a title, a subtitle, a picture and a body
    blips.mine = addBlip(around(origin, 0), `BLIP_MP_GAME_TREASURE_HUNT`, Text.Translate("mine.title"))
    NativeMap.SetCard(blips.mine, {
        title = Text.GetText("mine.title"),
        subtitle = Text.GetText("mine.subtitle"),
        description = Text.GetText("mine.description"),
        image = { "ZONE_ANNESBURG", "ZONE_ANNESBURG" },
    })

    -- A job card, as Red Dead Online's missions show
    blips.camp = addBlip(around(origin, 72), `BLIP_MP_GAME_HILL`, Text.Translate("camp.title"))
    NativeMap.SetCard(blips.camp, {
        type = "job",
        title = Text.GetText("camp.title"),
        subtitle = Text.GetText("camp.subtitle"),
        description = Text.GetText("camp.description"),
        image = { "MAP_CARD_CAMP_FOOD", "IMAGE" },
    })

    -- A player card: the subtitle in the title font, the picture between dividers
    blips.friend = addBlip(around(origin, 144), `BLIP_AMBIENT_VIP`, Text.Translate("friend.title"))
    NativeMap.SetCard(blips.friend, {
        type = "player",
        title = Text.GetText("friend.title"),
        subtitle = Text.GetText("friend.subtitle"),
        description = Text.GetText("friend.description"),
        image = { "map_card_story_clay2_rhodes", "image" },
    })

    -- A race the player joins from the map, with two stickers over its picture
    blips.race = addBlip(around(origin, 216), `BLIP_MP_PLAYLIST_RACES`, Text.Translate("race.title"))
    NativeMap.SetCard(blips.race, {
        type = "playlist",
        title = Text.GetText("race.title"),
        subtitle = Text.GetText("race.subtitle"),
        description = Text.GetText("race.description"),
        image = { "ZONE_TUMBLEWEED", "ZONE_TUMBLEWEED" },
        prompt = { label = Text.GetText("race.start") },
        stickers = { "STAMP_X2_XP", "STAMP_NEW" },
    })

    -- The game's own card for Valentine, on Valentine
    blips.valentine = addBlip(VALENTINE, `BLIP_SHOP_HONOR`, Text.Translate("valentine.name"))
    NativeMap.SetCard(blips.valentine, { town = "VALENTINE" })

    -- Tags over Valentine and Big Valley, and a footer of our own over the Heartlands
    NativeMap.SetZone("VALENTINE", { tag = Text.GetText("zones.valentine") })
    NativeMap.SetZone("BIGVALLEY", { tag = Text.GetText("zones.bigValley") })
    NativeMap.SetZone("HEARTLANDS", { footer = Text.GetText("zones.heartlands") })
end

--- Takes the example's blips, cards and zones away.
local function clear()
    NativeMap.ClearCards()
    NativeMap.ClearZones()
    for name, blip in pairs(blips) do
        RemoveBlip(blip)
        blips[name] = nil
    end

    mineLooks = 0
end

-- The mine's card counts how often it opened
NativeMap.AddEventHandler("select", function(event)
    if event.blip ~= blips.mine then return end

    mineLooks = mineLooks + 1
    NativeMap.UpdateCard(blips.mine, {
        description = Text.GetText("mine.looked", { count = mineLooks }),
    })
end)

-- Joining the race: the map closes (as the game does when a job starts), the
-- prompt says the player joined, and a notice says so
NativeMap.AddEventHandler("prompt", function(event)
    if event.blip ~= blips.race then return end

    NativeMap.UpdateCard(blips.race, {
        prompt = { label = Text.GetText("race.joined"), enabled = false },
    })
    Feed.PostHelp(Text.Translate("race.notice"))
end)

RegisterCommand(Config.command, function(_, arguments)
    if arguments[1] == "clear" then
        clear()
        return
    end

    place()
    CreateThread(function()
        local coords = arguments[1] == "valentine" and VALENTINE or GetEntityCoords(PlayerPedId())
        local ok, reason = NativeMap.Open({ coords = coords, radius = RADIUS_M })
        if not ok then
            print(("[ExampleMap] The map didn't open: %s"):format(tostring(reason)))
        end
    end)
end, false)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        for _, blip in pairs(blips) do
            RemoveBlip(blip)
        end
    end
end)
