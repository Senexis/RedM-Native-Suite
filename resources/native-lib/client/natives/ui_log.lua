-- The UILOG natives: the script side of the pause menu's Log tab (missions,
-- checklists and collections, notifications and the "Total Take" card of a
-- finished mission). The UI reads a databinding root called Log, and these
-- natives fill it. Nothing in this suite has used them in game yet, so every
-- fact below comes from the game's decompiled scripts and UI files, and the ones
-- that are only inferred say (unverified). Every wrapper was called in game and
-- works unless a note below says otherwise.
--
-- Every entry is keyed by an entry type and an entry id. The id is a joaat hash,
-- usually of the mission's or collection's name; pass the name and it is hashed.
-- The entry type is an integer. No enum exists, so these meanings are inferred
-- from what the scripts register (unverified):
--   1  story missions and strangers, with the icon and map position of the blip
--   2  never added by a script, only checked and removed along with a type 1
--      entry; its meaning is unknown
--   3  checklists and collections (Treasure Hunter, cigarette cards, fishing
--      challenges): pinned, with a brief picture, a subheader and objectives
--   4  home robbery rumors (story)
--   7  online camp task lists (Stew Pot recipe, moonshine still recipe)
--   8  story "Camp Item Request" entries
--   10 online mission entries with a rating
-- Types 5, 6 and 9 never appear. Type 3 is the best understood.
--
-- Textures are always given as the texture name, then its dictionary.
--
-- Strings are plain label keys, plain Lua strings or varstrings, depending on the
-- native. UpdateEntrySubheader, AddOrUpdateObjective and SetCachedObjective take
-- a plain string and show a varstring's pointer digits instead of its text;
-- PostNotification's struct takes varstrings.
--
-- Unclear in game: MarkMissionCompleted, AddTotalTakeEntry and
-- SetTotalTakeSummary (see their notes for the reason).
--
-- The SP and the MP player menu read the same Log data. Open the SP menu on the
-- Log with UiApps.Launch("player_menu", "sp"), the MP menu with
-- UiApps.Launch("player_menu", "mp") (Log is the fifth row of its list).
--
-- Not wrapped:
--   _UILOG_ADD_ITEM_TO_TASK_LIST (0x49C63FDF69744A27): the string twin of
--     _UILOG_ADD_ENTRY_HASH, with two call sites and unconfirmed string roles
--   _UILOG_MARK_ALL_ENTRIES_AVAILABILITY (0x3920574CF0A2B7B6): changes every
--     entry, the game's own included
--   _0xA49D6D503E3EA847 (probably SetEntryOverallScore): one online call site,
--     roles partly guessed
--   _UILOG_CLEAR_ALL_ENTRIES (0xB95B4EA6B1EDF035): wipes the game's own entries
--   _0xA20398536B7F1134 (probably AddEntryRatingRow): one online call site
--   _0x2A4765812202E671: returns a string for a player menu footer, role unknown
--   _0xDA0A30153FCC0FFD (probably ShutdownLog): game shutdown only
--   _UILOG_PRINT_CACHED_OBJECTIVE (0xE9990552DEC71600): prints the cached
--     objective on the HUD objective line (seen in game); the has-displayed flag
--     stays false
--   _0xA20398536B7F1134 (AddEntryRatingRow) and _0xA49D6D503E3EA847
--     (SetEntryOverallScore) fill the rating tab, see SetDisplayCompletionRating

local Util <const> = NativeLib.Util

---@class NativeLibNativesUiLog
local UiLog = {}
NativeLib.Natives.UiLog = UiLog

-- ===================================================================
-- Entries
-- ===================================================================

--- Checks whether the Log has an entry with this type and id.
---
--- Native: `_UILOG_IS_ENTRY_REGISTERED` (0xB8188CCF52202475).
--- The scripts guard every add and every remove with it. The type and the id
--- both make the key: an entry added as type 3 is not registered as type 1, and
--- it is registered again as a hash number.
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
---@return boolean isRegistered Whether the entry is in the Log.
function UiLog.IsEntryRegistered(entryType, entryId)
    return Util.IsTrue(UilogIsEntryRegistered(entryType, Util.ToHash(entryId)))
