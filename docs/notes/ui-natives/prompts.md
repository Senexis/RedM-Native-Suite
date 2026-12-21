# Prompt natives (UIPROMPT, 88)

What the game's scripts and UI files show about the prompt natives: their signatures, the modes, the
lifecycles the scripts follow and the pitfalls. The library wraps all 88 (and the two lockon natives) in
`NativeLib.Natives.UiPrompt` (`native-lib/client/natives/ui_prompt.lua`) and builds `NativeLib.Prompts` on
them; the guide is [lib/building/prompts](../../site/lib/building/prompts.md).

Written 2026-12-03 from alloc8or's `natives.json` (HUD namespace), the decompiled scripts (`script_rel`,
`script_mp_rel`; line numbers are `script_rel` unless noted) and the UI XML. Script facts no in-game run has
checked are **(unverified)**; the plan in the last section runs them with `example-prompts`.

Corrections made while building the wrapper: `HasStandardModeCompleted`'s second parameter is the control
index, not always 0 (the crafting prompts pass 1 for the second control), so the wrapper takes it and
defaults to 0; the two auto fill hold natives are called by hash, as the scripts do.

Key findings:
- The game's world prompts are drawn natively. The UI files hold no widget for them; the only "prompt" widgets
  are menu footers (`ScriptDatastoreRoot.GenericShop.Prompts.*`, `actionPromptActive`, `PromptText`).
- Every script that makes prompts inlines the same 48-slot prompt manager; its register function is the best
  spec of the modes (`act_camp_poker_light.c:1680-1783`, identical in `player_camp.c`, `interactive_campfire.c`,
  `beat_bear_trap.c` and `shop_tailor.c`).
- Prompts outlive the resource that made them, so the library deletes a resource's prompts when it stops.

## 1. The native table

