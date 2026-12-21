-- Shared pieces of the admin menu: the permission every menu needs, the game's
-- feed for shards, a teleport that finds the ground, and the helpers every menu
-- uses to build its rows

local DataView <const> = NativeLib.DataView
local UiFeed <const> = NativeLib.Natives.UiFeed
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Prompts <const> = NativeLib.Prompts
local Config <const> = ExampleAdminMenu.Config

-- The slots of the structs a shard post takes: its duration, and its texts
local DURATION_SLOTS <const> = 7
local TEXT_SLOTS <const> = 8

---@class Admin
---@field lastPosition table? { x, y, z } before the last teleport.
---@field state table The store of what the admin set here, see Admin.state below.
---@field toggles table<string, boolean> Whether each toggle is on, by toggle id.
---@field overlays table<string, boolean> Whether blips, names and coords show.
local Admin = {
    lastPosition = nil,
}
ExampleAdminMenu.Admin = Admin

-- What the admin set here, in a store so every row that shows it follows along
-- mode: the player mode, "normal", "noclip", "freecam", "god" or "jump"
-- toggles: whether each toggle is on, by toggle id
-- overlays: whether the blips, the names and the position on screen show
-- inspecting: whether the aim inspector is on
-- world: what the server last said about the world, see server/world.lua
-- waypoint: whether a waypoint is set, polled while a row that needs one shows
-- recorded: how many positions Record Positions holds
-- where: the interior and scenario the player is in, polled while Developer shows
Admin.state = NativeShop.CreateStore({
    mode = "normal",
    toggles = {},
    overlays = { blips = false, names = false, coords = false },
    inspecting = false,
    world = { frozen = false },
    waypoint = false,
    recorded = 0,
    where = { interior = 0 },
})
Admin.toggles = Admin.state.toggles
Admin.overlays = Admin.state.overlays

-- Every admin menu needs the ace permission: the shop asks the server whether the
-- player has it, and grays out the menus with this reason while they do not
NativeShop.SetPermission("admin", {
    ace = Config.permission,
    reason = NativeShop.GetText("common.noAccess", { permission = Config.permission }),
})
Admin.NO_ACCESS = NativeShop.GetText("common.noAccessNotice", { permission = Config.permission })
Admin.LIVE_TOOLTIP = NativeShop.GetText("common.updatesEvery", {
    time = NativeShop.FormatDuration(Config.refreshMs / 1000),
})
Admin.EVERY_SECOND_TOOLTIP = NativeShop.GetText("common.updatesEverySecond")
Admin.PRINTED_TOOLTIP = NativeShop.GetText("common.printed")
Admin.KEYBOARD_TOOLTIP = NativeShop.GetText("common.typed")

--- Gets the options the admin menu opens with: walking, an orbit camera, and no
--- closing on its own teleport fades, landings or damage.
---@return table options Open options for NativeShop.Open or a menu's Open.
function Admin.GetOpenOptions()
    return {
        allowWalking = true,
        orbitCamera = true,
        interrupts = { fade = false, damage = false, moving = "open" },
    }
end

-- The same interrupts on the menu itself, for when it opens from another menu;
-- a menu's own interrupts are only on or off, so falling is off there
Admin.MENU_INTERRUPTS = { fade = false, damage = false, moving = false }

--- Checks whether a native's answer means yes; natives answer true or 1.
---@param value any The native's answer.
---@return boolean
function Admin.IsTrue(value)
    return value == true or value == 1
end

--- Creates a literal var string for the feed. VAR_STRING is exposed as VarString or
--- CreateVarString depending on the build.
---@param text string The text.
---@return integer varString The var string.
local function createVarString(text)
    if type(VarString) == "function" then return VarString(10, "LITERAL_STRING", text) end
    if type(CreateVarString) == "function" then
        return CreateVarString(10, "LITERAL_STRING", text)
    end

    return Citizen.InvokeNative(0xFA925AC00EB830B9, 10, "LITERAL_STRING", text, Citizen.ResultAsLong()) -- VAR_STRING
end

Admin.CreateVarString = createVarString

