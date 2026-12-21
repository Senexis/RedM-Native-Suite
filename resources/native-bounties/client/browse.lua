-- Browsing the bounty board: the prompts the game shows while the player stands
-- at the board, and which slot has the focus. Next and Previous move the focus
-- over the slots that show something, and light up the focused slot's prop when
-- the browse names the props. Every other prompt is an event that carries the
-- focused slot's handle: pick, read, change (up or down), legendary and close.
-- The board answers none of them itself

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Prompts <const> = NativeLib.Prompts
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Consumers <const> = NativeLib.Consumers
local Config <const> = NativeBounties.Config
local Board <const> = NativeBounties.Board

-- The prompts in the order the game's script makes them: each one's control, the
-- game's text key and our own text's key for when the game has none
local PROMPTS <const> = {
    { name = "exit", control = "INPUT_GAME_MENU_CANCEL", key = "GFH_EXIT" },
    { name = "pick", control = "INPUT_GAME_MENU_ACCEPT", key = "GFH_TAKE_POSTER" },
    { name = "read", control = "INPUT_GAME_MENU_OPTION", key = "GFH_READ" },
    { name = "next", control = "INPUT_GAME_MENU_RIGHT", key = "GFH_MOVE_RIGHT" },
    { name = "previous", control = "INPUT_GAME_MENU_LEFT", key = "GFH_MOVE_LEFT" },
    { name = "up", control = "INPUT_GAME_MENU_UP", key = "GFH_MOVE_UP" },
    { name = "down", control = "INPUT_GAME_MENU_DOWN", key = "GFH_MOVE_DOWN" },
    { name = "legendary", control = "INPUT_GAME_MENU_EXTRA_OPTION", key = "GFH_LEGENDARY" },
}

-- How the board's prompts are registered: critical priority, transport mode 0 and
-- attribute 18. The game shows one prompt per control, so a prompt of a lower
-- priority loses its control to another resource's prompt on it
local PRIORITY <const> = 3
local TRANSPORT_MODE <const> = 0
local ATTRIBUTES <const> = { 18 }

-- The prompts that need a focused slot
local NEEDS_FOCUS <const> = {
    pick = true,
    read = true,
    up = true,
    down = true,
}

-- The soundset the game's script plays the focus moves from, known by its hash
-- alone
local SOUNDSET <const> = 0x1CD83E9A

-- The game's selection effect, and the entity mask layer and intensity it lights
-- the focused poster's prop with
local SELECTION_EFFECT <const> = "MP_BountySelection"
local MASK_LAYER <const> = 2
local MASK_INTENSITY <const> = 1.0

-- The game's camera at the board (net_gun_for_hire_online): a scripted camera with
-- a 70 degree field of view, placed at an offset from a poster prop and looking
-- straight at its front, level. The board's view frames the three posters from the
-- middle one; Read blends to a close view of the focused poster and back in 750
-- ms. Each offset is along the prop's front (its +Y, out from the board), its side
-- (its +X) and up, in metres. A legendary bounty's close view sits a little to the
-- side
local CAMERA_NAME <const> = "default_scripted_camera"
local CAMERA_FOV <const> = 70.0
local CAMERA_BLEND_MS <const> = 750
local CAMERA_SLOT <const> = 2
local BOARD_VIEW <const> = { front = 0.612, side = 0.0, up = 0.226 }
local POSTER_VIEW <const> = { front = 0.349, side = 0.0, up = 0.235 }
local LEGENDARY_VIEW <const> = { front = 0.349, side = 0.086, up = 0.235 }

---@class Browse
---@field session table? The open browse: owner, focus, entities, texts, prompts
--- and lit (the prop lit up); nil while nobody browses.
---@field camera table? The board's camera: owner, board (the board's view), close
--- (the close view, while there is one), closeSlot and view ("board" or "close");
--- nil while it doesn't show. It outlives a browse closed with keepCamera.
local Browse = {
    session = nil,
    camera = nil,
}
NativeBounties.Browse = Browse

