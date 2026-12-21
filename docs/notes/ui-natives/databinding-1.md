# DATABINDING, first half (natives 1-42 of 83, natives.txt order)

Scope: `_DATABINDING_GET_DATA_CONTAINER_FROM_PATH` (0x0C827D175F1292F2) through `_DATABINDING_GET_ARRAY_COUNT` (0xD23F5DE04FE717E2). Everything here is an **add / get / list / array** native. The WRITE_*, READ_*, IS_ENTRY_VALID and REMOVE_DATA_ENTRY natives are the second half.

Sources used: decompiled scripts (`script_rel` = story, `script_mp_rel` = online, `_aggregate.c` and `backup/` excluded), `Scripts/*/_freq.csv` for the call counts (shown as story/online), `nativedb/natives.json`, `natives.txt`, the UI XML, and the repo's own notes (`docs/notes/game-ui.md`, `docs/notes/in-game-results.md`, `docs/spec/satchel.md`). No in-game fact in the repo contradicts anything below.

## Namespace overview

The databinding tree is a per-game tree of script-owned data. The UI (XML screens and flows) binds to paths under `ScriptDatastoreRoot` and (for some flows) to named roots. A script builds the tree and keeps the integer **entry id** (handle) each add returns.

- **Entry id**: a script `int`. Every add and get native returns one. 0 or a stale id is invalid (`DATABINDING_IS_ENTRY_VALID`, second half). Scripts store ids in structs and re-add when invalid.
- **Containers** (`ADD_DATA_CONTAINER*`) group fields. A root container is added with parent path `""` (`..._FROM_PATH`), a child with the parent's entry id.
- **Fields** (`ADD_DATA_BOOL/INT/FLOAT/HASH/STRING/GANG_ID/POSSE_ID/...`) are typed values: `(parent entry id, field name, initial value)` -> field entry id. Adding again on the same parent and name is an upsert (repo: `game-ui.md` "Both ways of updating repaint at once"). The returned id is what the WRITE natives take.
- **Name variants**: `X` takes the name as a string, `X_BY_HASH` takes `joaat(name)` (scripts pass either `joaat("FILTER")` or a raw signed hash like `-248239712` for names the compiler could not resolve), `X_FROM_PATH` takes the parent as a dotted path string instead of an entry id (scripts only ever pass `""` = the root). All three families are the same operation; only how the parent/name is addressed differs.
- **UI item lists** (`ADD_UI_ITEM_LIST*`) are the dynamic lists the UI templates draw rows from. A row is a container made with ADD_DATA_CONTAINER, filled with fields, then **inserted** into the list with a template alias (`INSERT_UI_ITEM_TO_LIST_*`). Removing a row from the list (`REMOVE_*`, `CLEAR_BINDING_ARRAY`) only unlists it; scripts remove the row's data entries themselves (`REMOVE_DATA_ENTRY`).
- **Script data lists** (satchel's `satchel_menu_items` etc.): declared by the flow XML as `uiScriptDataListStreamingDependencyResource` (`DataID`, `MaxSize`, `MaxElementsBuiltPerFrame`, flows/satchel_launcher_flow_ymt.xml:187-215). The script gets the list with `GET_DATA_CONTAINER_FROM_PATH`, gets each row with `GET_DATA_CONTAINER_FROM_CHILD_INDEX`, fills it (WRITE_DATA_SCRIPT_VARIABLES, second half), sets the template with `SET_TEMPLATED_UI_ITEM_HASH_ALIAS` and the size with `SET_TEMPLATED_UI_ITEM_LIST_SIZE`.
- **Primitive arrays** (`ADD_HASH_ARRAY`, `ADD_STRING_ARRAY`, `0xD48993...`): a field that holds a growing list of hashes, strings or ints (the char creator's `options`, the player menu's `dynamic_list_item_options`). Filled with the three hash-only add natives (`0x7FC6...`, `0xC900...`, `0x1919...`), read with `0xF47E...` / `0x02B2...`, counted with `GET_ARRAY_COUNT`, cleared with `0x3BF0...`.
- **Index/arg conventions**: all indexes are 0-based; `-1` as an insert index or as the trailing arg of the array adds means "append" (135 of the context-alias insert calls and every call of the three array adds pass `-1`). Hash args are signed 32-bit joaat values, case-insensitive.
- **Common struct shapes**: only two natives take a pointer to a script struct: the string natives (a NUL-terminated `char` buffer, scripts use `char[64]`/`char[8]` locals or literals) and `0x294AF...` (a 16-byte gamer handle, `struct<2>`).
- **RedM side**: named natives exist as PascalCase globals (`DatabindingAddDataBool`, ...). Hash-only natives (`_0x...`) have no global and need `Citizen.InvokeNative(0xHASH, ...)`. A `Hash`-typed param of a global accepts a string and hashes it (the repo's `Bind` passes label keys as strings to `DatabindingAddDataHash`); with `Citizen.InvokeNative` it must be a number (joaat) already. Floats must be Lua floats (`+ 0.0`, `game-ui.md` "Native pitfalls").

Tally: see "Counts" at the end.

Note on counts: `_freq.csv` is the per-native call count of the whole decompile (story/online), as the file gives it.

---

### _DATABINDING_GET_DATA_CONTAINER_FROM_PATH (0x0C827D175F1292F2)
- **Listed:** `Any _DATABINDING_GET_DATA_CONTAINER_FROM_PATH(const char* p0)`
- **Verified:** returns int entry id; `p0` = `const char* path` (confirmed): a root-relative dotted path with no `ScriptDatastoreRoot.` prefix.
- **Name:** accurate (GetDataContainerFromPath).
- **Does:** looks up an existing container or script data list by path and returns its entry id (invalid if it is not there). Used to fetch things the flow or another script created (`"Satchel"`, `"satchel_menu_items"`, `"PassiveIcon"`, `"playerSkillsDatastore"`). Often followed by IS_ENTRY_VALID, then REMOVE_DATA_ENTRY.
- **Struct layout:** n/a (p0 is a plain string).
- **Evidence:** script_mp_rel/satchel_ui_event_handler.c:1665 `Global_1940239.f_11613 = DATABINDING::_DATABINDING_GET_DATA_CONTAINER_FROM_PATH("satchel_menu_items");`; script_mp_rel/net_main_offline.c:145497 `iVar0 = ...FROM_PATH("playerSkillsDatastore"); if (DATABINDING::DATABINDING_IS_ENTRY_VALID(iVar0)) { ..._REMOVE_DATA_ENTRY(iVar0);`; script_rel/satchel_ui_event_handler.c:513. 5 story / 8 online.
- **Repo:** yes: `resources/native-satchel/client/render.lua:146` as `DatabindingGetDataContainerFromPath(list.path)` (checks with `Bind.IsValid`, so it matches). Not used by native-lib `Bind` (which adds rather than looks up).
- **Implement in library:** yes: the only way to reach lists/roots that the game's flow creates (script data lists, game roots); the satchel already needs it.
- **RedM caveats:** global exists; result is an int. Returns an invalid id (not an error) while a flow has not streamed the list in yet, so poll (repo waits frames).

### _DATABINDING_GET_DATA_CONTAINER_FROM_CHILD_INDEX (0x0C827D175F1292F3)
- **Listed:** `Any _DATABINDING_GET_DATA_CONTAINER_FROM_CHILD_INDEX(Hash entryId, int p1)`
- **Verified:** returns int entry id; `entryId` = list / script data list entry id (confirmed, an id, not a Hash); `p1` = int 0-based child index (confirmed).
- **Name:** accurate for the behaviour; the `Hash entryId` type is misleading (it is an entry id int, as everywhere).
- **Does:** returns the container at child index `p1` of a list. For a flow-declared script data list this is the row the script then fills in place; for a UI item list it is the inserted row (the player menu uses it that way). Check the result with IS_ENTRY_VALID (rows stream in over a few frames).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/satchel_ui_event_handler.c:709 `iVar1 = ..._FROM_CHILD_INDEX(Global_1940239.f_11613, Global_1940239.f_11596);`; script_mp_rel/satchel_ui_event_handler.c:17428 (func_529: `iVar0 = ...FROM_CHILD_INDEX(f_11613, f_11594)` then `WRITE_DATA_SCRIPT_VARIABLES(0, iVar1, ...)` then `SET_TEMPLATED_UI_ITEM_HASH_ALIAS`); script_mp_rel/player_menu.c:8806 (guarded by `GET_ARRAY_COUNT(list) >= 1 && index < GET_ARRAY_COUNT(list)` then IS_ENTRY_VALID). 32 story / 20 online.
- **Repo:** yes: `native-satchel/client/render.lua:161`, `native-satchel/client/satchel.lua:665,669` as `DatabindingGetDataContainerFromChildIndex(list, index)` (correct signature; waits up to 100 frames for the row to stream in).
- **Implement in library:** yes: needed for any flow-declared script data list (satchel-style rows).
- **RedM caveats:** global exists; int result. Difference to `_DATABINDING_GET_ITEM_CONTEXT_BY_INDEX` (below) is unknown; both appear on lists whose rows were inserted. Index beyond the list size must be guarded with GET_ARRAY_COUNT (the game does).

### _0xD7DB94AB78E8EBE4 (0xD7DB94AB78E8EBE4)  (listed as _DATABINDING_ADD_DATA_CONTAINER_FROM_PATH_BY_HASH)
- **Listed:** `Any _DATABINDING_ADD_DATA_CONTAINER_FROM_PATH_BY_HASH(const char* p0, Hash p1)`
- **Verified:** returns int entry id; `p0` = `const char* parentPath` ("" = root) (confirmed); `p1` = `Hash name` = joaat of the container name (confirmed).
- **Name:** accurate (the scripts only know it by hash, but the name fits). Wrapper: AddDataContainerFromPathByHash.
- **Does:** hash-named twin of `_DATABINDING_ADD_DATA_CONTAINER_FROM_PATH`: adds (or returns) a root container named by hash. Used for roots such as `HUB_ROOT`, `INVITE_DATA`, `PAUSE_MENU_ROOT`, `HUB_COUPONS_DATA`.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/hub.c:541 `uParam0->f_3[0] = DATABINDING::_0xD7DB94AB78E8EBE4("", joaat("HUB_ROOT"));`; script_mp_rel/pause_menu.c:6592 `..("", joaat("PAUSE_MENU_ROOT"))`; script_rel/short_update.c:28165 `..("", joaat("INVITE_DATA"))`. 1 story / 3 online.
- **Repo:** not used. (`native-lib` adds roots with the string variant.)
- **Implement in library:** no (low): identical to the string variant for names we know; only useful for a root we know by hash alone.
- **RedM caveats:** hash-only in the script naming; RedM global is probably `DatabindingAddDataContainerFromPathByHash` (listed under the DB name), but unverified in game, so call by `Citizen.InvokeNative(0xD7DB94AB78E8EBE4, "", hash, Citizen.ResultAsInteger())`. Pass a number hash.

### _DATABINDING_ADD_DATA_CONTAINER_FROM_PATH (0x0C827D175F1292F4)
- **Listed:** `Hash _DATABINDING_ADD_DATA_CONTAINER_FROM_PATH(const char* p0, const char* p1)`
- **Verified:** returns int entry id (declared Hash, it is an id); `p0` = `const char* parentPath` ("" = root) (confirmed); `p1` = `const char* name` (confirmed).
- **Name:** accurate (AddDataContainerFromPath).
- **Does:** adds a container (a root when `p0` is `""`) and returns its entry id; if it exists the existing one comes back with its contents (repo `game-ui.md`: the tree outlives a resource restart).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/shop_honor_mp.c:15018 `iVar1 = ..._FROM_PATH("", "Catalog");`; script_mp_rel/shop_honor_mp.c:14868 `("", "DynamicCatalogItems")`; script_mp_rel/net_main_offline.c:145504 `iVar1 = ...("", "player")`. 224 story / 455 online (every call passes `""`).
- **Repo:** yes: `native-lib/client/bind.lua:81` (`Bind.GetContainer` top-level path), `native-stats/client/flags.lua:63`; documented in `game-ui.md` ("for a root"). Matches.
- **Implement in library:** yes (already is).
- **RedM caveats:** global exists, int result. Adding a root that exists returns the old one with old rows: clear lists after adding, remove roots on stop (`game-ui.md`).

### _DATABINDING_ADD_DATA_CONTAINER_BY_HASH (0x98BB14345BB68257)
- **Listed:** `Any _DATABINDING_ADD_DATA_CONTAINER_BY_HASH(Any p0, Hash p1)`
- **Verified:** returns int entry id; `p0` = parent entry id (confirmed); `p1` = Hash container name (confirmed).
- **Name:** accurate (AddDataContainerByHash).
- **Does:** same as ADD_DATA_CONTAINER with a hashed name.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/net_main_offline.c:62976 `Global_1940239.f_245.f_7 = DATABINDING::_DATABINDING_ADD_DATA_CONTAINER_BY_HASH(Global_1940239.f_245.f_4, joaat("CURRENT_INVITE_DETAILS"));`; script_mp_rel/net_main_offline.c:63289 `..(.., joaat("MOONSHINE_PROPERTY"))`; script_mp_rel/shop_honor_mp.c:50157 `..(uParam0->f_2268.f_50, -248239712)`. 672 story / 1232 online.
- **Repo:** not used.
- **Implement in library:** no (low): the string variant does the same; only for containers known by hash alone.
- **RedM caveats:** global `DatabindingAddDataContainerByHash` presumably exists (unverified in game). Numeric hash.

### _DATABINDING_ADD_DATA_CONTAINER (0xEB4F9A3537EEABCD)
- **Listed:** `Hash _DATABINDING_ADD_DATA_CONTAINER(Hash entryId, const char* p1)`
- **Verified:** returns int entry id; `entryId` = parent entry id (confirmed; typed Hash but it is an id); `p1` = `const char* name` (confirmed).
- **Name:** accurate (AddDataContainer).
- **Does:** adds a child container under a parent entry and returns its id (the DB comment: "Returns entryId").
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/short_update.c:21429 `uParam0->f_2 = DATABINDING::_DATABINDING_ADD_DATA_CONTAINER(uParam0->f_1, "horseRpgStats");`; script_mp_rel/satchel_ui_event_handler.c:5927 `iVar1 = ..._ADD_DATA_CONTAINER(iParam0, sParam1);` (then ADD_DATA_HASH "label" and INSERT into the list); script_mp_rel/shop_honor_mp.c:25394 `..(iVar31, "price_details")`. 1301 story / 1710 online.
- **Repo:** yes: `native-lib/client/bind.lua:87,101`; `native-stats/client/flags.lua:63`.
- **Implement in library:** yes (already is).
- **RedM caveats:** global exists, int result. Same upsert behaviour as the FROM_PATH variant.

### _DATABINDING_ADD_DATA_BOOL_FROM_PATH (0x37BB86A751148A6A)
- **Listed:** `Any _DATABINDING_ADD_DATA_BOOL_FROM_PATH(const char* p0, const char* p1, BOOL p2)`
- **Verified:** returns int field entry id; `p0` = `const char* parentPath` ("" = root) (confirmed); `p1` = `const char* name` (confirmed); `p2` = `BOOL value` (confirmed).
- **Name:** accurate (AddDataBoolFromPath).
- **Does:** adds/updates a bool field directly under a path-addressed parent (always the root in scripts), returning its id.
- **Struct layout:** n/a.
- **Evidence:** script_rel/laramie1.c:36970 `uParam0->f_13178 = DATABINDING::_DATABINDING_ADD_DATA_BOOL_FROM_PATH("", "bAllowedtoAbandon", false);` (same in rcm_dutch11.c:2137, mob3.c:40585). 248 story / 14 online.
- **Repo:** yes: `native-playermenu/client/menu.lua:1040` (`DatabindingAddDataBoolFromPath("", name, value == true)`), `native-stats/client/flags.lua:65`. Matches.
- **Implement in library:** yes (root-level bool flags; already used).
- **RedM caveats:** global exists; pass a Lua boolean; int result.

### _DATABINDING_ADD_DATA_BOOL_BY_HASH (0xBC95D3AE2ECA70D6)
- **Listed:** `Any _DATABINDING_ADD_DATA_BOOL_BY_HASH(Any p0, Hash p1, BOOL p2)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = Hash field name (confirmed); `p2` = BOOL (confirmed).
- **Name:** accurate (AddDataBoolByHash).
- **Does:** AddDataBool with a hashed name.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/shop_honor_mp.c:52870 `..._BY_HASH(uParam0->f_2268.f_52, 988907979, iParam1 > 1);`; script_mp_rel/fme_wildlife_photographer.c:21374 `...f_38 = ..._BY_HASH(..., 707094655, bVar15);`. 274 story / 532 online.
- **Repo:** not used.
- **Implement in library:** no (low): hash-named twin; only for fields whose names we know by hash only.
- **RedM caveats:** presumed global `DatabindingAddDataBoolByHash` (unverified in game); numeric hash.

### _DATABINDING_ADD_DATA_BOOL (0x58BAA5F635DA2FF4)
- **Listed:** `Any _DATABINDING_ADD_DATA_BOOL(Any p0, const char* p1, BOOL p2)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed); `p2` = `BOOL value` (confirmed).
- **Name:** accurate (AddDataBool).
- **Does:** adds a bool field under a parent entry (or updates it if it exists) and returns its id (kept for later `WRITE_DATA_BOOL`). Bool fields are by far the most called add (5911 story / 12651 online).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/satchel_ui_event_handler.c:664 `DATABINDING::_DATABINDING_ADD_DATA_BOOL(iVar1, "FolderEmpty", bVar2);` (re-adds an existing field each time); script_mp_rel/shop_honor_mp.c:25396 `..(iVar39, "isGoldPrice", bVar38);`; script_mp_rel/satchel_ui_event_handler.c:1670 `Global_1940239.f_11630 = ..._ADD_DATA_BOOL(*uParam0, "PromptSelectEnabled", true);`.
- **Repo:** yes: `native-lib/client/bind.lua:181` (`FIELD_ADDERS.bool = DatabindingAddDataBool`); matches.
- **Implement in library:** yes (already is).
- **RedM caveats:** global exists; int result.

### _DATABINDING_ADD_DATA_INT_BY_HASH (0x267F9527F4350ADE)
- **Listed:** `Any _DATABINDING_ADD_DATA_INT_BY_HASH(Any p0, Hash p1, int p2)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = Hash field name (confirmed); `p2` = int value (confirmed; scripts also pass `joaat(...)` values, which are ints).
- **Name:** accurate (AddDataIntByHash).
- **Does:** AddDataInt with a hashed name.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/shop_honor_mp.c:52808 `..._INT_BY_HASH(uParam0->f_2268.f_50, 1731278865, uParam0->f_2268.f_72);`; script_mp_rel/net_main_offline.c:25684 `...f_11 = ..._INT_BY_HASH(..., -1168469917, 0);`; script_mp_rel/shop_honor_mp.c:55386 `..(*iParam6, -156023664, joaat("BLIPS"));`. 378 story / 567 online.
- **Repo:** not used.
- **Implement in library:** no (low): hash-named twin.
- **RedM caveats:** presumed global (unverified in game); numeric hash.

### _DATABINDING_ADD_DATA_INT (0x307A3247C5457BDE)
- **Listed:** `Any _DATABINDING_ADD_DATA_INT(Any p0, const char* p1, Hash p2)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed); `p2` = **int value** (confirmed; typed `Hash` in natives.txt but scripts pass plain ints: `-1`, `0`, `iParam7`, counts, prices).
- **Name:** accurate name; the listed `Hash p2` type is wrong (should be `int value`).
- **Does:** adds/updates an int field under a parent, returns its id. Used for indexes, prices, counts, colors and enum-like values (4857 story / 10179 online).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/shop_honor_mp.c:25395 `..._ADD_DATA_INT(iVar39, "purchasePrice", iVar37);`; script_mp_rel/net_main_offline.c:110890 `uParam0->f_38 = ..._ADD_DATA_INT(*uParam0, func_2559(30), -1);`; script_mp_rel/fme_wildlife_photographer.c:6795 `..(uParam0->f_3, "teamNameColor", iParam7);`.
- **Repo:** yes: `native-lib/client/bind.lua:182` (`FIELD_ADDERS.int`), `native-shop/client/menu/list.lua:398` (`DatabindingAddDataInt(entry, "ItemIndex", rowIndex + 1)`). Mismatch: none in effect (the repo passes ints; the listed `Hash` type would only matter if a Lua string were passed, which the global would hash). In-game: after a resource restart this call threw (satchel Round 2/2b/3, `in-game-results.md` "Restart still fails in `_DATABINDING_ADD_DATA_INT`"; fixed by writing fields in place and by `Bind.Set` naming the field; reopening works).
- **Implement in library:** yes (already is).
- **RedM caveats:** global exists, int result; pass integers (math.floor). The repo's observed failure after a restart is a thrown Lua error from this native, followed once by a game crash on a tab switch; avoid re-adding fields on rows that are stale after a restart, prefer `WRITE_DATA_INT` on the kept id.

