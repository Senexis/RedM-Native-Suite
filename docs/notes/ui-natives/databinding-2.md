# DATABINDING natives, second half (natives 43-83 in file order)

Scope: `_DATABINDING_WRITE_DATA_SCRIPT_VARIABLES` (0xAB888B4B91046771) through `_VIRTUAL_COLLECTION_EXISTS` (0x37963B56755BFB35), 41 natives. Sources: decompiled `script_rel` + `script_mp_rel` (no `_aggregate.c`, no `backup/`), `natives.json`, the repo's notes (docs/notes/game-ui.md "Databinding", "The list", "Native pitfalls"; docs/spec/satchel.md) and the repo's Lua. Script counts are call-site counts (story/online) from `rg "::NAME\("`. No UI XML evidence was needed except to confirm that field-name hashes are `joaat` of the lower-case XML path (`joaat("ROLE_SUBMENU_VISIBLE")` writes the field `role_submenu_visible`, Widgets/role_progression/roles_info_panel_vert_ymt.xml:144; joaat is case-insensitive).

## Namespace overview (this half)

This half is the write/read/validate/remove side of the databinding tree plus the five virtual-collection natives. The first half (not covered here) creates containers, lists and fields (`ADD_*`) and returns the handles used here.

- **Handles ("entries") are plain script ints.** Every `Any p0` that is an "entry", "parent" or "container" is a databinding id (an int stored in script memory, e.g. `Global_1954819.f_5.f_2[i].f_32[1]`, `uParam1->f_4.f_96[iVar11]`). Adding a field/container returns one; scripts keep them and write through them later. `DATABINDING_IS_ENTRY_VALID(id)` is the guard (used 4060 times).
- **Three addressing styles, one family per value type** (bool, int, float, hash-string, string):
  1. *On the kept field handle*: `WRITE_DATA_<T>(fieldEntry, value)` / `READ_*(fieldEntry)`. Fastest, no name lookup, needs the handle from the matching `ADD_DATA_<T>`.
  2. *From parent, by name string*: `WRITE_DATA_<T>_FROM_PARENT(parentContainer, "fieldName", value)` / `READ_DATA_<T>_FROM_PARENT(parentContainer, "fieldName")`. Looks the field up under the container.
  3. *From parent, by name hash*: `..._FROM_PARENT_BY_HASH(parentContainer, joaat("FIELD"), value)`. Same as (2), name given as a `joaat` hash. Many of these exist only as hash-only (`_0x...`) natives (bool and float writes, string reads).
  Styles 2 and 3 are not fully named: the bool by-hash write, the float from-parent write and the string by-hash read exist only as hash-only natives (see Gaps).
- **"HASH_STRING" fields hold a hash, not text.** `WRITE_DATA_HASH_STRING(entry, hash)` stores a 32-bit joaat hash that the UI resolves as a label key, texture name, color name or enum key (`joaat("COLOR_RED")`, `joaat("LEDGER_CAMP_TENT")`, `GET_HASH_KEY("AdvertTextureName")`). `WRITE_DATA_STRING` stores a raw text pointer (`char*`, copied by the engine). The repo's `label`/`hash` kinds use the first, `raw` the second.
- **Reads that return text return a `char*`**; from RedM Lua they need `Citizen.ResultAsString()` (repo note, confirmed in game for 0x6323AD277C4A2AFB). Reads that return bool/int/hash give a plain int (bools are 1/0, repo note), so in Lua test them with a helper, never `if value then` (0 is truthy in Lua).
- **Struct shapes.** Almost nothing here takes a buffer. The only pointer arguments are the 16-byte gamer handle (`struct<2>`, two 8-byte script fields, `f_0`/`f_1`; opaque, filled by `NETWORK_HANDLE_FROM_PLAYER`) in 0x422179C7F6AD9304 / 0xB138CA787F3DD858, and the out int of 0xE6AAB897120492D7. The variadic `WRITE_DATA_SCRIPT_VARIABLES` takes a flat list of scalars (see its section).
- **Virtual collection.** `_VIRTUAL_COLLECTION_*` are the server side of a paged list. The UI posts `PAGED_COLLECTION_INITIALIZED` (joaat as signed int -120002582) / `PAGED_COLLECTION_RESET` (-114265581); the shop events script stores the event's hash parameter (`sVar3.f_2`, byte offset 16 of the 4-field event struct) as the collection id (generic_shop_ui_events.c:186-195, `func_24` at :395). Scripts then call `SET_SIZE`, `SET_INTEREST_INDEX`, and on each `PAGED_COLLECTION_REQUEST` (hash 368072021) `ITEM_ADD` for the window. Verified joaat: INITIALIZED = 4174964714, RESET = 4180701715, REQUEST = 368072021.
- **Online-only block.** The hash-only natives in this half (bool by hash, float from parent, string by hash, gang/posse/gamer-handle fields) appear only in `script_mp_rel` (role_progression, hub, hub_offers, season_rewards, player_menu, shop_camp_*), so they are RedM/online-era additions to the family.
- **Common repo mechanics** (docs/notes/game-ui.md): both `Add*` again on the same parent+name and `Write*` on the kept handle repaint at once; writes to `FromParent` fields never add them (`Bind.WriteInt`/`WriteBool`, "never Add"); the databinding tree outlives a resource restart.

---

### _DATABINDING_WRITE_DATA_SCRIPT_VARIABLES (0xAB888B4B91046771)
- **Listed:** `void _DATABINDING_WRITE_DATA_SCRIPT_VARIABLES(int p0, int p1, ...)`
- **Verified:** `void (int templateKind /*0, 8 or 0x8000*/ (confirmed values, meaning inferred), int itemContainer (confirmed: from _DATABINDING_GET_DATA_CONTAINER_FROM_CHILD_INDEX), ...values)`. Variadic: 4 to 9 further scalars (bool, int, hash, `char*`) written positionally into the templated item's script variables. No return.
- **Name:** misleading/opaque. It does not write "script variables" in the script sense; it fills a *templated UI item's* variable slots (one slot per template binding) in one call. Proposed: `WriteTemplatedItemVariables` (only if ever wrapped).
- **Does:** For a templated item list (list streamed in by the flow, sized with `_DATABINDING_SET_TEMPLATED_UI_ITEM_LIST_SIZE`), scripts take the item container by child index, write all its fields with this one call, then set its template with `_DATABINDING_SET_TEMPLATED_UI_ITEM_HASH_ALIAS(list, index, templateHash)` and increment their own index. The first argument selects the field layout: `0` = `satchel_menu_items` rows (template `inventory_item`/`folder_item`), `8` = `satchel_category_items` (template `category_item`), `0x8000` = `satchel_list_items` (template `list_item`).
- **Struct layout:** n/a (no pointer; all arguments scalar). Argument order per layout as scripts pass it: kind 0: `(0, container, bool, int, int, char*, bool, bool, char*, char*[, bool])`; kind 8: `(8, container, char* name, hash navLabel, int categoryHash, bool selected)`; kind 0x8000: `(0x8000, container, bool, int, char*|int, int, hash color, char* item, char*)`. Per-slot meaning is not named anywhere (no UI XML mentions script variables); unknown.
- **Evidence:** script_rel/shop_fence.c:93895 `_WRITE_DATA_SCRIPT_VARIABLES(0, iVar1, bParam1, iParam2->f_1, *iParam2, sParam4, bParam3, bParam5, sParam6, sParam7);` then :93896 `_SET_TEMPLATED_UI_ITEM_HASH_ALIAS(...)`; script_mp_rel/satchel_ui_event_handler.c:13211 `(8, iVar3, sParam2, sParam3, iVar2, bVar1)` with the caller :13221 `func_434(iParam0, joaat("SATCHEL_CATEGORY_HORSE"), "Horse", joaat("SATCHEL_NAV_HORSE"))`; satchel_ui_event_handler.c:9226 `(32768, iVar6, 0, 1, 0, iVar7, iVar8, bParam0, &uVar1)` after `GET_DATA_CONTAINER_FROM_CHILD_INDEX(Global_1940239.f_11614, ...)`. Calls: 27 story / 6 online (shop_* x13 scripts, satchel_ui_event_handler).
- **Repo:** not used. docs/spec/satchel.md:361 records that the game's satchel script fills streamed rows with this and never adds fields; the library's `Bind.CreateRowWriter` (add once, write in place) is the equivalent.
- **In game (2026-12-03):** PASS through `Citizen.InvokeNative(0xAB888B4B91046771, kind, row, ...)`. RedM's Lua global `DatabindingWriteDataScriptVariables` declares two parameters and drops every value after `row`, so the first run (through the global) drew empty cells with a 0 badge. Kind 0 on `satchel_menu_items` takes (item hash, txd hash, texture hash, count (1 = no badge), enabled, overpowered, quality 0-3, color hash); kind 8 on `satchel_category_items` takes (name (not drawn), nav hash (tab icon), category hash, current (white, others grey)); kind 0x8000 is untested.
- **Implement in library:** no. The per-template slot order is unverified and the add-once/write-in-place row writer already solves the same problem (SA51-SA61 passed); only useful if we want to drive the game's own streamed satchel lists.
- **RedM caveats:** variadic, so it needs `Citizen.InvokeNative(0x...771, kind, container, ...)`; arg types are inferred from the Lua type (floats must carry a decimal point; strings as Lua strings; bool as Lua boolean). Wrong arg count or order for the template is unverified and could mis-bind or crash; not tested.

