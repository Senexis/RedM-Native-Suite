-- The counter book: the game's catalog lying on a shop counter, as
-- `shop_general` drives it
--
-- We lay the detailed book (MP001_S_MP_CATALOGUE01X_STORE) where the counter's
-- book lies, over the shopkeeper's low-detail scenario prop when there is one, and
-- play the anim scene of the player reading it. A scripted camera looks down on
-- the book, with the game's zoom and look, while a lightrig, a timecycle and the
-- shop's audio sceneset set the mood. The pages, focus, prompts and stamps are the
-- handheld book's (book.lua)

local Util <const> = NativeLib.Util
local Config <const> = NativeCatalog.Config
local Anims <const> = NativeCatalog.Anims
local Pages <const> = NativeCatalog.Pages
local Layouts <const> = NativeCatalog.Layouts
local WeaponCameras <const> = NativeCatalog.WeaponCameras

local Counter = {}
NativeCatalog.Counter = Counter

-- The detailed book's model
Counter.MODEL = `MP001_S_MP_CATALOGUE01X_STORE`

-- The shopkeeper scenario's book prop, by its place in the scenario
local SCENARIO_PROP <const> = "mp001_s_mp_catalogue01x_noanim_PH_R_HAND"

-- The player's scene by the player's body, the lightrig over the book, the
-- timecycle and the shop's audio sceneset
local SCENE_MALE <const> = "script@ambient@shop@CATALOG_PLAYER"
local SCENE_FEMALE <const> = "mp_shop@female@CATALOG_PLAYER"
local LIGHTRIG <const> = "lightrig@catalogue_generic"
local LIGHTRIG_OFFSET <const> = { -0.12, 0.172, 1.0 }
local TIMECYCLE <const> = "INT_Catalogue_Exposure"
local AUDIO <const> = "catalogue"
local AUDIO_SET <const> = "shop_scenes"

-- The camera's offset from the book and its pitch, as the game sets them
-- Its field of view, zoom, easing, look speeds and hand shake are in
-- Config.counterCamera
local CAMERA <const> = `DEFAULT_SCRIPTED_CAMERA`
local BASE <const> = { x = 0.1336, y = -0.222, z = 0.4709 }
local BASE_PITCH_DEG <const> = -84.8505

-- How far a frame of looking pans the zoomed camera, slower on a controller
local ZOOM_PAN <const> = 0.03
local ZOOM_PAN_PAD <const> = 0.018

-- The rotation orders the game gives its counter camera
-- XYZ, so looking turns the view over the book, and YXZ while customizing
local ROTATION_ORDER <const> = 0 -- XYZ
local CUSTOMIZE_ROTATION_ORDER <const> = 2 -- YXZ

-- Where the camera eases back to once a weapon is laid down: the book's own camera
local BOOK_CAMERA <const> = {
    BASE.x,
    BASE.y,
    BASE.z,
    BASE_PITCH_DEG,
    0.0,
    0.0,
    Config.counterCamera.fovDeg,
}

-- The scene bool the game sets while its camera shows the book, and the close
-- anim's phase at which it lets go of it
local CAM_BOOL <const> = "CAM_BOOL"
local CAM_BOOL_OFF_PHASE <const> = 0.69

-- The controls that zoom, look and move the focus
local ZOOM <const> = "INPUT_INSPECT_ZOOM"
local LOOK_UD <const> = "INPUT_LOOK_UD"
local LOOK_LR <const> = "INPUT_LOOK_LR"
local NAVIGATION <const> = {
    "INPUT_GAME_MENU_LEFT",
    "INPUT_GAME_MENU_RIGHT",
    "INPUT_GAME_MENU_UP",
    "INPUT_GAME_MENU_DOWN",
}

-- The controls we block while the player reads, as the scene holds them
local BLOCKED_NAMES <const> = {
    "INPUT_MOVE_LR",
    "INPUT_MOVE_UD",
    "INPUT_SPRINT",
    "INPUT_JUMP",
    "INPUT_DUCK",
    "INPUT_ATTACK",
    "INPUT_AIM",
    "INPUT_ENTER",
    "INPUT_COVER",
    "INPUT_NEXT_CAMERA",
    "INPUT_OPEN_WHEEL_MENU",
}

-- Their hashes, looked up once
local BLOCKED <const> = {}
for index, name in ipairs(BLOCKED_NAMES) do
    BLOCKED[index] = Util.GetHash(name)
end

-- The open anim's phase past which the game lights the book and starts its camera
-- The player has walked up to the counter by then
local CAMERA_PHASE <const> = 0.27

-- The weapon views by the weapon's kind, as `shop_general` shifts the book to one
-- Each has the scene entity the weapon is given to, the playlists that lift it
-- from the book and lay it back, the player's clip once it is lifted, and where a
-- weapon swapped in lies against the book (its offset and rotation)
local VIEWS <const> = {
    pistol = {
        entity = "PISTOL_2",
        enter = "PBL_BUY_PISTOL_VIEW_ENTER",
        exit = "PBL_BUY_PISTOL_VIEW_EXIT",
        loop = "buy_pistol_view_loop_plyr",
        offset = { 0.198, 0.2005, 0.0066 },
        rotation = { 82.793, 30.6369, -211.8437 },
    },
    rifle = {
        entity = "RIFLE_1",
        enter = "PBL_BUY_RIFLE_VIEW_ENTER",
        exit = "PBL_BUY_RIFLE_VIEW_EXIT",
        loop = "buy_rifle_view_loop_plyr",
        offset = { 0.2551, 0.1988, 0.0092 },
        rotation = { 83.4976, 9.5852, -189.2726 },
    },
    bow = {
        entity = "BOW",
        enter = "PBL_BUY_BOW_VIEW_ENTER",
        exit = "PBL_BUY_BOW_VIEW_EXIT",
        loop = "buy_rifle_view_loop_plyr",
        offset = { 0.12, 0.25, 0.02 },
        rotation = { 88.31, -1.07, -93.6 },
    },
}

-- The player's clip once the book is back at rest after the view, and the
-- dictionaries of the clips
local BOOK_LOOP <const> = "buy_base_section_r2_plyr"
local CLIPS_MALE <const> = "mech_inspection@catalog"
local CLIPS_FEMALE <const> = "mp_mech_inspection@female@catalog"

-- The smallest scale we draw the weapon at, as the game does
local WEAPON_SCALE <const> = 2.0

-- How long the weapon may take to load, and an anim to play, before we stop
-- waiting for them
local VIEW_LOAD_MS <const> = 5000
local VIEW_ANIM_MS <const> = 6000