end

--- Creates a Log entry with a title, a description and a position.
---
--- Native: `_UILOG_ADD_ENTRY_HASH` (0x69D5479982355D8F).
--- The title and description are hashes of text keys that must exist in a loaded
--- text block. The position is the entry's map location: a mission blip's
--- coordinates for type 1, a zero vector for camp entries (no UI path shows
--- it). Add the icon, brief picture, objectives and the rest after it.
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
---@param x number The entry's world position, x.
---@param y number The entry's world position, y.
---@param z number The entry's world position, z.
---@param title string|integer The title's text key (hashed) or its hash.
---@param description string|integer The description's text key (hashed) or its
--- hash.
---@param flags integer? Unknown flags, 0 in most script calls (unverified).
--- Defaults to 0.
function UiLog.AddEntryHash(entryType, entryId, x, y, z, title, description, flags)
    UilogAddEntryHash(entryType, Util.ToHash(entryId), x + 0.0, y + 0.0, z + 0.0, Util.ToHash(title), Util.ToHash(description), flags or 0)
end

--- Removes a Log entry.
---
--- Native: `_UILOG_REMOVE_ENTRY` (0xD594A19BE09A75C6).
--- The scripts remove an entry before adding it again, and when a mission ends.
--- The game does not clean up the entries of a stopped resource, so the caller
--- has to remove its own. In the MP player menu the entry stays listed until
--- the menu is reopened; in the SP menu it is gone at once.
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
function UiLog.RemoveEntry(entryType, entryId)
    UilogRemoveEntry(entryType, Util.ToHash(entryId))
end

--- Sets the small icon shown in the Log's list for an entry.
---
--- Native: `_UILOG_SET_ENTRY_ICON_TEXTURE` (0x6965469934958D8F).
--- The game's dictionaries are `toast_log_blips` (textures named like
--- `BLIP_RC_TREASURE_HUNTER`) and `HUD_TOASTS` (medals such as
--- `TOAST_MEDAL_BRONZE`). Both dictionaries drew in game.
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
---@param texture string|integer The icon's texture name, hashed, or its hash.
---@param dictionary string|integer The icon's texture dictionary, hashed, or its
--- hash.
function UiLog.SetEntryIconTexture(entryType, entryId, texture, dictionary)
    UilogSetEntryIconTexture(entryType, Util.ToHash(entryId), Util.ToHash(texture), Util.ToHash(dictionary))
end

--- Sets the big picture shown when an entry's details are opened.
---
--- Native: `_UILOG_SET_ENTRY_BRIEF_TEXTURE` (0x69684D9936958D8F).
--- The game's pictures are in `SP_MISSIONS_*` dictionaries (such as
--- `MISSION_RETH` in `SP_MISSIONS_19`). The picture changes live when set again
--- on a shown entry.
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
---@param texture string|integer The picture's texture name, hashed, or its hash.
---@param dictionary string|integer The picture's texture dictionary, hashed, or
--- its hash.
function UiLog.SetEntryBriefTexture(entryType, entryId, texture, dictionary)
    UilogSetEntryBriefTexture(entryType, Util.ToHash(entryId), Util.ToHash(texture), Util.ToHash(dictionary))
end

--- Sets the second line of an entry, such as "3 of 12 Found".
---
--- Native: `_UILOG_UPDATE_ENTRY_SUBHEADER` (0x80D6524190258C3E).
--- The scripts only call it for type 3 entries. It takes a plain string and
--- updates live; a varstring shows its pointer digits.
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
---@param text string The line's text, a plain string.
function UiLog.UpdateEntrySubheader(entryType, entryId, text)
    UilogUpdateEntrySubheader(entryType, Util.ToHash(entryId), text)
end