### _DATABINDING_WRITE_DATA_BOOL (0xAB888B4B91046770)
- **Listed:** `void _DATABINDING_WRITE_DATA_BOOL(Any p0, BOOL p1)`
- **Verified:** `void (int fieldEntry (confirmed), BOOL value (confirmed))`.
- **Name:** accurate. Proposed wrapper: `WriteDataBool`.
- **Does:** Sets an existing bool field through its kept handle; the UI repaints at once. No return.
- **Struct layout:** n/a
- **Evidence:** script_rel/mudtown4_intro.c:19362 `_WRITE_DATA_BOOL(Global_1954819.f_5.f_2[0 /*36*/].f_32[1], false);` ; script_rel/rcm_dutch11.c:60012 `(Global_1954819.f_5.f_2[0].f_16[1], bParam2)`; script_mp_rel/player_menu.c:51100 `_WRITE_DATA_BOOL(uParam1->f_27, uParam0->f_24)`. 8081 story / 2827 online (the most-used write).
- **Repo:** native-lib/client/bind.lua:208 (`Citizen.InvokeNative(0xAB888B4B91046770, entry, value)`, FIELD_WRITERS.bool); native-playermenu/client/menu.lua:1036 (root bool writer). By hash, never by Lua global. No mismatch.
- **Implement in library:** yes: already the core of in-place field writes; a named wrapper makes the hash calls readable.
- **RedM caveats:** Lua boolean is accepted (repo passes `value`/`value == true`). Handle must be valid (`IsEntryValid`) or the engine may reject it silently.

### _DATABINDING_WRITE_DATA_BOOL_FROM_PARENT (0xBDFE546E4C2D0E21)
- **Listed:** `void _DATABINDING_WRITE_DATA_BOOL_FROM_PARENT(Any p0, const char* p1, BOOL p2)`
- **Verified:** `void (int parentContainer (confirmed), const char* fieldName (confirmed), BOOL value (confirmed))`.
- **Name:** accurate. Proposed: `WriteDataBoolFromParent`.
- **Does:** Looks the field up by name under the container and writes the bool; used for rows whose field handles were not kept (list items, datastore events). No return.
- **Struct layout:** n/a
- **Evidence:** script_rel/shop_fence.c:40420 `_WRITE_DATA_BOOL_FROM_PARENT(uParam1->f_4.f_96[iVar11 /*8*/], "ItemDollarSymbolVisible", false);` ; script_mp_rel/shop_honor_mp.c:28033 `(uParam0->f_1193, "modifiedPriceVisible", (iVar10 != iVar11 && !bVar9))`; script_mp_rel/net_ugc_end_flow.c:7862 `(uParam0->f_12[iVar0], "ShowRank", true)`. 402 / 1221.
- **Repo:** native-lib/client/bind.lua:302 `DatabindingWriteDataBoolFromParent(Bind.GetContainer(parent), leaf, value == true)` (`Bind.WriteBool`), Lua global. Mock in tests/mocks/databinding.lua:258. No mismatch.
- **Implement in library:** yes: already used; the "write, never Add" path.
- **RedM caveats:** plain global works; pass a Lua boolean.

