-- Per-frame controls while the shop is open: blocked inputs, walking,
-- hold-to-close and the orbit camera. render.lua runs these every frame

local Util <const> = NativeLib.Util
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local UiApps <const> = NativeLib.Natives.UiApps
local State <const> = NativeShop.State
local Config <const> = NativeShop.Config
local Nav <const> = NativeShop.Nav

local Input = {}
NativeShop.Input = Input

--- Gets the hashes of controls, once, so the per-frame calls need no lookups.
---@param names string[] The control names.
---@return integer[] hashes
local function toHashes(names)
    local hashes = {}
    for index, name in ipairs(names) do
        hashes[index] = Util.GetHash(name)
    end

    return hashes
end

local ALWAYS_OFF <const> = toHashes({
    "INPUT_MAP",
    "INPUT_SELECT_ITEM_WHEEL",
    "INPUT_FRONTEND_PAUSE",
    "INPUT_FRONTEND_PAUSE_ALTERNATE",
    -- The mouse wheel and weapon wheel, which otherwise switch weapons behind the shop
    "INPUT_OPEN_WHEEL_MENU",
    "INPUT_RADIAL_MENU_SLOT_NAV_NEXT",
    "INPUT_RADIAL_MENU_SLOT_NAV_PREV",
    "INPUT_NEXT_WEAPON",
    "INPUT_PREV_WEAPON",
    "INPUT_SELECT_NEXT_WEAPON",
    "INPUT_SELECT_PREV_WEAPON",
})

-- The controls we turn off without their related actions (the last argument
-- false): aiming, shooting, throwing and fighting, on foot, on a horse and in a
-- vehicle, so nobody attacks from behind an open shop
local SOFT_OFF <const> = toHashes({
    "INPUT_AIM",
    "INPUT_ATTACK",
    "INPUT_ATTACK2",
    "INPUT_INTERACT_LOCKON",
    "INPUT_MELEE_ATTACK",
    "INPUT_MELEE_GRAPPLE",
    "INPUT_THROW_GRENADE",
    "INPUT_HORSE_AIM",
    "INPUT_HORSE_ATTACK",
    "INPUT_HORSE_ATTACK2",
    "INPUT_HORSE_MELEE",
    "INPUT_MELEE_HORSE_ATTACK_PRIMARY",
    "INPUT_MELEE_HORSE_ATTACK_SECONDARY",
    "INPUT_VEH_AIM",
    "INPUT_VEH_ATTACK",
    "INPUT_VEH_ATTACK2",
    "INPUT_VEH_CAR_AIM",
    "INPUT_VEH_CAR_ATTACK",
    "INPUT_VEH_CAR_ATTACK2",
    "INPUT_VEH_BOAT_AIM",
    "INPUT_VEH_BOAT_ATTACK",
    "INPUT_VEH_BOAT_ATTACK2",
    "INPUT_VEH_DRAFT_AIM",
    "INPUT_VEH_DRAFT_ATTACK",
    "INPUT_VEH_DRAFT_ATTACK2",
    "INPUT_VEH_PASSENGER_AIM",
    "INPUT_VEH_PASSENGER_ATTACK",
})

-- The controls we turn off while walking, as the player menu's context does
local WALK_OFF <const> = toHashes({
    "INPUT_NEXT_CAMERA",
    "INPUT_HORSE_SPRINT",
    "INPUT_JUMP",
    "INPUT_SPRINT",
    "INPUT_ENTER",
    "INPUT_MELEE_ATTACK",
    "INPUT_PHONE",
    "INPUT_RADIAL_MENU_SLOT_NAV_NEXT",
    "INPUT_RADIAL_MENU_SLOT_NAV_PREV",
    "INPUT_COVER",
    "INPUT_OPEN_WHEEL_MENU",
})

-- The controls we turn off once walking is switched off while open, since
-- resetting the control context alone leaves the player walking
local MOVE_OFF <const> = toHashes({
    "INPUT_MOVE_LR",
    "INPUT_MOVE_UD",
    "INPUT_MOVE_UP_ONLY",
    "INPUT_MOVE_DOWN_ONLY",
    "INPUT_MOVE_LEFT_ONLY",
    "INPUT_MOVE_RIGHT_ONLY",
    "INPUT_SPRINT",
    "INPUT_JUMP",
})

-- The menu controls the game's shop turns off while its keyboard is up. The
-- keyboard already keeps these keys from the shop on PC, but we turn them off as
-- the game's shop does. Accept and Back stay on for the keyboard
local MENU_OFF <const> = toHashes({
    "INPUT_GAME_MENU_UP",
    "INPUT_GAME_MENU_DOWN",
    "INPUT_GAME_MENU_LEFT",
    "INPUT_GAME_MENU_RIGHT",
    "INPUT_GAME_MENU_TAB_LEFT",
    "INPUT_GAME_MENU_TAB_LEFT_SECONDARY",
    "INPUT_GAME_MENU_TAB_RIGHT",
    "INPUT_GAME_MENU_TAB_RIGHT_SECONDARY",
})