--- Checks whether a prompt's value is one Open and SetPrompt take: a text, true
--- for the game's own, or false to hide the prompt.
---@param value any
---@return boolean
local function isPromptValue(value)
    return value == nil or type(value) == "boolean" or Text.IsText(value)
end

--- Gets the text a prompt shows: the one set, or the game's.
---@param definition table The prompt's entry in PROMPTS.
---@param value any The value set for it.
---@return any text
local function getPromptText(definition, value)
    if value ~= nil and value ~= true then return value end
    return Text.GetGameString(definition.key, Text.Translate("prompts." .. definition.name))
end

--- Plays one of the board's sounds, when the config wants them.
---@param name string The sound's name.
local function playSound(name)
    if not Config.playSounds then return end
    Citizen.InvokeNative(0xE8EAFF7B41EDD291, joaat(name), SOUNDSET, 2) -- _PLAY_SOUND_FROM_ITEM
end

--- Lights up a prop with the game's entity mask, or takes the light off it.
---@param entity integer The prop.
---@param on boolean
local function setLit(entity, on)
    if not DoesEntityExist(entity) then return end

    if on then
        Citizen.InvokeNative(0x958DEBD9353C0935, entity, MASK_LAYER, MASK_INTENSITY) -- _ADD_ENTITY_TO_ENTITY_MASK_WITH_INTENSITY
    else
        Citizen.InvokeNative(0x56A786E87FF53478, entity) -- _REMOVE_ENTITY_FROM_ENTITY_MASK
    end
end

--- Moves the light to the focused slot's prop.
---@param session table The browse.
local function updateLight(session)
    local entity = session.focus and session.entities[session.focus] or nil
    if not Config.highlight or entity == session.lit then return end

    if session.lit then
        setLit(session.lit, false)
    end

    session.lit = entity
    if entity then
        setLit(entity, true)
    end
end

-- ===================================================================
-- The Camera
-- ===================================================================

--- Makes a camera at one of the game's views of a prop, inactive, as the game's
--- script does: the prop's heading alone counts, so a tilted poster still gets a
--- level view.
---@param entity integer The prop.
---@param view table front, side and up, in metres.
---@return integer? cam Nil when the prop is gone.
local function makeView(entity, view)
    if not entity or not DoesEntityExist(entity) then return nil end

    local position = GetEntityCoords(entity, true, false)
    local rotation = GetEntityRotation(entity, 2)
    local yaw = math.rad(rotation.z)
    local frontX = -math.sin(yaw)
    local frontY = math.cos(yaw)
    local sideX = frontY
    local sideY = -frontX

    local cam = CreateCamera(joaat(CAMERA_NAME), false)
    SetCamCoord(cam, position.x + frontX * view.front + sideX * view.side, position.y + frontY * view.front + sideY * view.side, position.z + view.up)
    SetCamRot(cam, 0.0, 0.0, rotation.z + 180.0, 2)
    SetCamFov(cam, CAMERA_FOV)
    SetCamActive(cam, false)
    return cam
end

--- Destroys a camera, when it exists.
---@param cam integer?
local function destroyCam(cam)
    if cam and DoesCamExist(cam) then
        DestroyCam(cam, false)
    end
end

--- Gets the prop the board's view frames from: the one asked for, else the middle
--- slot's, else any slot's.
---@param session table The browse.
---@param anchor any The browse's camera option.
---@return integer? entity
local function getAnchor(session, anchor)
    if math.type(anchor) == "integer" then return anchor end

    local entities = session.entities
    if entities[CAMERA_SLOT] then return entities[CAMERA_SLOT] end
    for slot = 1, Board.SLOT_COUNT do
        if entities[slot] then return entities[slot] end
    end

    return nil
end