### _DATABINDING_ADD_DATA_FLOAT (0x5154228273ADB9A6)
- **Listed:** `Any _DATABINDING_ADD_DATA_FLOAT(Any p0, const char* p1, float p2)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed); `p2` = `float value` (confirmed).
- **Name:** accurate (AddDataFloat).
- **Does:** adds/updates a float field (layout scales/offsets, progress bars, 0-100 or 0-1 values depending on the field).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/shop_honor_mp.c:43588 `..._ADD_DATA_FLOAT(iVar0, "CatalogPageLayoutScaleY", -0.5f);`; script_mp_rel/shop_honor_mp.c:55147 `..(*iParam2, "Progress", sVar2.f_0);`; script_mp_rel/fme_wildlife_photographer.c:27540 `*uParam1 = ..._ADD_DATA_FLOAT(iParam0, func_1462(iParam2), fParam3);`. 49 story / 122 online.
- **Repo:** yes: `native-lib/client/bind.lua:183`; the `coerce` helper adds `+ 0.0` (float rule).
- **Implement in library:** yes (already is).
- **RedM caveats:** float arg: pass a Lua number with a fractional part (`x + 0.0`); an integer arrives as garbage (`game-ui.md` pitfalls). Int result.

### _DATABINDING_ADD_DATA_HASH_BY_HASH (0x8E173DFB041993C6)
- **Listed:** `Any _DATABINDING_ADD_DATA_HASH_BY_HASH(Any p0, Hash p1, Hash p2)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = Hash field name (confirmed); `p2` = Hash value (confirmed; scripts also pass small ints like `2` and `0`).
- **Name:** accurate (AddDataHashByHash).
- **Does:** AddDataHash with a hashed name (label key / texture / enum hash fields).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/net_main_offline.c:62975 `...f_3 = ..._HASH_BY_HASH(...f_4, joaat("FILTER"), func_4187(0));`; script_mp_rel/net_main_offline.c:62978 `..(.., joaat("TXD"), 0)`; script_mp_rel/shop_honor_mp.c:54531 `..(*iParam4, 1976702369, 2)`. 168 story / 277 online.
- **Repo:** not used.
- **Implement in library:** no (low): hash-named twin.
- **RedM caveats:** presumed global (unverified); numeric hash.

