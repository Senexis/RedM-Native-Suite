-- The UIAPPS natives: launching, closing and asking about UI apps. A UI app is a
-- top-level game screen (SHOP_MENU, PLAYER_MENU, ABILITIES, ...), addressed by the
-- hash of its name. Launching one can start at an entry point of its flow, and a
-- transition moves it to another page. A launch gives an eUiLaunchResult: 0 for
-- success, 1 when blocked (another app is closing or in the way), 2 when it
-- failed. The natives that exist by name and by hash are wrapped by name, so
-- those functions take the app's name; the rest take a name or a hash.
--
-- Not wrapped:
--   IS_UIAPP_RUNNING_BY_HASH: IsRunning uses IS_UIAPP_RUNNING, its by-name twin
--   _CLOSE_UIAPP_BY_HASH: Close uses _CLOSE_UIAPP, its by-name twin
--   _CLOSE_UIAPP_BY_HASH_IMMEDIATE: CloseImmediate uses _CLOSE_UIAPP_IMMEDIATE
--   LAUNCH_UIAPP_BY_HASH_WITH_ENTRY: Launch uses LAUNCH_UIAPP_WITH_ENTRY

local Util <const> = NativeLib.Util

--- Gets the name the by-name natives expect. They compare it case-sensitively
--- and the game's app names are lower case, so "CRAFTING" would never match.
---@param app string The app's name, in any case.
---@return string name The name in lower case.
local function toName(app)
    return app:lower()
end

---@class NativeLibNativesUiApps
local UiApps = {}
NativeLib.Natives.UiApps = UiApps

-- ===================================================================
-- Launching
-- ===================================================================

--- Launches an app, at an entry point of its flow when one is given.
---
--- Native: `LAUNCH_UIAPP_WITH_ENTRY` (0x7B2027BAC5C8EC89) with an entry,
--- `LAUNCH_UIAPP_BY_HASH` (0xC8FC7F4E4CF4F581) without. Gives the eUiLaunchResult:
--- 0 launched, 1 blocked (an app still closing is in the way, see CanLaunch), 2
--- failed. Scripts treat 0 as launched and retry otherwise. The game keeps an
--- app running for about 630 to 650 ms after it closes, so a launch right after
--- a close is blocked.
---@param app string|integer The app's name, in any case; a hash only works
--- without an entry.
---@param entry string? The entry point's name; the app's default entry when nil.
---@return integer result The eUiLaunchResult.
function UiApps.Launch(app, entry)
    if entry == nil then return LaunchUiappByHash(Util.ToHash(app)) end
    return LaunchUiappWithEntry(toName(app), entry)
end

--- Checks whether the game lets an app launch now, at an entry point when one is
--- given.
---
--- Native: `CAN_LAUNCH_UIAPP_BY_HASH_WITH_ENTRY` (0x16F47D434B6086BF) with an
--- entry, `CAN_LAUNCH_UIAPP_BY_HASH` (0xE555EC27D65EDE80) without. False while an
--- app that is still closing, or one the game won't run beside it, would block
--- the launch. Scripts pair the plain check with an entry launch; whether the
--- entry changes the answer for pause_menu: true without an entry and false with
--- any entry; most apps ignore an unknown entry. True before a launch, false
--- while the app runs or closes.
---@param app string|integer The app's name or hash.
---@param entry string|integer? The entry point's name or hash.
---@return boolean canLaunch Whether a launch would not be blocked now.
function UiApps.CanLaunch(app, entry)
    if entry == nil then return Util.IsTrue(CanLaunchUiappByHash(Util.ToHash(app))) end
    return Util.IsTrue(CanLaunchUiappByHashWithEntry(Util.ToHash(app), Util.ToHash(entry)))
end

-- ===================================================================
-- Closing
-- ===================================================================

--- Asks an app to close, with its exit animation.
---
--- Native: `_CLOSE_UIAPP` (0x818C6CA9B659E8EC).
--- The screen fades to black for a few seconds while it closes. IsRunning and
--- IsActive are false on the frame it closes; IsTransitioning stays true for about
--- 394 ms more.
---@param app string The app's name, in any case.
function UiApps.Close(app)
    CloseUiapp(toName(app))
end

--- Closes an app at once, with no exit animation.
---
--- Native: `_CLOSE_UIAPP_IMMEDIATE` (0x3015635426D1B17C).
--- The game's scripts use it before cutscenes and when a session ends.
---@param app string The app's name, in any case.
function UiApps.CloseImmediate(app)
    CloseUiappImmediate(toName(app))
end

--- Asks every running app to close, with exit animations. This includes apps
--- other resources launched and the pause menu.
---
--- Native: `_CLOSE_ALL_UIAPPS` (0xAD7B70F7230C5A12).
--- The game's scripts call it when a session ends or a mission starts, after an
--- IsAnyRunning check. It closes the pause menu too, within 300 ms.
function UiApps.CloseAll()
    CloseAllUiapps()