--- Shows the board's view for a browse: cuts to it when no camera shows, or blends
--- back to it from the close view a browse closed with keepCamera left.
---@param session table The browse.
---@param anchor any The browse's camera option.
local function startCamera(session, anchor)
    local camera = Browse.camera
    if camera then
        camera.owner = session.owner
        if camera.view == "close" and camera.close then
            SetCamActive(camera.board, true)
            SetCamActive(camera.close, true)
            SetCamActiveWithInterp(camera.board, camera.close, CAMERA_BLEND_MS, 1, 1)
            camera.view = "board"
        end
        return
    end

    if not Config.camera or anchor == false then return end

    local board = makeView(getAnchor(session, anchor), BOARD_VIEW)
    if not board then return end

    Browse.camera = { owner = session.owner, board = board, view = "board" }
    SetCamActive(board, true)
    RenderScriptCams(true, false, 3000, true, false, 0)
    SetPlayerControl(PlayerId(), false, 0, false)
end

--- Blends from the board's view to the close view of a slot's poster.
---@param session table The browse.
---@param slot integer The slot.
local function closeIn(session, slot)
    local camera = Browse.camera
    if not camera or camera.view == "close" then return end

    if camera.closeSlot ~= slot or not camera.close then
        destroyCam(camera.close)
        local handle = Board.GetShown(slot)
        local view = handle and handle:find("^legendary") and LEGENDARY_VIEW or POSTER_VIEW
        camera.close = makeView(session.entities[slot], view)
        camera.closeSlot = slot
    end

    if not camera.close then return end

    SetCamActive(camera.close, true)
    SetCamActive(camera.board, true)
    SetCamActiveWithInterp(camera.close, camera.board, CAMERA_BLEND_MS, 1, 1)
    camera.view = "close"
end

--- Blends back from a close view to the board's view.
local function closeOut()
    local camera = Browse.camera
    if not camera or camera.view ~= "close" then return end

    SetCamActive(camera.board, true)
    SetCamActive(camera.close, true)
    SetCamActiveWithInterp(camera.board, camera.close, CAMERA_BLEND_MS, 1, 1)
    camera.view = "board"
end

--- Cuts back to the gameplay camera, as the game's script does, and gives the
--- player control again.
function Browse.StopCamera()
    local camera = Browse.camera
    if not camera then return end

    Browse.camera = nil
    RenderScriptCams(false, false, 3000, true, false, 0)
    destroyCam(camera.close)
    destroyCam(camera.board)
    SetPlayerControl(PlayerId(), true, 0, false)
end

--- Sends one of the browse's events to its owner, and to every resource that
--- listens to all.
---@param session table The browse.
---@param name string The event's name.
---@param event table The event.
local function emit(session, name, event)
    Util.Trace("A bounty board event happened:", {
        { "Event", name },
        { "Poster", tostring(event.poster) },
        { "Resource", session.owner },
    })
    Consumers.Emit(session.owner, name, event)
end

--- Gets the focus event of the focused slot.
---@param session table The browse.
---@return table event
local function getFocusEvent(session)
    return { slot = session.focus, poster = session.focus and Board.GetShown(session.focus) }
end

--- Gets the next slot that shows something, counting from a slot in a direction,
--- wrapping around.
---@param from integer? The slot to count from; nil starts before the first.
---@param step integer 1 or -1.
---@return integer? slot Nil when no slot shows anything.
local function findSlot(from, step)
    local count = Board.SLOT_COUNT
    local slot = from or (step > 0 and 0 or count + 1)
    for _ = 1, count do
        slot = (slot - 1 + step) % count + 1
        if Board.GetShown(slot) then return slot end
    end

    return nil
end

--- Moves the focus to a slot, lights it up and tells the owner.
---@param session table The browse.
---@param slot integer? The slot; nil for none.
local function focus(session, slot)
    if session.focus == slot then return end

    session.focus = slot
    updateLight(session)
    emit(session, "focus", getFocusEvent(session))
end

