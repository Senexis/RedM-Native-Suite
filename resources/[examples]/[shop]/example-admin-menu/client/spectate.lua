-- Spectating another player. The game only streams in players nearby, so the
-- admin is hidden and frozen under the target while the camera follows them. The
-- Spectating menu shows the target's health and steps to the previous or next
-- player; leaving it stops spectating and puts the admin back where they were

local Admin <const> = ExampleAdminMenu.Admin
local Config <const> = ExampleAdminMenu.Config

-- The target while spectating: { serverId, name, ped, returnPosition }
-- How often the spectator moves under the target
local FOLLOW_INTERVAL_MS <const> = 500

local spectating = nil

-- Whether spectating is starting or stopping now
local busy = false

--- Moves the admin's own ped, hidden and frozen or back to normal.
---@param position table Where to, as { x, y, z }.
---@param hidden boolean Whether to hide and freeze the ped.
local function placeSelf(position, hidden)
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, hidden)
    SetEntityVisible(ped, not hidden and not Admin.toggles.invisible)
    SetEntityInvincible(ped, hidden)
    SetEntityCollision(ped, not hidden, not hidden)
    RequestCollisionAtCoord(position.x, position.y, position.z)
    SetEntityCoords(ped, position.x, position.y, position.z, false, false, false, false)
end

--- Keeps the admin under the target while spectating them.
---@param serverId integer The target this thread follows.
local function followTarget(serverId)
    while spectating and spectating.serverId == serverId do
        local position = GetEntityCoords(spectating.ped)
        SetEntityCoords(PlayerPedId(), position.x, position.y, position.z - Config.spectateBelowM, false, false, false, false)
        Wait(FOLLOW_INTERVAL_MS)
    end
end

--- Stops spectating and puts the admin back where they were before.
function Admin.StopSpectating()
    if not spectating or busy then return end

    busy = true
    local returnPosition = spectating.returnPosition
    spectating = nil
    Admin.FadeOut()
    NetworkSetInSpectatorMode(false, 0)
    placeSelf(returnPosition, false)
    Admin.WaitForGround(PlayerPedId())
    DoScreenFadeIn(500)
    busy = false
end

--- Gets the player the admin is spectating.
---@return table? target { serverId, name, ped }; nil when not spectating.
function Admin.GetSpectateTarget()
    return spectating
end

--- Starts spectating a player, or moves on to another one while spectating.
---@param serverId integer The target's server id.
---@param name string The target's name.
---@param position table The target's position, as { x, y, z }, from the server.
local function startSpectating(serverId, name, position)
    if busy then return end

    -- Hide the admin under the target's position, remembering where they were
    busy = true
    local here = GetEntityCoords(PlayerPedId())
    local returnPosition = spectating and spectating.returnPosition or {
        x = here.x,
        y = here.y,
        z = here.z,
    }
    spectating = nil
    Admin.FadeOut()
    placeSelf({ x = position.x, y = position.y, z = position.z - Config.spectateBelowM }, true)

    -- Wait for the target's ped, as far players take a while to stream in
    local ped = 0
    local found = NativeShop.WaitFor(function()
        local playerIndex = GetPlayerFromServerId(serverId)
        ped = playerIndex ~= -1 and GetPlayerPed(playerIndex) or 0
        return ped ~= 0 and Admin.IsTrue(DoesEntityExist(ped))
    end, 15000)

    if not found then
        NetworkSetInSpectatorMode(false, 0)
        placeSelf(returnPosition, false)
        DoScreenFadeIn(500)
        busy = false
        NativeShop.Notify(NativeShop.GetText("spectate.notFound", { name = name }))
        return
    end

    -- Spectate them and keep the admin under them
    spectating = { serverId = serverId, name = name, ped = ped, returnPosition = returnPosition }
    NetworkSetInSpectatorMode(true, ped)
    CreateThread(function()
        followTarget(serverId)
    end)

    DoScreenFadeIn(500)
    busy = false

    -- Show the Spectating menu, or update it when it shows already
    local menu = NativeShop.GetMenu("admin_spectate")
    if menu:IsShown() then
        menu:SetSubtitle(name)
        menu:Refresh()
    elseif NativeShop.IsOpen() then
        NativeShop.GoTo("admin_spectate")
    else
        menu:Open(Admin.GetOpenOptions())
    end
end

RegisterNetEvent(ExampleAdminMenu.NAME .. ":spectate", startSpectating)

AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() or not spectating then return end

    NetworkSetInSpectatorMode(false, 0)
    placeSelf(spectating.returnPosition, false)
    DoScreenFadeIn(0)
end)