--- Shows controls on screen as the game's prompts, until Admin.HideControls removes
--- them.
---@param controls table[] The controls, each { control name, text }.
---@return integer[] prompts The prompts, in the order of the controls.
function Admin.ShowControls(controls)
    local prompts = {}
    for _, control in ipairs(controls) do
        local prompt = UiPrompt.RegisterBegin()
        UiPrompt.SetControlAction(prompt, joaat(control[1]))
        UiPrompt.SetText(prompt, createVarString(NativeShop.ToString(control[2])))
        UiPrompt.SetStandardMode(prompt, true)
        UiPrompt.SetEnabled(prompt, true)
        UiPrompt.SetVisible(prompt, true)
        UiPrompt.RegisterEnd(prompt)
        prompts[#prompts + 1] = Prompts.Track(prompt)
    end

    return prompts
end

--- Changes the text of a prompt Admin.ShowControls showed.
---@param prompt integer The prompt.
---@param text any The new text.
function Admin.SetControlText(prompt, text)
    UiPrompt.SetText(prompt, createVarString(NativeShop.ToString(text)))
end

--- Removes prompts Admin.ShowControls showed.
---@param prompts integer[] The prompts.
function Admin.HideControls(prompts)
    for _, prompt in ipairs(prompts) do
        Prompts.Delete(prompt)
    end
end

--- Packs values into a struct of 8-byte slots, as the feed natives read it. Missing
--- values are 0.
---@param values integer[] The values, in slot order.
---@param count integer How many slots the struct has.
---@return table struct The packed slots, as a DataView.
local function packSlots(values, count)
    local buffer = DataView.ArrayBuffer(count * 8)
    for index = 1, count do
        buffer:SetInt64((index - 1) * 8, values[index] or 0)
    end

    return buffer
end

--- Shows a title and a line in the middle of the screen, as the game's mission
--- shards do.
---@param title any The title, a string or a translated text.
---@param text any The line under it.
---@param duration integer? How long it shows, in ms; 8000 when left out.
function Admin.ShowShard(title, text, duration)
    UiFeed.PostTwoTextShard(
        packSlots({ duration or 8000 }, DURATION_SLOTS),
        packSlots({
            0,
            createVarString(NativeShop.ToString(title)),
            createVarString(NativeShop.ToString(text)),
        }, TEXT_SLOTS),
        true,
        true
    )
end

--- Gets what moves when the player teleports: their vehicle or horse, or the
--- player.
---@return integer entity The vehicle, horse or ped.
function Admin.GetCarrier()
    local ped = PlayerPedId()
    if Admin.IsTrue(IsPedOnMount(ped)) then return GetMount(ped) end

    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle ~= 0 then return vehicle end

    return ped
end

--- Gets the animals pulling a wagon or coach.
---@param vehicle integer The vehicle.
---@return integer[] animals None for a vehicle without a harness, or a horse.
function Admin.GetDraftAnimals(vehicle)
    local animals = {}
    local model = GetEntityModel(vehicle)
    if not Admin.IsTrue(IsModelAVehicle(model)) or not Admin.IsTrue(IsDraftVehicle(vehicle)) then
        return animals
    end

    local count = Citizen.InvokeNative(0x5B1A26BB18E7D451, model, Citizen.ResultAsInteger()) or 0 -- _GET_NUM_DRAFT_VEHICLE_HARNESS_PED
    for harness = 0, count - 1 do
        local animal = Citizen.InvokeNative(0xA8BA0BAE0173457B, vehicle, harness, Citizen.ResultAsInteger()) -- _GET_PED_IN_DRAFT_HARNESS
        if animal and animal ~= 0 then
            animals[#animals + 1] = animal
        end
    end

    return animals
end

--- Gets a value out of a maximum as a whole percentage.
---@param value number The value.
---@param max number The maximum.
---@return integer? percent Nil when the maximum is not known.
function Admin.GetPercent(value, max)
    if not value or not max or max <= 0 then return nil end

    return math.floor(value / max * 100 + 0.5)
end

--- Gets the local player's stamina and dead eye bars as percentages, and how fast
--- they move in meters a second, on foot, on horseback or in a vehicle.
---@return table stats { stamina, deadEye, speed }
function Admin.GetStats()
    local ped = PlayerPedId()
    local player = PlayerId()
    local stamina = Citizen.InvokeNative(0x775A1CA7893AA8B5, ped, Citizen.ResultAsFloat()) -- _GET_PED_STAMINA
    local maxStamina = Citizen.InvokeNative(0xCB42AFE2B613EE55, ped, Citizen.ResultAsFloat()) -- _GET_PED_MAX_STAMINA
    local deadEye = Citizen.InvokeNative(0xA81D24AE0AF99A5E, player, Citizen.ResultAsFloat()) -- _GET_PLAYER_DEAD_EYE
    local maxDeadEye = Citizen.InvokeNative(0x592F58BC4D2A2CF3, player, 0, Citizen.ResultAsFloat()) -- _GET_PLAYER_MAX_DEAD_EYE
    return {
        stamina = Admin.GetPercent(stamina, maxStamina),
        deadEye = Admin.GetPercent(deadEye, maxDeadEye),
        speed = GetEntitySpeed(Admin.GetCarrier()),
    }
end

--- Waits for a model to load, up to five seconds.
---@param hash integer The model's hash.
---@return boolean loaded Whether the model loaded in time.
function Admin.LoadModel(hash)
    RequestModel(hash)
    return NativeShop.WaitFor(function()
        return Admin.IsTrue(HasModelLoaded(hash))
    end, 5000)
end

--- Fades the screen out and waits until it is black, up to two seconds.
function Admin.FadeOut()
    DoScreenFadeOut(500)
    NativeShop.WaitFor(function()
        return Admin.IsTrue(IsScreenFadedOut())
    end, 2000)
end

--- Waits until the game has loaded the ground around an entity that was just moved,
--- up to five seconds, so it does not fall through.
---@param entity integer The entity that was moved.
function Admin.WaitForGround(entity)
    NativeShop.WaitFor(function()
        return Admin.IsTrue(HasCollisionLoadedAroundEntity(entity))
    end, 5000)
end

--- Gets the height of the ground under a point, waiting up to three seconds for the
--- game to load the area.
---@param x number The point's x.
---@param y number The point's y.
---@return number? z The ground's height; nil when it finds none.
local function getGroundZ(x, y)
    local groundZ = nil
    NativeShop.WaitFor(function()
        RequestCollisionAtCoord(x, y, 100.0)
        local found, z = GetGroundZAndNormalFor_3dCoord(x, y, 1000.0)
        groundZ = Admin.IsTrue(found) and z or nil
        return groundZ ~= nil
    end, 3000)

    return groundZ
end

-- The map zones of Guarma, the island off the map, as GetMapZoneAtCoords has them
local GUARMA_ZONES <const> = { joaat("Guarma"), joaat("GuarmaD") }

--- Checks whether a point is on Guarma.
---@param position table The point, as { x, y, z }.
---@return boolean
function Admin.IsGuarma(position)
    local zone = GetMapZoneAtCoords(vector3(position.x, position.y, position.z or 0.0), 10) or 0
    for _, hash in ipairs(GUARMA_ZONES) do
        if (zone & 0xFFFFFFFF) == (hash & 0xFFFFFFFF) then return true end
    end

    return false
end

--- Switches the world between the mainland and Guarma: the sea, the horizon and the
--- map.
---@param toGuarma boolean True for Guarma, false for the mainland.
local function setGuarmaWorld(toGuarma)
    SetGuarmaWorldhorizonActive(toGuarma)
    SetWorldWaterType(toGuarma and 1 or 0)
    SetMinimapZone(toGuarma and 1935063277 or -1868977180)
end

--- Moves an entity to a position, finding the ground when there is no height.
--- Crossing to or from Guarma switches the world along.
---@param entity integer The entity to move.
---@param position table { x, y, z }; z = nil finds the ground there.
local function moveEntity(entity, position)
    local toGuarma = Admin.IsGuarma(position)
    if toGuarma ~= Admin.IsGuarma(Admin.lastPosition) then
        setGuarmaWorld(toGuarma)
    end

    local z = position.z
    if not z then
        FreezeEntityPosition(entity, true)
        SetEntityCoords(entity, position.x, position.y, 100.0, false, false, false, false)
        z = getGroundZ(position.x, position.y) or 100.0
        FreezeEntityPosition(entity, false)
    end

    SetEntityCoords(entity, position.x, position.y, z, false, false, false, false)
    Admin.WaitForGround(entity)
end

--- Moves the player (with their horse or vehicle) behind a screen fade, and
--- remembers where they were for Back. The screen fades back in even on failure.
---@param position table { x, y, z }; z = nil finds the ground there.
function Admin.Teleport(position)
    -- A whole number reaches a native as an integer and reads as a broken float,
    -- which locks the game up, so every coordinate is made a float
    local target = {
        x = position.x + 0.0,
        y = position.y + 0.0,
        z = position.z and position.z + 0.0,
    }
    for _, value in pairs(target) do
        if value ~= value or math.abs(value) > Config.teleportLimit then
            print(("[ExampleAdminMenu] Warning: The position is off the map. Ignoring the teleport.\n  Position: %s, %s, %s"):format(target.x, target.y, tostring(target.z)))
            return
        end
    end

    local entity = Admin.GetCarrier()
    local from = GetEntityCoords(entity)
    Admin.lastPosition = { x = from.x, y = from.y, z = from.z }

    Admin.FadeOut()
    local ok, failure = pcall(moveEntity, entity, target)
    if not ok then
        print(("[ExampleAdminMenu] Error: The teleport failed:\n  %s"):format(tostring(failure)))
    end

    DoScreenFadeIn(500)
end

--- Formats a percentage as text, such as "80%", or "Unknown".
---@param value integer? The percentage.
---@return string|table text The text.
function Admin.FormatPercent(value)
    return value and NativeShop.FormatPercent(value / 100) or NativeShop.Translate("common.unknown")
end

--- Formats a speed as text in the player's units, such as "24 kph", or "Unknown".
---@param value number? The speed in meters a second.
---@return string|table text The text.
function Admin.FormatSpeed(value)
    return value and NativeShop.FormatSpeed(value) or NativeShop.Translate("common.unknown")
end

--- Formats how long ago something happened, such as "5 min ago" or "just now".
---@param time integer When it happened, as the server's os.time().
---@param now integer The server's os.time() when it sent the time.
---@return string|table text The text.
function Admin.FormatAgo(time, now)
    if not time then return NativeShop.Translate("common.unknown") end

    return NativeShop.FormatAgo(now - time)
end

--- Copies a list of choices to an options row's options, which take only option
--- keys; the ids stay in the list the row's handlers read.
---@param choices table[] Each { id, label, description?, tooltip?, prompts? }.
---@return table[] options
function Admin.ToOptions(choices)
    local options = {}
    for index, choice in ipairs(choices) do
        options[index] = {
            label = choice.label,
            description = choice.description,
            tooltip = choice.tooltip,
            prompts = choice.prompts,
        }
    end

    return options
end

--- Formats a ban length in hours, such as "3 days" or "Permanent".
---@param hours integer The hours; 0 is permanent.
---@return table text The text.
function Admin.FormatHours(hours)
    if hours == 0 then return NativeShop.GetText("common.permanent") end

    return NativeShop.FormatDuration(hours * 3600)
end

--- Ends text someone typed, such as a reason, as a sentence: with a period unless
--- it has one.
---@param text string The text.
---@return string text
function Admin.EndSentence(text)
    if text:find("[%.!?]$") then return text end

    return text .. "."
end

--- Asks for text on the game's keyboard.
---@param options table What NativeShop.ShowKeyboard takes.
---@return string? text Nil when the player cancels or types nothing.
function Admin.AskText(options)
    local text = NativeShop.ShowKeyboard(options)
    if text == "" then return nil end

    return text
end

-- Whether a waypoint is set, for the rows that need one, while a menu with one
-- shows
Admin.state:Poll("waypoint", function()
    return Admin.IsTrue(IsWaypointActive())
end, 500)

--- Checks whether a waypoint is set, for a row's enabled key: the row follows it
--- while it shows.
---@return boolean
function Admin.HasWaypoint()
    return Admin.state.waypoint == true
end
