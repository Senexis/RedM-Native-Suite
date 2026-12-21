-- The UIPROMPT natives (HUD): the prompts the game draws in the world and over
-- its menus, the key with a text beside it. A prompt is made between
-- RegisterBegin and RegisterEnd, has one mode that decides what completes it
-- (a press, a hold, mashing), and shows alone or in a group with a title. The
-- game's scripts all inline the same 48-slot prompt manager, so the order here
-- (control, text, context, priority, transport mode, type and attributes, mode,
-- RegisterEnd, then group, enabled and visible) is the game's. The facts below
-- are from the decompiled scripts and the alloc8or native list; the ones an
-- in-game run checked (RedM b1491, 2026-12-03) say (verified), the rest say
-- (unverified).
--
-- Most reads return the numbers 0 and 1, and 0 is truthy in Lua, so every
-- wrapper that returns a boolean converts it (only HasStandardModeCompleted and
-- IsPressed return real booleans).
--
-- A prompt lives in the game, not in the resource that made it: delete it when
-- the resource stops (NativeLib.Prompts does for the prompts it made), and check
-- IsValid before using a handle kept for a while.
--
-- A completed mash stays completed until RestartModes, which resets it in place
-- without flicker (verified). A completed auto fill hold stays completed too,
-- but RestartModes does not reset it: it reads completed again from the next
-- frame, so make the prompt again (verified). A plain hold clears when the key
-- is released, and RestartModes while the key is down makes it fire again about
-- every second (verified).
--
-- A prompt in the game outlives its resource: after a restart every prompt is
-- still valid and drawn, so delete them on stop (verified).
--
-- Group titles, tab counts and the ambient group are set every frame they should
-- show; the game forgets them after one frame.
--
-- Hash arguments take a name or a hash.
--
-- Not wrapped: the natives of other namespaces that only act on the game's own
-- prompts (the PED, OBJECT, PLAYER and TASK prompt text and enable natives) and
-- _0x53CE46C01A089DA1 (the manager's flag, effect unknown). The interaction
-- lockon pair of MISC is wrapped at the end

local Util <const> = NativeLib.Util

---@class NativeLibNativesUiPrompt
local UiPrompt = {}
NativeLib.Natives.UiPrompt = UiPrompt

-- The standardized hold types the scripts pass to SetStandardizedHoldMode
UiPrompt.HOLD_TYPE = {
    SHORT_TIMED_EVENT = "SHORT_TIMED_EVENT",
    SHORT_TIMED_EVENT_MP = "SHORT_TIMED_EVENT_MP",
    MEDIUM_TIMED_EVENT = "MEDIUM_TIMED_EVENT",
    LONG_TIMED_EVENT = "LONG_TIMED_EVENT",
    RUSTLING_CALM_TIMING = "RUSTLING_CALM_TIMING",
    PLAYER_FOCUS_TIMING = "PLAYER_FOCUS_TIMING",
    PLAYER_REACTION_TIMING = "PLAYER_REACTION_TIMING",
}

-- The transport modes SetTransportMode takes: where the prompt can be used
UiPrompt.TRANSPORT_MODE = {
    ANY = 0,
    ON_FOOT = 1,
    IN_VEHICLE = 2,
}

-- The attributes the repo's code and the scripts name; the others stay numbers.
-- 18 is set by the game's manager on every prompt
UiPrompt.ATTRIBUTE = {
    NO_BUTTON_RELEASE_CHECK = 10,
    NO_GROUP_CHECK = 17,
    DEFAULT = 18,
    HOLD_AUTO_FILL = 24,
}

-- The prompt types: the scripts pass 0 mostly. Shop menus show only type 0
UiPrompt.TYPE = {
    DEFAULT = 0,
}

-- ===================================================================
-- Create and remove
-- ===================================================================

--- Starts a new prompt; set it up, then call RegisterEnd.
---
--- Native: `_UI_PROMPT_REGISTER_BEGIN` (0x04F97DE45A519419). Every script's
--- manager opens a prompt with it.
---@return integer prompt The prompt's handle.
function UiPrompt.RegisterBegin()
    return UiPromptRegisterBegin()
end

--- Finishes a prompt started with RegisterBegin.
---
--- Native: `_UI_PROMPT_REGISTER_END` (0xF7AA2696A22AD8B9). The game reads the
--- control, text, context and mode set before it.
---@param prompt integer The prompt's handle.
function UiPrompt.RegisterEnd(prompt)
    UiPromptRegisterEnd(prompt)
end

--- Makes and registers a prompt in one call.
---
--- Native: `_UI_PROMPT_CREATE` (0x29FA7910726C3889). Three script calls (the
--- horse shop's zoom prompts and one mission), which pass -1 for the last
--- argument and then set attributes and the type; the three arguments after the
--- label are unknown (unverified).
---@param control string|integer The control's name or hash.
---@param label string The prompt's text.
---@param p2 integer? Unknown, 0 by default.
---@param p3 integer? Unknown, 0 by default.
---@param p4 integer? Unknown, 0 by default.
---@param p5 integer? Unknown, -1 by default.
---@return integer prompt The prompt's handle.
function UiPrompt.Create(control, label, p2, p3, p4, p5)
    return UiPromptCreate(Util.ToHash(control), label, p2 or 0, p3 or 0, p4 or 0, p5 or -1)
end

--- Removes a prompt.
---
--- Native: `_UI_PROMPT_DELETE` (0x00EDE88D4D13CF59). The scripts delete only a
--- handle that is still valid (verified: it also works from a new resource
--- instance).
---@param prompt integer The prompt's handle.
function UiPrompt.Delete(prompt)
    UiPromptDelete(prompt)
end

--- Checks whether a handle is a prompt that exists.
---
--- Native: `_UI_PROMPT_IS_VALID` (0x347469FBDD1589A9). The scripts check it
--- before every call; a handle goes invalid when the game deletes the prompt, but
--- not when its entity or its resource goes (verified).
---@param prompt integer The prompt's handle.
---@return boolean isValid
function UiPrompt.IsValid(prompt)
    return Util.IsTrue(UiPromptIsValid(prompt))
end

--- Checks whether a prompt is on screen now.
---
--- Native: `_UI_PROMPT_IS_ACTIVE` (0x546E342E01DE71CF). False while the prompt
--- is hidden, out of its context, or its control is disabled.
---@param prompt integer The prompt's handle.
---@return boolean isActive
function UiPrompt.IsActive(prompt)
    return Util.IsTrue(UiPromptIsActive(prompt))
end

-- ===================================================================
-- Settings
-- ===================================================================

--- Sets the control that triggers a prompt; call it again to add a second one.
---
--- Native: `_UI_PROMPT_SET_CONTROL_ACTION` (0xB5352B7494A08258). The scripts
--- skip a control the game does not know (`_IS_CONTROL_ACTION_VALID`), which
--- gives no prompt. A type 0 prompt on GAME_MENU_ACCEPT (Enter) fires together
--- with the shop's own Buy, as both read the key (verified).
---@param prompt integer The prompt's handle.
---@param control string|integer The control's name or hash.
function UiPrompt.SetControlAction(prompt, control)
    UiPromptSetControlAction(prompt, Util.ToHash(control))
end

--- Lets one input through while the prompt is held.
---
--- Native: `_UI_PROMPT_SET_ALLOWED_ACTION` (0x565C1CE183CB0EAF). The scripts
--- pass INPUT_MOVE_UD, the photo mode DOF inputs and INPUT_MELEE_ATTACK; with
--- INPUT_MOVE_UD on a hold the player walked the same with and without it, so no
--- effect was found (verified).
---@param prompt integer The prompt's handle.
---@param control string|integer The input's name or hash.
function UiPrompt.SetAllowedAction(prompt, control)
    UiPromptSetAllowedAction(prompt, Util.ToHash(control))
end

--- Sets a prompt's text.
---
--- Native: `_UI_PROMPT_SET_TEXT` (0x5DD02A8318420DD7). Takes a varstring, as
--- from `Text.CreateVarString`; the text block of a label must be loaded or it
--- reads empty; a plain string is read as a label key and a hold of an unknown
--- key draws blank (verified). It changes a live prompt at once (verified).
---@param prompt integer The prompt's handle.
---@param text string The varstring.
function UiPrompt.SetText(prompt, text)
    UiPromptSetText(prompt, text)
end

--- Sets a prompt's tag.
---
--- Native: `_UI_PROMPT_SET_TAG` (0xDEC85C174751292B). The shops pass
--- "SHOP_BUY_PROMPT_TAG" and its siblings; what it does is (unverified).
---@param prompt integer The prompt's handle.
---@param tag string The tag.
function UiPrompt.SetTag(prompt, tag)
    UiPromptSetTag(prompt, tag)
end

--- Sets a prompt's priority.
---
--- Native: `_UI_PROMPT_SET_PRIORITY` (0xCA24F528D0D16289). The scripts pass 0
--- to 3: the shops 3, death 1, the catalog 2 and 3. Of prompts on one control the
--- highest wins and a tie goes to the first created; 4 and 5 do not beat 3
--- (verified).
---@param prompt integer The prompt's handle.
---@param priority integer The priority.
function UiPrompt.SetPriority(prompt, priority)
    UiPromptSetPriority(prompt, priority)
end

--- Sets where a prompt can be used: on foot, in a vehicle or anywhere.
---
--- Native: `_UI_PROMPT_SET_TRANSPORT_MODE` (0x876E4A35C73A6655). The shops and
--- the repo pass 0 (any), see UiPrompt.TRANSPORT_MODE. 0 shows anywhere, 1 on
--- foot (and in cover) and 2 mounted or in a vehicle (verified).
---@param prompt integer The prompt's handle.
---@param mode integer The transport mode.
function UiPrompt.SetTransportMode(prompt, mode)
    UiPromptSetTransportMode(prompt, mode)
end

--- Sets a prompt's type.
---
--- Native: `_UI_PROMPT_SET_TYPE` (0xF4A5C4509BF923B1). Mostly 0; over a shop menu
--- only type 0 prompts on a frontend or menu control draw, whatever their
--- attributes (verified).
---@param prompt integer The prompt's handle.
---@param type integer The type.
function UiPrompt.SetType(prompt, type)
    UiPromptSetType(prompt, type)
end

--- Switches one of a prompt's attributes on or off.
---
--- Native: `_UI_PROMPT_SET_ATTRIBUTE` (0x560E76D5E2E1803F). Known: 10 skips the
--- button release check, 17 skips the group check, 18 is set on every prompt by
--- the game's manager, 24 is for auto fill holds; see UiPrompt.ATTRIBUTE. None
--- of the ids 0 to 35 gates a prompt by on foot, mounted, vehicle or cover state,
--- and 0, 1, 2, 9, 10, 11, 13, 14, 22 and 24 alone drew the same as 18
--- (verified).
---@param prompt integer The prompt's handle.
---@param attribute integer The attribute.
---@param enabled boolean Whether it is on.
function UiPrompt.SetAttribute(prompt, attribute, enabled)
    UiPromptSetAttribute(prompt, attribute, enabled)
end

--- Shows or hides a prompt.
---
--- Native: `_UI_PROMPT_SET_VISIBLE` (0x71215ACCFDE075EE). A hidden prompt still
--- completes when its control is held, so also disable it with SetEnabled
--- (verified).
---@param prompt integer The prompt's handle.
---@param visible boolean Whether it shows.
function UiPrompt.SetVisible(prompt, visible)
    UiPromptSetVisible(prompt, visible)
end

--- Enables or greys out a prompt.
---
--- Native: `_UI_PROMPT_SET_ENABLED` (0x8A0FB4D03A630D21). A greyed prompt shows
--- but never completes, and a hold makes no progress (verified).
---@param prompt integer The prompt's handle.
---@param enabled boolean Whether it can be used.
function UiPrompt.SetEnabled(prompt, enabled)
    UiPromptSetEnabled(prompt, enabled)
end

--- Checks whether a prompt is enabled.
---
--- Native: `_UI_PROMPT_IS_ENABLED` (0x0D00EDDFB58B7F28). Three script calls;
--- false after SetEnabled(false) (verified).
---@param prompt integer The prompt's handle.
---@return boolean isEnabled
function UiPrompt.IsEnabled(prompt)
    return Util.IsTrue(UiPromptIsEnabled(prompt))
end

--- Makes a prompt pulse to draw the eye.
---
--- Native: `_UI_PROMPT_SET_URGENT_PULSING_ENABLED` (0xC5F428EE08FA7F2C). The
--- fishing script and the shops set it and clear it in their cleanup. No pulse
--- showed on keyboard and mouse (verified).
---@param prompt integer The prompt's handle.
---@param enabled boolean Whether it pulses.
function UiPrompt.SetUrgentPulsingEnabled(prompt, enabled)
    UiPromptSetUrgentPulsingEnabled(prompt, enabled)
end

--- Checks whether a prompt pulses.
---
--- Native: `_UI_PROMPT_GET_URGENT_PULSING_ENABLED` (0x1FBA0DABECDDB52B). The
--- scripts guard a toggle with it; it reads true after the setter and false
--- after clearing it (verified).
---@param prompt integer The prompt's handle.
---@return boolean isPulsing
function UiPrompt.GetUrgentPulsingEnabled(prompt)
    return Util.IsTrue(UiPromptGetUrgentPulsingEnabled(prompt))
end

--- Puts a prompt back to its start, so it can be completed again.
---
--- Native: `_UI_PROMPT_RESTART_MODES` (0xDC6C55DFA2C24EE5). The scripts call it
--- when a used prompt is used again. It replaces deleting and making the prompt
--- again: same handle, no flicker (verified).
---@param prompt integer The prompt's handle.
function UiPrompt.RestartModes(prompt)
    UiPromptRestartModes(prompt)
end

--- Marks a prompt as resolved by hand.
---
--- Native: `_UI_PROMPT_SET_MANUAL_RESOLVED` (0xA520C7B05FA4EB2A). Nine script
--- calls; the argument and the effect are unknown (unverified).
---@param prompt integer The prompt's handle.
---@param p1 any The unknown argument.
function UiPrompt.SetManualResolved(prompt, p1)
    UiPromptSetManualResolved(prompt, p1)
end

--- Sets how the prompts are ordered.
---
--- Native: `_UI_PROMPT_SET_ORDERING_AS_INPUT_TYPE` (0x2F385ECC5200938D). One
--- script call; the argument is unknown (unverified).
---@param prompt integer The prompt's handle.
---@param p1 any The unknown argument.
function UiPrompt.SetOrderingAsInputType(prompt, p1)
    UiPromptSetOrderingAsInputType(prompt, p1)
end

-- ===================================================================
-- Press and hold
-- ===================================================================

--- Makes a prompt complete on a press, or on the release.
---
--- Native: `_UI_PROMPT_SET_STANDARD_MODE` (0xCC6656799977741B). The manager's
--- modes 0 (press) and 2 (release). A press completes on the frame the key goes
--- down and the release mode on the key up (verified).
---@param prompt integer The prompt's handle.
---@param releaseMode boolean Whether it completes on the release.
function UiPrompt.SetStandardMode(prompt, releaseMode)
    UiPromptSetStandardMode(prompt, releaseMode)
end

--- Checks whether a standard mode prompt was used.
---
--- Native: `_UI_PROMPT_HAS_STANDARD_MODE_COMPLETED` (0xC92AC953F0A982AE). The
--- scripts always pass 0 for the second argument; native-crafting passes 1 to read
--- the second control of a two-control prompt.
---@param prompt integer The prompt's handle.
---@param controlIndex integer? Which of the prompt's controls, from 0 (the
--- default).
---@return boolean completed
function UiPrompt.HasStandardModeCompleted(prompt, controlIndex)
    return Util.IsTrue(UiPromptHasStandardModeCompleted(prompt, controlIndex or 0))
end

--- Makes a prompt a press that fills over time and drains.
---
--- Native: `_UI_PROMPT_SET_PRESSED_TIMED_MODE` (0x1473D3AF51D54276). The
--- manager's mode 1; read it with HasPressedTimedModeCompleted and
--- HasPressedTimedModeFailed (unverified).
---@param prompt integer The prompt's handle.
---@param depletionTimeMs integer The drain time in milliseconds.
function UiPrompt.SetPressedTimedMode(prompt, depletionTimeMs)
    UiPromptSetPressedTimedMode(prompt, depletionTimeMs)
end

--- Checks whether a pressed timed prompt completed.
---
--- Native: `_UI_PROMPT_HAS_PRESSED_TIMED_MODE_COMPLETED` (0x3CE854D250A88DAF).
--- Two script calls.
---@param prompt integer The prompt's handle.
---@return boolean completed
function UiPrompt.HasPressedTimedModeCompleted(prompt)
    return Util.IsTrue(UiPromptHasPressedTimedModeCompleted(prompt))
end

--- Checks whether a pressed timed prompt failed.
---
--- Native: `_UI_PROMPT_HAS_PRESSED_TIMED_MODE_FAILED` (0x1A17B9ECFF617562). One
--- script call.
---@param prompt integer The prompt's handle.
---@return boolean failed
function UiPrompt.HasPressedTimedModeFailed(prompt)
    return Util.IsTrue(UiPromptHasPressedTimedModeFailed(prompt))
end

--- Makes a prompt complete after a hold of a set time.
---
--- Native: `_UI_PROMPT_SET_HOLD_MODE` (0x94073D5CA3F16B7B). One script uses it
--- (the coach robberies, 304000); 1000 completed after 1003 ms (verified).
---@param prompt integer The prompt's handle.
---@param holdTimeMs integer The hold's time in milliseconds.
function UiPrompt.SetHoldMode(prompt, holdTimeMs)
    UiPromptSetHoldMode(prompt, holdTimeMs)
end

--- Makes a prompt complete after one of the game's standard hold times.
---
--- Native: `_UI_PROMPT_SET_STANDARDIZED_HOLD_MODE` (0x74C7D7B72ED0D3CF). The
--- shops use MEDIUM_TIMED_EVENT; see UiPrompt.HOLD_TYPE for the names. Measured
--- fills (verified): SHORT_TIMED_EVENT_MP 260 ms, SHORT_TIMED_EVENT 300,
--- MEDIUM_TIMED_EVENT 597, LONG_TIMED_EVENT 1498, PLAYER_FOCUS_TIMING 2008,
--- PLAYER_REACTION_TIMING 3010, RUSTLING_CALM_TIMING 5002.
---@param prompt integer The prompt's handle.
---@param holdType string|integer The hold type's name or hash.
function UiPrompt.SetStandardizedHoldMode(prompt, holdType)
    UiPromptSetStandardizedHoldMode(prompt, Util.ToHash(holdType))
end

--- Makes a prompt that is held for as long as the player likes and never
--- completes.
---
--- Native: `_UI_PROMPT_SET_HOLD_INDEFINITELY_MODE` (0xEA5CCF4EEB2F82D1). The
--- manager's mode 3; read it with IsHoldModeRunning. The progress stays 0 and it
--- never completes, however long it is held (verified).
---@param prompt integer The prompt's handle.
function UiPrompt.SetHoldIndefinitelyMode(prompt)
    UiPromptSetHoldIndefinitelyMode(prompt)
end

--- Makes a hold prompt that fills by itself after the player starts it.
---
--- Native: `_UI_PROMPT_SET_HOLD_AUTO_FILL_MODE` (0x3CE932E737C145D6). The shops
--- pass 4000 and 570; with no input it completed at 4040 ms, and with the key
--- held after about 570 ms. It stays set, and RestartModes does not reset it
--- (verified).
---@param prompt integer The prompt's handle.
---@param autoFillTimeMs integer The time it takes to fill, in milliseconds.
---@param holdTimeMs integer The hold that starts it, in milliseconds.
function UiPrompt.SetHoldAutoFillMode(prompt, autoFillTimeMs, holdTimeMs)
    Citizen.InvokeNative(0x3CE932E737C145D6, prompt, autoFillTimeMs, holdTimeMs) -- _UI_PROMPT_SET_HOLD_AUTO_FILL_MODE
end

--- Makes an auto fill hold prompt that drains again when released.
---
--- Native: `_UI_PROMPT_SET_HOLD_AUTO_FILL_WITH_DECAY_MODE` (0xA3F2149AA24F3D8E).
--- Used by the scripts that have the prompt drain when left alone. A press adds
--- progress that drains after the release, and the auto fill carries on to
--- complete (verified).
---@param prompt integer The prompt's handle.
---@param autoFillTimeMs integer The time it takes to fill, in milliseconds.
---@param holdTimeMs integer The hold that starts it, in milliseconds.
function UiPrompt.SetHoldAutoFillWithDecayMode(prompt, autoFillTimeMs, holdTimeMs)
    Citizen.InvokeNative(0xA3F2149AA24F3D8E, prompt, autoFillTimeMs, holdTimeMs) -- _UI_PROMPT_SET_HOLD_AUTO_FILL_WITH_DECAY_MODE
end

--- Checks whether a prompt is an auto fill hold.
---
--- Native: `_UI_PROMPT_HAS_HOLD_AUTO_FILL_MODE` (0x8010BEBD0D5ED5BC). The
--- scripts check it before reading a hold; true for both auto fill modes
--- (verified).
---@param prompt integer The prompt's handle.
---@return boolean hasMode
function UiPrompt.HasHoldAutoFillMode(prompt)
    return Util.IsTrue(UiPromptHasHoldAutoFillMode(prompt))
end

--- Checks whether a prompt has a hold mode.
---
--- Native: `_UI_PROMPT_HAS_HOLD_MODE` (0xB60C9F9ED47ABB76). The scripts read a
--- mash with HasMashModeCompleted and anything else with the hold natives. True
--- for every hold mode and false for a press or a mash (verified).
---@param prompt integer The prompt's handle.
---@return boolean hasMode
function UiPrompt.HasHoldMode(prompt)
    return Util.IsTrue(UiPromptHasHoldMode(prompt))
end

--- Checks whether a hold is being held now.
---
--- Native: `_UI_PROMPT_IS_HOLD_MODE_RUNNING` (0xC7D70EAEF92EFF48). The scripts
--- use it for a hold that has begun. True from the first frame of the key down
--- and false after the release (verified).
---@param prompt integer The prompt's handle.
---@return boolean isRunning
function UiPrompt.IsHoldModeRunning(prompt)
    return Util.IsTrue(UiPromptIsHoldModeRunning(prompt))
end

--- Checks whether a hold completed.
---
--- Native: `_UI_PROMPT_HAS_HOLD_MODE_COMPLETED` (0xE0F65F0640EF0617). A plain
--- hold reads true only while the key stays down and an auto fill hold stays true
--- until the prompt is made again (verified).
---@param prompt integer The prompt's handle.
---@return boolean completed
function UiPrompt.HasHoldModeCompleted(prompt)
    return Util.IsTrue(UiPromptHasHoldModeCompleted(prompt))
end

--- Gets how far a hold has filled.
---
--- Native: `_UI_PROMPT_GET_PROGRESS` (0x81801291806DBC50). Reads 0 for the first
--- frame of a hold only (verified).
---@param prompt integer The prompt's handle.
---@return number progress From 0.0 to 1.0.
function UiPrompt.GetProgress(prompt)
    return UiPromptGetProgress(prompt)
end

-- ===================================================================
-- Mash
-- ===================================================================

--- Makes a prompt complete after a number of presses.
---
--- Native: `_UI_PROMPT_SET_MASH_MODE` (0xDF6423BF071C7F71). The manager's mode
--- 7; the shops pass 10. Each press adds 1/mashes with no drain, and the
--- completion stays set (verified).
---@param prompt integer The prompt's handle.
---@param mashes integer The presses it takes.
function UiPrompt.SetMashMode(prompt, mashes)
    UiPromptSetMashMode(prompt, mashes)
end

--- Makes a mash prompt that is pressed for as long as the player likes.
---
--- Native: `_UI_PROMPT_SET_MASH_INDEFINITELY_MODE` (0x7B66E89312727274). The
--- manager's mode 13. No progress and no completion after 12 presses (verified).
---@param prompt integer The prompt's handle.
function UiPrompt.SetMashIndefinitelyMode(prompt)
    UiPromptSetMashIndefinitelyMode(prompt)
end

--- Makes a mash prompt that fills by itself and is sped up by presses.
---
--- Native: `_UI_PROMPT_SET_MASH_AUTO_FILL_MODE` (0x6C39587D7CC66801). The
--- manager's mode 8; the shops pass 4000 and 10. It fills alone in about 4 s for
--- 4000 and completes (verified).
---@param prompt integer The prompt's handle.
---@param autoFillTimeMs integer The time it takes to fill, in milliseconds.
---@param mashes integer The presses it takes.
function UiPrompt.SetMashAutoFillMode(prompt, autoFillTimeMs, mashes)
    UiPromptSetMashAutoFillMode(prompt, autoFillTimeMs, mashes)
end

--- Makes a mash prompt that drains between presses.
---
--- Native: `_UI_PROMPT_SET_MASH_WITH_RESISTANCE_MODE` (0xCD1BDFF15EFA79F5). The
--- manager's mode 9; the bear trap passes 10, 4.0 and 0.0, and what the two
--- floats mean is (unverified). With 10, 4.0 and 0.0 it completed with fast taps
--- and drained about 0.4 per second when idle (verified).
---@param prompt integer The prompt's handle.
---@param mashes integer The presses it takes.
---@param p2 number The first float.
---@param p3 number The second float.
function UiPrompt.SetMashWithResistanceMode(prompt, mashes, p2, p3)
    UiPromptSetMashWithResistanceMode(prompt, mashes, p2 + 0.0, p3 + 0.0)
end

--- Makes a mash prompt that drains between presses and can run out.
---
--- Native: `_UI_PROMPT_SET_MASH_WITH_RESISTANCE_CAN_FAIL_MODE`
--- (0xDC0CB602DEADBA53). The manager's mode 10; the progress drains by the
--- decrease speed / 10 per second and it fails at 0 (verified).
---@param prompt integer The prompt's handle.
---@param mashes integer The presses it takes.
---@param decreaseSpeed number How fast the progress drains.
---@param startProgress number The progress it starts at, 0.0 to 1.0.
function UiPrompt.SetMashWithResistanceCanFailMode(prompt, mashes, decreaseSpeed, startProgress)
    UiPromptSetMashWithResistanceCanFailMode(prompt, mashes, decreaseSpeed + 0.0, startProgress + 0.0)
end

--- Makes a mash prompt whose rates the script tunes.
---
--- Native: `_UI_PROMPT_SET_MASH_MANUAL_MODE` (0x32DF729D8BD3C1C6). The
--- manager's mode 11 passes 1 / mashes first, then floats and 0; tune it
--- afterwards with the increase, decay and growth natives (verified: about 0.11
--- per press, and the progress drains and completes).
---@param prompt integer The prompt's handle.
---@param p1 number The first float, 1 / mashes in the scripts.
---@param p2 number The second float.
---@param p3 number The third float, 0 in the scripts.
---@param p4 number The fourth value.
function UiPrompt.SetMashManualMode(prompt, p1, p2, p3, p4)
    UiPromptSetMashManualMode(prompt, p1 + 0.0, p2 + 0.0, p3 + 0.0, p4)
end

--- Makes a manual mash prompt that can run out.
---
--- Native: `_UI_PROMPT_SET_MASH_MANUAL_CAN_FAIL_MODE` (0x179DCF71F705DA20). The
--- manager's mode 12; the bear trap passes 0.1, 0.15, 0 and 0.
---@param prompt integer The prompt's handle.
---@param p1 number The first float, 1 / mashes in the scripts.
---@param p2 number The second float.
---@param p3 number The third float, 0 in the scripts.
---@param p4 number The fourth value.
function UiPrompt.SetMashManualCanFailMode(prompt, p1, p2, p3, p4)
    UiPromptSetMashManualCanFailMode(prompt, p1 + 0.0, p2 + 0.0, p3 + 0.0, p4)
end

--- Sets how much a press adds to a manual mash prompt.
---
--- Native: `_UI_PROMPT_SET_MASH_MANUAL_MODE_INCREASE_PER_PRESS`
--- (0xA0D1D79C6036A855). The game's notes give 1 / 128 standard, 1 / 64 fast and
--- 1 / 128 punitive; the bear trap passes 0.08 and later 0.3. 0.08 gave about
--- 0.11 per press (verified).
---@param prompt integer The prompt's handle.
---@param rate number The progress a press adds.
function UiPrompt.SetMashManualModeIncreasePerPress(prompt, rate)
    UiPromptSetMashManualModeIncreasePerPress(prompt, rate + 0.0)
end

--- Sets how fast a manual mash prompt drains.
---
--- Native: `_UI_PROMPT_SET_MASH_MANUAL_MODE_DECAY_SPEED` (0x7D393C247FB9B431).
--- The game's notes give 0.035 standard, 0.015 fast and 0.14 punitive; the bear
--- trap passes 0.15 (verified: 0.16 per second).
---@param prompt integer The prompt's handle.
---@param speed number The decay speed.
function UiPrompt.SetMashManualModeDecaySpeed(prompt, speed)
    UiPromptSetMashManualModeDecaySpeed(prompt, speed + 0.0)
end

--- Sets how fast a manual mash prompt grows while pressed.
---
--- Native: `_UI_PROMPT_SET_MASH_MANUAL_MODE_PRESSED_GROWTH_SPEED`
--- (0x56DBB26F98582C29). The bear trap passes 1.0 (verified as accepted).
---@param prompt integer The prompt's handle.
---@param speed number The growth speed.
function UiPrompt.SetMashManualModePressedGrowthSpeed(prompt, speed)
    UiPromptSetMashManualModePressedGrowthSpeed(prompt, speed + 0.0)
end

--- Checks whether a prompt is a manual mash prompt.
---
--- Native: `_UI_PROMPT_HAS_MANUAL_MASH_MODE` (0xA6C6A4ADB3BAC409). The bear trap
--- checks it before tuning; true for the manual modes only (verified).
---@param prompt integer The prompt's handle.
---@return boolean hasMode
function UiPrompt.HasManualMashMode(prompt)
    return Util.IsTrue(UiPromptHasManualMashMode(prompt))
end

--- Checks whether a prompt has a mash mode.
---
--- Native: `_UI_PROMPT_HAS_MASH_MODE` (0xCD072523791DDC1B). The scripts read a
--- mash prompt with the mash natives and a hold prompt with the hold natives.
--- True for every mash mode (verified).
---@param prompt integer The prompt's handle.
---@return boolean hasMode
function UiPrompt.HasMashMode(prompt)
    return Util.IsTrue(UiPromptHasMashMode(prompt))
end

--- Checks whether a mash prompt was pressed this frame.
---
--- Native: `_UI_PROMPT_HAS_MASH_MODE_JUST_PRESSED` (0xB0E8599243B3F568). No
--- script calls it (unverified).
---@param prompt integer The prompt's handle.
---@return boolean justPressed
function UiPrompt.HasMashModeJustPressed(prompt)
    return Util.IsTrue(UiPromptHasMashModeJustPressed(prompt))
end

--- Checks whether a mash prompt completed.
---
--- Native: `_UI_PROMPT_HAS_MASH_MODE_COMPLETED` (0x845CE958416DC473). The
--- scripts' completion check reads it for a mash prompt; it stays true until
--- RestartModes (verified).
---@param prompt integer The prompt's handle.
---@return boolean completed
function UiPrompt.HasMashModeCompleted(prompt)
    return Util.IsTrue(UiPromptHasMashModeCompleted(prompt))
end

--- Checks whether a mash prompt failed.
---
--- Native: `_UI_PROMPT_HAS_MASH_MODE_FAILED` (0x25B18E530CF39D6F). Only the can
--- fail modes fail, at 0 progress (verified).
---@param prompt integer The prompt's handle.
---@return boolean failed
function UiPrompt.HasMashModeFailed(prompt)
    return Util.IsTrue(UiPromptHasMashModeFailed(prompt))
end

--- Gets how far a mash prompt has filled.
---
--- Native: `_UI_PROMPT_GET_MASH_MODE_PROGRESS` (0x8A9585293863B8A5). The scripts
--- read it for a mash prompt and GetProgress for a hold (verified).
---@param prompt integer The prompt's handle.
---@return number progress From 0.0 to 1.0.
function UiPrompt.GetMashModeProgress(prompt)
    return UiPromptGetMashModeProgress(prompt)
end

-- ===================================================================
-- Other modes
-- ===================================================================

--- Makes a prompt that is turned with a stick, for controllers.
---
--- Native: `_UI_PROMPT_SET_ROTATE_MODE` (0x7ABE7095FB3D2581). The manager's
--- mode 14, with attribute 10; the first float's meaning is unknown.
---@param prompt integer The prompt's handle.
---@param p1 number The unknown float.
---@param counterclockwise boolean Whether it turns counterclockwise.
function UiPrompt.SetRotateMode(prompt, p1, counterclockwise)
    UiPromptSetRotateMode(prompt, p1 + 0.0, counterclockwise)
end

--- Makes a prompt that is aimed at a target.
---
--- Native: `_UI_PROMPT_SET_TARGET_MODE` (0x5F6503D9CD2754EB). The manager's mode
--- 15 passes 0.5, 0.1 and 0; the script drives it with SetTargetModeProgress.
---@param prompt integer The prompt's handle.
---@param p1 number The first float.
---@param p2 number The second float.
---@param p3 any The third value.
function UiPrompt.SetTargetMode(prompt, p1, p2, p3)
    UiPromptSetTargetMode(prompt, p1 + 0.0, p2 + 0.0, p3)
end

--- Sets the target of a target mode prompt.
---
--- Native: `_UI_PROMPT_SET_TARGET_MODE_TARGET` (0x5E019C45DD3B6A14). One script
--- call; the floats are unknown (unverified).
---@param prompt integer The prompt's handle.
---@param p1 number The first float.
---@param p2 number The second float.
function UiPrompt.SetTargetModeTarget(prompt, p1, p2)
    UiPromptSetTargetModeTarget(prompt, p1 + 0.0, p2 + 0.0)
end

--- Sets the progress of a target mode prompt.
---
--- Native: `_UI_PROMPT_SET_TARGET_MODE_PROGRESS` (0x00123054BEC8A30F). One
--- script call, with a value it works out itself.
---@param prompt integer The prompt's handle.
---@param progress number The progress, 0.0 to 1.0.
function UiPrompt.SetTargetModeProgress(prompt, progress)
    UiPromptSetTargetModeProgress(prompt, progress + 0.0)
end

--- Switches a prompt's beat mode on or off.
---
--- Native: `_UI_PROMPT_SET_BEAT_MODE` (0xF957A1654C6322FE). One script call; the
--- mode's behavior is unclear (unverified).
---@param prompt integer The prompt's handle.
---@param enabled boolean Whether it is on.
function UiPrompt.SetBeatMode(prompt, enabled)
    UiPromptSetBeatMode(prompt, enabled)
end

--- Checks whether a beat mode prompt was pressed inside its time window.
---
--- Native: `_UI_PROMPT_WAS_BEAT_MODE_PRESSED_IN_TIME_WINDOW`
--- (0x1FE4788AB1430C55). One script call.
---@param prompt integer The prompt's handle.
---@return boolean pressedInTime
function UiPrompt.WasBeatModePressedInTimeWindow(prompt)
    return Util.IsTrue(UiPromptWasBeatModePressedInTimeWindow(prompt))
end

--- Greys out a beat mode prompt.
---
--- Native: `_UI_PROMPT_SET_BEAT_MODE_GRAYED_OUT` (0xB487A4936FBF40AC). One
--- script call; the argument is unknown (unverified).
---@param prompt integer The prompt's handle.
---@param p1 any The unknown argument.
function UiPrompt.SetBeatModeGrayedOut(prompt, p1)
    UiPromptSetBeatModeGrayedOut(prompt, p1)
end

--- Sets the speed of a prompt's spinner.
---
--- Native: `_UI_PROMPT_SET_SPINNER_SPEED` (0xAC6586A7FDCD4B68). Eight script
--- calls; the argument's unit is unknown (unverified).
---@param prompt integer The prompt's handle.
---@param p1 any The unknown argument.
function UiPrompt.SetSpinnerSpeed(prompt, p1)
    UiPromptSetSpinnerSpeed(prompt, p1)
end

--- Sets the position of a prompt's spinner.
---
--- Native: `_UI_PROMPT_SET_SPINNER_POSITION` (0x832CB510DE546282). Four script
--- calls; the argument's unit is unknown (unverified).
---@param prompt integer The prompt's handle.
---@param p1 any The unknown argument.
function UiPrompt.SetSpinnerPosition(prompt, p1)
    UiPromptSetSpinnerPosition(prompt, p1)
end

-- ===================================================================
-- Input state
-- ===================================================================

--- Checks whether a prompt's control is down.
---
--- Native: `_UI_PROMPT_IS_PRESSED` (0x21E60E230086697F). The scripts use it for
--- prompts whose mode they do not read; it stays false for a hold prompt
--- (verified).
---@param prompt integer The prompt's handle.
---@return boolean isPressed
function UiPrompt.IsPressed(prompt)
    return Util.IsTrue(UiPromptIsPressed(prompt))
end

--- Checks whether a prompt's control went down this frame.
---
--- Native: `_UI_PROMPT_IS_JUST_PRESSED` (0x2787CC611D3FACC5). 332 script calls.
---@param prompt integer The prompt's handle.
---@return boolean justPressed
function UiPrompt.IsJustPressed(prompt)
    return Util.IsTrue(UiPromptIsJustPressed(prompt))
end

--- Checks whether a prompt's control went up this frame.
---
--- Native: `_UI_PROMPT_IS_JUST_RELEASED` (0x635CC82FA297A827). 16 script calls.
---@param prompt integer The prompt's handle.
---@return boolean justReleased
function UiPrompt.IsJustReleased(prompt)
    return Util.IsTrue(UiPromptIsJustReleased(prompt))
end

--- Checks whether a prompt's control is up.
---
--- Native: `_UI_PROMPT_IS_RELEASED` (0xAFC887BA7A7756D6). 19 script calls.
---@param prompt integer The prompt's handle.
---@return boolean isReleased
function UiPrompt.IsReleased(prompt)
    return Util.IsTrue(UiPromptIsReleased(prompt))
end

--- Checks whether a control is used by a prompt that is active now.
---
--- Native: `UI_PROMPT_IS_CONTROL_ACTION_ACTIVE` (0x1BE19185B8AFE299). The
--- scripts ask it before they use the control for something else.
---@param control string|integer The control's name or hash.
---@return boolean isActive
function UiPrompt.IsControlActionActive(control)
    return Util.IsTrue(UiPromptIsControlActionActive(Util.ToHash(control)))
end

-- ===================================================================
-- Context
-- ===================================================================

--- Shows a prompt only inside a volume, or near an entity.
---
--- Native: `_UI_PROMPT_CONTEXT_SET_VOLUME` (0x4D107406667423BE). The scripts also
--- pass an entity here, with the point 0, 0, 0 and a radius, to attach the
--- prompt to it; deleting the entity leaves the prompt alive (verified). A sphere
--- or a box volume works; CreateVolumeCylinder returns -1 in RedM (observed), and
--- a prompt given that shows everywhere.
---@param prompt integer The prompt's handle.
---@param volume integer A volume or an entity handle.
function UiPrompt.ContextSetVolume(prompt, volume)
    UiPromptContextSetVolume(prompt, volume)
end

--- Shows a prompt only near a world point.
---
--- Native: `_UI_PROMPT_CONTEXT_SET_POINT` (0xAE84C5EE2C384FB3). Set the radius
--- with ContextSetRadius (verified: shown inside the radius, hidden outside).
---@param prompt integer The prompt's handle.
---@param x number The point's x.
---@param y number The point's y.
---@param z number The point's z.
function UiPrompt.ContextSetPoint(prompt, x, y, z)
    UiPromptContextSetPoint(prompt, x + 0.0, y + 0.0, z + 0.0)
end

--- Sets how close the player must be to a prompt's point or entity.
---
--- Native: `_UI_PROMPT_CONTEXT_SET_RADIUS` (0x0C718001B77CA468). The scripts
--- resize it later too; entities get 1.6 in the bear trap script. A live change
--- applies at once (verified).
---@param prompt integer The prompt's handle.
---@param radius number The radius in meters.
function UiPrompt.ContextSetRadius(prompt, radius)
    UiPromptContextSetRadius(prompt, radius + 0.0)
end

-- ===================================================================
-- Groups
-- ===================================================================

--- Gets the group id of an entity's prompts.
---
--- Native: `_UI_PROMPT_GET_GROUP_ID_FOR_TARGET_ENTITY` (0xB796970BD125FCE8).
--- The shops join their prompts to the keeper's group with it (verified for a
--- prop's group).
---@param entity integer The entity.
---@return integer group The group id.
function UiPrompt.GetGroupIdForTargetEntity(entity)
    return UiPromptGetGroupIdForTargetEntity(entity)
end

--- Gets the group id of a scenario point's prompts.
---
--- Native: `_UI_PROMPT_GET_GROUP_ID_FOR_SCENARIO_POINT` (0xCB73D7521E7103F0).
--- One script call; the arguments are unknown (unverified).
---@param p0 any The unknown first argument.
---@param p1 integer The unknown second argument.
---@return integer group The group id.
function UiPrompt.GetGroupIdForScenarioPoint(p0, p1)
    return UiPromptGetGroupIdForScenarioPoint(p0, p1)
end

--- Puts a prompt in a group, on one of its tabs.
---
--- Native: `_UI_PROMPT_SET_GROUP` (0x2F11D3A254169EA4). A prompt is in one
--- group; setting another moves it (verified).
---@param prompt integer The prompt's handle.
---@param group string|integer The group's name or hash, or an entity's group id.
---@param tab integer? The tab, 0 by default.
function UiPrompt.SetGroup(prompt, group, tab)
    UiPromptSetGroup(prompt, Util.ToHash(group), tab or 0)
end

--- Takes a prompt out of its group.
---
--- Native: `_UI_PROMPT_REMOVE_GROUP` (0x4E52C800A28F7BE8). 20 script calls with
--- an unknown second argument, which is 0 here; the prompt then draws alone
--- (verified).
---@param prompt integer The prompt's handle.
---@param p1 any? The unknown argument, 0 by default.
function UiPrompt.RemoveGroup(prompt, p1)
    UiPromptRemoveGroup(prompt, p1 or 0)
end

--- Shows a group, with its title and tabs, for this frame.
---
--- Native: `_UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME` (0xC65A45D4453C2627). Called
--- by hash, as the title must be a varstring, every frame the group shows. A
--- lockTabs above 3 stops Q changing tabs (verified); a default tab applies when
--- the group first shows, and a group of the same name shown straight after keeps
--- its old page (verified). Stop calling it and the group and its prompts go the
--- next frame (verified).
---@param group string|integer The group's name or hash.
---@param title string The title, a varstring.
---@param tabCount integer? The number of tabs, 1 by default.
---@param defaultTab integer? The tab shown first, 0 by default.
---@param lockTabs integer? Unknown, 0 by default.
---@param prompt integer? A prompt handle, 0 by default; two scripts pass one.
function UiPrompt.SetActiveGroupThisFrame(group, title, tabCount, defaultTab, lockTabs, prompt)
    Citizen.InvokeNative(0xC65A45D4453C2627, Util.ToHash(group), title, tabCount or 1, defaultTab or 0, lockTabs or 0, prompt or 0) -- _UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME
end

--- Gets the tab a group shows.
---
--- Native: `_UI_PROMPT_GET_GROUP_ACTIVE_PAGE` (0xC1FCC36C3F7286C8). The camp's
--- scripts read it each frame to pick the group's title. Q cycles the tabs, and
--- it reads -1 on the first frame (verified).
---@param group string|integer The group's name or hash.
---@return integer tab The shown tab, from 0.
function UiPrompt.GetGroupActivePage(group)
    return UiPromptGetGroupActivePage(Util.ToHash(group))
end

--- Shows a group around an entity for this frame.
---
--- Native: `_UI_PROMPT_SET_AMBIENT_GROUP_THIS_FRAME` (0x315C81D760609108). The
--- shops pass the player, 1.0, 1, 1 and a group hash; the camp passes the camp's
--- entity, 3.0, 0, 1 and 2; call it every frame it should show (verified: the
--- group shows while the entity is within the radius).
---@param entity integer The entity the group is around.
---@param radius number How close the player must be, in meters.
---@param p2 integer Unknown, 1 in the shops and 0 in the camp.
---@param p3 integer Unknown, 1 in the scripts.
---@param group string|integer The group's name or hash.
---@param title string The title, a varstring.
---@param p6 integer Unknown, 0 in the shops and 2 in the camp.
function UiPrompt.SetAmbientGroupThisFrame(entity, radius, p2, p3, group, title, p6)
    Citizen.InvokeNative(0x315C81D760609108, entity, radius + 0.0, p2, p3, Util.ToHash(group), title, p6) -- _UI_PROMPT_SET_AMBIENT_GROUP_THIS_FRAME
end

--- Checks whether an ambient group was shown this frame.
---
--- Native: `_UI_PROMPT_DOES_AMBIENT_GROUP_EXIST` (0xEB550B927B34A1BB). The camp
--- uses it to show a second, further group only while the first is not shown. It
--- returned false while the group was on screen (verified).
---@param group string|integer The group's name or hash.
---@return boolean exists
function UiPrompt.DoesAmbientGroupExist(group)
    return Util.IsTrue(UiPromptDoesAmbientGroupExist(Util.ToHash(group)))
end

--- Links a prompt to a group.
---
--- Native: `_UI_PROMPT_ADD_GROUP_LINK` (0x684C96CC7C66E8EF). Three script calls
--- in the gunsmith and the saloon; what it links is unknown (unverified).
---@param p0 any The unknown first argument.
---@param prompt integer The prompt's handle.
---@param p2 any The unknown third argument.
function UiPrompt.AddGroupLink(p0, prompt, p2)
    UiPromptAddGroupLink(p0, prompt, p2)
end

--- Links a prompt back to its group.
---
--- Native: `_UI_PROMPT_ADD_GROUP_RETURN_LINK` (0x837972ED28159536). Three script
--- calls next to AddGroupLink (unverified).
---@param p0 any The unknown first argument.
---@param prompt integer The prompt's handle.
function UiPrompt.AddGroupReturnLink(p0, prompt)
    UiPromptAddGroupReturnLink(p0, prompt)
end

-- ===================================================================
-- Frame filters
-- ===================================================================

--- Shows prompts of a type this frame.
---
--- Native: `_UI_PROMPT_ENABLE_PROMPT_TYPE_THIS_FRAME` (0x06565032897BA861). The
--- scripts call it with 6 in nearly every loop; native-shop calls it with 0 each
--- frame so prompts of type 0 show over its menu. In a shop only type 0 shows;
--- types 1 to 15 were all hidden (verified).
---@param type integer The prompt type.
function UiPrompt.EnablePromptTypeThisFrame(type)
    UiPromptEnablePromptTypeThisFrame(type)
end

--- Hides prompts of a type this frame.
---
--- Native: `_UI_PROMPT_DISABLE_PROMPT_TYPE_THIS_FRAME` (0xFC094EF26DD153FA).
--- The scripts pass 0 to 12 and 15.
---@param type integer The prompt type.
function UiPrompt.DisablePromptTypeThisFrame(type)
    UiPromptDisablePromptTypeThisFrame(type)
end

--- Hides every prompt this frame.
---
--- Native: `_UI_PROMPT_DISABLE_PROMPTS_THIS_FRAME` (0xF1622CE88A1946FB). 159
--- script calls; native-shop calls it while its menu is busy. Every prompt is
--- hidden while it is called each frame (verified).
function UiPrompt.DisablePromptsThisFrame()
    UiPromptDisablePromptsThisFrame()
end

--- Clears the type filters set this frame.
---
--- Native: `_UI_PROMPT_FILTER_CLEAR` (0x6A2F820452017EA2). One script call.
function UiPrompt.FilterClear()
    UiPromptFilterClear()
end

--- Prefers a ped's prompts over others.
---
--- Native: `_UI_PROMPT_SET_PROMPT_PRIORITY_PREFERENCE` (0x530A428705BE5DEF). 25
--- script calls; the effect is (unverified).
---@param ped integer The ped.
function UiPrompt.SetPromptPriorityPreference(ped)
    UiPromptSetPromptPriorityPreference(ped)
end

--- Clears the preference set with SetPromptPriorityPreference.
---
--- Native: `_UI_PROMPT_CLEAR_PROMPT_PRIORITY_PREFERENCE` (0x51259AE5C72D4A1B).
--- Three script calls.
function UiPrompt.ClearPromptPriorityPreference()
    UiPromptClearPromptPriorityPreference()
end

--- Registers a horizontal prompt layout and gives its id.
---
--- Native: `_UI_PROMPT_SET_REGISTER_HORIZONTAL_ORIENTATION` (0xD9459157EB22C895).
--- 25 script calls; clear it with ClearHorizontalOrientation.
---@return integer id The layout's id.
function UiPrompt.SetRegisterHorizontalOrientation()
    return UiPromptSetRegisterHorizontalOrientation()
end

--- Clears a horizontal prompt layout.
---
--- Native: `_UI_PROMPT_CLEAR_HORIZONTAL_ORIENTATION` (0x6095358C4142932A). Takes
--- the id SetRegisterHorizontalOrientation gave.
---@param id integer The layout's id.
function UiPrompt.ClearHorizontalOrientation(id)
    UiPromptClearHorizontalOrientation(id)
end

-- ===================================================================
-- Interaction lockon
-- ===================================================================

--- Draws the game's "Interact" lockon prompt on an entity.
---
--- Native: `REGISTER_INTERACTION_LOCKON_PROMPT` (MISC). The bear trap script
--- passes the entity, "INTERACT_LOCKON", a radius and then 0, 0, 0, 0, 0, false
--- and -1, which are the defaults of the unknown arguments. It returned true for
--- a prop and a ped; on a prop the game shows only its Emotes and Actions, and a
--- frozen ped is never targeted. A walking ped that is focused shows the game's
--- "Stranger" menu, and the prompts of the ped's entity group join that menu
--- under the game's title instead of their own (verified).
---@param entity integer The entity.
---@param label string The text label, such as "INTERACT_LOCKON".
---@param radius number How close the player must be, in meters.
---@param p3 number? Unknown, 0.0 by default.
---@param p4 integer? Unknown, 0 by default.
---@param p5 number? Unknown, 0.0 by default.
---@param p6 number? Unknown, 0.0 by default.
---@param p7 integer? Unknown, 0 by default.
---@param p8 boolean? Unknown, false by default.
---@param p9 integer? Unknown, -1 by default.
---@return boolean registered Whether the game drew it.
function UiPrompt.RegisterInteractionLockonPrompt(entity, label, radius, p3, p4, p5, p6, p7, p8, p9)
    return Util.IsTrue(RegisterInteractionLockonPrompt(entity, label, radius + 0.0, (p3 or 0.0) + 0.0, p4 or 0, (p5 or 0.0) + 0.0, (p6 or 0.0) + 0.0, p7 or 0, p8 == true, p9 or -1))
end

--- Removes the lockon prompt of an entity.
---
--- Native: `UNREGISTER_INTERACTION_LOCKON_PROMPT` (MISC). The scripts remove it
--- when the entity dies or the interaction ends (verified: the text goes, the
--- group stays).
---@param entity integer The entity.
function UiPrompt.UnregisterInteractionLockonPrompt(entity)
    UnregisterInteractionLockonPrompt(entity)
end