All 88 prompt-related natives in alloc8or's JSON (HUD, plus the PED/OBJECT/PLAYER/MISC/MAP/TASK ones named *prompt*).
"Script calls" counts `HUD::` call sites in both script folders (the manager is inlined per script, so mode setters
show ~827 each: that is the number of scripts, not usage). "Repo calls" counts the `UiPrompt*` global in
`resources/**`. The RedM Lua name is the PascalCase of the native (the repo's calls confirm it for the used ones).

| Native (alloc8or name) | Hash | Params | Returns | Script calls | RedM Lua name | Repo calls | Notes |
|---|---|---|---|---:|---|---:|---|
| `_UI_PROMPT_CREATE` | `0x29FA7910726C3889` | Hash inputHash, const char* labelName, Any p2, Any p3, Any p4, int p5 | Prompt | 3 | `UiPromptCreate` | 0 |  |
| `_UI_PROMPT_REGISTER_BEGIN` | `0x04F97DE45A519419` | - | Prompt | 920 | `UiPromptRegisterBegin` | 6 |  |
| `_UI_PROMPT_REGISTER_END` | `0xF7AA2696A22AD8B9` | Prompt prompt | void | 920 | `UiPromptRegisterEnd` | 6 |  |
| `_UI_PROMPT_SET_PRIORITY` | `0xCA24F528D0D16289` | Prompt prompt, int priority | void | 911 | `UiPromptSetPriority` | 4 | priority: https://github.com/Halen84/RDR3-Native-Flags-And-Enums/tree/main/ePromptPriority |
| `_UI_PROMPT_SET_CONTROL_ACTION` | `0xB5352B7494A08258` | Prompt prompt, Hash action | Any | 1793 | `UiPromptSetControlAction` | 6 |  |
| `_UI_PROMPT_SET_ALLOWED_ACTION` | `0x565C1CE183CB0EAF` | Prompt prompt, Hash action | void | 43 | `UiPromptSetAllowedAction` | 0 |  |
| `_UI_PROMPT_SET_STANDARD_MODE` | `0xCC6656799977741B` | Prompt prompt, BOOL releaseMode | void | 1644 | `UiPromptSetStandardMode` | 6 |  |
| `_UI_PROMPT_HAS_STANDARD_MODE_COMPLETED` | `0xC92AC953F0A982AE` | Prompt prompt, int p1 | BOOL | 25 | `UiPromptHasStandardModeCompleted` | 8 | Params: p1 is 0 |
| `_UI_PROMPT_SET_PRESSED_TIMED_MODE` | `0x1473D3AF51D54276` | Prompt prompt, int depletionTimeMs | void | 822 | `UiPromptSetPressedTimedMode` | 0 |  |
| `_UI_PROMPT_HAS_PRESSED_TIMED_MODE_COMPLETED` | `0x3CE854D250A88DAF` | Prompt prompt | BOOL | 2 | `UiPromptHasPressedTimedModeCompleted` | 0 |  |
| `_UI_PROMPT_HAS_PRESSED_TIMED_MODE_FAILED` | `0x1A17B9ECFF617562` | Prompt prompt | BOOL | 1 | `UiPromptHasPressedTimedModeFailed` | 0 |  |
| `_UI_PROMPT_SET_HOLD_MODE` | `0x94073D5CA3F16B7B` | Prompt prompt, int holdTimeMs | void | 1 | `UiPromptSetHoldMode` | 1 | Params: p2 is 304000 in R* SP Script coachrobberies |
| `_UI_PROMPT_SET_STANDARDIZED_HOLD_MODE` | `0x74C7D7B72ED0D3CF` | Prompt prompt, Hash holdType | void | 822 | `UiPromptSetStandardizedHoldMode` | 3 | holdType: SHORT_TIMED_EVENT_MP, SHORT_TIMED_EVENT, MEDIUM_TIMED_EVENT, LONG_TIMED_EVENT, RUSTLING_CALM_TIMING, PLAYER_FOCUS_TIMING, PLAYER_REACTION_TIMING |
| `_UI_PROMPT_SET_HOLD_INDEFINITELY_MODE` | `0xEA5CCF4EEB2F82D1` | Prompt prompt | void | 869 | `UiPromptSetHoldIndefinitelyMode` | 1 |  |
| `_UI_PROMPT_SET_HOLD_AUTO_FILL_MODE` | `0x3CE932E737C145D6` | Prompt prompt, int autoFillTimeMs, int holdTimeMs | void | 822 | `UiPromptSetHoldAutoFillMode` | 0 |  |
| `_UI_PROMPT_SET_HOLD_AUTO_FILL_WITH_DECAY_MODE` | `0xA3F2149AA24F3D8E` | Prompt prompt, int autoFillTimeMs, int holdTimeMs | void | 102 | `UiPromptSetHoldAutoFillWithDecayMode` | 0 |  |
| `_UI_PROMPT_HAS_HOLD_AUTO_FILL_MODE` | `0x8010BEBD0D5ED5BC` | Prompt prompt | BOOL | 136 | `UiPromptHasHoldAutoFillMode` | 0 |  |
| `_UI_PROMPT_HAS_HOLD_MODE` | `0xB60C9F9ED47ABB76` | Prompt prompt | BOOL | 194 | `UiPromptHasHoldMode` | 0 |  |
| `_UI_PROMPT_IS_HOLD_MODE_RUNNING` | `0xC7D70EAEF92EFF48` | Prompt prompt | BOOL | 190 | `UiPromptIsHoldModeRunning` | 0 |  |
| `_UI_PROMPT_HAS_HOLD_MODE_COMPLETED` | `0xE0F65F0640EF0617` | Prompt prompt | BOOL | 734 | `UiPromptHasHoldModeCompleted` | 6 |  |
| `_UI_PROMPT_GET_PROGRESS` | `0x81801291806DBC50` | Prompt prompt | float | 0 | `UiPromptGetProgress` | 3 |  |
| `_UI_PROMPT_SET_MASH_MODE` | `0xDF6423BF071C7F71` | Prompt prompt, int mashes | void | 822 | `UiPromptSetMashMode` | 0 |  |
| `_UI_PROMPT_SET_MASH_INDEFINITELY_MODE` | `0x7B66E89312727274` | Prompt prompt | void | 822 | `UiPromptSetMashIndefinitelyMode` | 0 |  |
| `_UI_PROMPT_SET_MASH_WITH_RESISTANCE_MODE` | `0xCD1BDFF15EFA79F5` | Prompt prompt, int mashes, float p2, float p3 | void | 822 | `UiPromptSetMashWithResistanceMode` | 0 |  |
| `_UI_PROMPT_SET_MASH_WITH_RESISTANCE_CAN_FAIL_MODE` | `0xDC0CB602DEADBA53` | Prompt prompt, int mashes, float decreaseSpeed, float startProgress | void | 822 | `UiPromptSetMashWithResistanceCanFailMode` | 0 | Sets the mode for the given prompt to mash mode. decreaseSpeed: 0.0f will result in the prompt not showing the mash progress at all. 0.01f - ?.0f. At speeds around 7.0f t... |
| `_UI_PROMPT_SET_MASH_AUTO_FILL_MODE` | `0x6C39587D7CC66801` | Prompt prompt, int autoFillTimeMs, int mashes | void | 822 | `UiPromptSetMashAutoFillMode` | 0 |  |
| `_UI_PROMPT_SET_MASH_MANUAL_MODE` | `0x32DF729D8BD3C1C6` | Prompt prompt, float p1, float p2, float p3, Any p4 | void | 822 | `UiPromptSetMashManualMode` | 0 |  |
| `_UI_PROMPT_SET_MASH_MANUAL_CAN_FAIL_MODE` | `0x179DCF71F705DA20` | Prompt prompt, float p1, float p2, float p3, Any p4 | void | 822 | `UiPromptSetMashManualCanFailMode` | 0 |  |
| `_UI_PROMPT_HAS_MANUAL_MASH_MODE` | `0xA6C6A4ADB3BAC409` | Prompt prompt | BOOL | 3 | `UiPromptHasManualMashMode` | 0 |  |
| `_UI_PROMPT_HAS_MASH_MODE` | `0xCD072523791DDC1B` | Prompt prompt | BOOL | 1148 | `UiPromptHasMashMode` | 0 |  |
| `_UI_PROMPT_HAS_MASH_MODE_JUST_PRESSED` | `0xB0E8599243B3F568` | Prompt prompt | BOOL | 0 | `UiPromptHasMashModeJustPressed` | 0 |  |
| `_UI_PROMPT_HAS_MASH_MODE_COMPLETED` | `0x845CE958416DC473` | Prompt prompt | BOOL | 734 | `UiPromptHasMashModeCompleted` | 0 |  |
| `_UI_PROMPT_HAS_MASH_MODE_FAILED` | `0x25B18E530CF39D6F` | Prompt prompt | BOOL | 13 | `UiPromptHasMashModeFailed` | 0 |  |
| `_UI_PROMPT_GET_MASH_MODE_PROGRESS` | `0x8A9585293863B8A5` | Prompt prompt | float | 414 | `UiPromptGetMashModeProgress` | 0 |  |
| `_UI_PROMPT_SET_MASH_MANUAL_MODE_INCREASE_PER_PRESS` | `0xA0D1D79C6036A855` | Prompt prompt, float rate | void | 9 | `UiPromptSetMashManualModeIncreasePerPress` | 0 | standard (prompt not held) rate: (1f / 128f) fast (prompt held) rate: (1f / 64f) punitive (been hit) rate: (1f / 128f) |
| `_UI_PROMPT_SET_MASH_MANUAL_MODE_DECAY_SPEED` | `0x7D393C247FB9B431` | Prompt prompt, float speed | void | 9 | `UiPromptSetMashManualModeDecaySpeed` | 0 | standard (prompt not held) rate: 0.035f fast (prompt held) rate: 0.015f punitive (been hit) rate: 0.14f |
| `_UI_PROMPT_SET_MASH_MANUAL_MODE_PRESSED_GROWTH_SPEED` | `0x56DBB26F98582C29` | Prompt prompt, float speed | void | 3 | `UiPromptSetMashManualModePressedGrowthSpeed` | 0 |  |
| `_UI_PROMPT_SET_ROTATE_MODE` | `0x7ABE7095FB3D2581` | Prompt prompt, float p1, BOOL counterclockwise | void | 826 | `UiPromptSetRotateMode` | 0 | Used for controllers |
| `_UI_PROMPT_SET_TARGET_MODE` | `0x5F6503D9CD2754EB` | Prompt prompt, float p1, float p2, Any p3 | void | 822 | `UiPromptSetTargetMode` | 0 |  |
| `_UI_PROMPT_SET_TARGET_MODE_TARGET` | `0x5E019C45DD3B6A14` | Prompt prompt, float p1, float p2 | void | 1 | `UiPromptSetTargetModeTarget` | 0 |  |
| `_UI_PROMPT_SET_TARGET_MODE_PROGRESS` | `0x00123054BEC8A30F` | Prompt prompt, float progress | void | 1 | `UiPromptSetTargetModeProgress` | 0 |  |
| `_UI_PROMPT_SET_BEAT_MODE` | `0xF957A1654C6322FE` | Prompt prompt, BOOL toggle | void | 1 | `UiPromptSetBeatMode` | 0 |  |
| `_UI_PROMPT_WAS_BEAT_MODE_PRESSED_IN_TIME_WINDOW` | `0x1FE4788AB1430C55` | Prompt prompt | BOOL | 1 | `UiPromptWasBeatModePressedInTimeWindow` | 0 |  |
| `_UI_PROMPT_SET_BEAT_MODE_GRAYED_OUT` | `0xB487A4936FBF40AC` | Prompt prompt, Any p1 | void | 1 | `UiPromptSetBeatModeGrayedOut` | 0 |  |
| `_UI_PROMPT_RESTART_MODES` | `0xDC6C55DFA2C24EE5` | Prompt prompt | void | 399 | `UiPromptRestartModes` | 0 |  |
| `_UI_PROMPT_SET_SPINNER_SPEED` | `0xAC6586A7FDCD4B68` | Prompt prompt, Any p1 | void | 8 | `UiPromptSetSpinnerSpeed` | 0 |  |
| `_UI_PROMPT_SET_SPINNER_POSITION` | `0x832CB510DE546282` | Prompt prompt, Any p1 | void | 4 | `UiPromptSetSpinnerPosition` | 0 |  |
| `_UI_PROMPT_SET_URGENT_PULSING_ENABLED` | `0xC5F428EE08FA7F2C` | Prompt prompt, BOOL toggle | void | 61 | `UiPromptSetUrgentPulsingEnabled` | 0 |  |
| `_UI_PROMPT_GET_URGENT_PULSING_ENABLED` | `0x1FBA0DABECDDB52B` | Prompt prompt | BOOL | 10 | `UiPromptGetUrgentPulsingEnabled` | 0 |  |
| `_UI_PROMPT_SET_TAG` | `0xDEC85C174751292B` | Prompt prompt, Any p1 | void | 73 | `UiPromptSetTag` | 0 |  |
| `_UI_PROMPT_GET_GROUP_ID_FOR_TARGET_ENTITY` | `0xB796970BD125FCE8` | Entity entity | int | 913 | `UiPromptGetGroupIdForTargetEntity` | 0 |  |
| `_UI_PROMPT_GET_GROUP_ID_FOR_SCENARIO_POINT` | `0xCB73D7521E7103F0` | Any p0, int p1 | int | 1 | `UiPromptGetGroupIdForScenarioPoint` | 0 |  |
| `_UI_PROMPT_SET_GROUP` | `0x2F11D3A254169EA4` | Prompt prompt, int groupId, int tabIndex | void | 1171 | `UiPromptSetGroup` | 6 | tabIndex: specifies tab of prompt |
| `_UI_PROMPT_REMOVE_GROUP` | `0x4E52C800A28F7BE8` | Prompt prompt, Any p1 | void | 20 | `UiPromptRemoveGroup` | 0 |  |
| `_UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME` | `0xC65A45D4453C2627` | Hash hash, const char* name, int tabAmount, int tabDefaultIndex, int p4, Prompt prompt | Any | 161 | `UiPromptSetActiveGroupThisFrame` | 0 | Note: you must use VAR_STRING for p1 if string is not part of text database tabAmount: specifies number of tabs in prompt group tabDefaultIndex: specifies starting index ... |
| `_UI_PROMPT_GET_GROUP_ACTIVE_PAGE` | `0xC1FCC36C3F7286C8` | Hash hash | int | 12 | `UiPromptGetGroupActivePage` | 0 |  |
| `_UI_PROMPT_SET_AMBIENT_GROUP_THIS_FRAME` | `0x315C81D760609108` | Entity entity, float p1, int p2, int p3, Hash p4, const char* name, int p6 | Any | 439 | `UiPromptSetAmbientGroupThisFrame` | 0 |  |
| `_UI_PROMPT_DOES_AMBIENT_GROUP_EXIST` | `0xEB550B927B34A1BB` | Hash hash | BOOL | 2 | `UiPromptDoesAmbientGroupExist` | 0 |  |
| `_UI_PROMPT_ADD_GROUP_LINK` | `0x684C96CC7C66E8EF` | Any p0, Prompt prompt, Any p2 | void | 3 | `UiPromptAddGroupLink` | 0 |  |
| `_UI_PROMPT_ADD_GROUP_RETURN_LINK` | `0x837972ED28159536` | Any p0, Prompt prompt | void | 3 | `UiPromptAddGroupReturnLink` | 0 |  |
| `_UI_PROMPT_SET_TRANSPORT_MODE` | `0x876E4A35C73A6655` | Prompt prompt, int mode | void | 823 | `UiPromptSetTransportMode` | 4 | TM_ANY = 0, TM_ON_FOOT, TM_IN_VEHICLE |
| `_UI_PROMPT_DISABLE_PROMPTS_THIS_FRAME` | `0xF1622CE88A1946FB` | - | void | 159 | `UiPromptDisablePromptsThisFrame` | 1 |  |
| `_UI_PROMPT_DELETE` | `0x00EDE88D4D13CF59` | Prompt prompt | void | 1154 | `UiPromptDelete` | 14 |  |
| `_UI_PROMPT_IS_VALID` | `0x347469FBDD1589A9` | Prompt prompt | BOOL | 6584 | `UiPromptIsValid` | 1 |  |
| `_UI_PROMPT_IS_ACTIVE` | `0x546E342E01DE71CF` | Prompt prompt | BOOL | 131 | `UiPromptIsActive` | 1 |  |
| `_UI_PROMPT_SET_VISIBLE` | `0x71215ACCFDE075EE` | Prompt prompt, BOOL toggle | void | 1858 | `UiPromptSetVisible` | 19 |  |
| `_UI_PROMPT_SET_ENABLED` | `0x8A0FB4D03A630D21` | Prompt prompt, BOOL toggle | void | 1062 | `UiPromptSetEnabled` | 12 |  |
| `_UI_PROMPT_SET_TEXT` | `0x5DD02A8318420DD7` | Prompt prompt, const char* text | void | 2231 | `UiPromptSetText` | 12 |  |
| `_UI_PROMPT_SET_ATTRIBUTE` | `0x560E76D5E2E1803F` | Prompt prompt, int attribute, BOOL enabled | void | 3397 | `UiPromptSetAttribute` | 10 | attribute: https://github.com/Halen84/RDR3-Native-Flags-And-Enums/tree/main/eUIPromptAttribute |
| `_UI_PROMPT_SET_TYPE` | `0xF4A5C4509BF923B1` | Prompt prompt, int type | void | 466 | `UiPromptSetType` | 2 | Params: type = mostly 0, 6 (net_mission_intro_story_gvo), 7 (fm_mission_controller), 14 (net_ugc_end_flow_transition_online), 15 (net_main_[tlg_]offline) |
| `_UI_PROMPT_SET_MANUAL_RESOLVED` | `0xA520C7B05FA4EB2A` | Prompt prompt, Any p1 | void | 9 | `UiPromptSetManualResolved` | 0 |  |
| `_UI_PROMPT_CONTEXT_SET_VOLUME` | `0x4D107406667423BE` | Prompt prompt, Volume volume | void | 1644 | `UiPromptContextSetVolume` | 0 | Attaches a Volume |
| `_UI_PROMPT_CONTEXT_SET_POINT` | `0xAE84C5EE2C384FB3` | Prompt prompt, float x, float y, float z | void | 1648 | `UiPromptContextSetPoint` | 0 |  |
| `_UI_PROMPT_CONTEXT_SET_RADIUS` | `0x0C718001B77CA468` | Prompt prompt, float radius | void | 1721 | `UiPromptContextSetRadius` | 0 |  |
| `_UI_PROMPT_IS_PRESSED` | `0x21E60E230086697F` | Prompt prompt | BOOL | 482 | `UiPromptIsPressed` | 0 |  |
| `_UI_PROMPT_IS_JUST_PRESSED` | `0x2787CC611D3FACC5` | Prompt prompt | BOOL | 332 | `UiPromptIsJustPressed` | 0 |  |
| `_UI_PROMPT_IS_JUST_RELEASED` | `0x635CC82FA297A827` | Prompt prompt | BOOL | 16 | `UiPromptIsJustReleased` | 0 |  |
| `_UI_PROMPT_IS_RELEASED` | `0xAFC887BA7A7756D6` | Prompt prompt | BOOL | 19 | `UiPromptIsReleased` | 0 |  |
| `_UI_PROMPT_ENABLE_PROMPT_TYPE_THIS_FRAME` | `0x06565032897BA861` | int p0 | void | 945 | `UiPromptEnablePromptTypeThisFrame` | 3 | https://github.com/femga/rdr3_discoveries/tree/master/graphics/HUD/prompts/prompt_types |
| `_UI_PROMPT_DISABLE_PROMPT_TYPE_THIS_FRAME` | `0xFC094EF26DD153FA` | int p0 | void | 182 | `UiPromptDisablePromptTypeThisFrame` | 0 |  |
| `_UI_PROMPT_FILTER_CLEAR` | `0x6A2F820452017EA2` | - | void | 1 | `UiPromptFilterClear` | 0 |  |
| `_UI_PROMPT_SET_PROMPT_PRIORITY_PREFERENCE` | `0x530A428705BE5DEF` | Ped ped | void | 25 | `UiPromptSetPromptPriorityPreference` | 0 |  |
| `_UI_PROMPT_CLEAR_PROMPT_PRIORITY_PREFERENCE` | `0x51259AE5C72D4A1B` | - | void | 3 | `UiPromptClearPromptPriorityPreference` | 0 |  |
| `_UI_PROMPT_IS_ENABLED` | `0x0D00EDDFB58B7F28` | Prompt prompt | BOOL | 3 | `UiPromptIsEnabled` | 0 |  |
| `UI_PROMPT_IS_CONTROL_ACTION_ACTIVE` | `0x1BE19185B8AFE299` | Hash controlAction | BOOL | 13 | `UiPromptIsControlActionActive` | 0 |  |
| `_UI_PROMPT_SET_REGISTER_HORIZONTAL_ORIENTATION` | `0xD9459157EB22C895` | - | int | 25 | `UiPromptSetRegisterHorizontalOrientation` | 0 | This returns an id that can be used with 0x6095358C4142932A. |
| `_UI_PROMPT_CLEAR_HORIZONTAL_ORIENTATION` | `0x6095358C4142932A` | int id | void | 32 | `UiPromptClearHorizontalOrientation` | 0 | id is the return value from 0xD9459157EB22C895. |
| `_UI_PROMPT_SET_ORDERING_AS_INPUT_TYPE` | `0x2F385ECC5200938D` | Prompt prompt, Any p1 | void | 1 | `UiPromptSetOrderingAsInputType` | 0 |  |

Observations on the table:
- `_UI_PROMPT_HAS_STANDARD_MODE_COMPLETED(prompt, p1)`: p1 is always 0 in scripts (29 calls); the repo passes it in some
  files and leaves it out in others (`extra_prompts.lua` leaves it out, `example-fishing/main.lua:93` passes 0). A wrapper
  should always send 0.
- No `HAS_STANDARD_MODE_JUST_PRESSED` exists: a standard-mode "press" is read with `HAS_STANDARD_MODE_COMPLETED`
  (29 calls) or `IS_JUST_PRESSED` (335) / `IS_PRESSED` (484) / `IS_JUST_RELEASED` (20).
- `_0x53CE46C01A089DA1(prompt, bool)` is called 724 times, from the manager when its `bParam22` is set
  (`act_camp_poker_light.c:1721-1723`). It has no name in the JSON and is not wrapped. Candidate for the research queue
  once its effect can be seen in game.
- `UI_PROMPT_IS_CONTROL_ACTION_ACTIVE(controlHash)` (15 calls) has no leading underscore in the JSON.
- The manager guards creation with `PAD::_IS_CONTROL_ACTION_VALID(controlHash, 0)` (`shop_tailor.c:28557`,
  `beat_bear_trap.c:19054`): a control the game does not know gives no prompt (slot 0 is returned).

## 2. How the game makes, shows and removes prompts

### 2.1 The manager and the mode switch

`act_camp_poker_light.c:1680` `func_70(slot, control, text, ctxType, priority, transport, point, radius, volume, entity,
group?, ?, mode, holdMs, autoFillMs, mashes, floatA, floatB, floatC, boolA, boolB, control2, holdType, boolC)`.
Sequence (1696-1779), which is the order the repo's `Prompts.Create` already copies:

1. `_UI_PROMPT_REGISTER_BEGIN`
2. `SET_CONTROL_ACTION(control)`; a second `SET_CONTROL_ACTION(control2)` when given (two controls, one prompt)
3. `SET_TEXT(text)` (a plain label or a varstring)
4. Context by `ctxType`:
   - `4`: `CONTEXT_SET_POINT(x,y,z)` + `CONTEXT_SET_RADIUS(r)` (a world point)
   - `2`: `CONTEXT_SET_VOLUME(volume)` (a real volume handle)
   - `5`: `CONTEXT_SET_VOLUME(entity)` + `CONTEXT_SET_POINT(0,0,0)` + `CONTEXT_SET_RADIUS(r)`: an **entity** goes in the
     volume call
   - `0`: no context; the prompt shows only through a group (shop prompts)
5. `SET_PRIORITY`, `SET_TRANSPORT_MODE`, `SET_ATTRIBUTE(18, true)`, then `_0x53CE46C01A089DA1(prompt, 1)` if asked
6. The mode (`switch`, 1724-1778):

| Manager mode | Native | Notes from the call sites |
|---|---|---|
| 0 | `SET_STANDARD_MODE(false)` | press; completes on press |
| 2 | `SET_STANDARD_MODE(true)` | `releaseMode`: completes on release |
| 1 | `SET_PRESSED_TIMED_MODE(ms)` | 3 `HAS_PRESSED_TIMED_MODE_COMPLETED` calls |
| 3 | `SET_HOLD_INDEFINITELY_MODE` | 876 setter sites (library copies) |
| 4, 5 | `SET_STANDARDIZED_HOLD_MODE(holdTypeHash)` | the shops use 5 with `MEDIUM_TIMED_EVENT` |
| 6 | `SET_HOLD_AUTO_FILL_MODE(autoFillMs, holdMs)`, attribute 24 if asked | the shops pass 4000 and 570 |
| 7 | `SET_MASH_MODE(mashes)` | |
| 8 | `SET_MASH_AUTO_FILL_MODE(autoFillMs, mashes)` | |
| 9 | `SET_MASH_WITH_RESISTANCE_MODE(mashes, f, f)` | bear trap: 10, 4.0, 0.0 |
| 10 | `SET_MASH_WITH_RESISTANCE_CAN_FAIL_MODE(mashes, decreaseSpeed, startProgress)` | |
| 11 | `SET_MASH_MANUAL_MODE(1/mashes, f, 0, f)` | |
| 12 | `SET_MASH_MANUAL_CAN_FAIL_MODE(1/mashes, f, 0, f)` | bear trap: 0.1, 0.15, 0, 0 |
| 13 | `SET_MASH_INDEFINITELY_MODE` | |
| 14 | `SET_ROTATE_MODE(f, counterclockwise)` + attribute 10 | for controllers |
| 15 | `SET_TARGET_MODE(0.5, 0.1, 0)` | `SET_TARGET_MODE_PROGRESS` driven by script (gang2.c:52271) |

   Constants every shop passes: hold 570 ms, auto fill 4000 ms, 10 mashes, floats 2.0 / 0.0 / 1.0.
   `SET_HOLD_MODE(ms)` exists but one script uses it (coachrobberies.c:42748, with priority 3, transport 0, attribute 18).
7. `REGISTER_END`
8. After it: visible and enabled are set (`func_72`/`func_73`, 1795-1816; both guarded by `IS_VALID`), and the slot flags set.

Standardized hold types the scripts pass (joaat): `SHORT_TIMED_EVENT` 2751, `MEDIUM_TIMED_EVENT` 1447,
`LONG_TIMED_EVENT` 501, `PLAYER_FOCUS_TIMING` 56, `PLAYER_REACTION_TIMING` 2. The JSON also lists
`SHORT_TIMED_EVENT_MP` and `RUSTLING_CALM_TIMING`.

### 2.2 Which "done" check goes with which mode

The scripts wrap completion in one function (`act_camp_poker_light.c:855-865`, `beat_bear_trap.c:19108-19121`):
`HAS_MASH_MODE(p) ? HAS_MASH_MODE_COMPLETED(p) : HAS_HOLD_MODE_COMPLETED(p)`. Progress the same way
(`beat_bear_trap.c:19166-19181`): `HAS_MASH_MODE ? GET_MASH_MODE_PROGRESS : GET_PROGRESS`. A failed mash is
`HAS_MASH_MODE_FAILED` (19096-19105). Hold running: `HAS_HOLD_MODE && IS_HOLD_MODE_RUNNING`
(`interactive_campfire.c:11895-11899`). After a prompt is used again the script calls `_UI_PROMPT_RESTART_MODES(p)`
(402 calls; `interactive_campfire.c:19047`); the repo deletes and recreates a completed hold instead
(`extra_prompts.lua:RunFrame`). Whether `RESTART_MODES` is a safe replacement is **unverified** (test 8 below).

### 2.3 Lifecycle A: a shop hold prompt (`shop_tailor.c`, same in every `shop_*.c`)

- Create (`22447-22510`, `func_675`): control from `func_1104` (`36738`: `INPUT_SHOP_BUY`, `_SELL`, `_SPECIAL`, `_BOUNTY`),
  text `func_1105`, mode 5 and hold type `joaat("MEDIUM_TIMED_EVENT")`, priority 3 (2 when `func_334(69)`), through
  `func_851` (`28551-28580`) with ctx type 0 (no point, no radius).
- Group: `UI_PROMPT_SET_GROUP(prompt, GET_GROUP_ID_FOR_TARGET_ENTITY(shopkeeper), 0)` (`22498`) while a keeper exists, else the
  shop's group hash `joaat("SHOP_BLK_GENERAL_STORE")` etc. (`func_82`, `3986`) at tab 0 (`22502`, `22507`).
- With an entity group the script also clears attributes 17 and 18 on the prompt (`func_536(slot, 18, 0)`,
  `func_536(slot, 17, 0)`, `22489-22490`, `10424-10425`; `func_536` is a guarded `SET_ATTRIBUTE`, `17699-17712`).
- Tag: `SET_TAG(prompt, "SHOP_BUY_PROMPT_TAG")` (`func_853`, `28610-28619`; the tag strings are in `func_1108`, `36976`).
- Every frame while near: `_UI_PROMPT_SET_AMBIENT_GROUP_THIS_FRAME(playerPed, 1.0, 1, 1, groupHash, "SHOP_PROMPT_GROUP_<NAME>", 0)`
  (`10451`; the name strings are `func_681`, `22723-22732`). The group exists only on frames it was set.
- Poll: the completion wrapper above (`21680`: `HAS_HOLD_MODE_COMPLETED`).
- Extra shop prompts that sit over the menu: `_UI_PROMPT_REGISTER_BEGIN`, `SET_TYPE(0)`, two `SET_CONTROL_ACTION`,
  `SET_TEXT`, `SET_ATTRIBUTE(13, true)`, `SET_PRIORITY`, `SET_VISIBLE(false)`, `SET_ENABLED(false)`, `REGISTER_END`
  (`17055-17064`).
- Cleanup (`14117-14123`, `17004-17006`, `21333-21335`): `if IS_VALID(p) then DELETE(p)` for each held handle when the
  shop closes; the slot delete is `37818` (clears the 18 ints too).

### 2.4 Lifecycle B: a prompt group with tabs (camp)

- Join: each camp prompt `SET_GROUP(prompt, 1754796591, 0)` (`interactive_campfire.c:2657`, `5415-5649`, helper `3315-3326`).
- Show: every frame, `page = GET_GROUP_ACTIVE_PAGE(1754796591)` then
  `SET_AMBIENT_GROUP_THIS_FRAME(campEntity, 3.0, 0, 1, 1754796591, <label from page>, 2)` (`player_camp.c:3943-3944`,
  `interactive_campfire.c:862-863`, `5669-5673`). Beyond 9 m and below 25 m it shows a second group,
  `-523698323`, only while `DOES_AMBIENT_GROUP_EXIST(1754796591)` is false (`3949-3951`).
- Fixed-title groups: `SET_ACTIVE_GROUP_THIS_FRAME(-1067771379, VAR_STRING(0, joaat("CONSUMABLE_COFFEE")), 1, 0, 0, 0)`
  (`player_camp.c:4228`), `(1323335645, "SLEEP", 1, 0, 0, 0)` (`10762`).
- Entity groups: prompts join `GET_GROUP_ID_FOR_TARGET_ENTITY(entity)` (`player_camp.c:11313`, 979 calls) and the script
  calls `SET_ACTIVE_GROUP_THIS_FRAME(GET_GROUP_ID_FOR_TARGET_ENTITY(e), label, 1, 0, 0, 0)` (`odriscolls3.c:57816`).
- Tabs: only one script path passes a real tab count, the generic wrapper `short_update.c:66126-66133`
  (`tabCount`, `defaultTab` kept in a global and reset to 0 when `>= tabCount`). 191 of 197 literal calls use 1 tab, so
  the stock game barely uses tabs. The JSON note: `p4` above 3 stops Q changing tabs. A prompt picks its tab in
  `SET_GROUP(prompt, group, tabIndex)`: tab 0 in 693 literal calls, a variable in 541.
- The sixth argument of `SET_ACTIVE_GROUP_THIS_FRAME` is a prompt handle in `net_jail.c:1738`, `tg_p.c:41632`
  (what it does is unverified).
- `SET_GROUP` ties links: `ADD_GROUP_LINK` / `ADD_GROUP_RETURN_LINK` (6 calls: `shop_gunsmith`, `saloon_dining`) are
  unclear (unverified).
- Cleanup: prompts are deleted with the rest of the script's prompts; groups need none (they last one frame).

### 2.5 Lifecycle C: a mash prompt (`beat_bear_trap.c`)

- Create (`13867`): `func_612("BEAR_PRY_TRAP", joaat("INPUT_CONTEXT_A"), mode 9, 0, 0, mashes 10, 4.0, 0, 1.0, 0,
  priority 3, joaat("SHORT_TIMED_EVENT"), 0)`; the second version (`13934`) uses `INPUT_CONTEXT_ACTION`, mode 12, 10 mashes,
  0.15, then `func_618` tunes the manual mash.
- Tune (`19134-19158`, `func_618`, only when `HAS_MANUAL_MASH_MODE`):
  `SET_MASH_MANUAL_MODE_INCREASE_PER_PRESS(0.08)`, `..._DECAY_SPEED(0.15)`, `..._PRESSED_GROWTH_SPEED(1.0)`; later called
  with 0.3 once progress passes 0.4 (`13948`).
  JSON notes give "standard" 1/128 and 0.035, "fast" 1/64 and 0.015, "punitive" 1/128 and 0.14.
- Poll each frame: progress `19166`, failed `19096`, completed `19108`. Rumble on press: `SET_CONTROL_SHAKE(0,100,100)`.
- A help text is posted next to it (`_UI_FEED_POST_HELP_TEXT`, `13871`) and cleared at the end (`UIFEED::_UI_FEED_CLEAR_HELP_TEXT_FEED`).
- End: `func_619` (`19xxx` after `func_618`) clears the help text, unregisters the lockon, and the slot delete
  `func_396` (`12895-12912`: `IS_VALID` then `DELETE`, then zero the slot).
- Mash `SET_MASH_WITH_RESISTANCE_CAN_FAIL_MODE`: the JSON note says `decreaseSpeed` 0 hides the progress, and about 7-8 fails
  at once.

### 2.6 Lifecycle D: an entity-attached prompt (same file)

- Create (`13181` -> `func_572`, `17985-18056`): guards (string not empty, `_IS_CONTROL_ACTION_VALID`, `DOES_ENTITY_EXIST`),
  reuses a slot already on that entity and control, else registers with ctx type 5: `CONTEXT_SET_VOLUME(entity)`,
  `CONTEXT_SET_POINT(0,0,0)`, `CONTEXT_SET_RADIUS(1.6)`; `func_573` (`18020-18041`) resizes later with `CONTEXT_SET_RADIUS`.
  Fallbacks: a volume (`func_574`, type 2) or a point (`func_575`, type 4) when the entity is dead.
- The "lockon" prompt: `REGISTER_INTERACTION_LOCKON_PROMPT(entity, "INTERACT_LOCKON", radius, 0, 0, 0, 0, 0, false, -1)`
  (`14562`), removed with `UNREGISTER_INTERACTION_LOCKON_PROMPT(entity)` (`13975`, `14534`, `18339`).
- Cleanup: delete the prompt and unregister the lockon together; both run when the entity dies.
- The manager stores the owner thread (`GET_ID_OF_THIS_THREAD`, `1686`) and refuses to change a slot another thread owns
  (`366`).

### 2.7 Other facts from the scripts

- Order matters: the game's register function sets type, priority, transport and attributes before the mode and group; the repo's
  `Prompts.Create` documents "the game reads some settings only in this order".
- `SET_URGENT_PULSING_ENABLED` (69 calls): `fishing_core.c` (4), the shops (2 each), always in cleanup or state changes;
  `GET_URGENT_PULSING_ENABLED` (16) guards a toggle.
- `SET_ALLOWED_ACTION(prompt, inputHash)` (46 calls; 28 through the manager wrapper at `interactive_campfire.c:29319`;
  literals: `INPUT_MOVE_UD`, `INPUT_PHOTO_MODE_DOF_UP_ONLY`, `_DOWN_ONLY`, `INPUT_MELEE_ATTACK`): lets one input through while the prompt is
  held (unverified). The "mask" in the task wording is this hash, not a bitmask.
- `SET_PRIORITY`: values seen 0 to 3: shops 3 (2 for one branch), death 1, catalog 2 and 3, crafting 3. Names unverified
  (ePromptPriority is not in this data).
- `SET_TRANSPORT_MODE`: `TM_ANY = 0, TM_ON_FOOT = 1, TM_IN_VEHICLE = 2` (JSON note); shops and the repo use 0.
- `SET_TYPE` (473 calls, literal 0 in 104, 6 in 2). `ENABLE_PROMPT_TYPE_THIS_FRAME(6)` runs 970 times (nearly once per shop/mission
  loop), `(0)` 11, `(13)` 1; `DISABLE_PROMPT_TYPE_THIS_FRAME` takes 0-12 and 15. The default type of a prompt that never calls
  `SET_TYPE` is unverified; repo result: shop UIs show only type 0 prompts (`native-shop/client/menu/input.lua:342`).
- Attributes passed (`SET_ATTRIBUTE`, literal): 0, 2, 9, 10, 11, 13, 14, 17, 18, 22, 24. Known roles:
  10 `NoButtonReleaseCheck`, 17 `NoGroupCheck` (named in the repo's comments); 18 set by the manager on every prompt;
  24 set on hold auto-fill prompts when asked (`1743`); 10 with rotate mode (`1776`); 13 on the shops' two-control prompt;
  2 on the horse shop's `_UI_PROMPT_CREATE` zoom prompts (`shop_horse_shop.c:40959-40963`, which also set type 0, then enable and
  show, delete at `14416-14422`); 14 in `bounty1.c:48892`. The rest are unverified.
- `_UI_PROMPT_CREATE(control, label, p2, p3, p4, -1)`: 3 calls (horse shop, `braithwaites2.c:70561`); it makes and registers
  in one call, then the script sets attributes and type. Args after the label are unknown.

### 2.8 The UI files

`Assets/UI` has no prompt widget for the native prompts. What exists: the shop footer
(`GenericShop.Prompts.{Select,Option,Toggle,Info,Adjust,Modify,Back}{Label,Visible,Enabled,Held*}`),
`dynamic_list_item_prompt_*` fields, `actionPromptActive` / `actionPromptText` on the hub feed screens,
`SlotCyclePrompt` on the quick select wheels and `PromptLngKey` / `PromptVisibleBindingContext`. These are the UI's own
prompts, already covered by `native-shop` (see `docs/notes/game-ui.md#prompts`).

## 3. Enums and modes to carry into the library

Verified in scripts (use as enum values in `shared/enums/`, keeping the repo's `NativeLib.Enum.New` style; entries marked
"unverified" are names only):

- `PromptModes` (the manager's mode ids, as a design aid, not a native enum): press 0, pressedTimed 1, release 2,
  holdIndefinitely 3, standardizedHold 4/5, holdAutoFill 6, mash 7, mashAutoFill 8, mashResistance 9,
  mashResistanceCanFail 10, mashManual 11, mashManualCanFail 12, mashIndefinitely 13, rotate 14, target 15.
- `PromptHoldTypes` (hashes of): SHORT_TIMED_EVENT, SHORT_TIMED_EVENT_MP, MEDIUM_TIMED_EVENT, LONG_TIMED_EVENT,
  RUSTLING_CALM_TIMING, PLAYER_FOCUS_TIMING, PLAYER_REACTION_TIMING.
- `PromptContexts`: none 0 (group only), volume 2, point 4, entity 5 (entity handle passed to `CONTEXT_SET_VOLUME`).
- `PromptTransportModes`: any 0, onFoot 1, inVehicle 2.
- `PromptPriorities`: 0..3, unnamed (unverified); repo constants 3 "critical".
- `PromptAttributes`: numbers only: 10 noButtonReleaseCheck, 17 noGroupCheck, 18 (manager default), 24 (hold auto fill);
  others stay numbers.
- Group ids: a joaat hash or `GetGroupIdForTargetEntity(entity)`; tab index is an int.

## 4. Pitfalls

Leaks and lifetime
- A prompt lives in the game, not in the resource: `extra_prompts.lua` says "The game's prompts outlive the resource that
  made them". Of the 15 repo files that register prompts, only `extra_prompts.lua`, `example-bounties` and `example-fishing`
  have an `onResourceStop` in the same file; the others may clean up in a bridge (not checked). Each consumer loads its own
  copy of `native-lib`, so a library registry is per resource: clean up on `onResourceStop` for `NativeLib.RESOURCE`.
- A handle can go invalid (the game deletes it, a restart); every game helper checks `IS_VALID` first (6645 calls). Wrap every
  call with it, or keep a registry and treat `IsValid` false as "gone".
- A completed hold stays completed until restarted: the repo deletes and recreates it; the game uses `RESTART_MODES`.
- `GetProgress` reads 0 for the first frames of a hold (`launcher.lua:followPrompt`), so "progress 0" is not "released".

Groups
- Active/ambient groups last one frame: they must be set every frame a title should show, and only while the prompts exist.
- A group with an empty title leaves a divider with nothing under it (`native-death/client/prompts.lua`): join the group only
  while the title has text.
- One prompt joins one group; moving it means `SET_GROUP` again (or `REMOVE_GROUP`).
- Last-call-wins for two active groups in a frame, and two prompts on one control, are unverified.
- Tabs: the stock game uses one tab; `tabAmount > 1` plus Q cycling is documented only in the JSON note. Test it.

Input and the shop UIs
- A prompt hides while its control is disabled (`docs/notes/shop-prompt-keys.md`): `DisableAllControlActions` in the shop
  or any fly loop hides it.
- While a UI app runs, a prompt draws only on a control the active control context reaches; the dead-player controls need
  `SetControlContext(4, `OnlineDeathCamera`)` every frame (`native-death/client/prompts.lua`).
- `native-shop` calls `UiPromptEnablePromptTypeThisFrame(0)` every frame and `UiPromptDisablePromptsThisFrame()` while busy
  (`input.lua:333,342`): a prompt that should show over a shop needs type 0 and attributes `{14, 17, 18}` as the extras use
  (`extra_prompts.lua:createPrompt`); a prompt without a type is not drawn there, and nothing shows while busy.
- Shops use priority 3 for their own prompts; a helper default of 3 matches, 1 matches death.
- The launcher takes "one binding per control across resources, one prompt at a time"; two prompts on one control from two
  resources need a shared claim (see `Holds`) (unverified what the game does).
- The text of a prompt is a varstring (`Text.CreateVarString`), and the text block of the label must be loaded: death needs
  PLYST and GFMP or the label reads empty.
- The game plays no sound for a script prompt; the script plays one (`Prompts.PlaySound`).

Registering
- Set type, priority, transport and attributes before the mode and group; set the attribute 10 after `REGISTER_END` where
  death does (`prompts.lua` of native-death registers, then sets attribute 10 and joins the group).
- `SET_ACTIVE_GROUP_THIS_FRAME` is called by hash (`Citizen.InvokeNative(0xC65A45D4453C2627, ...)`) in three files; the
  natives layer already uses `InvokeNative` + `-- _NATIVE_NAME` comments for natives without a good named global.

## 5. The in-game test plan

Run with `example-prompts`, standing in open ground, then the same in a shop and in the camp. Each step is one
command; it prints in the F8 console what to look for. `/prompts clear` removes everything.

1. Press prompt on `INPUT_CONTEXT_A`: shows at the bottom right with its text; press completes once (`IsDone` true for one frame);
   `release = true` completes on release. Look for double fires and for the key doing its normal action.
2. Hold prompt, `SHORT_TIMED_EVENT`, then `MEDIUM`, `LONG`, `PLAYER_FOCUS_TIMING`, `SHORT_TIMED_EVENT_MP`: the ring fills in different times;
   progress reads 0 for the first frames; letting go early resets. Record each fill time in ms.
3. `holdMs = 570`, `autoFillMs = 4000` (`SetHoldAutoFillMode`) and `...WithDecayMode`: the auto-fill finishes without input; decay drains when idle.
4. `HoldIndefinitely`: the ring never completes; `IsHoldModeRunning` true while held.
5. Mash prompts: plain (10 mashes), auto fill, resistance, resistance can fail (start progress 0.5, decrease 0.2, 7.0), manual and manual can fail with the bear trap values
   (0.1, 0.15, 0, 0 then increase 0.08, decay 0.15, growth 1.0). Look for the bar, failure at zero, and `GetMashModeProgress`.
6. Visible/enabled/text: toggle each live; grayed prompt never completes; hidden prompt keeps its progress or not.
7. Urgent pulsing on and off on a hold prompt; `GetUrgentPulsingEnabled` agrees.
8. `RestartModes` after a completed hold and a completed mash: does it fire again without recreating? Compare with delete-and-recreate (frame cost, flicker).
9. Point context (radius 2 around a spot), then entity context (a prop or ped, radius 1.6, resized to 3), then a volume: the prompt shows only inside; two meters outside it hides.
   Delete the entity: the prompt must go invalid, `OnGone` fires once.
10. Interaction lockon (`REGISTER_INTERACTION_LOCKON_PROMPT`) on a ped with an entity-group prompt: the lockon text and the group title show together; unregister clears both.
11. Groups: a fixed group with a title and three prompts; an empty title (death's divider rule); an entity group (`GetGroupIdForTargetEntity`); an ambient group (radius 3, set every frame; stop setting it and it disappears).
12. Tabs: group with `tabs = 3`, prompts on tabs 0, 1 and 2; Q cycles; `GetGroupActivePage` follows; `defaultTab = 2`; `tabs = 5` with p4 above 3 stops Q (JSON note).
13. Priority and transport: two prompts on the same control with priority 1 and 3; which one draws and completes. `transportMode` 1 and 2 on foot and on a horse/wagon.
14. Types and attributes: with a shop open (`NativeShop` demo), a type 0 prompt with attributes `{14, 17, 18}` shows; a default one does not; `DisablePromptsThisFrame` hides all.
    Also attributes 10 and 17 alone, to confirm the repo's comments.
15. Control disabled: `DisableControlAction` on the prompt's control hides it; re-enabling shows it.
16. `SetAllowedAction(INPUT_MOVE_UD)` on a hold: does the player still move up/down while holding (unverified role).
17. Cleanup: create ten prompts and groups in the example, `restart example-prompts`: none left (count with `UiPromptIsValid` on the old handles, which should all be false); repeat with `ensure native-lib`'s consumers and a crash in a handler (the loop must survive through `CallSafely`).
18. Contention: run a shop menu (`/demos prompts`) with a helper hold prompt on a key the shop's footer uses; verify the footer and the helper do not both complete, and that closing the shop restores the helper prompt.
19. Text: a label whose text block is not loaded (reads empty) and the fix (load the block); plain Lua string text; translated text; a long text.
20. Performance: 20 shown prompts and the shared loop; frame time with and without handlers.

Steps and commands: step N is `/promptN`; the arguments are listed in the example's README.

## 6. In-game results (2026-12-03, RedM b1491, raw natives)

Run with the `UiPrompt*` globals and `Citizen.InvokeNative`, keyboard, no repo code. Steps 4, 6, 7, 10,
13 (transport) and 15 to 20 were not run raw.

- **Return types:** `HasMashMode`, `HasHoldMode`, `IsValid`, `IsActive`, `HasHoldModeCompleted` and most
  reads return the numbers 0 and 1 (0 is truthy in Lua); only `HasStandardModeCompleted` and `IsPressed`
  return booleans. The wrappers convert. `IsPressed` stays false for hold prompts.
- **Restart:** `RestartModes` resets progress and completion in place, same handle, no flicker. A plain
  hold clears on release and needs neither restart nor recreate; restarted while the key is down it
  re-fires about every second (1343, 2367, 3383, 4401 ms for a 1000 ms hold). Auto fill completion and
  mash completion latch until restarted. The raw run assumed RestartModes also resets an auto fill
  hold; the helper run showed it does not (section 7), so the library restarts mashes in place and
  makes auto fill holds again.
- **Hold fills (ms from key down):** SHORT_TIMED_EVENT_MP 260, SHORT_TIMED_EVENT 300,
  MEDIUM_TIMED_EVENT 597, LONG_TIMED_EVENT 1498, PLAYER_FOCUS_TIMING 2008, PLAYER_REACTION_TIMING 3010,
  RUSTLING_CALM_TIMING 5002, `SetHoldMode(1000)` 1003. Progress is above 0 from the first frame after
  the key (one zero frame); `IsHoldModeRunning` is true from the first frame.
- **Auto fill:** `(4000, 570)` completes at 4040 ms with no input and about 570 ms after key down when
  held, then latches. With decay a press's progress drains again after release (0.37 to about 0.24) but
  the auto fill still completes.
- **Mash:** plain adds 0.1 per tap with no drain; auto fill `(3000, 10)` completes at about 3000 ms;
  with resistance and can fail the progress drains by `decreaseSpeed / 10` per second from the start
  progress and fails at 0 (7.0 fails after about 760 ms from 0.5); the manual can fail variant with the
  bear trap values failed at 0 after about 2 s.
- **Groups:** the active group needs setting every frame; a `lockTabs` of 4 stops Q changing the tab and
  3 does not; the default tab applies when the group first shows; an ambient group shows while the
  entity is within the radius and `DoesAmbientGroupExist` returned false while it showed. Two prompts on
  one control and priority: only the first created shows.
- **Contexts:** an entity context shows within the radius (resizable live); deleting the entity leaves
  the prompt valid and active, so the library removes it. Point and volume contexts show inside only.
- **Priority:** 0 to 3, the highest wins, a tie goes to the first created; 4 and 5 do not beat 3.
- **Over a shop menu:** only type 0 prompts on a frontend or menu control (`INPUT_FRONTEND_RS`,
  `FRONTEND_Y`, `GAME_MENU_TAB_LEFT_SECONDARY`, `GAME_MENU_OPTION`) draw; attributes make no difference
  there, a prompt with no `SetType` is hidden, and `INPUT_CONTEXT_*` and `INPUT_SHOP_SPECIAL` are
  hidden. `DisablePromptsThisFrame` hides all.
- **Attributes** 0, 1, 2, 9, 10, 11, 13, 14, 22 and 24 each alone drew the same; their roles stay
  (unverified). Two prompts on one physical key: only one draws.

## 7. In-game results of the helper (2026-12-03, RedM b1491, example-prompts)

Run with `/prompt1` to `/prompt20` and probe calls to `NativeLib.Prompts`; compared with section 6.

- **Auto fill holds re-fire:** after the first completion `HasHoldModeCompleted` reads true on every
  frame (`RestartModes` clears it for one frame), so polling reported done every frame. Recreating
  the prompt gives one done per fill; mashes restart in place fine, auto fill mash included.
- **Hidden prompts complete:** `SetVisible(false)` from the start still completed a held prompt
  (296 ms, twice); the raw run's mid-hold hide paused the fill. Disable the prompt as well.
- **Volumes:** `CreateVolumeCylinder` returns -1 (`DoesVolumeExist` false) and a prompt given it shows
  everywhere; `CreateVolumeSphere` and `CreateVolumeBox` work. `p_chair01x` is not in the game;
  `p_chair02x`, `p_chair04x` and `p_crate03x` are.
- **Transport mode and attributes:** 0 shows anywhere, 1 on foot and in cover, 2 mounted or in a vehicle
  (a cart too); attributes 0 to 35 never change that.
- **Holds:** the standard fill times match section 6 within 15 ms (297, 595, 1493, 1998, 245, 2990,
  4994); no re-fire while the key stays down; `HoldIndefinitely` never completes and `IsPressed` stays
  false.
- **Lock-on:** a prop focused with the right mouse button shows only the game's Emotes and Actions. A
  frozen ped with blocked events is never targeted; a walking ped shows the game's "Stranger" menu,
  and the prompts of its entity group join that menu under the game's title.
- **Shop:** `GAME_MENU_ACCEPT` fires with the shop's Buy; `FRONTEND_ACCEPT` is hidden;
  `AllowOverShop` does not make a world control show.
- **Cleanup:** every prompt stays valid after a resource restart; the library's stop handler leaves
  0 of 10 (example) and 0 of 5 (library only). A handler that errors is logged and the others run.
- **Tabs:** `GetGroupActivePage` reads -1 on the first frame; a group of the same name shown straight
  after keeps its old page, so the default tab applies only to a group that was gone for a moment.
- **Cost:** 20 prompts, with or without handlers: no measurable frame time (10.0 to 10.2 ms).
