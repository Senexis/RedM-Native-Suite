-- The world admins set for everyone (weather, time of day, wind), applied on
-- every client and again on joining, and the admin's own overlays: blips for
-- every player on the map, names over players' heads and the position on screen

local Config <const> = ExampleAdminMenu.Config
local Admin <const> = ExampleAdminMenu.Admin

-- How often a set weather is applied again
local WEATHER_REAPPLY_MS <const> = 60000

-- How often the name tags update
local TAGS_INTERVAL_MS <const> = 250

-- The blip style of the player blips, and their sprite
local BLIP_STYLE <const> = 1664425300 -- BLIP_STYLE_FRIENDLY
local BLIP_SPRITE <const> = `blip_ambient_companion`

--- Sets the weather for this client, blending in.
---@param weather string A weather type name, such as "RAIN".
local function setWeather(weather)
    SetWeatherType(joaat(weather), true, true, true, Config.weatherTransitionSeconds + 0.0, false) -- _SET_WEATHER_TYPE
end

--- Sets this client's clock, standing still or running on from there.
---@param hour integer 0 to 23.
---@param minute integer 0 to 59.
---@param frozen boolean Whether the clock stands still.
local function overrideClock(hour, minute, frozen)
    NetworkClockTimeOverride(hour, minute, 0, 0, frozen) -- NETWORK_CLOCK_TIME_OVERRIDE
end

--- Applies the world the server sent: each field admins set, and the game's own
--- cycle for the rest.
---@param changed string? The field that changed; nil applies everything.
local function applyWorld(changed)
    local world = NativeShop.ToPlain(Admin.state.world)
    if world.weather and (not changed or changed == "weather") then
        setWeather(world.weather)
    elseif changed == "weather" then
        pcall(Citizen.InvokeNative, 0x80A398F16FFE3CC3) -- CLEAR_OVERRIDE_WEATHER
    end

    if world.hour and (not changed or changed == "hour" or changed == "frozen") then
        overrideClock(world.hour, 0, world.frozen)
    elseif changed == "hour" or changed == "frozen" then
        NetworkClearClockTimeOverride()
        if world.frozen then
            overrideClock(GetClockHours(), GetClockMinutes(), true)
        end
    end

    if world.wind and (not changed or changed == "wind") then
        SetWindSpeed(world.wind)
    elseif changed == "wind" then
        SetWindSpeed(-1.0)
    end
end

RegisterNetEvent(ExampleAdminMenu.NAME .. ":world", function(world, changed)
    Admin.state.world = world or {}
    applyWorld(changed)
end)

-- Every player asks for the world as they join, so they see what admins set
CreateThread(function()
    local ok, world = NativeShop.Request("world")
    if ok and type(world) == "table" then
        Admin.state.world = world
        applyWorld()
    end
end)

-- The weather the game resets now and then, so a set weather is applied again
CreateThread(function()
    while true do
        Wait(WEATHER_REAPPLY_MS)
        local weather = NativeShop.ToPlain(Admin.state.world).weather
        if weather then
            setWeather(weather)
        end
    end
end)

-- The player blips, by server id
local blips = {}

--- Removes every player blip.
local function removeBlips()
    for serverId, blip in pairs(blips) do
        RemoveBlip(blip)
        blips[serverId] = nil
    end
end

--- Updates the player blips from the server's player list: one per other player,
--- where they are.
---@param list table[] The online players, from the players callback.
local function updateBlips(list)
    local seen = {}
    local you = GetPlayerServerId(PlayerId())
    for _, player in ipairs(list) do
        if player.serverId ~= you then
            seen[player.serverId] = true
            local position = player.position
            if not blips[player.serverId] then
                local blip = BlipAddForCoords(BLIP_STYLE, position.x, position.y, position.z)
                SetBlipSprite(blip, BLIP_SPRITE, true)
                SetBlipScale(blip, 0.6)
                SetBlipName(blip, ("[%d] %s"):format(player.serverId, player.name))
                blips[player.serverId] = blip
            else
                SetBlipCoords(blips[player.serverId], position.x, position.y, position.z)
            end
        end
    end

    -- Remove the blips of players who left
    for serverId, blip in pairs(blips) do
        if not seen[serverId] then
            RemoveBlip(blip)
            blips[serverId] = nil
        end
    end