-- The menu control for Back, held to close the shop
local CANCEL <const> = Util.GetHash("INPUT_GAME_MENU_CANCEL")

-- How long after a hold that asked the menus' guards is let go the Back the game
-- reports for it is ignored
local HOLD_RELEASE_MS <const> = 500

-- The menu controls that step a row's value
local LEFT_RIGHT <const> = toHashes({ "INPUT_GAME_MENU_LEFT", "INPUT_GAME_MENU_RIGHT" })

local orbitData

--- Gets the orbit camera's data, built once: the dictionary name at byte 0 and the
--- request name at byte 64, 128 bytes in all.
---@return string data The camera data.
local function getOrbitData()
    if not orbitData then
        --- Pads a string with zero bytes to a fixed size.
        ---@param text string The string to pad.
        ---@param size integer The size in bytes.
        ---@return string field The padded string.
        local function padField(text, size)
            return text .. string.rep("\0", size - #text)
        end

        orbitData = padField("mp@spinning_orbit_cam", 64) .. padField("SPINNING_ORBIT_REQUEST", 64)
    end

    return orbitData
end

--- Disables a list of controls this frame, with their related actions.
---@param list integer[] The controls' hashes.
local function disableControls(list)
    for _, hash in ipairs(list) do
        DisableControlAction(0, hash, true)
    end
end

--- Disables a list of controls this frame in a control group, without their
--- related actions.
---@param group integer The control group: 0 for the player's, 2 for the
--- frontend's.
---@param list integer[] The controls' hashes.
local function disableActionsOnly(group, list)
    for _, hash in ipairs(list) do
        DisableControlAction(group, hash, false)
    end
end

--- Checks whether holding Back closes the shop on the menu on screen. A menu's or
--- the shop's holdToClose = false turns it off; the player's Off pick applies only
--- where Back works, so no menu traps the player.
---@param session table The session.
---@param menu table? The menu on screen.
---@return boolean enabled
local function isHoldToCloseOn(session, menu)
    if menu and menu.values.holdToClose == false then return false end
    if session.options.holdToClose then return true end
    return not session.ownHoldToClose and not NativeShop.Render.IsBackAllowed()
end

--- Ends a hold of Back that has not closed the shop yet, and its closing label.
---@param session table The session.
local function cancelHold(session)
    session.holdStart = nil
    NativeShop.Render.SetBackLabel(nil)
end

--- Runs hold-to-close: holding Back shows the closing label after a moment, then
--- closes the shop once the menus' canLeave guards allow it (Nav.RequestClose). Off
--- where isHoldToCloseOn says so, and paused during transitions.
---@param session table The session.
local function runHoldToClose(session)
    -- Clear the closing label when the session or the menu turns hold-to-close off
    local menu = session.current and State.GetMenu(session.current.key)
    if not isHoldToCloseOn(session, menu) then
        if session.holdStart then
            cancelHold(session)
        end

        return
    end

    if UiApps.IsTransitioning(Util.APP) then
        cancelHold(session)
        return
    end

    -- Once the guards were asked, a new hold starts only after Back is let go
    local pressed = Util.IsTrue(IsControlPressed(0, CANCEL))
    if session.holdAsked then
        if not pressed then
            session.holdAsked = nil
            session.holdReleasedAt = GetGameTimer()
        end

        return
    end

    if pressed then
        session.holdStart = session.holdStart or GetGameTimer()
        local heldFor = GetGameTimer() - session.holdStart
        if heldFor >= Config.holdToCloseMs then
            local heldSince = session.holdStart
            session.holdStart = nil
            NativeShop.Render.SetBackLabel(nil)
            session.holdAsked = Nav.RequestClose(true, heldSince) or nil
        elseif heldFor >= Config.holdToCloseLabelMs then
            NativeShop.Render.SetBackLabel(GetStringFromHashKey("SHOP_INDEX_CLOSING"))
        end
    elseif session.holdStart then
        cancelHold(session)
    end
end

--- Checks whether a Back the game reports belongs to a hold that asked the guards
--- (the game reports Back when the key is let go), so it does nothing on the menu
--- the guards show, such as a confirmation. Forgets the release once asked.
---@param session table The session.
---@return boolean held
function Input.IsHeldBack(session)
    if session.holdAsked then return true end

    local releasedAt = session.holdReleasedAt
    session.holdReleasedAt = nil
    return releasedAt ~= nil and GetGameTimer() - releasedAt <= HOLD_RELEASE_MS
end

--- Destroys the session's orbit camera, if it made one.
---@param session table The session.
local function stopOrbit(session)
    if not session.orbit then return end

    local data = getOrbitData()
    if IsCameraAvailable(data) == 1 then
        CamDestroy(data)
    end

    if IsCamDataDictLoaded("spinning_orbit_cam") == 1 then
        UnloadCameraDataDict("spinning_orbit_cam")
    end

    session.orbit = false
end

--- Lets the player walk, or keeps them still once walking is switched off.
---@param session table The session.
local function applyWalking(session)
    if session.options.allowWalking then
        SetControlContext(9, "OnlinePlayerMenu")
        SetControlContext(10, 0)
        disableControls(WALK_OFF)
        session.walked = true
        return
    end

    if session.walked then
        SetControlContext(9, 0)
        SetControlContext(10, 0)
        session.walked = false
        session.blockMove = true
    end

    if session.blockMove then
        disableControls(MOVE_OFF)
    end
end

--- Makes the orbit camera while the session has it on, else destroys the one it
--- made.
---@param session table The session.
local function applyOrbit(session)
    if not session.options.orbitCamera then
        if session.orbit then
            stopOrbit(session)
        end

        return
    end

    Citizen.InvokeNative(0xC3742F1FDF0A6824) -- _0xC3742F1FDF0A6824
    local data = getOrbitData()
    if IsCameraAvailable(data) ~= 1 then
        if IsCamDataDictLoaded(data) ~= 1 then
            LoadCameraDataDict(data)
        end

        if IsCameraAvailable(data) ~= 1 then
            CamCreate(data)
        end
    end

    session.orbit = true
end

--- Turns off the controls a busy menu doesn't take, hold-to-close included: every
--- control, or on a cancelable one only movement and the menu controls, as
--- turning all off hides Back.
---@param session table The session.
---@param busy table The menu's busy.
local function applyBusyControls(session, busy)
    if session.holdStart then
        cancelHold(session)
    end

    -- The menu controls go off in both groups; render.lua moves back a focus the UI
    -- still moves
    if busy.cancel then
        disableControls(MOVE_OFF)
        disableActionsOnly(0, MENU_OFF)
        disableActionsOnly(2, MENU_OFF)
        return
    end

    DisableAllControlActions(0)
    DisableAllControlActions(2)
    if NativeShop.Busy.IsShown(busy) then
        UiPrompt.DisablePromptsThisFrame()
    end
end

--- Applies the session's controls for one frame: blocked inputs, walking, the orbit
--- camera and hold-to-close.
---@param session table The session.
function Input.RunFrame(session)
    -- Show only prompts of type 0, the shop's extra prompts, not the world's
    UiPrompt.EnablePromptTypeThisFrame(0)
    disableControls(ALWAYS_OFF)
    disableActionsOnly(0, SOFT_OFF)
    applyWalking(session)
    applyOrbit(session)

    -- Stop the hold while the keyboard is up, where Backspace deletes a letter, and
    -- turn off the frontend controls as the game's shop does
    if NativeShop.Keyboard.IsShown() then
        if session.holdStart then
            cancelHold(session)
        end

        disableControls(MOVE_OFF)
        disableActionsOnly(2, MENU_OFF)
        return
    end

    -- Turn off what a busy menu doesn't take
    local busy = NativeShop.Busy.GetMenu(Nav.GetCurrentKey())
    if busy then
        applyBusyControls(session, busy)
        return
    end

    -- Keep a busy row's value still while it has focus
    local menu = session.current and State.GetMenu(session.current.key)
    if NativeShop.Busy.GetRow(menu, NativeShop.Render.focused) then
        disableActionsOnly(2, LEFT_RIGHT)
    end

    runHoldToClose(session)
end

--- Keeps the orbit camera while another app holds the shop's app, without taking
--- any controls from that app.
---@param session table The session.
function Input.RunHeldFrame(session)
    -- The other app's Back stays off while the walking contexts are set
    if session.walked then
        SetControlContext(9, 0)
        SetControlContext(10, 0)
        session.walked = false
    end

    applyOrbit(session)
end

--- Turns walking on or off while the shop is open, under the allowWalking keys of
--- its menus.
---@param enabled boolean Whether the player can walk.
function Input.AllowWalking(enabled)
    local session = Nav.session
    if session then
        session.own.allowWalking = enabled == true
        Nav.ApplyMenuOptions(session)
    end
end

--- Turns the orbit camera on or off while the shop is open, under the orbitCamera
--- keys of its menus. The camera goes away on the next frame once it is off.
---@param enabled boolean Whether the orbit camera is on.
function Input.SetOrbitCamera(enabled)
    local session = Nav.session
    if not session then return end

    session.own.orbitCamera = enabled == true
    Nav.ApplyMenuOptions(session)
end

--- Turns hold-to-close on or off while the shop is open.
---@param enabled boolean Whether holding Back closes the shop.
function Input.SetHoldToClose(enabled)
    local session = Nav.session
    if session then
        session.options.holdToClose = enabled == true
        session.ownHoldToClose = true
    end
end

--- Undoes what the session changed: the control context and the orbit camera.
---@param session table The session.
function Input.Stop(session)
    if session.walked then
        SetControlContext(9, 0)
        SetControlContext(10, 0)
        session.walked = false
    end

    stopOrbit(session)
end