end

--- Closes every running app at once, with no exit animations. This includes apps
--- other resources launched and the pause menu.
---
--- Native: `_CLOSE_ALL_UIAPPS_IMMEDIATE` (0x12769EEB8DBD7A7B).
--- The game's scripts call it when a cutscene or the intro starts. It closes the
--- pause menu within 100 ms.
function UiApps.CloseAllImmediate()
    CloseAllUiappsImmediate()
end

-- ===================================================================
-- State
-- ===================================================================

--- Checks whether an app is running.
---
--- Native: `IS_UIAPP_RUNNING` (0xDE4A9B35D028979F).
--- True while the app is loaded, even without the input (the pause menu over it).
--- The game compares the name case-sensitively and its app names are lower case,
--- so this lower-cases the name (the by-hash natives need no such care). It gives
--- false as soon as Close is called, even while the app animates out.
---@param app string The app's name, in any case.
---@return boolean running Whether the app is running.
function UiApps.IsRunning(app)
    return Util.IsTrue(IsUiappRunning(toName(app)))
end

--- Checks whether any app is running.
---
--- Native: `IS_ANY_UIAPP_RUNNING` (0xDB30BEC7A7A5CBD3).
--- The game's scripts use it as the check that the UI is up. It is false in free
--- roam with nothing open; which apps count beyond the ones launched by name is
--- **(unverified)**.
---@return boolean running Whether any app is running.
function UiApps.IsAnyRunning()
    return Util.IsTrue(IsAnyUiappRunning())
end

--- Checks whether an app is active.
---
--- Native: `IS_UIAPP_ACTIVE_BY_HASH` (0x25B7A0206BDFAC76).
--- True while the app is running, and while another app or the pause menu holds it
--- (stopped but not closed). The game's scripts check IsRunning or IsActive before
--- closing an app. The name is hashed, so any case works. It reads false on the
--- same frame as IsRunning when the app really closes; the exact meaning of active,
--- input or focus, is **(unverified)**.
---@param app string|integer The app's name or hash.
---@return boolean active Whether the app is active.
function UiApps.IsActive(app)
    return Util.IsTrue(IsUiappActiveByHash(Util.ToHash(app)))
end

--- Checks whether any app is active.
---
--- Native: `IS_ANY_UIAPP_ACTIVE` (0xAC959AB99AAF3D9F).
--- The intro scripts check it before closing every app. It is true in free roam
--- with no app open (IsAnyRunning false), because hud_quick_select is active
--- then, and it stays true while another app is open: use IsAnyRunning to ask
--- whether a menu is open.
---@return boolean active Whether any app is active.
function UiApps.IsAnyActive()
    return Util.IsTrue(IsAnyUiappActive())
end

--- Checks whether an app is moving between states.
---
--- Native: `IS_UIAPP_TRANSITIONING_BY_HASH` (0x42095B886D30DE66).
--- A transition requested meanwhile is refused. The shops check it together with
--- IsActive to hold their prompts.
---@param app string|integer The app's name or hash.
---@return boolean transitioning Whether the app is in a transition.
function UiApps.IsTransitioning(app)
    return Util.IsTrue(IsUiappTransitioningByHash(Util.ToHash(app)))
end

--- Gets the hash of the page an app is on.
---
--- Native: `_GET_UIAPP_CURRENT_ACTIVITY_BY_HASH` (0x96FD694FE5BE55DC).
--- The hash is the one the app's NEW_ACTIVITY events carry, such as
--- ABILITIES_MENU_LOADOUT. The game's scripts only call it for ABILITIES; it also
--- gave the page of naturalist, player_menu and pause_menu. A running or closed
--- app gives its current or last page, and 0 only for a name the game does not
--- know.
---@param app string|integer The app's name or hash.
---@return integer activity The page's hash, unsigned; compare it with
--- Util.ToUnsigned(Util.ToHash(name)).
function UiApps.GetCurrentActivity(app)
    return Util.ToUnsigned(GetUiappCurrentActivityByHash(Util.ToHash(app)))
end

-- ===================================================================
-- Transitions
-- ===================================================================

--- Asks an app to take a transition, as the game's scripts turn a shop's pages.
---
--- Native: `REQUEST_UIAPP_TRANSITION_BY_HASH` (0x7689CD255655BFD7).
--- The transition is a link name of the app's flow, such as NEXT_SCENE,
--- PREV_SCENE or HIDE_INFO. False when the app refuses it, as while it is in a
--- transition or not ready; it was true for a transition the app has. Whether
--- retrying a refused request works is **(unverified)**.
---@param app string|integer The app's name or hash.
---@param transition string|integer The transition's name or hash.
---@return boolean requested Whether the app took the request.
function UiApps.RequestTransition(app, transition)
    return Util.IsTrue(RequestUiappTransitionByHash(Util.ToHash(app), Util.ToHash(transition)))
end