end

-- The name tags over players' heads, by player index: { tag, ped }
local tags = {}

--- Hides and removes one name tag.
---@param tag integer The tag's id.
local function removeTag(tag)
    -- Hidden first, so a removal that fails leaves nothing on screen. The native
    -- takes a pointer to the id, as a plain id throws
    SetMpGamerTagVisibility(tag, 0)
    local ok, reason = pcall(Citizen.InvokeNative, 0x839BFD7D7E49FE09, Citizen.PointerValueIntInitialized(tag)) -- REMOVE_MP_GAMER_TAG
    if not ok then
        print(("[ExampleAdminMenu] Warning: A name tag could not be removed; it stays hidden.\n  Error: %s"):format(tostring(reason)))
    end
end

--- Removes every name tag.
local function removeTags()
    for playerIndex, entry in pairs(tags) do
        removeTag(entry.tag)
        tags[playerIndex] = nil
    end
end

--- Shows "[id] name" over every player's head within range, as game name tags.
--- Each player keeps one tag, made again only when their ped changes.
local function updateTags()
    local here = GetEntityCoords(PlayerPedId())
    local seen = {}
    for _, playerIndex in ipairs(GetActivePlayers()) do
        seen[playerIndex] = true
        local ped = GetPlayerPed(playerIndex)
        local entry = tags[playerIndex]
        if entry and entry.ped ~= ped then
            removeTag(entry.tag)
            entry = nil
        end

        if not entry then
            local text = ("[%d] %s"):format(GetPlayerServerId(playerIndex), GetPlayerName(playerIndex))
            entry = { tag = CreateFakeMpGamerTag(ped, text, false, false, "", 0), ped = ped }
            tags[playerIndex] = entry
        end

        -- Show it nearby, in full, and hide it further away
        local near = #(here - GetEntityCoords(ped)) <= Config.namesRangeM
        SetMpGamerTagVisibility(entry.tag, near and 3 or 0)
    end

    -- Remove the tags of players who left
    for playerIndex, entry in pairs(tags) do
        if not seen[playerIndex] then
            removeTag(entry.tag)
            tags[playerIndex] = nil
        end
    end
end

-- The overlays running now, by name
local running = {}

--- Keeps the blips of the players online until the overlay is turned off. The blips
--- follow the server's player list, which knows where far players are.
local function runBlipsOverlay()
    while Admin.overlays.blips do
        local ok, patch = NativeShop.Request("players")
        if ok then
            Admin.ApplyPatch(patch)
            updateBlips(NativeShop.ToPlain(Admin.data).online)
        end

        Wait(Config.refreshMs)
    end

    removeBlips()
    running.blips = nil
end

--- Keeps the name tags of the players nearby until the overlay is turned off.
local function runNamesOverlay()
    while Admin.overlays.names do
        updateTags()
        Wait(TAGS_INTERVAL_MS)
    end

    removeTags()
    running.names = nil
end

--- Draws the player's position and heading every frame until the overlay is turned
--- off.
local function runCoordsOverlay()
    while Admin.overlays.coords do
        local ped = PlayerPedId()
        local position = GetEntityCoords(ped)
        local where = ("%.2f, %.2f, %.2f"):format(position.x, position.y, position.z)
        Admin.DrawText(
            NativeShop.Translate("world.coordinates", {
                position = where,
                heading = ("%.1f"):format(GetEntityHeading(ped)),
            }),
            0.5,
            0.02,
            0.35
        )
        Wait(0)
    end

    running.coords = nil
end

-- The loop each overlay runs while it is on
local OVERLAY_LOOPS <const> = {
    blips = runBlipsOverlay,
    names = runNamesOverlay,
    coords = runCoordsOverlay,
}

--- Turns an overlay on or off. Each overlay runs a loop of its own while it is on.
---@param name string "blips", "names" or "coords".
---@param on boolean Whether it shows.
function Admin.SetOverlay(name, on)
    Admin.overlays[name] = on
    if not on or running[name] then return end

    local loop = OVERLAY_LOOPS[name]
    if not loop then return end

    running[name] = true
    CreateThread(loop)
end

AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end

    removeBlips()
    removeTags()
end)