--- Gets the playlists of the book's anims and of the weapon view.
---@return string[] playlists The playlist names, sorted.
local function getPlaylists()
    local list = {}
    for _, anim in pairs(Anims.list) do
        list[#list + 1] = anim.playlist
    end

    for _, view in pairs(VIEWS) do
        list[#list + 1] = view.enter
        list[#list + 1] = view.exit
    end

    table.sort(list)
    return list
end

--- Reads a place from an `at` option: a vector4 with the heading, a vector3, or a
--- table.
---@param at any The option's value.
---@return number? x The x coordinate.
---@return number? y The y coordinate.
---@return number? z The z coordinate.
---@return number heading The heading, 0 when it has none.
local function readPlace(at)
    local kind = type(at)
    if kind == "vector4" then return at.x, at.y, at.z, at.w end
    if kind == "vector3" then return at.x, at.y, at.z, 0.0 end
    if kind ~= "table" then return nil, nil, nil, 0.0 end
    return at.x or at[1], at.y or at[2], at.z or at[3], at.w or at.heading or at[4] or 0.0
end

--- Resolves where the counter book lies, from the open options: the book prop of a
--- shopkeeper's scenario, or a place.
---@param options table The open options, with shopkeeper or at.
---@return table? place { coords, rotation, prop, keeper }
---@return string? reason "no book" when there is none.
function Counter.Resolve(options)
    -- Find the book prop of the scenario the shopkeeper is in
    if options.shopkeeper ~= nil then
        local keeper = options.shopkeeper
        if type(keeper) ~= "number" or not Util.IsTrue(DoesEntityExist(keeper)) then
            return nil, "no book"
        end

        local point = GetScenarioPointPedIsUsing(keeper, true)
        if type(point) ~= "number" or point == -1 or not Util.IsTrue(DoesScenarioPointExist(point)) then
            Util.Trace("The shopkeeper is in no scenario. Opening no counter book.")
            return nil, "no book"
        end

        local prop = GetPropForScenarioPoint(point, SCENARIO_PROP)
        if type(prop) ~= "number" or prop == 0 or not Util.IsTrue(DoesEntityExist(prop)) then
            Util.Trace("The shopkeeper's scenario has no book. Opening no counter book.")
            return nil, "no book"
        end

        local coords = GetEntityCoords(prop, true, false)
        local rotation = GetEntityRotation(prop, 2)
        return {
            coords = { x = coords.x, y = coords.y, z = coords.z },
            rotation = { x = rotation.x, y = rotation.y, z = rotation.z },
            prop = prop,
            keeper = keeper,
        }
    end

    -- Otherwise use the place the options give
    local x, y, z, heading = readPlace(options.at)
    if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
        return nil, "no book"
    end

    return {
        coords = { x = x, y = y, z = z },
        rotation = { x = 0.0, y = 0.0, z = tonumber(heading) or 0.0 },
    }
end

--- Gets a point in the book's space (x right, y away from the player, z up) in the
--- world.
---@param counter table The session's counter state.
---@param x number The distance to the right of the book.
---@param y number The distance beyond the book, away from the player.
---@param z number The height above the book.
---@return number x The world x coordinate.
---@return number y The world y coordinate.
---@return number z The world z coordinate.
local function getWorldPoint(counter, x, y, z)
    local coords = counter.place.coords
    local heading = math.rad(counter.place.rotation.z)
    local cos = math.cos(heading)
    local sin = math.sin(heading)
    return coords.x + x * cos - y * sin, coords.y + x * sin + y * cos, coords.z + z
end

--- Gets a world point in the book's space.
---@param counter table The session's counter state.
---@param x number The world x coordinate.
---@param y number The world y coordinate.
---@return number x The distance to the right of the book.
---@return number y The distance beyond the book, away from the player.
local function getBookPoint(counter, x, y)
    local coords = counter.place.coords
    local heading = math.rad(counter.place.rotation.z)
    local cos = math.cos(heading)
    local sin = math.sin(heading)
    local dx = x - coords.x
    local dy = y - coords.y
    return dx * cos + dy * sin, -dx * sin + dy * cos
end

--- Requests the counter's model and scenes. The playlists follow once the scene's
--- metadata has loaded (Counter.IsLoaded).
---@param session table The catalog's session.
---@param ped integer The player's ped.
function Counter.Request(session, ped)
    local counter = session.counter
    RequestModel(Counter.MODEL, false)
    counter.scene = CreateAnimScene(Util.IsTrue(IsPedMale(ped)) and SCENE_MALE or SCENE_FEMALE, 0, nil, false, true)
    counter.lightrig = CreateAnimScene(LIGHTRIG, 0, nil, false, true)
    LoadAnimScene(counter.lightrig)
end

--- Checks whether the counter's assets have loaded. The player's scene loads once
--- its metadata has, then we request its playlists.
---@param session table The catalog's session.
---@return boolean
function Counter.IsLoaded(session)
    local counter = session.counter

    if not counter.loading then
        if not Util.IsTrue(IsAnimSceneMetadataLoaded(counter.scene, false)) then return false end

        LoadAnimScene(counter.scene)
        for _, playlist in ipairs(getPlaylists()) do
            RequestAnimScenePlayList(counter.scene, playlist)
        end

        counter.loading = true
        return false
    end

    -- Wait for the scenes, the book's model and every playlist
    if not Util.IsTrue(IsAnimSceneLoaded(counter.scene, true, false)) then return false end
    if not Util.IsTrue(IsAnimSceneLoaded(counter.lightrig, true, false)) then return false end
    if not Util.IsTrue(HasModelLoaded(Counter.MODEL)) then return false end
    for _, playlist in ipairs(getPlaylists()) do
        if not Util.IsTrue(IsAnimScenePlaybackListPhaseLoaded(counter.scene, playlist)) then
            return false
        end
    end

    return true
end

--- Gets the height of the floor a ped stands on.
---@param ped integer The ped.
---@return number z The floor's world z coordinate.
local function getFloorHeight(ped)
    local coords = GetEntityCoords(ped, true, false)
    local above = tonumber(GetEntityHeightAboveGround(ped)) or 0.0
    return coords.z - above + 0.0
end

--- Lays the detailed book where the counter's book lies, hidden until the book
--- opens, and puts the player and the book in the scene, as the game prepares it.
---@param session table The catalog's session.
---@param ped integer The player's ped.
---@return integer? book The book object; nil when it could not be created.
function Counter.Place(session, ped)
    local counter = session.counter

    -- Create the detailed book, hidden, where the counter's book lies
    local coords = counter.place.coords
    local rotation = counter.place.rotation
    local book = CreateObjectNoOffset(Counter.MODEL, coords.x, coords.y, coords.z, false, true, false, true)
    SetModelAsNoLongerNeeded(Counter.MODEL)
    if not book or book == 0 then return nil end

    counter.book = book
    SetEntityCollision(book, false, false)
    FreezeEntityPosition(book, true)
    SetEntityCoords(book, coords.x, coords.y, coords.z, true, false, true, true)
    SetEntityRotation(book, rotation.x, rotation.y, rotation.z, 2, true)
    SetEntityVisible(book, false)

    -- Set the scene on the floor under the book, at the shop's authored height
    -- The scene lifts the book from there and stands the player on the floor
    local floor = getFloorHeight(counter.place.keeper or ped)
    counter.floor = floor
    SetAnimSceneOrigin(counter.scene, coords.x, coords.y, floor, rotation.x, rotation.y, rotation.z, 2)
    SetAnimSceneEntity(counter.scene, "player", ped, 0)
    SetAnimSceneEntity(counter.scene, "CATALOG", book, 0)
    Anims.scene = counter.scene
    Anims.rest = nil
    return book
end

--- Sets the counter up for reading: keeps the gameplay camera's heading and
--- starts the shop's audio. Counter.RunFrame adds the book, light and camera.
---@param session table The catalog's session.
function Counter.PrepareReading(session)
    local counter = session.counter

    -- Keep the gameplay camera's heading and pitch for when the book closes
    counter.cached = {
        camHeading = GetGameplayCamRelativeHeading(),
        camPitch = GetGameplayCamRelativePitch(),
    }

    StartAudioSceneset(AUDIO, AUDIO_SET)
    counter.audio = true

    -- A book at a place shows at once, as no low book stands in for it
    if not counter.place.prop then
        SetEntityVisible(counter.book, true)
    end

    -- Give the shopkeeper to the scene once the book is ready, so he gestures
    local keeper = counter.place.keeper
    if keeper and Util.IsTrue(DoesEntityExist(keeper)) and not Util.IsTrue(IsEntityDead(keeper)) then
        SetAnimSceneEntity(counter.scene, "SHOPKEEPER", keeper, 0)
        counter.keeper = keeper
    end
end

--- Puts the lightrig over the book.
---@param counter table The session's counter state.
local function placeLightrig(counter)
    local rotation = counter.place.rotation
    local x, y, z = getWorldPoint(counter, LIGHTRIG_OFFSET[1], LIGHTRIG_OFFSET[2], LIGHTRIG_OFFSET[3])
    SetAnimSceneOrigin(counter.lightrig, x, y, z, rotation.x, rotation.y, rotation.z, 2)
end

--- Settles the camera and light on where the scene laid the open book. A book at
--- a place takes the scene's height; a shopkeeper's book stays on its prop.
---@param session table The catalog's session.
local function settle(session)
    local counter = session.counter
    counter.settled = true
    if not counter.book or not Util.IsTrue(DoesEntityExist(counter.book)) then return end

    local coords = GetEntityCoords(counter.book, true, false)
    local place = counter.place.coords
    local x, y = getBookPoint(counter, coords.x, coords.y)
    local floor = counter.floor or 0.0
    local rotation = counter.place.rotation
    Util.Trace("The counter's book came to rest:", {
        { "Book", counter.book },
        {
            "Offset",
            ("%.3f right, %.3f ahead, %.3f above the floor"):format(x, y, coords.z - floor),
        },
        { "Place Height", ("%.3f above the floor"):format(place.z - floor) },
        { "Place Rotation", ("%.1f, %.1f, %.1f"):format(rotation.x, rotation.y, rotation.z) },
        { "Visible", tostring(IsEntityVisible(counter.book)) },
        { "Prop", tostring(counter.place.prop) },
    })
    if counter.place.prop then return end

    -- Move the place, and the light over it, to the height the scene laid the book at
    place.z = coords.z
    if counter.cam then
        placeLightrig(counter)
    end
end

--- Swaps the detailed book in for the scenario's low one, which can't move, once
--- the scene moves the book: the open anim slides it over before opening it.
---@param counter table The session's counter state.
local function swapBook(counter)
    counter.swapped = true
    if counter.place.prop then
        SetEntityVisible(counter.place.prop, false)
    end

    SetEntityVisible(counter.book, true)
end

--- Lights the book and starts the camera, as the game does once the open anim is
--- under way: the lightrig over the book, the timecycle, and the scripted camera
--- looking down on it.
---@param session table The catalog's session.
local function startCamera(session)
    local counter = session.counter

    if Util.IsTrue(IsAnimSceneLoaded(counter.lightrig, true, false)) then
        placeLightrig(counter)
        StartAnimScene(counter.lightrig)
    end

    SetTimecycleModifier(TIMECYCLE)
    counter.timecycle = true

    -- Create the camera at the book's own view and render through it
    counter.cam = CreateCamera(CAMERA, true)
    SetCamFocusDistance(counter.cam, 0.4)
    counter.view = {
        x = BASE.x,
        y = BASE.y,
        z = BASE.z,
        pitch = BASE_PITCH_DEG,
        yaw = 0.0,
        roll = 0.0,
        fov = Config.counterCamera.fovDeg,
        zooming = false,
        nav = false,
    }
    RenderScriptCams(true, false, 3000, true, false, 0)
    SetAnimSceneBool(counter.scene, CAM_BOOL, true, false)
    counter.pointing = true
    Util.Trace("Starting the counter's camera.")
end

--- Gets the offset of the middle of a page from the book's middle: the left page,
--- the index page or a right page.
---@param number integer The page number.
---@return number x
local function getPageCenterX(number)
    if number % 2 == 0 then return -0.12 end
    if number == 1 then return 0.094 end
    return 0.106
end

--- Gets the offset of a slot of an index page, whose rows fill two columns when
--- there are more than the first holds.
---@param rows integer The number of rows the page has.
---@param slot integer The slot, from 0.
---@return number x The offset from the middle of the page.
---@return number y
local function getIndexOffset(rows, slot)
    if rows <= Layouts.INDEX_COLUMN then return 0.0, 0.07 - slot * 0.022 end

    local perColumn = math.ceil(rows / 2)
    return (slot // perColumn) * 0.11 - 0.055, 0.07 - (slot % perColumn) * 0.022
end

--- Gets the offset of a slot of an items page, by its layout.
---@param layout string The page's layout.
---@param slot integer The slot, from 0.
---@return number x The offset from the middle of the page.
---@return number y
local function getItemsOffset(layout, slot)
    if layout == "grid3" then
        local x = 0.0
        if slot < 2 then
            x = -(0.051 - 0.112 * (slot % 2))
        end

        return x, 0.075 - 0.132 * (slot // 2)
    elseif layout == "grid3b" then
        if slot == 0 then return 0.0, 0.075 end
        return -(0.051 - 0.112 * ((slot + 1) % 2)), -0.057
    elseif layout == "grid4" then
        return -(0.051 - 0.112 * (slot % 2)), 0.075 - 0.132 * (slot // 2)
    elseif layout == "horse" or layout:find("^single") then
        return 0.0, 0.085
    end

    return 0.0, 0.0
end

--- Gets where the camera centers on the focused item when zoomed, in the book's
--- space: the game's offsets per page layout, from the middle of the page.
---@param session table The catalog's session.
---@return number x The distance to the right of the book.
---@return number y The distance beyond the book, away from the player.
local function getFocusTarget(session)
    local catalog = session.catalog
    local focus = session.focus

    -- Start from the middle of the left page, the index page or a right page
    local x = getPageCenterX(focus and focus.page or session.page)
    local y = 0.0

    -- Move to the focused slot, by the page's layout
    local page = focus and catalog.pages and catalog.pages[focus.page]
    if page and page.kind == "index" then
        local offsetX, offsetY = getIndexOffset(#Pages.GetIndexRows(catalog, focus.page), focus.slot - 1)
        x = x + offsetX
        y = offsetY
    elseif page and page.kind == "items" then
        local offsetX, offsetY = getItemsOffset(page.layout, focus.slot - 1)
        x = x + offsetX
        y = offsetY
    end

    return BASE.x + x, BASE.y + y
end

--- Keeps a zoomed camera that is being moved near what it shows: single pages on
--- their own page, grid items near the item.
---@param session table The catalog's session.
---@param view table The camera's view, changed in place.
---@param targetX number The focus target's x, from getFocusTarget.
---@param targetY number The focus target's y, from getFocusTarget.
local function clampToFocus(session, view, targetX, targetY)
    local focus = session.focus
    local page = focus and session.catalog.pages and session.catalog.pages[focus.page]
    if not page or page.kind ~= "items" then return end

    local layout = page.layout
    if layout == "horse" or layout:find("^single") then
        if focus.page % 2 == 0 then
            view.x = Util.Clamp(view.x, BASE.x - 0.16, BASE.x - 0.05)
        else
            view.x = Util.Clamp(view.x, BASE.x + 0.05, BASE.x + 0.16)
        end
    elseif layout == "grid3" or layout == "grid3b" or layout == "grid4" then
        view.x = Util.Clamp(view.x, targetX - 0.02, targetX + 0.02)
        view.y = Util.Clamp(view.y, targetY - 0.02, targetY + 0.02)
    end
end

--- Points the camera at the book while the scene lifts and opens it.
---@param session table The catalog's session.
local function pointAtBook(session)
    local counter = session.counter
    local rotation = counter.place.rotation
    local x, y, z = getWorldPoint(counter, BASE.x, BASE.y, BASE.z)

    local bookX = BASE.x
    local bookY = 0.0
    local bookZ = 0.0
    if counter.book and Util.IsTrue(DoesEntityExist(counter.book)) then
        local coords = GetEntityCoords(counter.book, true, false)
        local _
        _, bookY = getBookPoint(counter, coords.x, coords.y)
        bookZ = coords.z - counter.place.coords.z
    end

    local pointX, pointY, pointZ = getWorldPoint(counter, bookX, bookY, bookZ)
    SetCamParams(counter.cam, x, y, z, rotation.x + BASE_PITCH_DEG, rotation.y, rotation.z, Config.counterCamera.fovDeg, 0, 1, 1, ROTATION_ORDER, 0, 0)
    PointCamAtCoord(counter.cam, pointX, pointY, pointZ)
end

--- Eases the camera to the game's place for a weapon, with no zoom or look. While
--- it is customized the game turns it in another order and does not shake it.
---@param session table The catalog's session.
local function easeToViewing(session)
    local counter = session.counter
    local view = counter.view
    local cam = counter.cam
    local rotation = counter.place.rotation
    local order = session.customizing and CUSTOMIZE_ROTATION_ORDER or ROTATION_ORDER
    local target = counter.viewing.camera
    view.x = Util.Ease(view.x, target[1], Config.counterCamera.ease)
    view.y = Util.Ease(view.y, target[2], Config.counterCamera.ease)
    view.z = Util.Ease(view.z, target[3], Config.counterCamera.ease)
    view.pitch = Util.Ease(view.pitch, target[4], Config.counterCamera.ease)
    view.yaw = Util.Ease(view.yaw, target[5], Config.counterCamera.ease)
    view.roll = Util.Ease(view.roll, target[6], Config.counterCamera.ease)
    view.fov = Util.Ease(view.fov, target[7], Config.counterCamera.ease)
    view.zooming = false

    local x, y, z = getWorldPoint(counter, view.x, view.y, view.z)
    SetCamParams(cam, x, y, z, rotation.x + view.pitch, rotation.y + view.yaw, rotation.z + view.roll, view.fov + 0.0, 0, 1, 1, order, 0, 0)
    if session.customizing then
        StopCamShaking(cam, false)
    elseif not Util.IsTrue(IsCamShaking(cam)) then
        ShakeCam(cam, "HAND_SHAKE", Config.counterCamera.shake)
    end
end

--- Reads Zoom and looking, and whether a focus move was pressed, while the book
--- takes input.
---@param view table The camera's view; its `nav` is set by a focus move.
---@param reading boolean Whether the book takes input this frame.
---@return number zoom
---@return number lookUD
---@return number lookLR
local function readCameraControls(view, reading)
    if not reading then return 0.0, 0.0, 0.0 end

    local zoom = GetControlNormal(2, Util.GetHash(ZOOM))
    local lookUD = GetControlNormal(2, Util.GetHash(LOOK_UD))
    local lookLR = GetControlNormal(2, Util.GetHash(LOOK_LR))
    for _, control in ipairs(NAVIGATION) do
        if Util.IsTrue(IsControlJustPressed(2, Util.GetHash(control))) then
            view.nav = true
        end
    end

    return zoom, lookUD, lookLR
end

--- Zooms the camera onto the focused item and pans it within limits, or recenters
--- it on the item.
---@param session table The catalog's session.
---@param lookUD number Looking up or down, from -1 to 1.
---@param lookLR number Looking left or right, from -1 to 1.
---@param still boolean Whether the player is not looking.
local function zoomOntoFocus(session, lookUD, lookLR, still)
    local view = session.counter.view
    if not still then
        view.nav = false
        view.zooming = true
    end

    local recenter = not view.zooming
    local targetX, targetY = getFocusTarget(session)
    view.fov = Util.Ease(view.fov, Config.counterCamera.zoomFovDeg, Config.counterCamera.ease)
    local pan = Util.IsTrue(IsUsingKeyboardAndMouse(2)) and ZOOM_PAN or ZOOM_PAN_PAD
    view.x = Util.Clamp(Util.Ease(view.x, view.x + lookLR * pan, Config.counterCamera.ease), BASE.x - 0.2, BASE.x + 0.2)
    view.y = Util.Clamp(Util.Ease(view.y, view.y - lookUD * pan, Config.counterCamera.ease), BASE.y - 0.1, BASE.y + 0.12)
    if not still then
        clampToFocus(session, view, targetX, targetY)
    end

    if recenter or view.nav then
        view.x = Util.Ease(view.x, targetX, Config.counterCamera.ease)
        view.y = Util.Ease(view.y, targetY, Config.counterCamera.ease)
    end
end

--- Eases the camera back over the book, turning it when the player looks.
---@param view table The camera's view.
---@param lookUD number Looking up or down, from -1 to 1.
---@param lookLR number Looking left or right, from -1 to 1.
---@param still boolean Whether the player is not looking.
local function easeOverBook(view, lookUD, lookLR, still)
    view.zooming = false
    view.fov = Util.Ease(view.fov, Config.counterCamera.fovDeg, Config.counterCamera.ease)
    view.x = Util.Ease(view.x, BASE.x, Config.counterCamera.ease)
    view.y = Util.Ease(view.y, BASE.y, Config.counterCamera.ease)
    if not still then
        view.yaw = Util.Ease(view.yaw, view.yaw - lookLR * Config.counterCamera.yawSpeed, Config.counterCamera.ease)
        view.pitch = Util.Ease(view.pitch, view.pitch - lookUD * Config.counterCamera.pitchSpeed, Config.counterCamera.ease)
    end
end

--- Moves the camera for a frame, as the game's counter camera does. Zoom narrows
--- onto the focused item and looking pans or turns it; otherwise it eases back.
---@param session table The catalog's session.
---@param reading boolean Whether the book takes input this frame.
local function moveCamera(session, reading)
    local counter = session.counter
    local view = counter.view
    local cam = counter.cam
    local rotation = counter.place.rotation

    -- Point the camera at the book while the scene lifts and opens it
    if session.state == "opening" then
        pointAtBook(session)
        return
    end

    if counter.pointing then
        counter.pointing = false
        StopCamPointing(cam)
    end

    -- Ease the camera to the game's place for a weapon
    if counter.viewing and counter.viewing.camera then
        easeToViewing(session)
        return
    end

    -- Ease back over the book, and read Zoom, looking and focus moves while reading
    view.z = Util.Ease(view.z, BASE.z, Config.counterCamera.ease)
    view.roll = Util.Ease(view.roll, 0.0, Config.counterCamera.ease)

    local zoom, lookUD, lookLR = readCameraControls(view, reading)

    -- Zoom onto the focused item and pan, or turn the camera within limits
    local still = math.abs(lookLR) <= 0.005 and math.abs(lookUD) <= 0.005
    if zoom > 0.0 then
        zoomOntoFocus(session, lookUD, lookLR, still)
    else
        easeOverBook(view, lookUD, lookLR, still)
    end

    -- Ease the camera back to the book once the stick lets go
    -- The mouse doesn't move it
    view.pitch = Util.Ease(view.pitch, BASE_PITCH_DEG, Config.counterCamera.ease * 0.8)
    view.yaw = Util.Ease(view.yaw, 0.0, Config.counterCamera.ease * 0.8)

    local x, y, z = getWorldPoint(counter, view.x, view.y, view.z)
    SetCamParams(cam, x, y, z, rotation.x + view.pitch, rotation.y + view.yaw, rotation.z + view.roll, view.fov + 0.0, 0, 1, 1, ROTATION_ORDER, 0, 0)

    -- Shake the camera in the hand, except while zoomed
    if zoom == 0.0 then
        if not Util.IsTrue(IsCamShaking(cam)) then
            ShakeCam(cam, "HAND_SHAKE", Config.counterCamera.shake)
        end
    else
        StopCamShaking(cam, false)
    end
end

--- Runs a frame of the counter: holds the player, moves the camera, and lets go of
--- the scene's camera bool late in the close anim, as the game does.
---@param session table The catalog's session.
---@param reading boolean Whether the book takes input this frame.
function Counter.RunFrame(session, reading)
    local counter = session.counter

    -- Hold the player in the scene
    for _, hash in ipairs(BLOCKED) do
        DisableControlAction(0, hash, false)
    end

    -- Swap the detailed book in once the scene moves the book
    if not counter.swapped and (session.state ~= "opening" or GetAnimScenePhase(counter.scene) > 0.0) then
        swapBook(counter)
    end

    -- Start the camera once the player has walked up and the open anim is under way,
    -- or once the book is read, should the phase never get there
    if not counter.cam and session.state ~= "closing" then
        if session.state ~= "opening" or GetAnimScenePhase(counter.scene) > CAMERA_PHASE then
            startCamera(session)
        end
    end

    if not counter.settled and session.state ~= "opening" then
        settle(session)
    end

    -- Keep the scenario's low book hidden while reading, as it may show again
    local prop = counter.place.prop
    if counter.swapped and prop and Util.IsTrue(DoesEntityExist(prop)) and Util.IsTrue(IsEntityVisible(prop)) then
        SetEntityVisible(prop, false)
        if not counter.propShown then
            counter.propShown = true
            Util.Trace("The scenario showed its low book again. Hiding it.")
        end
    end

    -- Move the camera, and let go of the scene's camera bool late in the close anim
    if counter.cam then
        SetScriptedCameraIsFirstPersonThisFrame(true)
        moveCamera(session, reading)
    end

    if session.state == "closing" and not counter.camReleased and GetAnimScenePhase(counter.scene) > CAM_BOOL_OFF_PHASE then
        counter.camReleased = true
        SetAnimSceneBool(counter.scene, CAM_BOOL, false, false)
    end
end

--- Checks whether the counter's scene still holds the book.
---@param session table The catalog's session.
---@return boolean
function Counter.IsAlive(session)
    local counter = session.counter
    if counter.scene and not Util.IsTrue(DoesAnimSceneExist(counter.scene)) then return false end
    if counter.book and not Util.IsTrue(DoesEntityExist(counter.book)) then return false end
    return true
end

--- Checks whether the stamps are drawn on the other row of their atlas this frame.
--- On a turn's first frame the sheets have changed while the book still rests.
---@param session table The catalog's session.
---@return boolean
function Counter.ShouldFlipStamps(session)
    local turn = session.turn
    if session.state ~= "turning" or not turn or turn.frames ~= 1 then return false end
    if turn.name ~= "next" and turn.name ~= "previous" and turn.name ~= "nextSection" and turn.name ~= "previousSection" then
        return false
    end

    local flip = Util.IsTrue(IsAnimSceneInSection(session.counter.scene, turn.anim.section, true))
    if flip then
        Util.Trace(("Drawing the stamps on the other row for the turn '%s'."):format(turn.name))
    end

    return flip
end

-- ===================================================================
-- The Weapon View & Customization
-- ===================================================================

--- Gets the weapon an item shows on the counter: its `weapon` (a name or hash),
--- else its `itemDatabase` key when that names a weapon, as the game's weapon items
--- do.
---@param item table The catalog item.
---@return integer? weapon The weapon's hash; nil when the game knows no such
--- weapon.
function Counter.GetWeapon(item)
    local weapon = item.weapon
    if weapon == nil and type(item.itemDatabase) == "string" and item.itemDatabase:upper():find("^WEAPON_") then
        weapon = item.itemDatabase
    end

    if type(weapon) == "string" then
        weapon = joaat(weapon)
    end

    if type(weapon) ~= "number" or not Util.IsTrue(IsWeaponValid(weapon)) then return nil end
    return weapon
end

--- Finds the model of an item database key, as the game does: loose arrows show as
--- their bundle.
---@param key string|number The item database key, or its name.
---@return integer? model Nil when the key is not valid or has no model.
local function findDatabaseModel(key)
    if type(key) == "string" then
        key = joaat(key)
    end

    -- Show loose arrows as their bundle, as the game does
    if type(key) == "number" and Util.ToUnsigned(key) == Util.ToUnsigned(`AMMO_ARROW`) then
        key = `AMMO_ARROW_BUNDLE`
    end

    if type(key) ~= "number" or not Util.IsTrue(ItemdatabaseIsKeyValid(key, 0)) then return nil end

    local model = nil
    if type(FindModelForItem) == "function" then
        model = FindModelForItem(key)
    end

    if type(model) ~= "number" or model == 0 then
        model = Citizen.InvokeNative(0xE47DD64B9F02677D, key, Citizen.ResultAsInteger()) -- _FIND_MODEL_FOR_ITEM
    end

    return model
end

--- Gets the model a non-weapon item lies on the counter as: its `model` (a name or
--- hash), else the model the item database gives its `itemDatabase` key, as the
--- game finds one.
---@param item table The catalog item.
---@return integer? model The model's hash; nil when there is none the game knows.
function Counter.GetModel(item)
    -- Use the item's own model first, else find the model of its item database key
    local model = item.model
    if type(model) == "string" then
        model = joaat(model)
    end

    if model == nil and item.itemDatabase ~= nil then
        model = findDatabaseModel(item.itemDatabase)
    end

    -- Check that the game knows the model
    if type(model) ~= "number" or model == 0 or not Util.IsTrue(IsModelValid(model)) then
        if item.itemDatabase ~= nil or item.model ~= nil then
            Util.Trace(("Item '%s' has no model to lay on the counter."):format(tostring(item.itemDatabase or item.id)), {
                {
                    "Model",
                    type(model) == "number" and ("0x" .. Util.ToHex(model)) or tostring(model),
                },
            })
        end

        return nil
    end

    return model
end

--- Gets what an item shows on the counter.
---@param item table The catalog item.
---@return table? subject { weapon } for a weapon, { model } for another item with
--- a model, nil for neither.
function Counter.GetSubject(item)
    local weapon = Counter.GetWeapon(item)
    if weapon then return { weapon = weapon } end

    local model = Counter.GetModel(item)
    if model then return { model = model } end
    return nil
end

--- Gets the kind of view a subject gets, as the game picks it: anything not a bow
--- or a long arm lies as a pistol does.
---@param subject table From Counter.GetSubject, or the view state.
---@return table view One of VIEWS.
local function getViewKind(subject)
    local weapon = subject.weapon
    if not weapon then return VIEWS.pistol end
    if Util.IsTrue(IsWeaponBow(weapon)) then return VIEWS.bow end
    if Util.IsTrue(IsWeaponTwoHanded(weapon)) or Util.ToUnsigned(weapon) == Util.ToUnsigned(`WEAPON_SHOTGUN_SAWEDOFF`) then
        return VIEWS.rifle
    end

    return VIEWS.pistol
end

--- Gets the camera on a subject when nothing else picks one: the item's `camera`,
--- else the weapon's default, as the game's, else the one-handed default.
---@param viewing table The view state.
---@return table camera { x, y, z, rx, ry, rz, fov }
local function getSubjectCamera(viewing)
    if viewing.itemCamera then return viewing.itemCamera end
    return WeaponCameras.GetDefault(viewing.weapon or 0)
end

--- Gets the model of a weapon component.
---@param component integer The component's hash.
---@return integer model The model's hash; 0 when it has none.
local function getComponentModel(component)
    return GetWeaponComponentTypeModel(component) or 0
end

--- Requests a subject's model and its components' models.
---@param viewing table The view state.
local function requestSubject(viewing)
    if viewing.weapon then
        RequestWeaponAsset(viewing.weapon, -1, false)
    else
        RequestModel(viewing.model, false)
    end

    for _, component in ipairs(viewing.components) do
        local model = getComponentModel(component)
        if model ~= 0 then
            RequestModel(model, false)
        end
    end
end

--- Checks whether a subject's model and its components' models have loaded.
---@param viewing table The view state.
---@return boolean
local function isSubjectLoaded(viewing)
    if viewing.weapon then
        if not Util.IsTrue(HasWeaponAssetLoaded(viewing.weapon)) then return false end
    elseif not Util.IsTrue(HasModelLoaded(viewing.model)) then
        return false
    end

    for _, component in ipairs(viewing.components) do
        local model = getComponentModel(component)
        if model ~= 0 and not Util.IsTrue(HasModelLoaded(model)) then return false end
    end

    return true
end

--- Gets a list of component names or hashes as hashes.
---@param list any The list; anything else gives an empty list.
---@return integer[] hashes The signed hashes.
local function getHashes(list)
    local result = {}
    if type(list) ~= "table" then return result end

    for _, component in ipairs(list) do
        if type(component) == "string" then
            component = joaat(component)
        end

        if type(component) == "number" then
            result[#result + 1] = Util.ToSigned(component)
        end
    end

    return result
end

Counter.GetComponentHashes = getHashes

--- Gets an item's camera on the counter (`camera = { x, y, z, rx, ry, rz, fov }`).
---@param item table The catalog item.
---@return table? camera Nil when the item sets none or it is not seven numbers.
local function getItemCamera(item)
    local camera = item.camera
    if type(camera) ~= "table" or #camera < 7 then return nil end

    for index = 1, 7 do
        if type(camera[index]) ~= "number" then return nil end
    end

    return camera
end

--- Points the view at an item: what it shows, its components and its camera.
---@param viewing table The view state.
---@param item table The catalog item.
---@param subject table From Counter.GetSubject.
local function aimAt(viewing, item, subject)
    viewing.item = item.id
    viewing.weapon = subject.weapon
    viewing.model = subject.model
    viewing.components = subject.weapon and getHashes(item.components) or {}
    viewing.wanted = nil
    viewing.itemCamera = getItemCamera(item)
end

--- Creates the object the counter shows at the player: a weapon at least twice
--- its size with its components, or the item's model. The caller places it.
---@param viewing table The view state.
---@return integer? object The object; nil when it could not be created.
local function createSubject(viewing)
    -- Create the weapon or the model at the player
    local position = GetEntityCoords(PlayerPedId(), true, false)
    local object
    if viewing.weapon then
        object = CreateWeaponObject(viewing.weapon, 0, position.x, position.y, position.z, true, 1.0)
    else
        object = CreateObject(viewing.model, position.x, position.y, position.z, false, true, false, false, true)
    end

    if not object or object == 0 then return nil end

    -- Scale the weapon up and put the item's components on it
    viewing.applied = {}
    if viewing.weapon then
        if GetWeaponScale(object) < WEAPON_SCALE then
            SetWeaponScale(object, WEAPON_SCALE)
        end

        for _, component in ipairs(viewing.components) do
            GiveWeaponComponentToEntity(object, component, -1, false)
            viewing.applied[component] = true
        end
    end

    return object
end

--- Lays the object on screen where its kind lies against the book, as the game lays
--- an item swapped in, and freezes it there.
---@param counter table The session's counter state.
---@param viewing table The view state.
local function layDown(counter, viewing)
    local kind = getViewKind(viewing)
    local rotation = counter.place.rotation
    local x, y, z = getWorldPoint(counter, kind.offset[1], kind.offset[2], kind.offset[3])
    SetEntityCoords(viewing.object, x, y, z, true, false, true, true)
    SetEntityRotation(viewing.object, rotation.x + kind.rotation[1], rotation.y + kind.rotation[2], rotation.z + kind.rotation[3], 2, true)
    FreezeEntityPosition(viewing.object, true)
end

--- Deletes the object on screen, when there is one.
---@param viewing table The view state.
local function deleteSubject(viewing)
    if viewing.object and Util.IsTrue(DoesEntityExist(viewing.object)) then
        DeleteEntity(viewing.object)
    end

    viewing.object = nil
end

--- Puts the wanted components on the weapon on screen and takes the others off, as
--- the game's customization does on focus. A component goes on once its model has
--- loaded.
---@param viewing table The view state.
local function syncComponents(viewing)
    local wanted = viewing.wanted
    local object = viewing.object
    if not wanted or not viewing.weapon or not object or not Util.IsTrue(DoesEntityExist(object)) then
        return
    end

    -- Take off the components that are no longer wanted
    local keep = {}
    for _, component in ipairs(wanted) do
        keep[component] = true
    end

    for component in pairs(viewing.applied) do
        if not keep[component] then
            RemoveWeaponComponentFromWeaponObject(object, component)
            viewing.applied[component] = nil
        end
    end

    -- Put on the wanted ones, once their models have loaded
    for _, component in ipairs(wanted) do
        if not viewing.applied[component] then
            local model = getComponentModel(component)
            if model ~= 0 and not Util.IsTrue(HasModelLoaded(model)) then
                RequestModel(model, false)
            else
                GiveWeaponComponentToEntity(object, component, -1, false)
                viewing.applied[component] = true
            end
        end
    end
end

--- Checks whether the player plays a clip of the counter's scene.
---@param clip string The clip's name.
---@return boolean
local function isPlayingClip(clip)
    local ped = PlayerPedId()
    return Util.IsTrue(IsEntityPlayingAnim(ped, Util.IsTrue(IsPedMale(ped)) and CLIPS_MALE or CLIPS_FEMALE, clip, 1))
end

--- Starts the view of an item: what it shows loads, then the scene lifts it from
--- the book.
---@param session table The catalog's session.
---@param item table The catalog item.
---@param subject table From Counter.GetSubject.
function Counter.EnterView(session, item, subject)
    local viewing = {
        kind = getViewKind(subject),
        phase = "loading",
        since = GetGameTimer(),
        applied = {},
    }
    aimAt(viewing, item, subject)
    session.counter.viewing = viewing
    requestSubject(viewing)
end

--- Lays the shown object back on the book with its kind's exit playlist while
--- the camera eases back. Something still loading is dropped at once.
---@param session table The catalog's session.
function Counter.LeaveView(session)
    local counter = session.counter
    local viewing = counter.viewing
    if not viewing or viewing.phase == "leaving" then return end

    if viewing.phase == "loading" or not viewing.object then
        deleteSubject(viewing)
        counter.viewing = nil
        return
    end

    local kind = getViewKind(viewing)
    if counter.keeper then
        SetAnimSceneEntity(counter.scene, kind.entity, viewing.object, 0)
    end

    Anims.SetPlaylist(kind.exit)
    viewing.phase = "leaving"
    viewing.aim = nil
    viewing.camera = BOOK_CAMERA
    viewing.since = GetGameTimer()
    Util.Trace("Leaving the weapon view.", { { "Playlist", kind.exit } })
end

--- Swaps what is on screen for another item's, as the game does when the player
--- moves to the next or previous item: it loads, then lies where its kind lies
--- against the book.
---@param session table The catalog's session.
---@param item table The catalog item.
---@param subject table From Counter.GetSubject.
function Counter.SwapView(session, item, subject)
    local viewing = session.counter.viewing
    if not viewing then return end

    aimAt(viewing, item, subject)
    viewing.phase = "swapping"
    viewing.since = GetGameTimer()
    requestSubject(viewing)
end

--- Sets the components the weapon on screen should carry: they go on and the others
--- come off.
---@param session table The catalog's session.
---@param components integer[] The components' hashes.
function Counter.SetComponents(session, components)
    local viewing = session.counter and session.counter.viewing
    if not viewing then return end

    viewing.wanted = components
    syncComponents(viewing)
end

--- Gets the components the item on screen carries by itself (its `components`).
---@param session table The catalog's session.
---@return integer[] components The components' hashes.
function Counter.GetBaseComponents(session)
    local viewing = session.counter and session.counter.viewing
    return viewing and viewing.components or {}
end

--- Gets the weapon on screen, if it is one.
---@param session table The catalog's session.
---@return integer? weapon The weapon's hash.
function Counter.GetViewedWeapon(session)
    local viewing = session.counter and session.counter.viewing
    return viewing and viewing.weapon
end

--- Points the camera somewhere else than the item's own camera while it is shown,
--- or back at it for nil: the customization's camera on an attachment.
---@param session table The catalog's session.
---@param camera table? The camera: { x, y, z, rx, ry, rz, fov }.
function Counter.Aim(session, camera)
    local viewing = session.counter and session.counter.viewing
    if not viewing then return end

    viewing.aim = camera
    if viewing.camera and viewing.phase ~= "leaving" then
        viewing.camera = camera or getSubjectCamera(viewing)
    end
end

--- Starts the shopkeeper's lift of a view's object, now that it is created.
---@param counter table The counter.
---@param viewing table The view.
local function enterView(counter, viewing)
    -- Give the object to the shopkeeper, who lifts it from behind the counter in the
    -- game's scene. With no shopkeeper nobody would hold it, so it lies on the counter
    -- where a swapped-in item lies, and only the player's part plays
    if counter.keeper then
        SetAnimSceneEntity(counter.scene, viewing.kind.entity, viewing.object, 0)
        FreezeEntityPosition(viewing.object, true)
    else
        layDown(counter, viewing)
    end

    Anims.SetPlaylist(viewing.kind.enter)
    viewing.camera = viewing.aim or getSubjectCamera(viewing)
    viewing.phase = "entering"
    viewing.since = GetGameTimer()
    Util.Trace("Entering the weapon view.", { { "Playlist", viewing.kind.enter } })
end

--- Runs a frame of the loading phase: waits for what the item shows, then
--- creates it and enters the view.
---@param counter table The counter.
---@param viewing table The view.
---@param waited integer How long the view has waited, in milliseconds.
---@return string phase "left" when the view could not start, "loading" while it
--- waits, else "entering".
local function runLoadingFrame(counter, viewing, waited)
    if not isSubjectLoaded(viewing) then
        if waited > VIEW_LOAD_MS then
            Util.Warn(("The object for item '%s' did not load within 5 s. Leaving the weapon view."):format(tostring(viewing.item)))
            counter.viewing = nil
            return "left"
        end

        return "loading"
    end

    viewing.object = createSubject(viewing)
    if not viewing.object then
        Util.Warn(("The object for item '%s' could not be created. Leaving the weapon view."):format(tostring(viewing.item)))
        counter.viewing = nil
        return "left"
    end

    enterView(counter, viewing)
    return "entering"
end

--- Runs a frame of the swapping phase: once the next item's subject has loaded or
--- the wait is over, it replaces the one shown.
---@param counter table The counter.
---@param viewing table The view.
---@param waited integer How long the view has waited, in milliseconds.
---@return string phase "swapping" while it waits, else "shown".
local function runSwappingFrame(counter, viewing, waited)
    if not isSubjectLoaded(viewing) and waited <= VIEW_LOAD_MS then return "swapping" end

    deleteSubject(viewing)
    viewing.object = createSubject(viewing)
    if viewing.object then
        layDown(counter, viewing)
    else
        Util.Warn(("The object for item '%s' could not be created. Showing nothing in its place."):format(tostring(viewing.item)))
    end

    viewing.camera = viewing.aim or getSubjectCamera(viewing)
    viewing.phase = "shown"
    return "shown"
end

--- Runs a frame of the view and says where it is.
---@param session table The catalog's session.
---@return string phase "loading", "entering", "swapping", "shown" (the player can
--- look and act), "leaving", or "left" once the book is back.
function Counter.RunViewFrame(session)
    local counter = session.counter
    local viewing = counter.viewing
    if not viewing then return "left" end

    local waited = GetGameTimer() - viewing.since

    -- Happens when what the item shows is loading
    if viewing.phase == "loading" then
        return runLoadingFrame(counter, viewing, waited)

    -- Happens when the scene lifts the object from the book
    elseif viewing.phase == "entering" then
        if isPlayingClip(viewing.kind.loop) or waited > VIEW_ANIM_MS then
            viewing.phase = "shown"
        end

    -- Happens when the player moves to another item
    elseif viewing.phase == "swapping" then
        return runSwappingFrame(counter, viewing, waited)

    -- Happens when the object is shown and the player can look and act
    elseif viewing.phase == "shown" then
        syncComponents(viewing)

    -- Happens when the scene lays the object back on the book
    elseif viewing.phase == "leaving" then
        if isPlayingClip(BOOK_LOOP) or waited > VIEW_ANIM_MS then
            deleteSubject(viewing)
            counter.viewing = nil
            return "left"
        end
    end

    return viewing.phase
end

--- Releases everything the counter holds and returns the player where they stood.
---@param session table The catalog's session.
function Counter.Release(session)
    local counter = session.counter
    if not counter or counter.released then return end

    -- Drop the weapon view and the scenes
    counter.released = true
    Anims.scene = nil
    if counter.viewing then
        deleteSubject(counter.viewing)
        counter.viewing = nil
    end

    if counter.scene and Util.IsTrue(DoesAnimSceneExist(counter.scene)) then
        if counter.book then
            RemoveAnimSceneEntity(counter.scene, "CATALOG", counter.book)
        end

        for _, playlist in ipairs(getPlaylists()) do
            ReleaseAnimScenePlayList(counter.scene, playlist)
        end

        DeleteAnimScene(counter.scene)
    end

    if counter.lightrig and Util.IsTrue(DoesAnimSceneExist(counter.lightrig)) then
        DeleteAnimScene(counter.lightrig)
    end

    -- Clear the light, delete the detailed book and show the scenario's low one again
    if counter.timecycle then
        ClearTimecycleModifier()
    end

    if counter.book and Util.IsTrue(DoesEntityExist(counter.book)) then
        DeleteEntity(counter.book)
    end

    local prop = counter.place and counter.place.prop
    if prop and Util.IsTrue(DoesEntityExist(prop)) then
        SetEntityVisible(prop, true)
    end

    -- Return to the gameplay camera where it was, and stop the shop's audio
    if counter.cam then
        RenderScriptCams(false, false, 3000, true, false, 0)
        DestroyCam(counter.cam, false)
    end

    if counter.audio then
        StopAudioSceneset(AUDIO_SET)
    end

    SetModelAsNoLongerNeeded(Counter.MODEL)

    local cached = counter.cached
    if cached then
        SetGameplayCamRelativeHeading(cached.camHeading, 1.0)
        SetGameplayCamRelativePitch(cached.camPitch, 1.0)
    end
end