--- Sets the progress line of a camp task list entry, such as "2 of 4
--- ingredients collected".
---
--- Native: `_0x763637F9B838B0A7` (0x763637F9B838B0A7).
--- The scripts only call it for type 7 entries. It shows as the entry's line and
--- type 7 shows no title; whether it writes the same field as UpdateEntrySubheader
--- is unknown (unverified).
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
---@param text string The line's text.
function UiLog.UpdateEntryProgressText(entryType, entryId, text)
    Citizen.InvokeNative(0x763637F9B838B0A7, entryType, Util.ToHash(entryId), text) -- _0x763637F9B838B0A7
end

--- Pins or unpins an entry in the pause menu's pinned items.
---
--- Native: `_UILOG_SET_ENTRY_PINNED` (0x72A5CD214B342568).
--- The scripts only pin type 3 entries, right after adding them. A pinned entry
--- moves to the top of the Log's Tasks list in the MP player menu, the newest pin
--- first; unpinning does not move it back. The MP root's Pinned page is not fed
--- by it.
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
---@param isPinned boolean Whether the entry is pinned.
function UiLog.SetEntryPinned(entryType, entryId, isPinned)
    UilogSetEntryPinned(entryType, Util.ToHash(entryId), isPinned == true)
end

-- ===================================================================
-- State & Rating
-- ===================================================================

--- Marks an entry as completed.
---
--- Native: `_UILOG_MARK_MISSION_COMPLETED` (0xDE31D66D1E54C471).
--- Takes no entry type: the scripts use it with type 1 and type 3 ids. It
--- changed nothing visible in game (unclear). Its effect is a Delete prompt on a
--- completed story mission row (`mission_entry_ymt.xml`); it never showed for an
--- entry added by AddEntryHash, even a type 2 one with a story mission's id,
--- probably because the mission flow registers story missions in code.
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
function UiLog.MarkMissionCompleted(entryId)
    UilogMarkMissionCompleted(Util.ToHash(entryId))
end

--- Sets one entry's availability.
---
--- Native: `_UILOG_MARK_ENTRY_AVAILABILITY` (0x13E8D7DD08543482). The states are 0
--- available, 1 locked and 2 dormant. Dormant greys the entry and shows "This is
--- currently unavailable."; setting 0 restores it. Locked removes a type 1 entry
--- from the list, and setting 0 afterwards did not bring it back. The scripts make
--- every entry dormant while a mission runs. The reason text is "" in every script
--- call.
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
---@param state integer The availability: 0 available, 1 locked, 2 dormant.
---@param reason string? The reason text, always "" in the scripts. Defaults to "".
function UiLog.MarkEntryAvailability(entryType, entryId, state, reason)
    UilogMarkEntryAvailability(entryType, Util.ToHash(entryId), state, reason or "")
end

--- Turns on the completion rating display of an entry.
---
--- Native: `_UILOG_SET_DISPLAY_COMPLETION_RATING` (0xA31013798FADCADC).
--- The scripts set the medal icon (`TOAST_MEDAL_*` through SetEntryIconTexture)
--- and mark the entry completed first. They use it for types 3 and 10, and only
--- ever pass true. In game the rating tab ("Mission Rating", with goal rows and a
--- medal block) shows for a type 10 entry in the MP player menu, but it is filled
--- by the two unwrapped rating natives, and the same entry without this call
--- looked the same: the flag changed nothing visible. A type 3 entry has no rating
--- tab.
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
---@param isShown boolean Whether the rating is displayed.
function UiLog.SetDisplayCompletionRating(entryType, entryId, isShown)
    UilogSetDisplayCompletionRating(entryType, Util.ToHash(entryId), isShown == true)
end

-- ===================================================================
-- Objectives
-- ===================================================================

