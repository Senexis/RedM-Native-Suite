-- The developer helpers: spawning peds and objects, the closest object,
-- clearing the area nearby, where the player is (interior, scenario, position
-- formats, a list of positions), animations, hashes and an aim inspector that
-- shows what the player looks at

local Util <const> = NativeLib.Util
local Admin <const> = ExampleAdminMenu.Admin
local Config <const> = ExampleAdminMenu.Config

--- Gets the entities of one of the game's pools within a range of the player,
--- nearest first.
---@param pool string "CObject", "CVehicle" or "CPed".
---@param range number The range in meters.
---@return table[] found { entity, distance } for each entity.
local function getNearbyEntities(pool, range)
    local here = GetEntityCoords(PlayerPedId())
    local found = {}
    for _, entity in ipairs(GetGamePool(pool)) do
        local distance = #(here - GetEntityCoords(entity))
        if distance <= range then
            found[#found + 1] = { entity = entity, distance = distance }
        end
    end

    table.sort(found, function(first, second)
        return first.distance < second.distance
    end)

    return found
end

--- Deletes entities, asking the server for the networked ones, as it owns them.
--- Waits for the server, so call it from a handler or a thread.
---@param entities integer[] The entities to delete.
local function deleteEntities(entities)
    local networkIds = {}
    for _, entity in ipairs(entities) do
        if Admin.IsTrue(NetworkGetEntityIsNetworked(entity)) then
            networkIds[#networkIds + 1] = NetworkGetNetworkIdFromEntity(entity)
        else
            SetEntityAsMissionEntity(entity, true, true)
            DeleteEntity(entity)
        end
    end

    if #networkIds > 0 then
        NativeShop.Request("delete", networkIds)
    end
end

Admin.DeleteEntities = deleteEntities

--- Gets the player's position in one of the formats Print Position prints.
---@param format string "xyz", "vector2", "vector3", "vector4" or "heading".
---@return string text The position, ready to paste.
function Admin.GetPositionText(format)
    local ped = PlayerPedId()
    local position = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    if format == "vector2" then return ("vector2(%.2f, %.2f)"):format(position.x, position.y) end

    if format == "vector3" then
        return ("vector3(%.2f, %.2f, %.2f)"):format(position.x, position.y, position.z)
    end

    if format == "vector4" then
        return ("vector4(%.2f, %.2f, %.2f, %.2f)"):format(position.x, position.y, position.z, heading)
    end

    if format == "heading" then return ("%.2f"):format(heading) end

    return ("%.2f, %.2f, %.2f"):format(position.x, position.y, position.z)
end

--- Spawns a person or animal by its model name in front of the player, in a random
--- outfit. The game removes it again once nobody is near.
---@param model string Such as "a_m_m_valfarmer_01" or "a_c_deer_01".
---@return boolean ok Whether it spawned.
---@return string? problem What went wrong, for the tooltip.
function Admin.SpawnPed(model)
    local hash = joaat(model)
    if not Admin.IsTrue(IsModelValid(hash)) or Admin.IsTrue(IsModelAVehicle(hash)) then
        return false, NativeShop.GetText("actions.notPersonOrAnimal", { model = model })
    end

    if not Admin.LoadModel(hash) then
        return false, NativeShop.GetText("actions.didNotLoad", { model = model })
    end

    local ped = PlayerPedId()
    local front = GetOffsetFromEntityInWorldCoords(ped, 0.0, 3.0, 0.0)
    local spawned = CreatePed(hash, front.x, front.y, front.z, GetEntityHeading(ped) + 180.0, true, false)
    SetRandomOutfitVariation(spawned, true)
    SetModelAsNoLongerNeeded(hash)
    SetEntityAsNoLongerNeeded(spawned)
    return true
end

--- Gets the object closest to the player, within Config.objectRangeM.
---@return integer? object The object; nil when there is none.
---@return number? distance Its distance in meters.
local function getClosestObject()
    local found = getNearbyEntities("CObject", Config.objectRangeM)[1]
    if not found then return nil end

    return found.entity, found.distance
end

--- Prints the closest object's model and position to the F8 console.
---@return boolean ok Whether there was an object.
---@return string text What happened, for the tooltip.
function Admin.PrintClosestObject()
    local object, distance = getClosestObject()
    if not object then
        return false, NativeShop.GetText("tools.noObject", {
            distance = NativeShop.FormatDistance(Config.objectRangeM),
        })
    end

    local position = GetEntityCoords(object)
    print(("Closest object: model %d at %.2f, %.2f, %.2f, %.1f m away"):format(GetEntityModel(object), position.x, position.y, position.z, distance))
    return true, NativeShop.GetText("tools.printedObject", {
        model = GetEntityModel(object),
        distance = NativeShop.FormatDistance(distance),
    })
end

--- Deletes the closest object.
---@return boolean ok Whether there was an object.
---@return string text What happened, for the tooltip.
function Admin.DeleteClosestObject()
    local object, distance = getClosestObject()
    if not object then
        return false, NativeShop.GetText("tools.noObject", {
            distance = NativeShop.FormatDistance(Config.objectRangeM),
        })
    end

    local model = GetEntityModel(object)
    deleteEntities({ object })
    return true, NativeShop.GetText("tools.deletedObject", {
        model = model,
        distance = NativeShop.FormatDistance(distance),
    })
end

--- Gets the interior the player is in.
---@return integer interior The interior's id, 0 outside.
function Admin.GetInterior()
    return GetInteriorFromEntity(PlayerPedId())
end

--- Gets the hash of the scenario the player is in, such as sitting on a chair.
---@return integer? scenario The scenario's hash; nil when the player is in none.
function Admin.GetScenario()
    local ped = PlayerPedId()
    if not Admin.IsTrue(IsPedUsingAnyScenario(ped)) then return nil end

    return Citizen.InvokeNative(0x569F1E1237508DEB, ped, Citizen.ResultAsInteger()) -- _GET_ACTIVE_DYNAMIC_SCENARIO
end

--- Stops what the player is doing at once: an animation, a scenario or a task.
function Admin.CancelAnimation()
    ClearPedTasksImmediately(PlayerPedId())
end

--- Spawns an object by its model name on the ground in front of the player, frozen
--- in place.
---@param model string Such as "p_chair05x" or "p_barrel01x".
---@return boolean ok Whether it spawned.
---@return string? problem What went wrong, for the tooltip.
function Admin.SpawnObject(model)
    local hash = joaat(model)
    if not Admin.IsTrue(IsModelValid(hash)) or Admin.IsTrue(IsModelAPed(hash)) or Admin.IsTrue(IsModelAVehicle(hash)) then
        return false, NativeShop.GetText("tools.notAnObject", { model = model })
    end

    if not Admin.LoadModel(hash) then
        return false, NativeShop.GetText("actions.didNotLoad", { model = model })
    end

    local ped = PlayerPedId()
    local front = GetOffsetFromEntityInWorldCoords(ped, 0.0, 2.0, 0.0)
    local object = CreateObject(hash, front.x, front.y, front.z, true, false, true)
    SetEntityHeading(object, GetEntityHeading(ped))
    PlaceObjectOnGroundProperly(object, false)
    FreezeEntityPosition(object, true)
    SetModelAsNoLongerNeeded(hash)
    return true
end

--- Removes the peds, empty vehicles and script-spawned objects within a radius.
--- Players, the horses and vehicles they are on, and the map stay.
---@param radius number The radius in meters.
---@param pools string[] The pools to clear: "CPed", "CVehicle" and "CObject".
---@return integer count How many entities were removed.
function Admin.ClearArea(radius, pools)
    -- Keep players, their horses and the vehicles they are in
    local protected = {}
    for _, player in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(player)
        protected[ped] = true
        if Admin.IsTrue(IsPedOnMount(ped)) then
            protected[GetMount(ped)] = true
        end

        local vehicle = GetVehiclePedIsIn(ped, false)
        if vehicle ~= 0 then
            protected[vehicle] = true
        end
    end

    local entities = {}
    for _, pool in ipairs(pools) do
        for _, found in ipairs(getNearbyEntities(pool, radius)) do
            local spawned = pool ~= "CObject" or Admin.IsTrue(IsEntityAMissionEntity(found.entity))
            if not protected[found.entity] and spawned and not Admin.IsTrue(IsEntityAttached(found.entity)) then
                entities[#entities + 1] = found.entity
            end
        end
    end

    deleteEntities(entities)
    return #entities
end

-- The positions Record Position kept, as the text it prints
local recorded = {}

--- Adds the player's position to the recorded list.
---@return integer count How many positions the list holds now.
function Admin.RecordPosition()
    recorded[#recorded + 1] = Admin.GetPositionText("vector4")
    Admin.state.recorded = #recorded
    return #recorded
end

--- Prints every recorded position to the F8 console, as a Lua list to paste.
---@return integer count How many positions it printed.
function Admin.PrintRecorded()
    print(("{\n    %s,\n}"):format(table.concat(recorded, ",\n    ")))
    return #recorded
end

--- Empties the recorded list.
function Admin.ClearRecorded()
    recorded = {}
    Admin.state.recorded = 0
end

--- Plays an animation on the player, by its dictionary and name, until it ends or
--- is canceled.
---@param dictionary string Such as
--- "amb_rest@world_human_smoke_cigar@male_a@idle_a".
---@param name string Such as "idle_a".
---@return boolean ok Whether the dictionary loaded.
function Admin.PlayAnimation(dictionary, name)
    RequestAnimDict(dictionary)
    local loaded = NativeShop.WaitFor(function()
        return Admin.IsTrue(HasAnimDictLoaded(dictionary))
    end, 3000)
    if not loaded then return false end

    TaskPlayAnim(PlayerPedId(), dictionary, name, 8.0, -8.0, -1, 1, 0.0, false, 0, false, 0, false)
    RemoveAnimDict(dictionary)
    return true
end

-- The look of text on screen: how far its shadow sits from it, and the backdrop
-- behind it (its color, about how wide a character and how high a line are at
-- scale 1, and the space around it)
local SHADOW_OFFSET <const> = 0.0012
local BACKDROP <const> = { 0, 0, 0, 150 }
local CHAR_WIDTH <const> = 0.0186
local LINE_HEIGHT <const> = 0.0786
local BACKDROP_PADDING <const> = 0.004

--- Draws text centered on a screen point, with a shadow and a dark backdrop so it
--- reads on any background. Call it every frame.
---@param text any The text, a string or a translated text.
---@param x number Its middle, from 0 to 1.
---@param y number Its top, from 0 to 1.
---@param scale number Its scale.
local function drawText(text, x, y, scale)
    -- Point the draws at the screen: the game resets the target every frame
    Util.SetScreenRenderTarget()

    text = NativeShop.ToString(text)
    local textWidth = #text * CHAR_WIDTH * scale
    local width = textWidth + BACKDROP_PADDING * 2
    local height = LINE_HEIGHT * scale + BACKDROP_PADDING * 2
    DrawRect(x + 0.0, y - BACKDROP_PADDING + height / 2, width, height, BACKDROP[1], BACKDROP[2], BACKDROP[3], BACKDROP[4], false, true)

    -- DisplayText and SetTextColor do nothing on build 1436 and later, so the
    -- text draws with their _BG_ versions, from the backdrop's left edge, as
    -- those may not center it
    local left = x - textWidth / 2
    for pass = 1, 2 do
        local shadow = pass == 1
        local offset = shadow and SHADOW_OFFSET or 0.0
        BgSetTextScale(scale + 0.0, scale + 0.0)
        if shadow then
            BgSetTextColor(0, 0, 0, 235)
        else
            BgSetTextColor(255, 255, 255, 235)
        end

        BgDisplayText(Admin.CreateVarString(text), left + offset, y + offset)
    end
end

Admin.DrawText = drawText

--- Runs one frame of the inspector: a line from the camera, and what it hits.
---@return string info What the line hits, as the inspector shows it.
---@return integer? entity The entity it hits; nil for the ground or nothing.
local function inspectFrame()
    -- Cast a line from the camera the way it looks
    local ped = PlayerPedId()
    local from = GetGameplayCamCoord()
    local rotation = GetGameplayCamRot(2)
    local pitch = math.rad(rotation.x)
    local heading = math.rad(rotation.z)
    local range = Config.inspectRangeM
    local to = vector3(from.x - math.sin(heading) * math.cos(pitch) * range, from.y + math.cos(heading) * math.cos(pitch) * range, from.z + math.sin(pitch) * range)

    local test = StartShapeTestRay(from.x, from.y, from.z, to.x, to.y, to.z, -1, ped, 0)
    local _, hit, hitPosition, _, entity = GetShapeTestResult(test)
    if not Admin.IsTrue(hit) then return NativeShop.GetText("tools.nothingInReach") end

    -- Draw the line from the player's head to what it hits
    local head = GetPedBoneCoords(ped, 21030, 0.0, 0.0, 0.0) -- SKEL_Head
    DrawLine(head.x, head.y, head.z, hitPosition.x, hitPosition.y, hitPosition.z, 255, 25, 25, 255)

    -- Describe the entity it hits, or the point when it hits no entity. A map
    -- building gives a handle with no model, at the origin, so it counts as none
    if entity == 0 or not Admin.IsTrue(DoesEntityExist(entity)) or GetEntityModel(entity) == 0 then
        return ("%.2f, %.2f, %.2f"):format(hitPosition.x, hitPosition.y, hitPosition.z)
    end

    local position = GetEntityCoords(entity)
    local where = ("%.2f, %.2f, %.2f"):format(position.x, position.y, position.z)
    return NativeShop.Translate("tools.inspected", {
        model = GetEntityModel(entity),
        position = where,
        heading = ("%.1f"):format(GetEntityHeading(entity)),
    }), entity
end

--- Turns the aim inspector on or off. While on, it shows what the camera looks at;
--- one control prints it to the F8 console and another deletes it.
---@param on boolean Whether the inspector is on.
function Admin.SetInspecting(on)
    if Admin.state.inspecting == on then return end

    Admin.state.inspecting = on
    if not on then return end

    local printControl = joaat(Config.inspectPrintControl)
    local deleteControl = joaat(Config.inspectDeleteControl)
    CreateThread(function()
        local prompts = Admin.ShowControls({
            { Config.inspectPrintControl, NativeShop.GetText("tools.print") },
            { Config.inspectDeleteControl, NativeShop.GetText("tools.delete") },
        })
        while Admin.state.inspecting do
            local info, entity = inspectFrame()
            info = NativeShop.ToString(info)
            drawText(info, 0.5, 0.85, 0.4)
            if Admin.IsTrue(IsControlJustPressed(0, printControl)) then
                print(("Inspected: %s"):format(info))
            end

            if entity and not Admin.IsTrue(IsPedAPlayer(entity)) and Admin.IsTrue(IsControlJustPressed(0, deleteControl)) then
                deleteEntities({ entity })
                print(("Deleted: %s"):format(info))
            end

            Wait(0)
        end

        Admin.HideControls(prompts)
    end)
end

--- Gets the tip the aim inspector shows when it starts.
---@return string tip
function Admin.GetInspectorTip()
    return NativeShop.Translate("tools.inspectorOn", {
        command = Config.commands.menu .. " inspect",
    })
end