--- Keeps the focus on a slot that shows something, moving it on when the focused
--- slot was emptied, or onto the first that shows something.
---@param session table The browse.
local function keepFocus(session)
    if session.focus and Board.GetShown(session.focus) then return end
    focus(session, findSlot(session.focus, 1))
end

--- Shows or hides each prompt as its text and the focus say.
---@param session table The browse.
local function updatePrompts(session)
    for _, definition in ipairs(PROMPTS) do
        local prompt = session.prompts[definition.name]
        local shown = session.texts[definition.name] ~= false
        local enabled = shown and (session.focus ~= nil or not NEEDS_FOCUS[definition.name])
        UiPrompt.SetVisible(prompt, shown)
        UiPrompt.SetEnabled(prompt, enabled)
    end
end

--- Checks whether a prompt was pressed this frame.
---@param session table The browse.
---@param name string The prompt's name.
---@return boolean
local function isPressed(session, name)
    return session.texts[name] ~= false and UiPrompt.HasStandardModeCompleted(session.prompts[name])
end

--- Runs one frame of the browse: keeps the focus, then answers the prompt pressed.
---@param session table The browse.
local function runFrame(session)
    keepFocus(session)
    updatePrompts(session)

    -- Happens when the player leaves the board
    if isPressed(session, "exit") then
        Browse.Close("exit")

    -- Happens when the player moves the focus
    elseif isPressed(session, "next") or isPressed(session, "previous") then
        local step = isPressed(session, "next") and 1 or -1
        local slot = findSlot(session.focus, step)
        closeOut()
        if slot and slot ~= session.focus then
            playSound(step > 0 and "NAV_RIGHT" or "NAV_LEFT")
            focus(session, slot)
        end

    -- Happens when the player asks for another poster in the focused slot
    elseif session.focus and (isPressed(session, "up") or isPressed(session, "down")) then
        local event = getFocusEvent(session)
        event.direction = isPressed(session, "up") and "up" or "down"
        emit(session, "change", event)

    -- Happens when the player picks or reads the focused poster
    elseif session.focus and isPressed(session, "pick") then
        emit(session, "pick", getFocusEvent(session))
    elseif session.focus and isPressed(session, "read") then
        closeIn(session, session.focus)
        emit(session, "read", getFocusEvent(session))

    -- Happens when the player asks for the legendary bounties
    elseif isPressed(session, "legendary") then
        emit(session, "legendary", getFocusEvent(session))
    end
end

--- Checks the entities a browse names: one prop a slot, by slot.
---@param entities any
---@return table? entities Nil when they aren't a table of slots to numbers.
local function readEntities(entities)
    if entities == nil then return {} end
    if type(entities) ~= "table" then return nil end

    local read = {}
    for slot, entity in pairs(entities) do
        if math.type(slot) ~= "integer" or slot < 1 or slot > Board.SLOT_COUNT then return nil end
        if math.type(entity) ~= "integer" then return nil end

        read[slot] = entity
    end

    return read
end

--- Creates the browse's prompts, hidden until its first frame.
---@param session table The browse.
local function createPrompts(session)
    for _, definition in ipairs(PROMPTS) do
        session.prompts[definition.name] = Prompts.Create(definition.control, getPromptText(definition, session.texts[definition.name]), {
            priority = PRIORITY,
            transportMode = TRANSPORT_MODE,
            press = true,
            attributes = ATTRIBUTES,
            visible = false,
        })
    end
end

--- Reads the poster props and the prompt texts of the options to browse with.
---@param options table The options Browse.Open took.
---@return table? entities The poster props by slot; nil when the options are bad.
---@return table? texts The prompt texts by name.
local function readOptions(options)
    local entities = readEntities(options.entities)
    if not entities then return nil end

    local camera = options.camera
    if camera ~= nil and type(camera) ~= "boolean" and math.type(camera) ~= "integer" then
        return nil
    end

    local texts = type(options.prompts) == "table" and options.prompts or {}
    for _, definition in ipairs(PROMPTS) do
        if not isPromptValue(texts[definition.name]) then return nil end
    end

    return entities, texts