--- Adds an objective line to an entry, or updates the line with the same id.
---
--- Native: `_UILOG_ADD_OR_UPDATE_OBJECTIVE` (0xB43163388484CC87).
--- The objective id is the hash of the line's text key, an item hash for camp
--- recipes, or 0 for a recipe's header line. For missions (type 1) the scripts
--- pass completed when progress is at least 0.9 and both flags false; for
--- checklists (type 3) isChecklistLine is true. In game a false isChecklistLine
--- keeps the line out of the Checklist, and the latest such line shows as the
--- details footer; isCounted changed nothing visible. A new line appears after the
--- entry is reopened, an existing one updates live. The text is a plain string; a
--- varstring shows its pointer digits.
---@param entryType integer The entry type (see the file header).
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
---@param objectiveId string|integer The line's id: a name, hashed, or a hash.
---@param text string The line's text, a plain string or a label key.
---@param isCompleted boolean Whether the line is ticked.
---@param isChecklistLine boolean Whether the line is a Checklist item.
---@param isCounted boolean Whether the line is a progress line (no visible
--- effect).
function UiLog.AddOrUpdateObjective(entryType, entryId, objectiveId, text, isCompleted, isChecklistLine, isCounted)
    UilogAddOrUpdateObjective(entryType, Util.ToHash(entryId), Util.ToHash(objectiveId), text, isCompleted == true, isChecklistLine == true, isCounted == true)
end

-- ===================================================================
-- Cached Objective
-- ===================================================================

--- Stores the current objective text.
---
--- Native: `_UILOG_SET_CACHED_OBJECTIVE` (0xFA233F8FE190514C).
--- Mission scripts call it each time they post the objective line to the feed,
--- with the final, formatted text. A plain string is stored as is; a varstring
--- is stored as its pointer's digits. GetCachedObjective returns the text, and
--- the unwrapped _UILOG_PRINT_CACHED_OBJECTIVE shows it on the HUD objective
--- line; the player menus' footer under the Tasks list is the focused entry's
--- latest non-checklist objective, not this text.
---@param text string The objective's final text, a plain string.
function UiLog.SetCachedObjective(text)
    UilogSetCachedObjective(text)
end

--- Clears the stored objective text.
---
--- Native: `_UILOG_CLEAR_CACHED_OBJECTIVE` (0xDFF0D417277B41F8).
--- The scripts call it when a mission cleans up. It leaves the has-displayed flag
--- as it is.
function UiLog.ClearCachedObjective()
    UilogClearCachedObjective()
end

--- Gets the stored objective text.
---
--- Native: `_UILOG_GET_CACHED_OBJECTIVE` (0x15A4461BEB788096).
--- The scripts copy it into their own buffers before it is overwritten. It is
--- empty when nothing is stored.
---@return string text The stored objective text.
function UiLog.GetCachedObjective()
    return UilogGetCachedObjective()
end

--- Checks whether the stored objective has been shown on the feed.
---
--- Native: `_UILOG_HAS_DISPLAYED_CACHED_OBJECTIVE` (0xCC48FFBB45B54F71).
--- The scripts use it to decide whether to post the objective again after a
--- restore or skip.
---@return boolean hasDisplayed Whether the stored objective was displayed.
function UiLog.HasDisplayedCachedObjective()
    return Util.IsTrue(UilogHasDisplayedCachedObjective())
end

--- Marks the stored objective as shown on the feed.
---
--- Native: `_UILOG_SET_HAS_DISPLAYED_CACHED_OBJECTIVE` (0xA3108D6981A5CADC).
--- The scripts call it each time they put the objective on the feed.
function UiLog.SetHasDisplayedCachedObjective()
    UilogSetHasDisplayedCachedObjective()
end

--- Resets the flag that says the stored objective was shown.
---
--- Native: `_UILOG_CLEAR_HAS_DISPLAYED_CACHED_OBJECTIVE` (0xA3108D6981A5CADB).
--- The scripts call it after they post an objective in a path where the check
--- should run again.
function UiLog.ClearHasDisplayedCachedObjective()
    UilogClearHasDisplayedCachedObjective()
end

-- ===================================================================
-- Details & Notifications
-- ===================================================================