### _DATABINDING_ADD_DATA_HASH (0x8538F1205D60ECA6)
- **Listed:** `Any _DATABINDING_ADD_DATA_HASH(Any p0, const char* p1, Hash p2)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed); `p2` = `Hash value` (confirmed).
- **Name:** accurate (AddDataHash).
- **Does:** adds/updates a field holding a hash: the UI's label-key fields (`itemLabel`, `PromptSelectLabel`, `text`), texture names, color hashes, enums. 0 means "no label".
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/satchel_ui_event_handler.c:1669 `..._ADD_DATA_HASH(*uParam0, "PromptSelectLabel", joaat("SATCHEL_PROMPT_USE") /* GXTEntry: "Use" */);`; script_rel/act_fishing01.c:21613 `..(uVar1, "LureTexture", joaat("FISHING_TYPE_BOBBER"));`; script_mp_rel/shop_honor_mp.c:28163 `..(uParam0->f_1193, "itemLabel", 0);`. 1905 story / 4088 online.
- **Repo:** yes: `native-lib/client/bind.lua:178,179` (kinds `label` and `hash` both use `DatabindingAddDataHash`; label keys go in as strings and the global hashes them). Matches the verified signature.
- **Implement in library:** yes (already is).
- **RedM caveats:** the global hashes a string argument (the repo relies on it, labels work in game). For a number pass the joaat value as a signed or unsigned integer.

### _DATABINDING_ADD_DATA_STRING_FROM_PATH (0xA381DE86EE170C4A)
- **Listed:** `Any _DATABINDING_ADD_DATA_STRING_FROM_PATH(const char* p0, const char* p1, const char* p2)`
- **Verified:** returns int field entry id; `p0` = `const char* parentPath` ("" = root) (confirmed); `p1` = `const char* name` (confirmed); `p2` = `const char* value` (confirmed).
- **Name:** accurate (AddDataStringFromPath).
- **Does:** adds/updates a string field under a path-addressed parent (the root in scripts).
- **Struct layout:** the value is a NUL-terminated string: a literal, or a `char[64]`-style local/global buffer (`&cVarN`, `&(struct.f_16)`), or a `MISC::VAR_STRING(...)` result (a GXT-formatted string).
- **Evidence:** script_mp_rel/net_main_offline.c:145502 `Global_1956862.f_5.f_1 = ..._ADD_DATA_STRING_FROM_PATH("", "playerName", "");`; script_mp_rel/net_gun_for_hire_offline.c:20682 `uParam0->f_2247.f_33 = ...("", "capitaleHudValue", MISC::VAR_STRING(2, "GFH_MISSION_MENU__LEGENDARY_OUTLAW_CAPITALE_HUD_CTX_STRING" /* GXTEntry: "~1~/~2~" */, ...`. 0 story / 5 online.
- **Repo:** yes: `native-hud/client/render.lua:352` (capitale text; same field name as the game), `native-stats/client/render.lua:62`. Matches.
- **Implement in library:** yes (already used).
- **RedM caveats:** global exists; string args are Lua strings; int result. Raw text (the field's own text, not a label key) when the UI binds `RawText`.

### _DATABINDING_ADD_DATA_STRING_BY_HASH (0xEAD09E76E22630C3)
- **Listed:** `Any _DATABINDING_ADD_DATA_STRING_BY_HASH(Any p0, Hash p1, const char* p2)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = Hash field name (confirmed); `p2` = `const char* value` (confirmed).
- **Name:** accurate (AddDataStringByHash).
- **Does:** AddDataString with a hashed name.
- **Struct layout:** the value is a NUL-terminated string, here a `char` buffer (`&cVar0`) or a struct field holding one (`sVar8.f_1`).
- **Evidence:** script_mp_rel/shop_honor_mp.c:54526 `..._BY_HASH(*iParam4, joaat("TEXTURE"), &cVar4);`; script_mp_rel/net_main_offline.c:62977 `...f_1 = ..._BY_HASH(...f_7, joaat("TITLE"), "");`. 84 story / 169 online.
- **Repo:** not used.
- **Implement in library:** no (low): hash-named twin.
- **RedM caveats:** presumed global (unverified); numeric hash; string as a Lua string.

### _DATABINDING_ADD_DATA_STRING (0x617FCA1C5652BBAD)
- **Listed:** `Any _DATABINDING_ADD_DATA_STRING(Any p0, const char* p1, const char* p2)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed); `p2` = `const char* value` (confirmed).
- **Name:** accurate (AddDataString).
- **Does:** adds/updates a string field (raw text, texture dictionary and texture names such as `ammoTextureDictionary`/`ammoTexture`, gamer tags).
- **Struct layout:** a NUL-terminated string (literal, `char` buffer, or a text-builder result).
- **Evidence:** script_mp_rel/shop_honor_mp.c:25386 `..._ADD_DATA_STRING(iVar31, "ammoTextureDictionary", sVar32.f_1);`; script_mp_rel/fme_wildlife_photographer.c:6779 `uParam0->f_4 = ..(uParam0->f_3, "gamerTag", sParam1);`; script_mp_rel/player_menu.c:38757 `..(iVar8, func_58(17), func_1437(cVar13))` (`dynamic_list_item_secondary_raw_text_entry`). 2177 story / 5132 online.
- **Repo:** yes: `native-lib/client/bind.lua:180` (kind `raw`), `native-hud/client/render.lua`, `native-stats/client/render.lua`. Matches.
- **Implement in library:** yes (already is).
- **RedM caveats:** global exists, int result.

### _DATABINDING_ADD_DATA_GANG_ID (0x7D0F2014DB28DD00)
- **Listed:** `Any _DATABINDING_ADD_DATA_GANG_ID(Any p0, const char* p1, Any gangId)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed); `gangId` = int gang id as `GANG::NETWORK_GET_GANG_ID` returns it (inferred: scalar single-word value, `NETWORK_IS_GANG_ID_VALID(uParam0->f_1)` takes the same field).
- **Name:** accurate (AddDataGangId).
- **Does:** adds a field of a gang-id type (online posse / gang rows: the player's gang in lobby lists, `PM_PE_DATABINDING_ENTRY_TYPE_POSSE_GANG_ID` in the player menu). Read back by `_0xE6AAB897120492D6` (second half) and rewritten by `_DATABINDING_WRITE_DATA_GANG_ID`.
- **Struct layout:** n/a (scalar).
- **Evidence:** script_mp_rel/player_menu.c:38770 `DATABINDING::_DATABINDING_ADD_DATA_GANG_ID(iVar8, "PM_PE_DATABINDING_ENTRY_TYPE_POSSE_GANG_ID", uParam1->f_1);`; script_mp_rel/fme_wildlife_photographer.c:21377 `...f_33 = ..._ADD_DATA_GANG_ID(..., func_1146(92), sParam0.f_27.f_2);`; script_rel/startup.c:11260. 1 story / 40 online.
- **Repo:** not used.
- **Implement in library:** no: online gang/posse data only, we have no gang id source and the UI fields it feeds belong to the game's own lobby and player menu.
- **RedM caveats:** no known global use; hash-listed name probably exists as `DatabindingAddDataGangId` (unverified). Int arg/result.

### _DATABINDING_ADD_DATA_POSSE_ID (0x7D0F2014DB28DD01)
- **Listed:** `Any _DATABINDING_ADD_DATA_POSSE_ID(Any p0, const char* p1, Any posseId)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed); `posseId` = int posse id (inferred: read back into an `int` by `_0xE6AAB897120492D7(..., &iVar0)` and passed to `func_529(int, ...)`).
- **Name:** accurate (AddDataPosseId).
- **Does:** adds a posse-id typed field (the player menu's posse list rows).
- **Struct layout:** n/a (scalar).
- **Evidence:** script_mp_rel/player_menu.c:38771 `DATABINDING::_DATABINDING_ADD_DATA_POSSE_ID(iVar8, "PM_PE_DATABINDING_ENTRY_TYPE_POSSE_ID", uParam1->f_2);`; script_mp_rel/player_menu.c:4099 `DATABINDING::_0xE6AAB897120492D7(*iParam0, "PM_PE_DATABINDING_ENTRY_TYPE_POSSE_ID", &iVar0);`. 0 story / 1 online.
- **Repo:** not used.
- **Implement in library:** no: online posse data only, one call site in the whole game.
- **RedM caveats:** untested; int arg.

### _0x294AF5323F44B053 (0x294AF5323F44B053)
- **Listed:** `Any _0x294AF5323F44B053(Any p0, const char* p1, Any p2)`
- **Verified:** returns int field entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed); `p2` = pointer to a 16-byte network gamer handle (confirmed shape).
- **Name:** unnamed -> `AddDataGamerHandle` (the field name it is always called with is `dynamic_list_item_player_gamer_handle`).
- **Does:** adds a field holding a gamer handle (a player's online identity) to a dynamic list row, so the UI can show the player card / do player actions on the row. Called with the real handle when `NETWORK_IS_HANDLE_VALID`, else with an empty default.
- **Struct layout:** `struct<2> /*16*/` gamer handle: bytes 0-7 = f_0 and bytes 8-15 = f_1 (opaque; filled by `NETWORK::NETWORK_HANDLE_FROM_PLAYER(player, &handle)` or copied with `_COPY_MEMORY(&dst, &src, 2)` = two script words).
- **Evidence:** script_mp_rel/player_menu.c:51203 `uParam0->f_37 = DATABINDING::_0x294AF5323F44B053(*uParam0, func_58(32), &sVar0);` where `func_58(32)` = `"dynamic_list_item_player_gamer_handle"`; script_mp_rel/net_main_offline.c:110883-110889 (`NETWORK_IS_HANDLE_VALID(&(sParam10.f_79))` -> `_COPY_MEMORY(&sVar0, &(sParam10.f_79), 2)`, else `sVar0 = { func_1431() /*2*/ }` with `struct<2> /*16*/ func_1431()`); `NETWORK_HANDLE_FROM_PLAYER(Player, Any* gamerHandle)` in nativedb. 0 story / 4 online.
- **Repo:** not used.
- **Implement in library:** no: needs a handle from `NetworkHandleFromPlayer` and only feeds the game's player menu rows; no field of ours takes it.
- **RedM caveats:** no Lua global; `Citizen.InvokeNative(0x294AF5323F44B053, parent, name, handleBuffer, Citizen.ResultAsInteger())` with a 16-byte (or larger, safe) buffer filled by `NetworkHandleFromPlayer`. Untested; a wrong buffer risks a heap fault (cf. the blob warning in `game-ui.md`).

### _DATABINDING_ADD_UI_ITEM_LIST_FROM_PATH (0xDB5B9A474148F699)
- **Listed:** `Any _DATABINDING_ADD_UI_ITEM_LIST_FROM_PATH(const char* p0, const char* p1)`
- **Verified:** returns int list entry id; `p0` = `const char* parentPath` ("" = root) (confirmed); `p1` = `const char* name` (confirmed).
- **Name:** accurate (AddUiItemListFromPath).
- **Does:** adds a UI item list (dynamic list the UI draws rows from) at a path-addressed parent (root) and returns its id.
- **Struct layout:** n/a.
- **Evidence:** script_rel/map_app_event_handler.c:100 `uParam0->f_8 = DATABINDING::_DATABINDING_ADD_UI_ITEM_LIST_FROM_PATH("", "MapFocus");`; script_mp_rel/virtualization_unit_test_support.c:12 `iLocal_1 = ...("", "VirtualizationUnitTestData");`. 2 story / 2 online.
- **Repo:** yes: `native-lib/client/bind.lua:77` (root lists marked with `Bind.MarkList`). Matches.
- **Implement in library:** yes (already is; root lists).
- **RedM caveats:** global exists, int result. Never remove and re-add a list the UI shows (the UI stays bound to the removed one); clear it with `ClearBindingArray` (`game-ui.md`).

### _DATABINDING_ADD_UI_ITEM_LIST_BY_HASH (0x3C7799283325181B)
- **Listed:** `Any _DATABINDING_ADD_UI_ITEM_LIST_BY_HASH(Any p0, Hash p1)`
- **Verified:** returns int list entry id; `p0` = parent entry id (confirmed); `p1` = Hash list name (confirmed).
- **Name:** accurate (AddUiItemListByHash).
- **Does:** AddUiItemList with a hashed name; used by every shop script for its second list (`924730110`) and for the invite data list (`904318604`).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/shop_honor_mp.c:50145 `uParam0->f_2268.f_60 = ..._BY_HASH(uParam0->f_2268.f_50, 924730110);`; script_rel/short_update.c:28167 `Global_1935689.f_1225.f_3 = ..._BY_HASH(Global_1935689.f_1225.f_2, 904318604);`; script_mp_rel/net_main_offline.c:62983. 22 story / 36 online.
- **Repo:** not used.
- **Implement in library:** no (low): twin of the string variant.
- **RedM caveats:** presumed global (unverified); numeric hash.

### _DATABINDING_ADD_UI_ITEM_LIST (0xFE74FA57E0CE6824)
- **Listed:** `Any _DATABINDING_ADD_UI_ITEM_LIST(Any p0, const char* p1)`
- **Verified:** returns int list entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed; sometimes a built `char` buffer, e.g. `&cVar0`).
- **Name:** accurate (AddUiItemList).
- **Does:** adds a UI item list under a parent and returns its id. The list's rows are added with the INSERT natives, counted with GET_ARRAY_COUNT, unlisted with REMOVE/CLEAR.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/shop_honor_mp.c:38138 `uParam0->f_2268.f_58 = ..._ADD_UI_ITEM_LIST(uParam0->f_2268.f_50, "ItemList");` (re-added only when the old id is invalid, else cleared); script_mp_rel/shop_honor_mp.c:14871 `..(uParam0->f_273, "DynamicCatalogItemsArray")`; script_mp_rel/weapon_locker.c:406 `..(uParam0->f_2, "weapon_list")`. 208 story / 309 online.
- **Repo:** yes: `native-lib/client/bind.lua:83`; catalog uses `DynamicCatalogItems.DynamicCatalogItemsArray`. Matches.
- **Implement in library:** yes (already is).
- **RedM caveats:** global exists, int result. Game pattern: if the id is still valid, clear instead of re-adding (same as the repo's `game-ui.md` rule).

### _DATABINDING_INSERT_UI_ITEM_TO_LIST_FROM_CONTEXT_STRING_ALIAS (0x5859E970794D92F3)
- **Listed:** `void ..._FROM_CONTEXT_STRING_ALIAS(Any p0, int index, const char* p2, Any p3)`
- **Verified:** void; `p0` = list entry id (confirmed); `index` = int 0-based insert position, `-1` appends (confirmed); `p2` = `const char* templateAlias` = the UI template name, e.g. `"pause_info_panel_list"` (confirmed); `p3` = entry id of the row's data container, the "context" (confirmed).
- **Name:** accurate.
- **Does:** inserts a row into a UI item list: the UI instantiates the named template with `p3` as its data context. Re-inserting a row that is already listed requires removing it first (the game removes by context then inserts; see REMOVE_BINDING_ARRAY_ITEM_BY_DATA_CONTEXT_ID).
- **Struct layout:** n/a.
- **Evidence:** script_rel/laramie1.c:55141 `..._FROM_CONTEXT_STRING_ALIAS(Global_1954819.f_5.f_1, iParam0, "pause_info_panel_list", Global_1954819.f_5.f_2[iParam0 /*36*/]);`; script_mp_rel/shop_honor_mp.c:42506 `..(uParam1->f_4.f_8[iVar11], iVar14, "content_page_list_item", uParam1->f_4.f_11[iVar10]);`; script_mp_rel/fme_wildlife_photographer.c:34664 (`GET_ITEM_CONTEXT_BY_INDEX` != ctx -> REMOVE...BY_DATA_CONTEXT_ID -> insert at that index). 562 story / 406 online.
- **Repo:** yes: `native-lib/client/bind.lua:149` (`Bind.Insert`, passes `index or -1`), tests `tests/mocks/databinding.lua`. Matches; `docs/notes/game-ui.md` lists it.
- **Implement in library:** yes (already is).
- **RedM caveats:** global exists; no return value. Index is 0-based.

### _DATABINDING_INSERT_UI_ITEM_TO_LIST_FROM_CONTEXT_HASH_ALIAS (0xEE97A05C05F16E41)
- **Listed:** `void ..._FROM_CONTEXT_HASH_ALIAS(Any p0, int index, Hash p2, Any p3)`
- **Verified:** void; `p0` = list entry id (confirmed); `index` = int, `-1` appends (confirmed); `p2` = `Hash templateAlias` = joaat of the template name (confirmed); `p3` = row container entry id (confirmed).
- **Name:** accurate.
- **Does:** same as the string-alias variant, with the template given as a hash (scripts compute it with `joaat(...)` or look it up via a helper).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/satchel_ui_event_handler.c:5929 `..._FROM_CONTEXT_HASH_ALIAS(iParam0, -1, -1287062382, iVar1);` (iVar1 = container with a `label` hash); script_mp_rel/shop_honor_mp.c:70752 `..(uParam0->f_2268.f_58, iParam2, iVar1, iVar0);` where `iVar1 = func_2609(joaat("GSUI_BUSINESS_MENU_OPTION"))`. 410 story / 693 online.
- **Repo:** yes: `docs/notes/game-ui.md` names `DatabindingInsertUiItemToListFromContext{Hash,String}Alias`; the Lua code uses only the String variant (`bind.lua:149`).
- **Implement in library:** yes (cheap; useful when a template is known by hash only, e.g. the shop's per-option templates).
- **RedM caveats:** global (documented in `game-ui.md`); a Lua string passed as the alias is hashed by the global. No return value.

### _DATABINDING_INSERT_UI_ITEM_TO_LIST_FROM_PATH_STRING_ALIAS (0x5740774F608E4FC8)
- **Listed:** `void ..._FROM_PATH_STRING_ALIAS(Any p0, Any p1, const char* p2, Any p3)`
- **Verified:** void; `p0` = list entry id (confirmed); `p1` = int index (confirmed: page layer number); `p2` = `const char* templateAlias` (confirmed); `p3` = `const char* rowPath`, the row's absolute path as a string including the `ScriptDatastoreRoot.` prefix (confirmed).
- **Name:** accurate (the path names the row instead of an entry id).
- **Does:** inserts a row into a UI item list, addressing the row's data context by path instead of by entry id.
- **Struct layout:** p3 is a `char[64]` buffer built by the script (`StringCopy(&cVar1, "ScriptDatastoreRoot.DynamicCatalogItems.Page_", 64); StringConCat(&cVar1, &cVar9, 64)`); p2 is a switch-assigned template name (`"content_page_double"`, `"image_page"`, `"nine_items"`, `"template_type_1"` ...).
- **Evidence:** script_mp_rel/shop_honor_mp.c:29726 `..._FROM_PATH_STRING_ALIAS(uParam0->f_277, iParam2, sVar0, &cVar1);`; script_mp_rel/shop_honor_mp.c:29671 `StringCopy(&cVar1, "ScriptDatastoreRoot.DynamicCatalogItems.Page_", 64);`; the same call in shop_fence.c:28551, shop_general.c:27965. 20 story / 24 online (all catalog pages).
- **Repo:** yes: `native-catalog/client/sheets.lua:60` `DatabindingInsertUiItemToListFromPathStringAlias(Bind.GetContainer(Pages.LIST), layer, template, "ScriptDatastoreRoot." .. path)`. Matches; catalog works in game (Catalog & gunsmith 1-3).
- **Implement in library:** yes (already used; the catalog page list needs it).
- **RedM caveats:** global exists; strings are Lua strings; no return value.

### _0x6318FB3BE37E11B3 (0x6318FB3BE37E11B3)  (listed as _DATABINDING_REMOVE_UI_ITEM_FROM_LIST_BY_INDEX)
- **Listed:** `void _DATABINDING_REMOVE_UI_ITEM_FROM_LIST_BY_INDEX(Hash entryId, int index)`
- **Verified:** void; `entryId` = list entry id (confirmed; an id, not a Hash); `index` = int 0-based position (confirmed).
- **Name:** accurate (script uses it as a hash-only name; the DB name and its comment "Remove a UI item from its list by index" match). Wrapper: RemoveUiItemFromListByIndex.
- **Does:** unlists the row at `index`; the game removes from the end backwards (`count-1` down to the first stale index) and re-inserts, and re-lays out catalog pages by removing indexes 1,0 or 3,2 then re-adding.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/fme_wildlife_photographer.c:28610-28616 `iVar3 = (..._GET_ARRAY_COUNT(uParam0->f_142) - 1); ... while (iVar18 >= iVar0) { DATABINDING::_0x6318FB3BE37E11B3(uParam0->f_142, iVar18); iVar18 = (iVar18 + -1);`; script_mp_rel/shop_honor_mp.c:15439-15440 `..(uParam0->f_277, 1); ..(uParam0->f_277, 0);`. 106 story / 175 online.
- **Repo:** not used (the repo clears whole lists or removes by container).
- **Implement in library:** yes: lets a list drop trailing rows without clearing and rebuilding (cheaper redraws); needs InvokeNative.
- **RedM caveats:** script name is hash-only; the nativedb/DB name may not have a RedM global (cf. "some natives the database names have no RedM global"): use `Citizen.InvokeNative(0x6318FB3BE37E11B3, list, index)`. Removing the row does not delete its data entries.

### _DATABINDING_REMOVE_BINDING_ARRAY_ITEM_BY_DATA_CONTEXT_ID (0xF68B1726EAF7B285)
- **Listed:** `void ..._BY_DATA_CONTEXT_ID(Any p0, Hash entryId)`
- **Verified:** void; `p0` = list entry id (confirmed); `entryId` = entry id of the row's data container, the context id as inserted (confirmed; typed Hash).
- **Name:** accurate.
- **Does:** unlists the row whose context is that container, wherever it sits. It does not destroy the container: scripts follow with `_DATABINDING_REMOVE_DATA_ENTRY` when they want it gone.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/fme_wildlife_photographer.c:12475-12477 `..._BY_DATA_CONTEXT_ID(Global_1940239.f_245.f_5, iParam0); func_920(iParam0); DATABINDING::_DATABINDING_REMOVE_DATA_ENTRY(iParam0);`; script_mp_rel/shop_honor_mp.c:93807 (loop with `GET_ITEM_CONTEXT_BY_INDEX == bParam1->f_8` -> this -> REMOVE_DATA_ENTRY). 20 story / 131 online.
- **Repo:** not used; `Bind.Remove` removes the entry only (`DatabindingRemoveDataEntry`).
- **Implement in library:** yes: the right way to delete one row of a live list (repo has none yet).
- **RedM caveats:** global `DatabindingRemoveBindingArrayItemByDataContextId` presumably exists (unverified in game). Order matters: unlist first, then remove the data entry.

### _DATABINDING_CLEAR_BINDING_ARRAY (0xA1F15C1D03DF802D)
- **Listed:** `void _DATABINDING_CLEAR_BINDING_ARRAY(Hash entryId)`
- **Verified:** void; `entryId` = list entry id (confirmed).
- **Name:** accurate (but "binding array" = UI item list).
- **Does:** unlists all rows of the list. It does not remove the rows' data entries (the game's cleanup removes every row's entry with `REMOVE_DATA_ENTRY` itself, before or around this call).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/shop_honor_mp.c:38143 (`if (!IS_ENTRY_VALID(list)) list = ADD_UI_ITEM_LIST(...); else { func_428(...); CLEAR_BINDING_ARRAY(list); }`); script_rel/braithwaites2.c:74003-74006 `while (...) { REMOVE_DATA_ENTRY(Global_1911643.f_5[iVar0 /*3*/]); ...} DATABINDING::_DATABINDING_CLEAR_BINDING_ARRAY(Global_1911643.f_4);`. 260 story / 369 online.
- **Repo:** yes: `native-lib/client/bind.lua:129` (`Bind.ClearList`); `game-ui.md`: "clear every list right after adding it". Matches.
- **Implement in library:** yes (already is).
- **RedM caveats:** global exists; no return value. Clear, never remove-and-readd, a list the UI shows.

### _DATABINDING_GET_ITEM_CONTEXT_BY_INDEX (0xE96D7F9FEFCC105F)
- **Listed:** `Any _DATABINDING_GET_ITEM_CONTEXT_BY_INDEX(Any p0, int index)`
- **Verified:** returns int entry id of the row container (the context) at `index`; `p0` = list entry id (confirmed); `index` = int 0-based (confirmed).
- **Name:** accurate.
- **Does:** returns the context (data container) of the row at a position in a UI item list; the game compares it to its own ids to decide whether to re-insert, and scans positions with `GET_ARRAY_COUNT` to find a row by id or by a bool field.
- **Struct layout:** n/a.
- **Evidence:** script_rel/laramie1.c:55135 `iVar0 = ..._GET_ITEM_CONTEXT_BY_INDEX(Global_1954819.f_5.f_1, iParam0); if (iVar0 == Global_1954819.f_5.f_2[iParam0 /*36*/]) return;` (guarded by `GET_ARRAY_COUNT(list) > iParam0`); script_mp_rel/shop_honor_mp.c:37399 `iVar5 = ...(uParam0->f_2268.f_58, iVar2); if (!IS_ENTRY_VALID(iVar5)) return false;`. 647 story / 568 online.
- **Repo:** not used (satchel uses `GetDataContainerFromChildIndex` for the script data list).
- **Implement in library:** yes: needed to find which row sits where (focus lookups, in-place re-inserts).
- **RedM caveats:** global presumably `DatabindingGetItemContextByIndex` (unverified in game). Relation to `GET_DATA_CONTAINER_FROM_CHILD_INDEX` unknown: both are used on inserted-row lists; the first is the game's choice for "inserted by context", the second for script-data-list rows. Guard `index < GET_ARRAY_COUNT`.

### _DATABINDING_SET_TEMPLATED_UI_ITEM_LIST_SIZE (0xFE74FA57E0CE6825)
- **Listed:** `void ..._SET_TEMPLATED_UI_ITEM_LIST_SIZE(Any p0, int p1)`
- **Verified:** void; `p0` = script data list entry id (from `GET_DATA_CONTAINER_FROM_PATH`) (confirmed); `p1` = int `count`, the number of rows now in use (confirmed).
- **Name:** accurate (SetTemplatedUiItemListSize).
- **Does:** sets how many rows of a flow-declared script data list are live (the XML gives `MaxSize`, e.g. 448 for the satchel grid, 11 tabs, 130 folder rows). The game sets it to 0 first, then fills rows, then sets the real count.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/satchel_ui_event_handler.c:610 `..._SET_TEMPLATED_UI_ITEM_LIST_SIZE(Global_1940239.f_11614, Global_1940239.f_11595);` (count f_11595 = 0 right before); script_rel/satchel_ui_event_handler.c:570; flows/satchel_launcher_flow_ymt.xml:187-215 (`uiScriptDataListStreamingDependencyResource`, `MaxSize`). 29 story / 7 online.
- **Repo:** yes: `native-satchel/client/render.lua:190,210` (0, then `count`). Matches.
- **Implement in library:** yes (already used by the satchel; any flow-declared script data list needs it).
- **RedM caveats:** global exists; no return; the list must be the streamed script data list, not a UI item list.

### _DATABINDING_SET_TEMPLATED_UI_ITEM_HASH_ALIAS (0x0AE7138D0541F2DE)
- **Listed:** `void ..._SET_TEMPLATED_UI_ITEM_HASH_ALIAS(Any p0, int p1, Hash p2)`
- **Verified:** void; `p0` = script data list entry id (confirmed); `p1` = int row index (confirmed); `p2` = `Hash templateAlias`, joaat of the row template (confirmed, scripts pass `joaat("INVENTORY_ITEM")` / `joaat("FOLDER_ITEM")`).
- **Name:** accurate (SetTemplatedUiItemHashAlias).
- **Does:** picks which template (row type) the row at an index uses in a script data list (e.g. a folder tile vs an item tile). Written after the row's fields (WRITE_DATA_SCRIPT_VARIABLES).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/satchel_ui_event_handler.c:17435 `..._SET_TEMPLATED_UI_ITEM_HASH_ALIAS(Global_1940239.f_11613, Global_1940239.f_11594, iParam0);` with callers `func_529(joaat("FOLDER_ITEM"), ...)` at :9626 and `func_529(joaat("INVENTORY_ITEM"), ...)` at :9630. 13 story / 2 online.
- **Repo:** yes: `native-satchel/client/render.lua:203` (`DatabindingSetTemplatedUiItemHashAlias(list, index - 1, template)`, template a string the global hashes).
- **Implement in library:** yes (already used).
- **RedM caveats:** global exists; the global hashes a template string. 0-based index.

### _0xD48993A61938C64D (0xD48993A61938C64D)
- **Listed:** `Any _0xD48993A61938C64D(Any p0, const char* p1)`
- **Verified:** returns int array entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name`, always `"options"` in the char creator (confirmed).
- **Name:** unnamed -> `AddIntArray` (it is the int sibling of `ADD_HASH_ARRAY` / `ADD_STRING_ARRAY`; inferred from `GET_ARRAY_COUNT` and the int-valued `0x1919...` fills on arrays made with it).
- **Does:** adds an `options` array field (the character creator's `skin_tone` options) that holds ints. Filled with `_0x1919D59E60FD516E` (append an int), read with `_0x02B21B6BEEDD83CC`, counted with GET_ARRAY_COUNT.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/net_char_creator.c:18846 `uParam0->f_897[iParam1] = DATABINDING::_0xD48993A61938C64D(uParam0->f_897[35], "options");` (parent 35 = `skin_tone` container); script_mp_rel/net_char_creator.c:29423 (`0x1919(array, iVar12, -1)` on the same array ids). 0 story / 6 online (char creator only).
- **Repo:** not used.
- **Implement in library:** no: char-creator specific; we have no UI that binds an int array.
- **RedM caveats:** no global; `Citizen.InvokeNative(0xD48993A61938C64D, parent, name, Citizen.ResultAsInteger())`. Untested.

### _DATABINDING_ADD_HASH_ARRAY (0x52F5F08278EA5D75)
- **Listed:** `Any _DATABINDING_ADD_HASH_ARRAY(Any p0, const char* p1)`
- **Verified:** returns int array entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed).
- **Name:** accurate (AddHashArray).
- **Does:** adds an array field of hashes (label keys / clothing item hashes) under a parent; used for a dynamic list row's `options` when its options are label hashes, and the char creator's `body_build`, hair/beard `options`. Append with `_0x7FC60C94C83C5CD7`, read with `_0xF47E33F8D2523825`.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/net_main_offline.c:149267 `if (sParam10.f_30) { uParam0->f_20 = ..._ADD_HASH_ARRAY(*uParam0, func_2559(35)); } else { ..._ADD_STRING_ARRAY(...)`; script_mp_rel/net_char_creator.c:18882 `..._ADD_HASH_ARRAY(uParam0->f_897[47], "options");` (`body_build`); script_rel/main.c:34353. 3 story / 36 online.
- **Repo:** not used.
- **Implement in library:** yes (low): value-selector rows (the dynamic list's "options" stepper) are a likely future UI; no current use.
- **RedM caveats:** presumed global `DatabindingAddHashArray` (unverified in game).

### _DATABINDING_ADD_STRING_ARRAY (0x1B23E0627BDBFE85)
- **Listed:** `Any _DATABINDING_ADD_STRING_ARRAY(Any p0, const char* p1)`
- **Verified:** returns int array entry id; `p0` = parent entry id (confirmed); `p1` = `const char* name` (confirmed).
- **Name:** accurate (AddStringArray).
- **Does:** adds an array field of strings. Same field name as the hash array (`func_2559(35)`, i.e. `dynamic_list_item_options`-style), chosen by a per-row flag: hashes when the row uses label keys, strings otherwise. Append with `_0xC900CEC8A172375B`.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/net_main_offline.c:149271 `uParam0->f_20 = ..._ADD_STRING_ARRAY(*uParam0, func_2559(35));`; script_rel/pause_menu_replay_launcher.c:105968; script_rel/main.c:34357. 3 story / 3 online.
- **Repo:** not used.
- **Implement in library:** yes (low): paired with the hash array for steppers.
- **RedM caveats:** presumed global (unverified).

### _0x1919D59E60FD516E (0x1919D59E60FD516E)
- **Listed:** `void _0x1919D59E60FD516E(Any p0, int p1, int p2)`
- **Verified:** void; `p0` = int array entry id (confirmed); `p1` = int value to add (confirmed: the loop index `iVar12`); `p2` = int position, always `-1` = append (confirmed).
- **Name:** unnamed -> `AddIntArrayItem` (or `InsertIntIntoArray`).
- **Does:** appends an int to an int array made with `0xD48993...`; the char creator fills the `skin_tone` options with the indexes of the tones that are available.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/net_char_creator.c:29423 `DATABINDING::_0x1919D59E60FD516E(uParam0->f_897[iVar2], iVar12, -1);` (after `_0x3BF0767CF33FCC88(uParam0->f_897[iVar2])`, i.e. clear then re-add). 0 story / 1 online. The same shape `(array, value, -1)` appears for `0x7FC6...` (hash, 34 calls) and `0xC900...` (string, 1 call), which pins `-1` as append.
- **Repo:** not used.
- **Implement in library:** no: char creator only.
- **RedM caveats:** no global; `Citizen.InvokeNative(0x1919D59E60FD516E, array, value, -1)`. Untested.

### _0x7FC60C94C83C5CD7 (0x7FC60C94C83C5CD7)
- **Listed:** `void _0x7FC60C94C83C5CD7(Any p0, Hash p1, int p2)`
- **Verified:** void; `p0` = hash array entry id (confirmed); `p1` = `Hash value` to append (confirmed: label keys such as `-1272839496 /* "Raised" */`, `MISC::GET_HASH_KEY(...)`); `p2` = int position, `-1` = append (confirmed: always `-1`).
- **Name:** unnamed -> `AddHashArrayItem`.
- **Does:** appends a hash to a hash array (made with `ADD_HASH_ARRAY`): the option labels of a lobby/player-menu stepper row (target wins, roles, toggles Raised/Lowered).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/net_main_offline.c:110490 `DATABINDING::_0x7FC60C94C83C5CD7(Global_1940239.f_1556.f_2385.f_6.f_20, -1272839496 /* GXTEntry: "Raised" */, -1);`; script_mp_rel/net_mc_vs_mission_intro.c:49370 `..(uParam0->f_1.f_20, func_1959(iVar43), -1);` in a `while (iVar42 < 5)` loop followed by `WRITE_DATA_INT(uParam0->f_1.f_26, (iVar42 - 1))` (the selected index). 0 story / 34 online.
- **Repo:** not used.
- **Implement in library:** yes (low): the way to give a stepper row its option labels, if we build one (needs the dynamic list row template).
- **RedM caveats:** no global; `Citizen.InvokeNative(0x7FC60C94C83C5CD7, array, hash, -1)`; hash as a number (joaat does not convert here).

### _0xC900CEC8A172375B (0xC900CEC8A172375B)
- **Listed:** `void _0xC900CEC8A172375B(Any p0, const char* p1, int p2)`
- **Verified:** void; `p0` = string array entry id (confirmed); `p1` = `const char* value` to append (confirmed: `func_1189(&(Global_3145858...))` returns the role name); `p2` = int position, `-1` = append (confirmed).
- **Name:** unnamed -> `AddStringArrayItem`.
- **Does:** appends a string to a string array (the Roles stepper: one entry per role available to the bit set in the mission's role mask).
- **Struct layout:** `p1` is a NUL-terminated string (returned by a script helper).
- **Evidence:** script_mp_rel/net_mc_vs_mission_intro.c:28835 `DATABINDING::_0xC900CEC8A172375B(uParam0->f_61.f_31.f_20, func_1189(&(Global_3145858.f_49539[iVar4 /*116*/])), -1);` right after `_0x3BF0767CF33FCC88(uParam0->f_61.f_31.f_20)` (clear then refill). 0 story / 1 online.
- **Repo:** not used.
- **Implement in library:** no (low): one call site; strings steppers can use the hash variant with label keys.
- **RedM caveats:** no global; `Citizen.InvokeNative(0xC900CEC8A172375B, array, "text", -1)`.

### _0x02B21B6BEEDD83CC (0x02B21B6BEEDD83CC)
- **Listed:** `Any _0x02B21B6BEEDD83CC(Hash entryId, int p1)`
- **Verified:** returns int; `entryId` = int array entry id (confirmed; an id); `p1` = int 0-based index (confirmed).
- **Name:** unnamed -> `GetIntArrayItem`.
- **Does:** reads the int at an index of an int array. The char creator loops `0 .. GET_ARRAY_COUNT(array)-1` comparing it with the wanted tone value to find its position.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/net_char_creator.c:29643 `iVar7 = DATABINDING::_0x02B21B6BEEDD83CC(iVar4, iVar6); if (iVar7 == iParam1) { func_786(uParam0, 113, iVar6); }` with `iVar5 = DATABINDING::_DATABINDING_GET_ARRAY_COUNT(iVar4)` as the bound. 0 story / 1 online. Pairing with `0xD48993` (int array) is inferred, not shown.
- **Repo:** not used.
- **Implement in library:** no: char creator only.
- **RedM caveats:** no global; `Citizen.InvokeNative(0x02B21B6BEEDD83CC, array, index, Citizen.ResultAsInteger())`. Out-of-range index behaviour unknown; guard with the count.

### _0xF47E33F8D2523825 (0xF47E33F8D2523825)
- **Listed:** `Any _0xF47E33F8D2523825(Any p0, int p1)`
- **Verified:** returns int (a Hash); `p0` = hash array entry id (confirmed); `p1` = int 0-based index (confirmed).
- **Name:** unnamed -> `GetHashArrayItem`.
- **Does:** reads the hash at an index of a hash array (clothing item hashes of the creator's `body_build`, hair and beard `options` arrays; the result is compared with `joaat("CLOTHING_ITEM_HAIR_NONE")` etc.).
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/net_char_creator.c:29218 `iVar3 = DATABINDING::_0xF47E33F8D2523825(uParam0->f_897[98], iVar2); if (iVar3 == joaat("CLOTHING_ITEM_HAIR_NONE") || iVar3 == joaat("CUSTOM_CREATOR_REROLL_OPTION"))`; script_mp_rel/net_char_creator.c:29337 (`body_build` options, index clamped with `GET_ARRAY_COUNT`). 0 story / 4 online.
- **Repo:** not used.
- **Implement in library:** no (low): reading back what we added is possible from our own Lua tables.
- **RedM caveats:** no global; `Citizen.InvokeNative(0xF47E33F8D2523825, array, index, Citizen.ResultAsInteger())`.

### _0x3BF0767CF33FCC88 (0x3BF0767CF33FCC88)
- **Listed:** `void _0x3BF0767CF33FCC88(Hash entryId)`
- **Verified:** void; `entryId` = array or list entry id (confirmed).
- **Name:** unnamed -> `ClearArray` (clears an array's items; relation to `CLEAR_BINDING_ARRAY` unknown, see below).
- **Does:** empties an array so it can be refilled: called on hash arrays and string arrays right before the append loop, once right after `ADD_UI_ITEM_LIST` (weapon locker's `weapon_list`), and on int arrays in the char creator.
- **Struct layout:** n/a.
- **Evidence:** script_mp_rel/net_mc_vs_mission_intro.c:28825 `DATABINDING::_0x3BF0767CF33FCC88(uParam0->f_61.f_31.f_20); ... while (...) { ..._0xC900CEC8A172375B(..f_20, ..., -1);`; script_mp_rel/weapon_locker.c:411 `uParam0->f_2.f_1 = ..._ADD_UI_ITEM_LIST(uParam0->f_2, "weapon_list"); if (IS_ENTRY_VALID(...)) { ..._0x3BF0767CF33FCC88(uParam0->f_2.f_1); }`; script_mp_rel/net_char_creator.c:29417 (before `0x1919` appends). 1 story / 18 online.
- **Repo:** not used.
- **Implement in library:** no (low): `ClearBindingArray` covers lists; arrays are not built by us.
- **RedM caveats:** no global; `Citizen.InvokeNative(0x3BF0767CF33FCC88, array)`. Unknown whether it differs from `_DATABINDING_CLEAR_BINDING_ARRAY` (which the same scripts also call on lists); do not substitute without a test.

### _DATABINDING_GET_ARRAY_COUNT (0xD23F5DE04FE717E2)
- **Listed:** `Any _DATABINDING_GET_ARRAY_COUNT(Hash entryId)`
- **Verified:** returns int count; `entryId` = list or array entry id (confirmed; an id, not a Hash).
- **Name:** accurate (GetArrayCount).
- **Does:** returns how many items a UI item list or primitive array currently holds. Scripts use it as the bound for index loops (`GET_ITEM_CONTEXT_BY_INDEX`, `GET_DATA_CONTAINER_FROM_CHILD_INDEX`) and to clamp steppers (`count - 1`).
- **Struct layout:** n/a.
- **Evidence:** script_rel/laramie1.c:55133 `if (DATABINDING::_DATABINDING_GET_ARRAY_COUNT(Global_1954819.f_5.f_1) > iParam0)`; script_mp_rel/player_menu.c:8806 `GET_ARRAY_COUNT(list) >= 1 && iVar205 < GET_ARRAY_COUNT(list)` before `GET_DATA_CONTAINER_FROM_CHILD_INDEX`; script_mp_rel/net_char_creator.c:29197 `(..._GET_ARRAY_COUNT(uParam0->f_897[33]) - 1)`. 586 story / 664 online.
- **Repo:** not used (docs/spec mention none).
- **Implement in library:** yes: gives the live row count of a list (needed to guard child-index reads and to remove trailing rows).
- **RedM caveats:** global presumably `DatabindingGetArrayCount` (unverified in game); int result.

---

## Counts

- Verified (signature checked against script evidence): 42 of 42.
- Misleading in natives.txt: 5. All are the same two type errors: `_DATABINDING_ADD_DATA_INT` (`Hash p2` is an `int`), and an entry id typed as `Hash` in `_DATABINDING_GET_DATA_CONTAINER_FROM_CHILD_INDEX`, `_DATABINDING_REMOVE_UI_ITEM_FROM_LIST_BY_INDEX`, `_DATABINDING_CLEAR_BINDING_ARRAY`, `_DATABINDING_GET_ARRAY_COUNT`. The names themselves are accurate for all named natives.
- Unnamed (hash-only) -> proposed names: 8: `0x294AF...` AddDataGamerHandle, `0xD48993...` AddIntArray, `0x1919...` AddIntArrayItem, `0x7FC6...` AddHashArrayItem, `0xC900...` AddStringArrayItem, `0x02B2...` GetIntArrayItem, `0xF47E...` GetHashArrayItem, `0x3BF0...` ClearArray. (`0xD7DB94AB78E8EBE4` and `0x6318FB3BE37E11B3` appear hash-only in scripts but have accurate DB names.)
- Implement in library: yes 26 (of which 4 are low priority: AddHashArray, AddStringArray, `0x7FC6...`; 17 of the 26 are already used by the repo), no 16 (the 8 by-hash twins and `0xD7DB...`, gang/posse/gamer-handle, the char-creator-only int/string/get/clear natives).
- Used by the repo today: 18 of 42 (GET_DATA_CONTAINER_FROM_PATH, ...CHILD_INDEX, ADD_DATA_CONTAINER_FROM_PATH, ADD_DATA_CONTAINER, BOOL_FROM_PATH, BOOL, INT, FLOAT, HASH, STRING_FROM_PATH, STRING, ADD_UI_ITEM_LIST_FROM_PATH, ADD_UI_ITEM_LIST, INSERT context string alias, INSERT path string alias, CLEAR_BINDING_ARRAY, SET_TEMPLATED size and hash alias); INSERT context hash alias is documented but unused in code.

## Gaps & open questions

1. **By-hash twins**: it is inferred (not proved in game) that `X_BY_HASH(parent, joaat(name), ...)` equals `X(parent, name, ...)`. Scripts pass `joaat("FILTER")` / `joaat("TITLE")` for names that other builds' helper functions return as strings, which supports it. A single in-game test (add a field by string, write it by hash) would settle it.
2. **`GET_ITEM_CONTEXT_BY_INDEX` vs `GET_DATA_CONTAINER_FROM_CHILD_INDEX`**: both return the row container at an index of an inserted list. Whether they differ (e.g. one only for script data lists, one for inserted rows) is unknown; the player menu uses the child-index one on an inserted list.
3. **`0x3BF0...` vs `CLEAR_BINDING_ARRAY`**: unknown whether the former clears primitive arrays only or any list; `0x3BF0...` is also called on a UI item list (weapon_locker.c:411) right after creating it.
4. **Array element types**: `0xD48993` creating an int array and `0x1919`/`0x02B2` working on ints is inferred from usage (index values appended; value compared to an int index), not documented anywhere.
5. **Whether `CLEAR_BINDING_ARRAY` and `REMOVE_BINDING_ARRAY_ITEM...` leave the row data entries alive** is inferred from the game's own cleanup removing them separately; a test that reads a fields after clear would confirm.
6. **Gang/posse id width**: treated as scalar ints (single script word, single field in structs); the engine may treat them as opaque handles of a wider type.
7. **Gamer handle size**: 16 bytes in script memory (`struct<2> /*16*/`); the real network handle is larger on some platforms. A buffer for the RedM call should be bigger than 16 bytes to be safe.
8. **RedM globals**: only the natives the repo already calls are proven to exist as globals in RedM (GET_DATA_CONTAINER_FROM_PATH, ...FROM_CHILD_INDEX, ADD_DATA_CONTAINER(_FROM_PATH), ADD_DATA_BOOL(_FROM_PATH), ADD_DATA_INT/FLOAT/HASH/STRING(_FROM_PATH), ADD_UI_ITEM_LIST(_FROM_PATH), INSERT_*_CONTEXT_*_ALIAS, INSERT_*_PATH_*_ALIAS, CLEAR_BINDING_ARRAY, SET_TEMPLATED_*). Everything else (by-hash variants, REMOVE_*, GET_ITEM_CONTEXT, GET_ARRAY_COUNT, HASH/STRING_ARRAY, gang/posse id) needs a first in-game check or `Citizen.InvokeNative`.
9. **Restart failure in `_DATABINDING_ADD_DATA_INT`** (repo in-game results, Satchel 2-3): the native threw after a resource restart on rows and then on fields outside the rows; the root cause (stale parent handle vs list state) is not established here. The game's scripts avoid it by adding a field once and then writing in place.