end

--- Starts browsing the board for a resource: the prompts show, and the focus goes
--- to a slot that shows something. One browse at a time.
---@param owner string The resource that browses.
---@param options table? focus (a slot), entities (the poster props, by slot),
--- prompts (by name: a text, true for the game's or false to hide it) and camera
--- (false for none, or the prop the board's view frames from; the middle slot's
--- by default).
---@return boolean ok
---@return string? reason "busy" or "bad options".
function Browse.Open(owner, options)
    if Browse.session then return false, "busy" end

    options = type(options) == "table" and options or {}
    local entities, texts = readOptions(options)
    if not entities then return false, "bad options" end

    -- Make the prompts, then light the board as the game does
    local session = {
        owner = owner,
        focus = nil,
        entities = entities,
        texts = Util.Copy(texts),
        prompts = {},
    }
    Browse.session = session
    createPrompts(session)
    if Config.highlight and next(entities) then
        EnableEntitymask()
        AnimpostfxPlay(SELECTION_EFFECT)
    end

    -- Take the game's camera at the board
    startCamera(session, options.camera)

    -- Focus the slot asked for when it shows something, else the first that does
    local slot = math.type(options.focus) == "integer" and options.focus or nil
    if slot and Board.IsHandle("poster" .. slot) and Board.GetShown(slot) then
        focus(session, slot)
    end

    CreateThread(function()
        while Browse.session == session do
            runFrame(session)
            Wait(0)
        end
    end)

    return true
end

--- Stops browsing: the prompts go, the light goes off, the camera cuts back to the
--- gameplay camera and the owner hears close.
---@param reason string Why: "exit" (the player left), the reason the owner gave
--- Close ("script" when it gave none), "stopped" or "replaced".
---@param keepCamera boolean? Keeps the board's camera where it is, as for Read,
--- until the owner opens the board again or closes without it.
function Browse.Close(reason, keepCamera)
    local session = Browse.session
    if not session then
        if not keepCamera then
            Browse.StopCamera()
        end
        return
    end

    Browse.session = nil
    for _, prompt in pairs(session.prompts) do
        Prompts.Delete(prompt)
    end

    if session.lit then
        setLit(session.lit, false)
    end

    if Config.highlight and next(session.entities) then
        AnimpostfxStop(SELECTION_EFFECT)
        DisableEntitymask()
    end

    if not keepCamera then
        Browse.StopCamera()
    end

    local event = getFocusEvent(session)
    event.reason = reason
    emit(session, "close", event)
end

--- Changes one prompt of the open browse.
---@param name string The prompt's name.
---@param value any A text, true for the game's own, or false to hide it.
---@return boolean ok
function Browse.SetPrompt(name, value)
    local session = Browse.session
    local definition
    for _, entry in ipairs(PROMPTS) do
        if entry.name == name then
            definition = entry
        end
    end

    if not session or not definition or not isPromptValue(value) then return false end

    session.texts[name] = value
    Prompts.SetText(session.prompts[name], getPromptText(definition, value))
    return true
end

--- Moves the focus of the open browse to a slot that shows something.
---@param slot integer 1 to 3.
---@return boolean ok False when nobody browses or the slot shows nothing.
function Browse.SetFocus(slot)
    local session = Browse.session
    if not session or math.type(slot) ~= "integer" then return false end
    if not Board.IsHandle("poster" .. slot) or not Board.GetShown(slot) then return false end

    focus(session, slot)
    return true
end

--- Gets the focused slot of the open browse, and the handle it shows.
---@return integer? slot
---@return string? poster
function Browse.GetFocus()
    local session = Browse.session
    if not session or not session.focus then return nil end
    return session.focus, Board.GetShown(session.focus)
end