--- Sets the entry the Log opens when the player takes up the "Log Updated"
--- toast's hold prompt.
---
--- Native: `_UILOG_SET_PENDING_DETAILS_ID` (0x136A027CF37B0A4F).
--- The scripts call it just before posting that toast. The toast's app is
--- PLAYER_MENU and its entry must be SP_MISSIONS: holding the interact key then
--- opens the player menu on the entry's Mission Brief, while the entry `sp` only
--- opens the Tasks list.
---@param kind integer The kind of id, always 1 in the scripts.
---@param entryId string|integer The entry's id: a name, hashed, or a hash.
function UiLog.SetPendingDetailsId(kind, entryId)
    UilogSetPendingDetailsId(kind, Util.ToHash(entryId))
end

--- Adds a notification to the Log's Notifications list.
---
--- Native: `_UILOG_POST_NOTIFICATION` (0x49E58FE6EF40B987).
--- The scripts post it next to the feed toast, for the core level-ups. It shows
--- newest first under Log > Notifications of the SP and the MP player menu, one
--- shared list that the engine manages: the player deletes a row (F) or all rows
--- (hold Space), and no native removes one. Posting two or more in the same tick
--- as a player_menu Launch drops them all (one survives); Wait(0) before the
--- Launch. The struct is 6 slots (48 bytes), 8 bytes per script field:
---   +0  string pointer, the title (a varstring)
---   +8  string pointer, the body
---   +16 hash of the icon's texture dictionary
---   +24 hash of the icon's texture name
---   +32 integer, the notification kind: 1 rows show a Select hint, 4 rows are
---       not selectable
---   +40 integer, the link a kind 1 row's Select opens: 1 the Statistics
---       Progression page (health), 2 the same screen for stamina, -1 the
---       character select screen (do not use it); the id 3 (deadeye) and hash
---       values were not run
--- The title and body slots hold varstring pointers; the entry showed in the
--- Notifications tab with its icon. The listed return value is never used by the
--- scripts.
---@param data DataView The 48-byte notification struct.
function UiLog.PostNotification(data)
    Citizen.InvokeNative(0x49E58FE6EF40B987, data:Buffer()) -- _UILOG_POST_NOTIFICATION
end

-- ===================================================================
-- Total Take
-- ===================================================================

--- Adds a row to the mission-complete "Total Take" list in the Log.
---
--- Native: `_UILOG_ADD_TOTAL_TAKE_ENTRY` (0x60C59968E8E87E6B).
--- A row is one member's cut or the gang savings cut. The style hash is
--- `KTOTALTAKEENTRYNORMAL` or `KTOTALTAKEENTRYGANGSAVINGS` and picks the row's
--- color. The body is a varstring with a dollar amount fill. No native clears
--- the list, so how it resets between missions is unknown. Nothing showed in any
--- Log tab (unclear): no extracted screen uses the row template, so the consumer
--- is probably the mission-passed screen, which needs a real mission pass.
---@param texture string|integer The row's texture name, hashed, or its hash.
---@param dictionary string|integer The row's texture dictionary, hashed, or its
--- hash.
---@param header string The row's header, as a varstring.
---@param body string The row's body with the amount, as a varstring.
---@param style string|integer The row's style: a name, hashed, or a hash.
function UiLog.AddTotalTakeEntry(texture, dictionary, header, body, style)
    UilogAddTotalTakeEntry(Util.ToHash(texture), Util.ToHash(dictionary), header, body, Util.ToHash(style))
end

--- Sets the two summary lines under the Total Take rows.
---
--- Native: `_UILOG_SET_TOTAL_TAKE_SUMMARY` (0xD106B211EF1B8F04).
--- The scripts call it after the rows, with varstrings such as "Total Take ~1$~"
--- and "Total Gang Savings ~1$~". Nothing showed in any Log tab (unclear), as for
--- AddTotalTakeEntry.
---@param totalTakeText string The total take line, as a varstring.
---@param totalGangSavingsText string The total gang savings line, as a varstring.
function UiLog.SetTotalTakeSummary(totalTakeText, totalGangSavingsText)
    UilogSetTotalTakeSummary(totalTakeText, totalGangSavingsText)
end