### _0xBFC83DA249BEFCC9 (0xBFC83DA249BEFCC9)
- **Listed:** `void _0xBFC83DA249BEFCC9(Any p0, Hash p1, Any p2)`
- **Verified:** `void (int parentContainer (confirmed), Hash fieldNameHash (confirmed, joaat of the lower-case field path), BOOL value (confirmed))`. DB comment only says `_DATABINDING_WRITE_DATA_*`.
- **Name:** unnamed -> `WriteDataBoolFromParentByHash` (the bool twin of `_WRITE_DATA_INT_FROM_PARENT_BY_HASH` / `_HASH_STRING_..._BY_HASH`, called next to them).
- **Does:** Writes a bool field located by name hash under a parent container. Used for ENABLED/LOCKED/OWNED/NEW/*_VISIBLE style flags of list rows.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/role_progression.c:5936-5943 `_0xBFC83DA249BEFCC9(iParam0, joaat("LOCKED"), uParam1->f_43); ... (iParam0, joaat("ROLE_SUBMENU_VISIBLE"), uParam1->f_65);` interleaved with `_WRITE_DATA_INT_FROM_PARENT_BY_HASH(iParam0, joaat("ROLEID"), ...)`; hub_offers.c:2585 `(*iParam0, joaat("TIME_ICON_VISIBLE"), uParam1->f_26)`; role_progression.c:5943 name matches XML path role_submenu_visible (roles_info_panel_vert_ymt.xml:144). 0 / 25 (role_progression, hub, hub_offers, season_rewards).
- **Repo:** not used (hash-only, no Lua global).
- **Implement in library:** yes: needed to write bool fields whose names are known only as hashes (no BY_HASH bool native is named).
- **RedM caveats:** call via `Citizen.InvokeNative(0xBFC83DA249BEFCC9, parent, joaat("name"), value == true)`. Use `joaat` of the field name as the UI file spells it (lower-case or upper-case is the same hash).

### _DATABINDING_WRITE_DATA_INT (0x335C3F6B3766B8D9)
- **Listed:** `void _DATABINDING_WRITE_DATA_INT(Any p0, int p1)`
- **Verified:** `void (int fieldEntry (confirmed), int value (confirmed))`.
- **Name:** accurate. `WriteDataInt`.
- **Does:** Writes an int field through its kept handle. Also used to write the "selected index" style fields in the satchel (`WRITE_DATA_INT(Global.f_11616, Global.f_11562)`).
- **Struct layout:** n/a
- **Evidence:** script_rel/rcm_ride_the_lightning3.c:43631 `_WRITE_DATA_INT(Global_1954819.f_1.f_2.f_1, iParam0);` ; script_mp_rel/net_main_offline.c:68679 `(Global_1149417.f_5568.f_24, 2)`; script_mp_rel/satchel_ui_event_handler.c:13205 `(Global_1940239.f_11616, Global_1940239.f_11562)`. 643 / 528.
- **Repo:** native-lib/client/bind.lua:211 (hash call, FIELD_WRITERS.int). docs/spec/satchel.md:383 ("adds each field once and writes its entry after"). No mismatch.
- **Implement in library:** yes: in use.
- **RedM caveats:** integers only; pass a whole Lua number (the repo `coerce` rounds). Colors are written as hash-strings, not ints (docs/spec/hud.md:841).

### _DATABINDING_WRITE_DATA_INT_FROM_PARENT (0x9EFA98238BA08FC4)
- **Listed:** `void _DATABINDING_WRITE_DATA_INT_FROM_PARENT(Any p0, const char* p1, int p2)`
- **Verified:** `void (int parentContainer (confirmed), const char* fieldName (confirmed), int value (confirmed))`.
- **Name:** accurate. `WriteDataIntFromParent`.
- **Does:** Writes an int field by name under a container; the repo uses it for the palette strip's index, which "must be written this way ... or the highlight stops moving".
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/player_camp.c:30069 `_WRITE_DATA_INT_FROM_PARENT(iVar0, "iCurCostVariant", iVar13);` ; shop_wilderness_supplies.c:31677 `(uParam0->f_4.f_96[0].f_1[3], "invertedCurrentStat", (100 - iVar33))`; net_impromptu_race_online.c:3264 `(uParam0->f_143[iVar0], "GamertagColor", 0)`. 374 / 955.
- **Repo:** native-lib/client/bind.lua:292 `Bind.WriteInt` (Lua global, never Add). Mock tests/mocks/databinding.lua:254. No mismatch.
- **Implement in library:** yes: in use.
- **RedM caveats:** Lua global works. Whole numbers only.

### _DATABINDING_WRITE_DATA_INT_FROM_PARENT_BY_HASH (0x9D6E10A41D6ED6EC)
- **Listed:** `void _DATABINDING_WRITE_DATA_INT_FROM_PARENT_BY_HASH(Any p0, Hash p1, Any p2)`
- **Verified:** `void (int parentContainer (confirmed), Hash fieldNameHash (confirmed), int value (confirmed))`.
- **Name:** accurate. `WriteDataIntFromParentByHash`.
- **Does:** Hash-addressed twin of the previous native; used by the generic shop scripts (names built by helper functions returning a hash) and by the role/hub offer cards.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/role_progression.c:5930 `(iParam0, joaat("LEVEL"), uParam1->f_22)`; hub_offers.c:2588 `(*iParam0, -1019689499, uParam1->f_43.f_2)`; shop_bait.c:37779 `(iVar0, func_1134(), iVar2)`. 21 / 41.
- **Repo:** not used.
- **Implement in library:** yes: cheap; lets us write fields only known by hash (the game's unnamed fields, e.g. `-1019689499`).
- **RedM caveats:** the Lua global exists by DB name; give the hash as an integer (negative values are fine as Lua ints) or `joaat("name")`.

### _DATABINDING_WRITE_DATA_FLOAT (0xDF504BECEB15DA93)
- **Listed:** `void _DATABINDING_WRITE_DATA_FLOAT(Any p0, float p1)`
- **Verified:** `void (int fieldEntry (confirmed), float value (confirmed))`.
- **Name:** accurate. `WriteDataFloat`.
- **Does:** Writes a float field through its kept handle (catalog page layout scale/offset, char creator sliders, progress).
- **Struct layout:** n/a
- **Evidence:** script_rel/shop_horse_shop.c:43798 `_WRITE_DATA_FLOAT(uParam0->f_275, -0.5f);` ; script_mp_rel/shop_tailor.c:44457 `(uParam0->f_276, 0.5f)`; net_char_creator.c:35874 `(uParam0->f_897[iParam1], fParam2)` (index range 0..290 checked first). 85 / 129.
- **Repo:** native-lib/client/bind.lua:214 (hash call, FIELD_WRITERS.float; `coerce` adds `+ 0.0`).
- **Implement in library:** yes: in use.
- **RedM caveats:** float arg: pass a float (`+ 0.0`), a Lua integer arrives as garbage (docs/notes/game-ui.md "Native pitfalls"). Use `Citizen.InvokeNative` with hash (the repo's way).

### _0x05AC9E1E02975AFB (0x05AC9E1E02975AFB)
- **Listed:** `void _0x05AC9E1E02975AFB(Any p0, const char* p1, float p2)`
- **Verified:** `void (int parentContainer (confirmed), const char* fieldName (confirmed), float value (confirmed))`.
- **Name:** unnamed -> `WriteDataFloatFromParent` (the float twin of the `_FROM_PARENT` family; DB comment says `_DATABINDING_WRITE_DATA_*`).
- **Does:** Writes a float field by name under a container; the butcher table writes the `Progress` field of three "Materials" containers each frame.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/shop_camp_butchertable.c:40512-40514 `_0x05AC9E1E02975AFB(iLocal_35, "Progress", func_772()); ... iLocal_34, ... iLocal_36` (func_772 returns `float`, :24246-24252); :10829 `iLocal_34 = _DATABINDING_ADD_DATA_CONTAINER(iLocal_33, "Materials")`; shop_honor_mp.c:55147 `_ADD_DATA_FLOAT(*iParam2, "Progress", sVar2.f_0)`. 0 / 3.
- **Repo:** not used.
- **Implement in library:** yes: the library has float fields (`Bind` float kind) but no in-place by-name float write; this fills the gap (Bind.WriteFloat).
- **RedM caveats:** InvokeNative by hash; float must be a real float (`+ 0.0`).

### _DATABINDING_WRITE_DATA_HASH_STRING (0xACDEF586BD71B1FD)
- **Listed:** `void _DATABINDING_WRITE_DATA_HASH_STRING(Any p0, Hash p1)`
- **Verified:** `void (int fieldEntry (confirmed), Hash value (confirmed: label key, texture name, color name or enum hash))`.
- **Name:** accurate (field kind is "hash string"). `WriteDataHash`.
- **Does:** Writes a hash into a hash-string field (labels, colors, texture names, icon names) through the kept handle. Second most used write.
- **Struct layout:** n/a
- **Evidence:** script_rel/fishing_core.c:32049 `_WRITE_DATA_HASH_STRING(Global_1954819.f_5.f_2[iParam0 /*36*/].f_28[2], joaat("COLOR_RED"));` ; camp_colter.c:38610 `(uParam1->f_3, joaat("LEDGER_CAMP_TENT"))`; shop_train_station.c:49973 `(uParam0->f_2031.f_57, bVar0)`. 1479 / 699.
- **Repo:** native-lib/client/bind.lua:199,202 (`label` and `hash` kinds, `toHash(value)` = joaat of a string or the number). docs/spec/documents.md:205, lobby.md:275, hud.md:619.
- **Implement in library:** yes: in use.
- **RedM caveats:** pass an int hash (negative OK); strings must be hashed first with `joaat`.

### _DATABINDING_WRITE_DATA_HASH_STRING_FROM_PARENT (0x0971F04E1EAA7AE8)
- **Listed:** `void _DATABINDING_WRITE_DATA_HASH_STRING_FROM_PARENT(Any p0, const char* p1, Hash p2)`
- **Verified:** `void (int parentContainer (confirmed), const char* fieldName (confirmed), Hash value (confirmed))`.
- **Name:** accurate. `WriteDataHashFromParent`.
- **Does:** Writes a hash-string field by name under a container (texture names, colors, labels on list rows).
- **Struct layout:** n/a
- **Evidence:** script_rel/shop_doctor.c:39229 `(uParam1->f_4.f_96[iVar11 /*8*/], "AdvertTextureName", MISC::GET_HASH_KEY(sVar8))`; script_mp_rel/net_ugc_end_flow.c:5600 `(uParam0->f_12[iParam2], "HeadsetIconColor", iVar0)`; player_camp.c:30167 `(iVar0, "healthCoreDurationCategory", sVar42.f_6)`. 375 / 564.
- **Repo:** not used (the library writes by entry).
- **Implement in library:** yes: symmetric to int/bool FromParent; needed for rows whose handles are not kept.
- **RedM caveats:** the third argument is a hash int, not a string.

### _DATABINDING_WRITE_DATA_HASH_STRING_FROM_PARENT_BY_HASH (0x20209529689E0953)
- **Listed:** `void _DATABINDING_WRITE_DATA_HASH_STRING_FROM_PARENT_BY_HASH(Any p0, Hash p1, Any p2)`
- **Verified:** `void (int parentContainer (confirmed), Hash fieldNameHash (confirmed), Hash value (confirmed))`. (p2 is `Hash`, not `Any`.)
- **Name:** accurate. `WriteDataHashFromParentByHash`.
- **Does:** Hash-addressed variant; the online hub/role/season cards write all their label/texture fields with it.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/role_progression.c:5924 `(iParam0, 440050042, uParam1->f_16)`; season_rewards.c:4563 `(iParam0, joaat("LABEL"), cParam1->f_26)`; hub_offers.c:2575 `(*iParam0, 440050042, uParam1->f_16)`. 42 / 94.
- **Repo:** not used.
- **Implement in library:** yes: cheap and needed for hash-only field names.
- **RedM caveats:** both args ints; use InvokeNative or the Lua global.

### _DATABINDING_WRITE_DATA_STRING (0xE1BD342F2872AEE9)
- **Listed:** `void _DATABINDING_WRITE_DATA_STRING(Any p0, const char* p1)`
- **Verified:** `void (int fieldEntry (confirmed), const char* text (confirmed))`.
- **Name:** accurate. `WriteDataString`.
- **Does:** Writes raw text into a string field through its kept handle. The text may be a `VAR_STRING` composed string (`"~1~ of ~2~"` counters) or a plain literal.
- **Struct layout:** n/a (null-terminated `char*`; the engine copies it).
- **Evidence:** script_rel/satchel_ui_event_handler.c:2774 `_WRITE_DATA_STRING(Global_1935689.f_9459, MISC::VAR_STRING(2, "ENTRY_COUNTER", iParam0 + 1, Global_1935689.f_19.f_203));` ; camp_lakay.c:38426 (`LDGR_PRICE` price text); fussar1_intro.c:15969 `(..., "pausemenu_player")`. 7289 / 1638 (the most-called write overall in story).
- **Repo:** native-lib/client/bind.lua:205 (`raw` kind); native-hud/client/render.lua:350 (capitale value). No mismatch.
- **Implement in library:** yes: in use.
- **RedM caveats:** pass a Lua string; avoid nil (the repo coerces to ""). An empty `""` wipes the label sibling field (docs/notes/game-ui.md "Text").

### DATABINDING_WRITE_STRING_FROM_PARENT (0x4FF713B2F17A391E)
- **Listed:** `void DATABINDING_WRITE_STRING_FROM_PARENT(Any p0, const char* p1, const char* p2)`
- **Verified:** `void (int parentContainer (confirmed), const char* fieldName (confirmed), const char* text (confirmed))`.
- **Name:** accurate but inconsistent with the family (no `_DATA_`, no underscore). Proposed: `WriteDataStringFromParent`.
- **Does:** Writes raw text to a string field by name under a container (stat texts, texture dictionary names, row captions). Most-used FromParent write.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/fme_supply_train.c:32827 `(uParam0->f_12[iVar0], "Stat1", MISC::_GET_STRING_FROM_FLOAT(...))`; script_rel/shop_hotel.c:27670 `(uParam0->f_1177, "ammoTextureDictionary", sVar6.f_1)`; net_ugc_end_flow.c:7934 (field name picked at run time, `"Stat2"`/`"Stat3"`). 1058 / 2643.
- **Repo:** not used (the library writes strings via the kept entry). No Lua global name is used anywhere.
- **Implement in library:** yes: completes the FromParent family for raw text.
- **RedM caveats:** Lua global `DatabindingWriteStringFromParent` should exist (DB name without underscore); unverified in game.

### _DATABINDING_WRITE_STRING_FROM_HASH (0xA3BD6FF95E713EE5)
- **Listed:** `void _DATABINDING_WRITE_STRING_FROM_HASH(Any p0, Hash p1, const char* p2)`
- **Verified:** `void (int parentContainer (confirmed), Hash fieldNameHash (confirmed), const char* text (confirmed; passed as a literal, a `&struct` char buffer or a local string))`.
- **Name:** misleading. "From hash" means "field located by its name hash, under the parent", i.e. the by-hash twin of `DATABINDING_WRITE_STRING_FROM_PARENT`. Proposed: `WriteDataStringFromParentByHash`.
- **Does:** Writes raw text to the string field whose name hashes to p1 under the container (`ITEM_NAME_RAW_TEXT`, `RETAIL_PRICE`, `PROMPT_OPTION_HELD_RAW_TEXT`).
- **Struct layout:** the text is sometimes passed as `&(uParam1->f_48)` / `&(cParam1->f_34)`: an inline char buffer inside a script struct (an array of bytes, each 8-byte script slot holds 8 chars). In Lua, pass a Lua string.
- **Evidence:** script_mp_rel/role_progression.c:6318 `(*uParam0, joaat("RETAIL_PRICE"), &(uParam1->f_42))`; role_progression.c:5931 `(iParam0, 1264166569, &(uParam1->f_24))`; season_rewards.c:4571 `(iParam0, 1212273021, &(cParam1->f_34))`. 0 / 37.
- **Repo:** not used.
- **Implement in library:** yes: by-hash raw text write; pairs with `0x6329C34BEE5BFF4B`.
- **RedM caveats:** InvokeNative by hash or the global `DatabindingWriteStringFromHash`; text is a Lua string.

### _DATABINDING_WRITE_DATA_GANG_ID (0xC70041408E16BE2D)
- **Listed:** `void _DATABINDING_WRITE_DATA_GANG_ID(Any p0, const char* p1, Any gangId)`
- **Verified:** `void (int parentContainer (confirmed), const char* fieldName (confirmed), int gangId (confirmed: the same value `GANG::NETWORK_IS_GANG_ID_VALID` takes))`.
- **Name:** accurate. `WriteDataGangIdFromParent` (note: it is a from-parent-by-name write despite the name).
- **Does:** Writes a network gang (posse-gang) id into a gang-id field of the player menu's posse list entry.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/player_menu.c:38837 `_WRITE_DATA_GANG_ID(iVar0, "PM_PE_DATABINDING_ENTRY_TYPE_POSSE_GANG_ID", uParam1->f_1);` ; add counterpart :38769; the read counterpart `_0xE6AAB897120492D6` returns it (:4107). 0 / 1.
- **Repo:** not used.
- **Implement in library:** no: online posse list only (`player_menu`), no use outside the game's own player menu.
- **RedM caveats:** none known; online-only context.

### _DATABINDING_WRITE_DATA_POSSE_ID (0xC70041408E16BE2E)
- **Listed:** `void _DATABINDING_WRITE_DATA_POSSE_ID(Any p0, const char* p1, Any posseId)`
- **Verified:** `void (int parentContainer (confirmed), const char* fieldName (confirmed), int posseId (confirmed: compared against `POSSE::_0xC08AFF658B2E51DA(&int)` output))`.
- **Name:** accurate. `WriteDataPosseIdFromParent`.
- **Does:** Writes the posse id into a posse-id field of a player menu entry.
- **Struct layout:** n/a
- **Evidence:** player_menu.c:38838 `_WRITE_DATA_POSSE_ID(iVar0, "PM_PE_DATABINDING_ENTRY_TYPE_POSSE_ID", uParam1->f_2);` ; compare player_menu.c:14767-14771 (`POSSE::_0xC08AFF658B2E51DA(&iVar0); if (iVar0 == iParam0)`). 0 / 1.
- **Repo:** not used.
- **Implement in library:** no: same as the gang id (online posse list).
- **RedM caveats:** none known.

### _0x422179C7F6AD9304 (0x422179C7F6AD9304)
- **Listed:** `void _0x422179C7F6AD9304(Any p0, Any* gamerHandle)`
- **Verified:** `void (int fieldEntry (confirmed: a kept entry, `uParam1->f_37`), gamerHandle* handle (confirmed: 16-byte struct<2>))`.
- **Name:** unnamed -> `WriteDataGamerHandle` (writes a gamer-handle-typed field through its entry; guarded by `NETWORK_IS_HANDLE_VALID`).
- **Does:** Stores a gamer handle into a gamer-handle field (the player menu's player list entries).
- **Struct layout:** gamer handle, 2 script fields = 16 bytes: `+0x00` and `+0x08`, opaque (filled by `NETWORK_HANDLE_FROM_PLAYER(player, &handle)`, copied with `_COPY_MEMORY(dst, src, 2)`, player_menu.c:39828). Field meaning unknown.
- **Evidence:** player_menu.c:51123-51125 `if (func_34(uParam0->f_79)) { _0x422179C7F6AD9304(uParam1->f_37, &(uParam0->f_79)); }` with `func_34` = `NETWORK::NETWORK_IS_HANDLE_VALID`; :39828 `_COPY_MEMORY(&(uParam0->f_79), &(uParam1->f_1), 2)`. 0 / 1.
- **Repo:** not used.
- **Implement in library:** no: online-only, needs a gamer handle buffer; no use case.
- **RedM caveats:** InvokeNative by hash with a 16-byte buffer (`Citizen.PointerValueInt` style, buffer must be a valid handle or the call is skipped by the game itself); crash behavior with an invalid handle unknown.

### _DATABINDING_READ_DATA_BOOL (0x5EEFBD4B6D7CD6EB)
- **Listed:** `Any _DATABINDING_READ_DATA_BOOL(Any p0)`
- **Verified:** `BOOL (int fieldEntry (confirmed))`. Returns the bool field's value (1/0).
- **Name:** accurate. `ReadDataBool`.
- **Does:** Reads a bool field through its kept handle (e.g. "is the satchel marked", the shop "IsSelected").
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/satchel_ui_event_handler.c:6409 `return DATABINDING::_DATABINDING_READ_DATA_BOOL(Global_1940239.f_1556.f_44.f_87);` ; script_rel/thieveslanding.c:2286 `if (_READ_DATA_BOOL(Global_1934266.f_78.f_55))`; shop_moonshine_shop.c:46556. 273 / 282.
- **Repo:** not used (the library reads FromParent).
- **Implement in library:** yes: cheap; lets us read back a field through the kept handle.
- **RedM caveats:** result is 1/0; wrap with `Util.IsTrue` (do not use the raw value in `if`).

### _DATABINDING_READ_DATA_BOOL_FROM_PARENT (0xA8EDE09FE07BD77F)
- **Listed:** `Any _DATABINDING_READ_DATA_BOOL_FROM_PARENT(Any p0, const char* p1)`
- **Verified:** `BOOL (int parentContainer (confirmed), const char* fieldName (confirmed))`.
- **Name:** accurate. `ReadDataBoolFromParent`.
- **Does:** Reads a bool field by name under the container (hover/selected flags of rows).
- **Struct layout:** n/a
- **Evidence:** script_rel/shop_bait.c:44212 `!_READ_DATA_BOOL_FROM_PARENT(sVar2.f_4.f_96[iVar1], "IsSelected")`; script_mp_rel/shop_net_barber.c:51300 `return _READ_DATA_BOOL_FROM_PARENT(uParam0->f_2268.f_54, "visible");` ; player_menu.c:38834 `(iVar0, "PM_PE_DATABINDING_ENTRY_TYPE_POSSE_LOCAL_MEMBERSHIP", bVar1)` (write) and :38757 (read). 402 / 692.
- **Repo:** native-catalog/client/pages.lua:946 and native-ledger/client/pages.lua:523: `Citizen.InvokeNative(0xA8EDE09FE07BD77F, handle, "Hovered", Citizen.ResultAsInteger())` then `Util.IsTrue`. Mock at tests/mocks/databinding.lua:427. No mismatch (result as integer is correct).
- **Implement in library:** yes: already used twice via raw hash.
- **RedM caveats:** use `Citizen.ResultAsInteger()` and `Util.IsTrue`.

### _DATABINDING_READ_DATA_BOOL_FROM_PARENT_BY_HASH (0x4CDC3FDDFAE07EB3)
- **Listed:** `Any _DATABINDING_READ_DATA_BOOL_FROM_PARENT_BY_HASH(Any p0, Hash p1)`
- **Verified:** `BOOL (int parentContainer (confirmed), Hash fieldNameHash (confirmed))`.
- **Name:** accurate. `ReadDataBoolFromParentByHash`.
- **Does:** Hash-addressed bool read; the generic shop reads the same few UI-owned flags (`1535851697`, `-1569227938`) from the shop datastore each frame.
- **Struct layout:** n/a
- **Evidence:** script_rel/shop_pearson.c:56777 `if (_READ_DATA_BOOL_FROM_PARENT_BY_HASH(uParam0->f_2031.f_52, 1535851697))`; shop_horse_shop.c:55225 `return (..., -1569227938)`; shop_tailor.c:53674. 42 / 29.
- **Repo:** not used.
- **Implement in library:** yes: cheap, lets us read UI-owned flags known only by hash (`1535851697` is read on `f_2031.f_52`, the shop's datastore).
- **RedM caveats:** returns 1/0.

### DATABINDING_READ_INT (0x570784D782597512)
- **Listed:** `int DATABINDING_READ_INT(Any p0)`
- **Verified:** `int (int fieldEntry (confirmed))`.
- **Name:** accurate but inconsistent (no `_DATA_`); proposed `ReadDataInt`.
- **Does:** Reads an int field through its kept handle; the online hub/loadout scripts compare it directly (`== 10`).
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/net_main_offline.c:47208 `if (DATABINDING::DATABINDING_READ_INT(Global_1940239.f_245.f_14[iVar4 /*43*/].f_30) == 10)`; fme_wreckage.c:36672; script_rel/short_update.c:27495. 20 / 296.
- **Repo:** not used.
- **Implement in library:** yes: cheap symmetry to `WriteDataInt` on the kept handle.
- **RedM caveats:** Lua global `DatabindingReadInt` should exist; returns an int.

### _DATABINDING_READ_DATA_INT_FROM_PARENT (0xFFC566A4801F6B40)
- **Listed:** `Any _DATABINDING_READ_DATA_INT_FROM_PARENT(Any p0, const char* p1)`
- **Verified:** `int (int parentContainer (confirmed), const char* fieldName (confirmed))`.
- **Name:** accurate. `ReadDataIntFromParent`.
- **Does:** Reads an int field by name under a container; the standard way to get the focused row's index and similar from an event's datastore.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/shop_gunsmith.c:56353 `*bParam0 = _READ_DATA_INT_FROM_PARENT(*iParam1, func_1627());` ; startup.c:5099 `bParam0->f_55 = ...(Global_1072759.f_23.f_2.f_1, func_365(95))`; player_menu.c:5040 `iVar0 = ...(iParam0, func_58(91))` ("invite_script_type"). 977 / 1552.
- **Repo:** native-lib/client/bind.lua:312 (`Bind.ReadInt`), native-playermenu menu.lua:1307, native-crafting render.lua:186, native-stats completion.lua:208 / screen.lua:131, native-abilities events.lua:91,98, native-lobby render.lua:256 (all Lua global). Mock at databinding.lua:263. No mismatch.
- **Implement in library:** yes: in use everywhere event datastores are read.
- **RedM caveats:** plain global returns an integer.

### _DATABINDING_READ_DATA_INT_FROM_PARENT_BY_HASH (0xB5F668B648EC0970)
- **Listed:** `Any _DATABINDING_READ_DATA_INT_FROM_PARENT_BY_HASH(Any p0, Hash p1)`
- **Verified:** `int (int parentContainer (confirmed), Hash fieldNameHash (confirmed))`.
- **Name:** accurate. `ReadDataIntFromParentByHash`.
- **Does:** Hash-addressed int read (shop item ids, stat values from UI-owned fields).
- **Struct layout:** n/a
- **Evidence:** script_rel/shop_gunsmith.c:54923 `iVar0 = _READ_DATA_INT_FROM_PARENT_BY_HASH(uParam0->f_2031.f_52, -804795275);` ; shop_post_office.c:36881; shop_camp_butchertable.c:22920. 168 / 324.
- **Repo:** not used.
- **Implement in library:** yes: cheap, mirrors the by-name read; helpful for unnamed UI fields.
- **RedM caveats:** returns int.

### _DATABINDING_READ_FLOAT (0x5FE444EB67C70AD4)
- **Listed:** `float _DATABINDING_READ_FLOAT(Hash entryId)`
- **Verified:** `float (int fieldEntry (confirmed; "Hash entryId" in the DB is just the id))`.
- **Name:** accurate. `ReadDataFloat`. (The parameter is an entry id, not a Hash.)
- **Does:** Reads a float field's value through its kept handle. Only used by the character creator to read a slider, guarded by `IS_ENTRY_VALID` and returning -1.0 otherwise.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/net_char_creator.c:35887 `return DATABINDING::_DATABINDING_READ_FLOAT(uParam0->f_897[iParam1]);` guarded at :35883. 0 / 1.
- **Repo:** not used.
- **Implement in library:** yes: tiny; needed for reading back float fields (`Bind` can only read ints).
- **RedM caveats:** float return: use `Citizen.InvokeNative(0x5FE444EB67C70AD4, entry, Citizen.ResultAsFloat())`.

### _DATABINDING_READ_HASH (0x81D7183E7A8ECA72)
- **Listed:** `Hash _DATABINDING_READ_HASH(Hash entryId)`
- **Verified:** `Hash (int fieldEntry (confirmed))`.
- **Name:** accurate. `ReadDataHash`. (Reads a hash-string field.)
- **Does:** Reads a hash-string field through its kept handle; used to copy a hash from one field to another (`WRITE_DATA_HASH_STRING(dst, READ_HASH(src))`) and in `switch` on a type hash.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/net_main_offline.c:205601 `_WRITE_DATA_HASH_STRING(uParam0->f_57.f_6, DATABINDING::_DATABINDING_READ_HASH(uParam0->f_8[uParam0->f_67 /*12*/].f_8));` ; player_menu.c:4134 `switch (_READ_HASH(Global_1896762.f_13.f_50.f_12.f_24))`; player_menu.c:25642. 1 / 17.
- **Repo:** not used.
- **Implement in library:** yes: cheap; pairs with the hash write.
- **RedM caveats:** returns an int hash (may be negative).

### _DATABINDING_READ_DATA_HASH_STRING_FROM_PARENT (0x9B535990B01B62DE)
- **Listed:** `Any _DATABINDING_READ_DATA_HASH_STRING_FROM_PARENT(Any p0, const char* p1)`
- **Verified:** `Hash (int parentContainer (confirmed), const char* fieldName (confirmed))`.
- **Name:** accurate. `ReadDataHashFromParent`.
- **Does:** Reads a hash-string field by name under a container: the item's hash from a satchel/shop row (`"item"`), or an ability hash.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/satchel_ui_event_handler.c:77 `_READ_DATA_HASH_STRING_FROM_PARENT(sVar1.f_3, "item")`; shop_post_office.c:71051; shop_horse_shop.c:61490. 233 / 413.
- **Repo:** native-abilities/client/events.lua:84 `DatabindingReadDataHashStringFromParent(datastore, "ability_card_ability_hash")` (Lua global); tests/support/abilities.lua. No mismatch.
- **Implement in library:** yes: in use.
- **RedM caveats:** result is an int hash (use as-is, compare to `joaat`).

### _DATABINDING_READ_DATA_HASH_STRING_FROM_PARENT_BY_HASH (0x1F43BC25A119B252)
- **Listed:** `Any _DATABINDING_READ_DATA_HASH_STRING_FROM_PARENT_BY_HASH(Any p0, Hash p1)`
- **Verified:** `Hash (int parentContainer (confirmed), Hash fieldNameHash (confirmed))`.
- **Name:** accurate. `ReadDataHashFromParentByHash`.
- **Does:** Hash-addressed hash read (item/template hashes of shop rows).
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/hub_offers.c:1974 `func_156(iParam0, _READ_DATA_HASH_STRING_FROM_PARENT_BY_HASH(*uParam1, joaat("ITEM_USE_LOCATION_LABEL_HASH")));` ; shop_gunsmith.c:59290; shop_handheld.c:30941. 21 / 44.
- **Repo:** not used.
- **Implement in library:** yes: symmetry, cheap.
- **RedM caveats:** int hash result.

### _DATABINDING_READ_DATA_STRING (0x3D290B5FFA7C5151)
- **Listed:** `Any _DATABINDING_READ_DATA_STRING(Any p0)`
- **Verified:** `const char* (int fieldEntry (confirmed))`. Returns a pointer to the engine's string (compared with `ARE_STRINGS_EQUAL`, passed to `IS_STRING_NULL_OR_EMPTY`, copied with `StringCopy`).
- **Name:** accurate. `ReadDataString`.
- **Does:** Reads a string field through its kept handle.
- **Struct layout:** n/a (returns a char pointer, valid only briefly; scripts copy it at once).
- **Evidence:** script_rel/short_update.c:27472 `COMPAPP::_0x29C733459A9011EB(joaat("WANTEDFIRSTMESSAGELOWERTEXT1"), _READ_DATA_STRING(Global_1934266.f_78.f_1.f_5));` ; script_mp_rel/net_gangfeud_manager.c:3336 `ARE_STRINGS_EQUAL(sVar0, _READ_DATA_STRING(...))`; script_mp_rel/net_main_offline.c:205600. 29 / 45.
- **Repo:** not used.
- **Implement in library:** yes: cheap; completes string read-back by handle.
- **RedM caveats:** `Citizen.InvokeNative(0x3D290B5FFA7C5151, entry, Citizen.ResultAsString())`; the pointer is transient, copy immediately.

### _DATABINDING_READ_DATA_STRING_FROM_PARENT (0x6323AD277C4A2AFB)
- **Listed:** `Any _DATABINDING_READ_DATA_STRING_FROM_PARENT(Any p0, const char* p1)`
- **Verified:** `const char* (int parentContainer (confirmed), const char* fieldName (confirmed))`.
- **Name:** accurate. `ReadDataStringFromParent`.
- **Does:** Reads a string field by name under a container (label, `label_as_string`, mission names).
- **Struct layout:** n/a
- **Evidence:** script_rel/pause_menu.c:2098 `sVar1 = _READ_DATA_STRING_FROM_PARENT(uParam1->f_3, "label");` (the only story use); script_mp_rel/satchel_ui_event_handler.c:3311 `StringCopy(&cVar21, ...(*iParam1, "label_as_string"), 32)`; player_menu.c:910. 1 / 11.
- **Repo:** native-satchel/client/render.lua:488 `Citizen.InvokeNative(0x6323AD277C4A2AFB, datastore, name, Citizen.ResultAsString())`; docs/notes/game-ui.md:36 (a string read needs ResultAsString). No mismatch.
- **Implement in library:** yes: in use (satchel).
- **RedM caveats:** needs `Citizen.ResultAsString()`; the DB's `Any` return would give an int otherwise.

### _0x6329C34BEE5BFF4B (0x6329C34BEE5BFF4B)
- **Listed:** `Any _0x6329C34BEE5BFF4B(Any p0, Hash p1)`
- **Verified:** `const char* (int parentContainer (confirmed), Hash fieldNameHash (confirmed))`. Result is stored into string fields / strings (`_WRITE_DATA_STRING(dst, <this>)`).
- **Name:** unnamed -> `ReadDataStringFromParentByHash`. Counterpart of `_DATABINDING_WRITE_STRING_FROM_HASH` (same field names `RETAIL_PRICE`, `ITEM_NAME_RAW_TEXT`, `LABEL`).
- **Does:** Returns the text of the string field whose name hashes to p1 under the container.
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/role_progression.c:2354 `func_102(iParam0, _0x6329C34BEE5BFF4B(*uParam1, joaat("RETAIL_PRICE")));` ; hub_offers.c:1972 `joaat("ITEM_NAME_RAW_TEXT")`; season_rewards.c:3730 `_WRITE_DATA_STRING(uParam0->f_6.f_389, _0x6329C34BEE5BFF4B(*uParam1, 1212273021))`. 0 / 4.
- **Repo:** not used.
- **Implement in library:** yes: completes the by-hash string read (pair of `WriteDataStringFromParentByHash`).
- **RedM caveats:** InvokeNative by hash with `Citizen.ResultAsString()`.

### _0xE6AAB897120492D6 (0xE6AAB897120492D6)
- **Listed:** `Any _0xE6AAB897120492D6(Any p0, const char* p1)`
- **Verified:** `int gangId (inferred: its result goes straight to `NETWORK_IS_GANG_ID_VALID`/`func_225`) (int parentContainer (confirmed), const char* fieldName (confirmed))`.
- **Name:** unnamed -> `ReadDataGangIdFromParent` (counterpart of `_ADD_DATA_GANG_ID` / `_WRITE_DATA_GANG_ID`; used with fields `PM_PE_DATABINDING_ENTRY_TYPE_POSSE_GANG_ID`, `posse_list_entry_gang_id`, `invite_gang_id`).
- **Does:** Reads a gang-id field by name and returns the gang id.
- **Struct layout:** n/a
- **Evidence:** player_menu.c:4107 `func_225(_0xE6AAB897120492D6(*iParam0, "PM_PE_DATABINDING_ENTRY_TYPE_POSSE_GANG_ID"), uParam1, 1)` with func_225 calling `GANG::NETWORK_IS_GANG_ID_VALID(iParam0)` (:7020); player_menu.c:5047 `iVar1 = ...(iParam0, func_58(92))` where `func_58(92)` is `"invite_gang_id"`; player_menu.c:1536 `"posse_list_entry_gang_id"`. 0 / 16 (player_menu, net_main_offline, net_mc_vs_mission_intro, short_update).
- **Repo:** not used.
- **Implement in library:** no: online posse/invite plumbing only.
- **RedM caveats:** none known; online-only.

### _0xE6AAB897120492D7 (0xE6AAB897120492D7)
- **Listed:** `void _0xE6AAB897120492D7(Any p0, const char* p1, Any p2)`
- **Verified:** `void (int parentContainer (confirmed), const char* fieldName (confirmed), int* outPosseId (confirmed: `&iVar0`))`.
- **Name:** unnamed -> `ReadDataPosseIdFromParent` (out-pointer read of a posse-id field).
- **Does:** Reads the posse-id field into the caller's int; result then compared with the local posse id (`POSSE::_0xC08AFF658B2E51DA(&int)`).
- **Struct layout:** 8-byte out int (1 script field): the posse id.
- **Evidence:** player_menu.c:4099 `_0xE6AAB897120492D7(*iParam0, "PM_PE_DATABINDING_ENTRY_TYPE_POSSE_ID", &iVar0);` followed by `func_529(iVar0, ...)` which does `POSSE::_0xC08AFF658B2E51DA(&iVar0); if (iVar0 == iParam0)` (:14767). 0 / 1.
- **Repo:** not used.
- **Implement in library:** no: online posse list only.
- **RedM caveats:** out int pointer: `Citizen.PointerValueInt()` pattern; online-only, untested.

### _0xB138CA787F3DD858 (0xB138CA787F3DD858)
- **Listed:** `void _0xB138CA787F3DD858(Any p0, const char* p1, Any p2)`
- **Verified:** `void (int parentContainer (confirmed), const char* fieldName (confirmed), gamerHandle* outHandle (confirmed: `struct<2> /*16*/ sVar0`))`.
- **Name:** unnamed -> `ReadDataGamerHandleFromParent` (reads a gamer-handle field into the caller's 16-byte handle; the pair of `0x422179C7F6AD9304`).
- **Does:** Fills the 16-byte handle from the named field; the player menu then validates it with `NETWORK_IS_HANDLE_VALID`.
- **Struct layout:** 16 bytes, two script fields (`+0x00`, `+0x08`), opaque gamer handle.
- **Evidence:** player_menu.c:6116-6122 `struct<2> /*16*/ func_184(int iParam0, char* sParam1) { struct<2> /*16*/ sVar0; _0xB138CA787F3DD858(iParam0, sParam1, &sVar0); return sVar0; }`. 0 / 1.
- **Repo:** not used.
- **Implement in library:** no: online player-list plumbing; needs a gamer handle buffer and has no use case.
- **RedM caveats:** 16-byte out buffer via InvokeNative; unverified.

### DATABINDING_IS_ENTRY_VALID (0x1E7130793AAAAB8D)
- **Listed:** `BOOL DATABINDING_IS_ENTRY_VALID(Hash entryId)`
- **Verified:** `BOOL (int entry (confirmed: a field, container or list id))`. Returns true while the entry exists in the tree.
- **Name:** accurate. `IsDataEntryValid` (keep the name `DatabindingIsEntryValid`).
- **Does:** Guard before every write/read/removal on a kept handle. Handles go invalid when the owning container is removed (`REMOVE_DATA_ENTRY`) or the app is torn down; scripts check before reuse (`func_963` returns -1 if invalid).
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/net_char_creator.c:35883 `if (!DATABINDING::DATABINDING_IS_ENTRY_VALID(uParam0->f_897[iParam1])) return -1f;` ; script_rel/shop_market.c:27531; role_progression.c:5892 `if (!..._IS_ENTRY_VALID(iParam0->f_2.f_1)) ...`. 1546 / 2514.
- **Repo:** native-lib/client/bind.lua:49 (`== 1`, Lua global), native-playermenu/menu.lua:297, native-hud/render.lua:349, native-lobby/render.lua:185 (`Util.IsTrue`). No mismatch (returns 1/0).
- **Implement in library:** yes: in use.
- **RedM caveats:** returns integer 1/0, not a Lua boolean: use `== 1` or `Util.IsTrue`. Also treat 0/nil handles as invalid before calling (the repo does).

### _DATABINDING_REMOVE_DATA_ENTRY (0x0AE9938D0541F2DA)
- **Listed:** `void _DATABINDING_REMOVE_DATA_ENTRY(Hash entryId)`
- **Verified:** `void (int entry (confirmed))`. Removes the container/list/field entry (children included, as scripts remove a container and then its separate field handles one by one).
- **Name:** accurate. `RemoveDataEntry`.
- **Does:** Deletes an entry from the tree. Game scripts remove every handle they own on cleanup (e.g. 20 entries of one list-row struct then the row container itself).
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/fme_treasure_hunt.c:10850-10866 (`_REMOVE_DATA_ENTRY((uParam0[iVar40])->f_4) ... f_19`, then `(*uParam0)[iVar40]`); fme_wildlife_photographer.c:10475; net_main_tlg_offline.c:69143. 228 / 1219.
- **Repo:** native-lib/client/bind.lua:157, native-playermenu/menu.lua:1169, native-map/render.lua:77 (Lua global). Repo note: "Never remove and re-add a list the UI shows: the UI stays bound to the removed one. Clear it." (docs/notes/game-ui.md:28); roots are removed on stop. Matches.
- **Implement in library:** yes: in use.
- **RedM caveats:** plain global. Guard with `IsEntryValid`; removing an entry the UI is bound to leaves the UI bound to the removed one (repo note).

### _VIRTUAL_COLLECTION_SET_SIZE (0x9DCE9B01A93B58BC)
- **Listed:** `void _VIRTUAL_COLLECTION_SET_SIZE(Any p0, int size)`
- **Verified:** `void (int collectionId (confirmed: the hash parameter of the PAGED_COLLECTION_INITIALIZED/RESET event), int itemCount (confirmed))`.
- **Name:** accurate. `VirtualCollectionSetSize`.
- **Does:** Tells the UI how many rows the list has in total; rows are then pulled with `PAGED_COLLECTION_REQUEST`. Called after counting the shop items (minus filtered ones).
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/shop_general.c:22742 `_VIRTUAL_COLLECTION_SET_SIZE(func_1119(), iVar8);` where `func_1119()` returns `Global_1915643.f_20241.f_3.f_36` (:37573), written by `func_24(sVar3.f_2)` in generic_shop_ui_events.c:186-195 for hashes -120002582 (INITIALIZED) and -114265581 (RESET). 21 / 27.
- **Repo:** native-shop/client/menu/list.lua:300 `VirtualCollectionSetSize(id, List.count)` (Lua global). docs/notes/game-ui.md:102. No mismatch.
- **Implement in library:** yes: in use.
- **RedM caveats:** ints only; call only while `VirtualCollectionExists(id)` is 1.

### _VIRTUAL_COLLECTION_SET_INTEREST_INDEX (0x49A8447533308BCF)
- **Listed:** `void _VIRTUAL_COLLECTION_SET_INTEREST_INDEX(Any p0, int interestIndex)`
- **Verified:** `void (int collectionId (confirmed), int interestIndex (confirmed: 0-based focus/anchor row; the window the UI requests is centered on it))`.
- **Name:** accurate. `VirtualCollectionSetInterestIndex`.
- **Does:** Sets which row the UI should focus/load around. The game calls it when it moves focus (`GENERIC_SHOP_UI_SET_ITEM_LIST_ENTRY_INDEX`). Repo notes: moves focus when the collection is made or reset; on in-place rewrites it left the highlight and counter where they were.
- **Struct layout:** n/a
- **Evidence:** script_rel/shop_barber.c:25164 `_VIRTUAL_COLLECTION_SET_INTEREST_INDEX(func_749(), iParam1);` ; shop_butcher.c:37706; shop_trapper.c:39523. 21 / 26.
- **Repo:** native-shop/client/menu/list.lua:301, 348 (Lua global). docs/notes/game-ui.md:112-118 (write `ItemListEntryIndex` only before the collection exists, only this after).
- **Implement in library:** yes: in use.
- **RedM caveats:** int args; never combine with an `ItemListEntryIndex` write.

### _VIRTUAL_COLLECTION_ITEM_ADD (0x6DCBF187221CF73D)
- **Listed:** `void _VIRTUAL_COLLECTION_ITEM_ADD(Any p0, int index, Hash p2, Any p3)`
- **Verified:** `void (int collectionId (confirmed), int rowIndex (confirmed, 0-based), Hash templateHash (confirmed: a GSUI template, e.g. `GSUI_ITEM_TRAIN_TICKET`, `GSUI_PALETTE_LIST_ITEM`), int itemContainer (confirmed: the row's data container from `_DATABINDING_ADD_DATA_CONTAINER`))`.
- **Name:** accurate-ish; p2 is the row's template hash and p3 the row's data container. Proposed: `VirtualCollectionAddItem(collection, index, templateHash, itemContainer)`.
- **Does:** Supplies one row of the window the UI asked for: binds the row's container and template to an index of the collection. The game also adds the row into a plain list with `_INSERT_UI_ITEM_TO_LIST_FROM_CONTEXT_HASH_ALIAS(listF_58, -1, template, container)` right after (the repo notes the list alone is not needed).
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/shop_general.c:74269 `_VIRTUAL_COLLECTION_ITEM_ADD(func_1119(), iParam2, iVar1, iVar0);` with `iVar1 = func_2737(joaat("GSUI_ITEM_TRAIN_TICKET"))` (template) and `iVar0` the container built by `_ADD_DATA_CONTAINER(uParam0->f_2268.f_59, ...)` (:57645); :74270 `_INSERT_UI_ITEM_TO_LIST_FROM_CONTEXT_HASH_ALIAS(uParam0->f_2268.f_58, -1, iVar1, iVar0)`. 336 / 599 (every shop_* script has ~23 sites).
- **Repo:** native-shop/client/menu/list.lua:407 `VirtualCollectionItemAdd(List.collection, rowIndex, Util.GetHash(template), entry)`. docs/notes/game-ui.md:105. No mismatch.
- **Implement in library:** yes: in use.
- **RedM caveats:** pass the template as an int hash; row container must exist and be filled; only add rows the last `PAGED_COLLECTION_REQUEST` asked for.

### _VIRTUAL_COLLECTION_RESET (0x09D95666ED2B5F60)
- **Listed:** `void _VIRTUAL_COLLECTION_RESET(Any p0)`
- **Verified:** `void (int collectionId (confirmed))`.
- **Name:** accurate. `VirtualCollectionReset`.
- **Does:** Throws all rows away; the UI answers with `PAGED_COLLECTION_RESET` and re-requests windows. The game calls it after `_EXISTS` returned true (shop_horse_shop.c:43040-43043).
- **Struct layout:** n/a
- **Evidence:** script_mp_rel/shop_horse_shop.c:43040-43043 `if (!_VIRTUAL_COLLECTION_EXISTS(func_1266())) return 0; _VIRTUAL_COLLECTION_RESET(func_1266());` ; script_rel/shop_barber.c:39086; script_mp_rel/net_camp.c:41273. 21 / 27.
- **Repo:** native-shop/client/menu/list.lua:360 (`List.Reset`, guarded by `VirtualCollectionExists`); docs/notes/game-ui.md:107.
- **Implement in library:** yes: in use.
- **RedM caveats:** always guard with `VirtualCollectionExists`.

### _VIRTUAL_COLLECTION_EXISTS (0x37963B56755BFB35)
- **Listed:** `Any _VIRTUAL_COLLECTION_EXISTS(Any p0)`
- **Verified:** `BOOL (int collectionId (confirmed))`. True once the UI has made the collection.
- **Name:** accurate. `VirtualCollectionExists`.
- **Does:** Existence guard; scripts call it before reset/size/index calls (and before touching the collection id they stored).
- **Struct layout:** n/a
- **Evidence:** script_rel/shop_bait.c:50613 `if (!_VIRTUAL_COLLECTION_EXISTS(func_1080()))`; script_mp_rel/shop_horse_shop.c:43040; script_rel/shop_post_office.c:36691. 63 / 79.
- **Repo:** native-shop/client/menu/list.lua:287, 334, 347, 360 and menu/nav.lua:1404. **Possible mismatch:** list.lua:287-300 (`local exists = VirtualCollectionExists(id)` then `if exists then`) and :347, :360 (`if VirtualCollectionExists(...) then`) use the result as a Lua truthy value. The repo notes say native booleans come back as 1/0 and `Bind.IsValid` compares `== 1`; if this one returns 0 for "does not exist", `if 0` is true in Lua and the guard always passes. The in-game result (1000-row list scrolls, resets guarded) does not show the false case. Check with `Util.IsTrue`, or log the raw value when the collection is missing.
- **Implement in library:** yes: in use.
- **RedM caveats:** treat as 1/0 (`== 1` / `Util.IsTrue`); the DB return type is `Any`.

---

## Gaps & open questions

- `_DATABINDING_WRITE_DATA_SCRIPT_VARIABLES`: the slot order per template (kinds 0, 8, 0x8000) is only inferred from call shapes; no UI XML or string names the slots, and which values map to which template binding (rating, price, count, color, texture) is unknown. Whether `p0` is an enum or a bit mask (0, 8, 0x8000 are all single bits) is unknown. Behavior with a wrong count/type is untested.
- The by-name write family has no named native for bool-by-hash (0xBFC83DA249BEFCC9), float-from-parent (0x05AC9E1E02975AFB), string reads by hash (0x6329C34BEE5BFF4B); a named by-hash float write is not seen at all (does not exist in this list).
- Read natives never appear as float-from-parent; only `_DATABINDING_READ_FLOAT(entry)` exists.
- Behavior of every write/read on an invalid or non-existent field is not shown by the scripts (guards are always applied first). Whether a `FromParent` write to a missing field is a no-op, adds the field or errors is unknown; repo notes only say "write, never Add".
- The gamer-handle natives (0x422179C7F6AD9304, 0xB138CA787F3DD858): the 16-byte layout is opaque (two 8-byte fields); nothing documents their meaning beyond `NETWORK_HANDLE_FROM_PLAYER`.
- Whether `_DATABINDING_READ_DATA_STRING*` strings are valid beyond the call is not shown; scripts copy at once.
- `VirtualCollectionExists`' raw false value in RedM (0 vs false) and the resulting truthiness in `list.lua` should be checked in game (see Repo note above).
- The collection id: scripts get it from the event's hash parameter (`sVar3.f_2`); the repo notes say it is always `0x65F507F5` so far; the scripts do not hard-code it. Whether more than one live collection can exist at once is unknown.
- `DATABINDING_WRITE_STRING_FROM_PARENT` / `DATABINDING_READ_INT` / `DATABINDING_IS_ENTRY_VALID` have no leading underscore in the DB, so their Lua globals follow the plain PascalCase; only `DatabindingIsEntryValid` is confirmed in game (repo). The other two globals are unverified.
- Per-field type enforcement (does `WRITE_DATA_STRING` on an int field fail?) is unknown.
