-- The ledger book on a table, read as the game's story camps read theirs
-- (camp_* scripts): we lay the ledger's model where the caller says, link its
-- render target (ledger_ct) so the ledger's scene draws onto its pages, load the
-- ledger's flow block and state machine, and play the anim scene of the player
-- reading a book (the catalog's, with the book as its CATALOG entity). A scripted
-- camera looks down on the open book. The player turns the pages with the
-- previous and next page controls, points at a price with the arrows or the mouse
-- and picks it with Accept or a click; Back closes the book. Every pick is an
-- event: the ledger changes nothing by itself

local Util <const> = NativeLib.Util
local UiStateMachine <const> = NativeLib.Natives.UiStateMachine
local Bind <const> = NativeLib.Bind
local Flow <const> = NativeLib.Flow
local Text <const> = NativeLib.Text
local Prompts <const> = NativeLib.Prompts
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Interrupts <const> = NativeLib.Interrupts
local Holds <const> = NativeLib.Holds
local Config <const> = NativeLedger.Config
local Pages <const> = NativeLedger.Pages

-- The ledger's model and the render target on its pages
local MODEL <const> = `s_campledger01x`
local RENDER_TARGET <const> = "ledger_ct"

-- The flow block and state machine; the flow block has no named entry, so we
-- enter it at 0
local FLOW_BLOCK <const> = `LEDGER/LEDGER_FLOW`
local ENTRY <const> = 0
local STATE_MACHINE <const> = -1802590239 -- the camps' ledger state machine, name unknown

-- The player's scene by the player's body, and its playlists: open, turn to the
-- next spread, turn back, and close
local SCENE_MALE <const> = "script@ambient@shop@CATALOG_PLAYER"
local SCENE_FEMALE <const> = "mp_shop@female@CATALOG_PLAYER"
local PLAYLISTS <const> = {
    open = "PBL_ENTER",
    next = "PBL_FLIP_L1",
    previous = "PBL_FLIP_R1",
    close = "PBL_EXIT_INDEX",
}

-- How far under the book the scene stands
local SCENE_DROP_M <const> = 1.066

-- The open anim's phase past which the camera starts, a turn's phase past which
-- the new spread is written on the turning page, and the phase past which the
-- player can read again
local CAMERA_PHASE <const> = 0.36
local TURN_PHASE <const> = 0.09
local READY_PHASE <const> = 0.15

-- How long a turn's anim may take to start before we write the new spread anyway
local TURN_START_TIMEOUT_MS <const> = 1000

-- The camera, as the camps make it: a scripted camera at an offset from the book
-- (to its right, ahead, above) at a fixed pitch, cut to with no ease, with a hand
-- shake. While the player points at a price it moves to a second spot a little
-- left and higher, and back once nothing is pointed at
local CAMERA <const> = `DEFAULT_SCRIPTED_CAMERA`
local CAMERA_OFFSET <const> = { 0.129, -0.283, 0.402 }
local CAMERA_PRICE_OFFSET <const> = { 0.066, -0.300, 0.456 }
local CAMERA_PITCH_DEG <const> = -74.3
local CAMERA_SHAKE <const> = "HAND_SHAKE"
local CAMERA_SHAKE_AMPLITUDE <const> = 0.19
local CAMERA_CUT_MS <const> = 3000

-- How fast the camera moves between its spots: the share of the way left that it
-- covers each second. The camps' rate isn't known; this one takes about half a
-- second
local CAMERA_MOVE_RATE <const> = 8.0

-- The ledger's sounds
local SOUNDSET <const> = "Ledger_Sounds"

-- The click that picks the price under the mouse: the game's pointer native, or
-- the cursor control where RedM lacks it
local POINTER_RELEASED <const> = PointerIsLeftButtonJustReleased
local CLICK <const> = "INPUT_CURSOR_ACCEPT"

-- The hand pointer over a price, as the catalog shows over an item
-- (mouse_cursor_style_hand_finger)
local CURSOR_HAND <const> = 11

-- The info card's hold, taken while the book is open so another resource's card
-- (native-shop's, native-fishing's fish card) steps back
local INFO_BOX_HOLD <const> = "InfoBox"
local INFO_BOX_KEY <const> = "book"

-- The controls the reader uses, and the game's texts for their prompts
local CONTROLS <const> = {
    next = "INPUT_GAME_MENU_TAB_RIGHT",
    previous = "INPUT_GAME_MENU_TAB_LEFT",
    up = "INPUT_GAME_MENU_UP",
    down = "INPUT_GAME_MENU_DOWN",
    left = "INPUT_GAME_MENU_LEFT",
    right = "INPUT_GAME_MENU_RIGHT",
    accept = "INPUT_GAME_MENU_ACCEPT",
    back = "INPUT_GAME_MENU_CANCEL",
}
local PROMPTS <const> = {
    { "previous", "SHOP_PREV_PAGE" },
    { "next", "SHOP_NEXT_PAGE" },
    { "accept", "PURCHASE_UPGRADE" },
    { "back", "BUTCH_DONE" },
}

-- The group the reader's prompts are in, shown each frame with the ledger's
-- title: a prompt outside a shown group doesn't show while the player reads. Each
-- prompt is registered with these settings, and gets its group once registered
local PROMPT_GROUP <const> = 0x87A59AC9
local PROMPT_TITLE <const> = "LDGR_TITHE"
local PROMPT_PRIORITY <const> = 3
local PROMPT_TRANSPORT_MODE <const> = 0
local PROMPT_ATTRIBUTES <const> = { 18 }

-- The control context set every frame while the player reads, for the menu
-- controls the prompts are on. The controls with a prompt are never turned off,
-- since a turned-off control likely hides its prompt
local CONTROL_CONTEXT_SLOT <const> = 4
local CONTROL_CONTEXT <const> = `ledger`
local PROMPTED <const> = { previous = true, next = true, accept = true, back = true }

-- The controls we block while the player reads, as the scene holds them
local BLOCKED <const> = {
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
    "INPUT_OPEN_SATCHEL_MENU",
}

---@class Book
---@field current table? The open book: id, owner, callbacks, coords, heading,
--- state, object, scene, block, machine, cam, prompts, watch and closeReason.
---@field serial integer The last id given to an open book.
local Book = {
    current = nil,
    serial = 0,
}
NativeLedger.Book = Book
Book.FLOW_BLOCK = FLOW_BLOCK

-- ===================================================================
-- Helpers
-- ===================================================================

--- Calls one of the owner's callbacks with an event. Its errors are printed.
---@param book table The open book.
---@param name string The callback: onClose, onSelect, onFocus or onTurn.
---@param event table The event.
local function call(book, name, event)
    local callback = book.callbacks[name]
    if not callback then return end

    Util.CallOwned(book.owner, "A ledger", name, callback, event)
end

--- Gets a point in the book's space as a world point.
---@param book table The open book.
---@param x number To the book's right.
---@param y number Ahead of the book, away from the player.
---@param z number Above the book.
---@return number x
---@return number y
---@return number z
local function getWorldPoint(book, x, y, z)
    local heading = math.rad(book.heading)
    local cos = math.cos(heading)
    local sin = math.sin(heading)
    return book.coords.x + x * cos - y * sin, book.coords.y + x * sin + y * cos, book.coords.z + z
end

--- Checks whether a playlist of the book's scene has loaded, asking for it when
--- not.
---@param book table The open book.
---@param playlist string The playlist.
---@return boolean
local function isPlaylistLoaded(book, playlist)
    if Util.IsTrue(IsAnimScenePlaybackListPhaseLoaded(book.scene, playlist)) then return true end

    RequestAnimScenePlayList(book.scene, playlist)
    return false
end

--- Plays a playlist of the book's scene.
---@param book table The open book.
---@param playlist string The playlist.
local function play(book, playlist)
    if not book.scene then return end

    SetAnimScenePlayList(book.scene, playlist, true)
end

--- Gets the scene's phase, or 1 when the book plays no scene.
---@param book table The open book.
---@return number phase
local function getPhase(book)
    if not book.scene then return 1.0 end
    return tonumber(GetAnimScenePhase(book.scene)) or 0.0
end

-- ===================================================================
-- Loading & Laying the Book
-- ===================================================================

--- Asks for the book's assets: its model, flow block, sounds and scene.
---@param book table The open book.
local function request(book)
    RequestModel(MODEL, false)
    PrepareSoundset(SOUNDSET, false)
    book.block = Flow.Request(FLOW_BLOCK)
    book.scene = CreateAnimScene(Util.IsTrue(IsPedMale(PlayerPedId())) and SCENE_MALE or SCENE_FEMALE, 0, nil, false, true)
end

--- Checks whether the book's assets have loaded. The scene loads once its
--- metadata has, then we ask for its playlists.
---@param book table The open book.
---@return boolean
local function isLoaded(book)
    if not Util.IsTrue(HasModelLoaded(MODEL)) then return false end
    if not book.block or book.block == 0 or not Flow.IsLoaded(book.block) then return false end
    if not book.scene then return true end

    -- Load the scene once its metadata has, then its playlists
    if not book.sceneLoading then
        if not Util.IsTrue(IsAnimSceneMetadataLoaded(book.scene, false)) then return false end

        LoadAnimScene(book.scene)
        book.sceneLoading = true
        return false
    end

    if not Util.IsTrue(IsAnimSceneLoaded(book.scene, true, false)) then return false end

    local loaded = true
    for _, playlist in pairs(PLAYLISTS) do
        if not isPlaylistLoaded(book, playlist) then
            loaded = false
        end
    end

    return loaded
end

--- Gets what failed to load, for the warning.
---@param book table The open book.
---@return table details
local function describeLoading(book)
    local block = book.block ~= nil and book.block ~= 0 and Flow.IsLoaded(book.block)
    local scene = "off"
    if book.scene then
        scene = tostring(Util.IsTrue(IsAnimSceneLoaded(book.scene, true, false)))
    end

    return {
        { "Resource", book.owner },
        { "Model", tostring(Util.IsTrue(HasModelLoaded(MODEL))) },
        { "Flow Block", tostring(block) },
        { "Scene", scene },
    }
end

--- Lays the book where the caller said and links its render target, so the
--- ledger's scene draws onto its pages.
---@param book table The open book.
---@return boolean laid
local function lay(book)
    local coords = book.coords
    local object = CreateObjectNoOffset(MODEL, coords.x, coords.y, coords.z, false, true, false, true)
    SetModelAsNoLongerNeeded(MODEL)
    if not object or object == 0 then return false end

    book.object = object
    SetEntityCollision(object, false, false)
    FreezeEntityPosition(object, true)
    SetEntityCoords(object, coords.x, coords.y, coords.z, true, false, true, true)
    SetEntityRotation(object, 0.0, 0.0, book.heading + 0.0, 2, true)

    -- Link the render target to the book's model, as the camps do
    if not Util.IsTrue(IsNamedRendertargetRegistered(RENDER_TARGET)) then
        RegisterNamedRendertarget(RENDER_TARGET, false)
        LinkNamedRendertarget(MODEL)
        book.renderTarget = true
        if not Util.IsTrue(IsNamedRendertargetLinked(MODEL)) then
            Util.Warn("The ledger's render target did not link to its model.", {
                { "Resource", book.owner },
            })
        end
    end

    return true
end

--- Writes the Ledger container and the open spread, then enters the flow block
--- and starts its state machine, as the camps do once the book opens.
---@param book table The open book.
---@return boolean entered
local function enter(book)
    -- The render target maps the mouse onto the book entity's pages
    -- (ledger_root's ModelRT.ScriptEntityIndex), so the UI sets each price's
    -- Hovered
    Bind.Set(Pages.ROOT .. ".LedgerEntityIndex", "int", book.object)
    Pages.spread = math.ceil(book.page / 2)
    Pages.WriteSpread()
    if not UiStateMachine.EnterFlowBlock(book.block, ENTRY) then return false end

    if not Flow.StateMachineExists(STATE_MACHINE) then
        book.machine = Flow.CreateStateMachine(STATE_MACHINE, book.block)
    end

    return true
end

--- Puts the player and the book in the scene and plays the open anim: the player
--- walks up to the book and opens it. The radar goes while the book is open, as
--- the camps hide it.
---@param book table The open book.
local function startScene(book)
    book.openingAt = GetSystemTime()
    DisplayRadar(false)
    Holds.Take(INFO_BOX_HOLD, INFO_BOX_KEY)
    if not book.scene then return end

    -- Put the player's weapon away at once, as the camps do as the book opens
    -- (_HIDE_PED_WEAPONS(ped, 2, true)), so the hands are free for the book. The
    -- camps don't draw it again on close
    local ped = PlayerPedId()
    HidePedWeapons(ped, 2, true)
    local x = book.coords.x
    local y = book.coords.y
    local z = book.coords.z - SCENE_DROP_M
    SetAnimSceneOrigin(book.scene, x, y, z, 0.0, 0.0, book.heading + 0.0, 2)
    SetAnimSceneEntity(book.scene, "player", ped, 0)
    SetAnimSceneEntity(book.scene, "CATALOG", book.object, 0)
    play(book, PLAYLISTS.open)
    ClearPedSecondaryTask(ped)
    TaskEnterAnimScene(ped, book.scene, "player", PLAYLISTS.open, 1.48, true, 128, 20000, -1.0)
end

--- Starts the camera looking down on the open book.
---@param book table The open book.
local function startCamera(book)
    book.camOffset = { CAMERA_OFFSET[1], CAMERA_OFFSET[2], CAMERA_OFFSET[3] }
    book.camMovedAt = GetSystemTime()
    local x, y, z = getWorldPoint(book, CAMERA_OFFSET[1], CAMERA_OFFSET[2], CAMERA_OFFSET[3])
    book.cam = CreateCamera(CAMERA, true)
    SetCamParams(book.cam, x, y, z, CAMERA_PITCH_DEG, 0.0, book.heading + 0.0, Config.cameraFovDeg + 0.0, 0, 1, 1, 2, 1, 0)
    ShakeCam(book.cam, CAMERA_SHAKE, CAMERA_SHAKE_AMPLITUDE)
    RenderScriptCams(true, false, CAMERA_CUT_MS, true, false, 0)
    PlaySoundFrontend("INFO_SHOW", SOUNDSET, true, 0)
end

--- Moves the camera a step toward its spot: the price spot while the player points
--- at a price, else the book's. Only while the player reads, as the camps move it.
---@param book table The open book.
local function moveCamera(book)
    if not book.cam then return end

    local now = GetSystemTime()
    local seconds = math.max(0, now - (book.camMovedAt or now)) / 1000.0
    book.camMovedAt = now
    local target = Pages.focus and CAMERA_PRICE_OFFSET or CAMERA_OFFSET
    local share = 1.0 - math.exp(-CAMERA_MOVE_RATE * seconds)
    local offset = book.camOffset
    local moved = false
    for axis = 1, 3 do
        local gap = target[axis] - offset[axis]
        if math.abs(gap) > 0.0005 then
            offset[axis] = offset[axis] + gap * share
            moved = true
        else
            offset[axis] = target[axis]
        end
    end

    if not moved then return end

    local x, y, z = getWorldPoint(book, offset[1], offset[2], offset[3])
    SetCamCoord(book.cam, x, y, z)
end

--- Makes the reader's prompts as the camps make theirs: priority, transport mode,
--- attribute 18 and a press, then the camps' group once registered.
---@param book table The open book.
local function createPrompts(book)
    book.prompts = {}
    for _, entry in ipairs(PROMPTS) do
        local prompt = Prompts.Create(CONTROLS[entry[1]], Text.GetGameText(entry[2]), {
            priority = PROMPT_PRIORITY,
            transportMode = PROMPT_TRANSPORT_MODE,
            attributes = PROMPT_ATTRIBUTES,
            press = true,
        })
        UiPrompt.SetGroup(prompt, PROMPT_GROUP, 0)
        book.prompts[entry[1]] = prompt
    end
end

--- Shows the reader's prompts this frame, as the camps do: a page turn only where
--- the book turns that way, and Purchase Upgrade only on a price.
---@param book table The open book.
local function showPrompts(book)
    local prompts = book.prompts
    if not prompts then return end

    local spreads = math.ceil(Pages.Get("book", "pages") / 2)
    UiPrompt.SetVisible(prompts.previous, Pages.spread > 1)
    UiPrompt.SetVisible(prompts.next, Pages.spread < spreads)
    UiPrompt.SetVisible(prompts.accept, Pages.focus ~= nil)
    UiPrompt.SetActiveGroupThisFrame(PROMPT_GROUP, Text.CreateVarString(Text.GetGameText(PROMPT_TITLE)))
end

-- ===================================================================
-- Closing
-- ===================================================================

--- Takes everything down: the camera, the prompts, the scene, the book and its
--- render target, the flow block and the ledger's container.
---@param book table The open book.
local function tearDown(book)
    if book.cam then
        RenderScriptCams(false, true, Config.cameraEaseMs, true, false, 0)
        DestroyCam(book.cam, false)
        book.cam = nil
    end

    for _, prompt in pairs(book.prompts or {}) do
        Prompts.Delete(prompt)
    end

    book.prompts = nil

    -- Let the player and the book go
    if book.scene and Util.IsTrue(DoesAnimSceneExist(book.scene)) then
        DeleteAnimScene(book.scene)
    end

    if book.renderTarget and Util.IsTrue(IsNamedRendertargetRegistered(RENDER_TARGET)) then
        ReleaseNamedRendertarget(RENDER_TARGET)
    end

    if book.object and Util.IsTrue(DoesEntityExist(book.object)) then
        DeleteEntity(book.object)
    end

    -- Let the ledger's UI go, and bring the radar and other resources' info cards
    -- back
    DisplayRadar(true)
    Holds.Give(INFO_BOX_HOLD, INFO_BOX_KEY)
    Flow.Release(book, STATE_MACHINE)
    Citizen.InvokeNative(0x531A78D6BF27014B, SOUNDSET) -- _RELEASE_SOUNDSET
    Pages.spread = nil
    Pages.focus = nil
    Bind.Remove(Pages.ROOT)
end

--- Ends the open book and tells its owner why it closed.
---@param book table The open book.
---@param reason string Why it closed.
local function finish(book, reason)
    if Book.current ~= book then return end

    Book.current = nil
    tearDown(book)
    Util.Trace("The ledger closed:", { { "Owner", book.owner }, { "Reason", reason } })
    call(book, "onClose", { reason = reason, shown = book.shown == true })
end

--- Starts the close anim, for Back, a Close call or an interrupt. The anim plays
--- once its playlist has loaded, as the camps wait for it.
---@param book table The open book.
local function startClosing(book)
    book.state = "closing"
    book.closingAt = GetSystemTime()
    Util.Trace("The ledger closes:", {
        { "Owner", book.owner },
        { "Reason", book.closeReason or "player" },
    })
    for _, prompt in pairs(book.prompts or {}) do
        Prompts.Delete(prompt)
    end

    book.prompts = nil
    PlaySoundFrontend("INFO_HIDE", SOUNDSET, true, 0)
    book.closePlaying = false
    if not book.scene or isPlaylistLoaded(book, PLAYLISTS.close) then
        play(book, PLAYLISTS.close)
        book.closePlaying = true
    end
end

--- Ends a book whose open anim hasn't got to the camera, at once: the player
--- leaves the scene. For a close while the book opens, and for an open anim that
--- doesn't get there in time.
---@param book table The open book.
---@param reason string Why it closed.
local function abandon(book, reason)
    if book.scene then
        ClearPedTasks(PlayerPedId(), true, false)
    end

    finish(book, reason)
end

-- ===================================================================
-- Reading
-- ===================================================================

--- Moves the pointer to the price before or after the one it is on, on the open
--- spread, and tells the owner.
---@param book table The open book.
---@param step integer -1 for the one before, 1 for the one after.
---@param sound string The sound the move plays.
local function moveFocus(book, step, sound)
    local prices = Pages.GetPrices()
    if #prices == 0 then return end

    local index = 0
    for position, id in ipairs(prices) do
        if id == Pages.focus then
            index = position
        end
    end

    if index == 0 then
        index = step > 0 and 1 or #prices
    else
        index = math.max(1, math.min(#prices, index + step))
    end

    if prices[index] == Pages.focus then return end

    Pages.SetFocus(prices[index])
    PlaySoundFrontend(sound, SOUNDSET, true, 0)
    call(book, "onFocus", { id = prices[index], page = select(2, Pages.ParseId(prices[index])) })
end

--- Points at a price the mouse is over, and tells the owner.
---@param book table The open book.
---@param id string The price's handle id.
local function focusHovered(book, id)
    Util.Trace("The mouse points at a ledger price:", { { "Price", id } })
    Pages.SetFocus(id)
    call(book, "onFocus", { id = id, page = select(2, Pages.ParseId(id)), mouse = true })
end

--- Shows the hand pointer this frame. A failure turns it off with one warning.
---@param book table The open book.
local function showHandCursor(book)
    if book.noCursorStyle then return end

    local ok = pcall(SetMouseCursorStyle, CURSOR_HAND)
    if not ok then
        book.noCursorStyle = true
        Util.Warn("Could not set the ledger's hand pointer. Using the default pointer instead.")
    end
end

--- Checks whether the mouse was just clicked.
---@return boolean
local function isClicked()
    if POINTER_RELEASED and Util.IsTrue(POINTER_RELEASED()) then return true end

    local hash = Util.GetHash(CLICK)
    return Util.IsTrue(IsControlJustReleased(0, hash)) or Util.IsTrue(IsDisabledControlJustReleased(0, hash))
end

--- Reads the mouse, as the catalog does: the price under it is pointed at, and a
--- click picks it (or the one it was over last frame, should the press take the
--- hover away).
---@param book table The open book.
---@return boolean picked Whether a click picked a price.
local function readMouse(book)
    if not Util.IsTrue(IsUsingKeyboardAndMouse(0)) then
        book.hovered = nil
        return false
    end

    local hovered = Pages.GetHovered()
    local last = book.hovered
    book.hovered = hovered
    if hovered then
        showHandCursor(book)
    end

    local clicked = hovered or last
    if clicked and isClicked() then
        if Pages.focus ~= clicked then
            focusHovered(book, clicked)
        end

        call(book, "onSelect", {
            id = clicked,
            page = select(2, Pages.ParseId(clicked)),
            mouse = true,
        })
        return true
    end

    if hovered and hovered ~= last and hovered ~= Pages.focus then
        focusHovered(book, hovered)
    end

    return false
end

--- Starts a turn to the next or previous spread, as the camps do: the pointer
--- comes off the old spread and the turn's playlist is asked for. The turn plays
--- once it has loaded (startTurn).
---@param book table The open book.
---@param step integer 1 for the next spread, -1 for the previous one.
local function turn(book, step)
    local spreads = math.ceil(Pages.Get("book", "pages") / 2)
    local spread = Pages.spread + step
    if spread < 1 or spread > spreads then return end

    Pages.SetFocus(nil)
    book.hovered = nil
    book.turnStep = step
    book.turnPlaylist = step > 0 and PLAYLISTS.next or PLAYLISTS.previous
    book.turnAskedAt = GetSystemTime()
    book.state = "turnLoading"
    if book.scene then
        RequestAnimScenePlayList(book.scene, book.turnPlaylist)
    end
end

--- Plays a turn whose playlist has loaded. The new spread goes on the sheet under
--- the turning page first, and on the turning page once the turn is under way.
---@param book table The open book.
local function startTurn(book)
    local step = book.turnStep
    Pages.spread = Pages.spread + step
    Pages.WriteSpread(step > 0 and { 2 } or { 1 })
    local before = getPhase(book)
    play(book, book.turnPlaylist)
    book.turnStartedAt = GetSystemTime()
    book.turnPhaseLow = getPhase(book) <= TURN_PHASE
    book.state = "turning"
    Util.Trace("The ledger turns:", {
        { "Playlist", book.turnPlaylist },
        { "Spread", Pages.spread },
        { "Loaded After", ("%d ms"):format(book.turnStartedAt - book.turnAskedAt) },
        { "Phase Before", ("%.2f"):format(before) },
    })
    call(book, "onTurn", { page = Pages.spread * 2 - 1 })
end

--- Writes the new spread on the turning page once the turn's anim is past the
--- phase, which must first be seen low so the previous anim's doesn't count. A turn
--- that doesn't start in time is written anyway.
---@param book table The open book.
---@return boolean written
local function writeTurningPage(book)
    local phase = getPhase(book)
    if phase <= TURN_PHASE then
        book.turnPhaseLow = true
        return false
    end

    local late = GetSystemTime() - book.turnStartedAt > TURN_START_TIMEOUT_MS
    if not book.turnPhaseLow and not late then return false end

    Pages.WriteSpread(book.turnStep > 0 and { 1 } or { 2 })
    local active = book.scene ~= nil and Util.IsTrue(IsAnimScenePlaybackListPhaseActive(book.scene, book.turnPlaylist))
    Util.Trace("The ledger's turning page is written:", {
        { "Phase", ("%.2f"):format(phase) },
        { "After", ("%d ms"):format(GetSystemTime() - book.turnStartedAt) },
        { "Anim Started", tostring(book.turnPhaseLow == true) },
        { "Playlist Active", tostring(active) },
    })
    return true
end

--- Moves the pointer off a price that no longer shows, such as a level the owner
--- just marked bought: to the next price that shows, else the one before.
---@param book table The open book.
local function keepFocus(book)
    local focus = Pages.focus
    if not focus or Pages.IsPriceShown(focus) then return end

    local id = Pages.GetNearestPrice(focus)
    Pages.SetFocus(id)
    if id then
        call(book, "onFocus", { id = id, page = select(2, Pages.ParseId(id)) })
    end
end

--- Checks whether a control was just pressed this frame. A control with a prompt
--- stays on, so its prompt shows; the others are blocked from the game.
---@param name string The control's name.
---@return boolean
local function isPressed(name)
    local hash = Util.GetHash(CONTROLS[name])
    if PROMPTED[name] then
        return Util.IsTrue(IsControlJustPressed(0, hash)) or Util.IsTrue(IsDisabledControlJustPressed(0, hash))
    end

    DisableControlAction(0, hash, true)
    return Util.IsTrue(IsDisabledControlJustPressed(0, hash))
end

--- Reads the reader's controls: turning, pointing, picking and closing.
---@param book table The open book.
local function readControls(book)
    if isPressed("back") then
        book.closeReason = book.closeReason or "player"
        return
    end

    if isPressed("next") then
        turn(book, 1)
    elseif isPressed("previous") then
        turn(book, -1)
    elseif isPressed("up") then
        moveFocus(book, -1, "NAV_UP")
    elseif isPressed("down") then
        moveFocus(book, 1, "NAV_DOWN")
    elseif isPressed("left") then
        moveFocus(book, -1, "NAV_LEFT")
    elseif isPressed("right") then
        moveFocus(book, 1, "NAV_RIGHT")
    elseif isPressed("accept") and Pages.focus then
        call(book, "onSelect", { id = Pages.focus, page = select(2, Pages.ParseId(Pages.focus)) })
    end
end

--- Runs one frame while the open anim plays: the camera starts partway. A close
--- before then ends the book at once, and so does an open anim that doesn't get
--- there in time, such as when the player is held in another task.
---@param book table The open book.
---@return boolean open Whether the book is still open.
local function runOpeningFrame(book)
    if book.closeReason then
        abandon(book, book.closeReason)
        return false
    end

    if getPhase(book) > CAMERA_PHASE then
        startCamera(book)
        createPrompts(book)
        book.shown = true
        book.state = "reading"
        Util.Trace("The ledger opened:", {
            { "Owner", book.owner },
            { "Spread", Pages.spread },
            { "After", ("%d ms"):format(GetSystemTime() - book.openingAt) },
        })
    elseif GetSystemTime() - book.openingAt > Config.openTimeoutMs then
        Util.Warn("The ledger's open anim didn't play in time, so it closes:", {
            { "Resource", book.owner },
            { "Phase", ("%.2f"):format(getPhase(book)) },
        })
        if book.notify then
            Interrupts.ShowReason("now", Config.notifyDurationMs)
        end

        abandon(book, "error")
        return false
    end

    return true
end

--- Runs one frame once the page has turned: the player reads again a little
--- later, as the camps let them.
---@param book table The open book.
local function runSettlingFrame(book)
    if getPhase(book) <= READY_PHASE and GetSystemTime() - book.turnStartedAt <= TURN_START_TIMEOUT_MS then
        return
    end

    book.state = "reading"
    Util.Trace("The ledger reads again after the turn:", {
        { "Phase", ("%.2f"):format(getPhase(book)) },
        { "After", ("%d ms"):format(GetSystemTime() - book.turnStartedAt) },
    })
end

--- Runs one frame while the close anim plays: it plays once loaded, and we end the
--- book once it is done.
---@param book table The open book.
---@return boolean open Whether the book is still open.
local function runClosingFrame(book)
    if not book.closePlaying and isPlaylistLoaded(book, PLAYLISTS.close) then
        play(book, PLAYLISTS.close)
        book.closePlaying = true
    end

    local done = not book.scene or (book.closePlaying and Util.IsTrue(IsAnimSceneFinished(book.scene, false)))
    if done or GetSystemTime() - book.closingAt > Config.closeTimeoutMs then
        finish(book, book.closeReason or "player")
        return false
    end

    return true
end

--- Runs one frame of reading: the pointer, the focus, the prompts and the
--- player's input, then the camera.
---@param book table The open book.
local function runReadingFrame(book)
    keepFocus(book)
    showPrompts(book)
    if not readMouse(book) then
        readControls(book)
    end

    moveCamera(book)
end

--- Runs one frame of the open book, by its state.
---@param book table The open book.
---@return boolean open Whether the book is still open.
local function runFrame(book)
    SetControlContext(CONTROL_CONTEXT_SLOT, CONTROL_CONTEXT)
    for _, name in ipairs(BLOCKED) do
        DisableControlAction(0, Util.GetHash(name), true)
    end

    -- Close for an interrupt or a Close call
    Interrupts.Poll(book, Config.notifyDurationMs)

    -- Run the state's frame: the open and close anims end the book themselves
    if book.state == "opening" then return runOpeningFrame(book) end
    if book.state == "closing" then return runClosingFrame(book) end

    -- Happens when a turn waits for its playlist, as the camps wait
    if book.state == "turnLoading" then
        if not book.scene or isPlaylistLoaded(book, book.turnPlaylist) then
            startTurn(book)
        end

    -- Happens when a page turns: the turning page gets the new spread partway
    elseif book.state == "turning" then
        if writeTurningPage(book) then
            book.state = "settling"
        end
    -- Happens once the page has turned
    elseif book.state == "settling" then
        runSettlingFrame(book)
    end

    if book.closeReason then
        startClosing(book)
        return true
    end

    -- The pointer shows from the camera's start until the book closes, as the
    -- catalog's does
    if Util.IsTrue(IsUsingKeyboardAndMouse(0)) then
        SetMouseCursorThisFrame()
    end

    if book.state == "reading" then
        runReadingFrame(book)
    end

    return true
end

--- Opens the book: loads its assets, lays it, enters the ledger's UI and plays
--- the open anim, then runs it every frame until it closes. Runs in its own
--- thread.
---@param book table The book being opened.
local function run(book)
    request(book)
    local loaded = Util.WaitFor(function()
        return Book.current ~= book or isLoaded(book)
    end, Config.loadTimeoutMs)
    if Book.current ~= book then return end

    if not loaded then
        Util.Warn("The ledger's assets did not load in time. Not opening it:", describeLoading(book))
        finish(book, "error")
        return
    end

    -- Lay the book, enter the UI and open the book
    if not lay(book) or not enter(book) then
        Util.Warn("The ledger could not be laid or its flow block entered. Not opening it.", {
            { "Resource", book.owner },
        })
        finish(book, "error")
        return
    end

    startScene(book)
    book.state = "opening"
    while Book.current == book and runFrame(book) do
        Wait(0)
    end
end

--- Checks a place: a vector3, or a table with an x, y and z.
---@param coords any
---@return boolean
local function isPlace(coords)
    local kind = type(coords)
    if kind ~= "vector3" and kind ~= "table" then return false end
    return type(coords.x) == "number" and type(coords.y) == "number" and type(coords.z) == "number"
end

--- Opens the ledger: lays the book at a place and has the player read it.
---@param owner string The resource that opens it.
---@param options table coords (where the book lies), heading, page (the page it
--- opens at), interrupts (a table over the config, or false for none), and the
--- callbacks onClose, onSelect, onFocus and onTurn.
---@return integer? id The open book's id; nil when it doesn't open.
---@return string? reason "busy", "disabled", "bad place" or an interrupt's reason.
function Book.Open(owner, options)
    if Book.current then return nil, "busy" end
    if not isPlace(options.coords) then return nil, "bad place" end

    local watch, reason = Interrupts.Start(options.interrupts, Config.notifyDurationMs)
    if not watch then return nil, reason end

    local notifyPlayer = options.interrupts ~= false
    -- Start the book at the page asked for, on the book's pages
    local pages = Pages.Get("book", "pages")
    local page = math.type(options.page) == "integer" and options.page or 1
    Book.serial = Book.serial + 1
    local book = {
        id = Book.serial,
        owner = owner,
        callbacks = {
            onClose = options.onClose,
            onSelect = options.onSelect,
            onFocus = options.onFocus,
            onTurn = options.onTurn,
        },
        coords = options.coords,
        heading = tonumber(options.heading) or 0.0,
        page = math.max(1, math.min(pages, page)),
        notify = notifyPlayer,
        watch = watch,
        state = "loading",
        machine = false,
    }
    Book.current = book
    Util.Trace("The ledger opens:", { { "Owner", owner }, { "Page", book.page } })

    CreateThread(function()
        run(book)
    end)

    return book.id, nil
end

--- Closes the open book, with its close anim.
---@param id integer? The open book's id; any when nil.
---@param reason string? Why: "script" by default.
---@return boolean closing False when that book isn't open.
function Book.Close(id, reason)
    local book = Book.current
    if not book or (id ~= nil and book.id ~= id) then return false end

    book.closeReason = book.closeReason or reason or "script"
    if book.state == "loading" then
        finish(book, book.closeReason)
    end

    return true
end

--- Closes the open book at once, as when the resource stops and no frame follows.
---@param reason string Why it closed.
function Book.CloseNow(reason)
    local book = Book.current
    if not book then return end

    if book.scene then
        ClearPedTasks(PlayerPedId(), true, false)
    end

    finish(book, reason)
end

-- Close the book when any resource turns the suite's UIs off, and tell the player
-- why
Interrupts.OnDisable = function(text)
    local book = Book.current
    if not book then return end

    Book.Close(book.id, "disabled")
    if book.notify then
        Interrupts.Notify(text or Interrupts.GetReasonText("now"), Config.notifyDurationMs)
    end
end
