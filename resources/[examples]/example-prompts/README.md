# Prompts Example

Every prompt mode of `NativeLib.Prompts`, one command per step of the in-game test plan: press,
holds, mashes, contexts, groups, tabs and cleanup. Each command removes what the last one made, shows
its prompts and prints in the F8 console what to look for and what the prompts report (completions,
fill times, progress, handles after a restart, gone prompts).

## Setup

```
ensure native-lib
ensure example-prompts
```

## Commands

| Command | What it does |
| --- | --- |
| `/prompts` | Prints the help. `/prompts clear` removes everything the steps made; `/prompts status` lists the prompts and the restart mode. |
| `/prompt1 [release]` | A press prompt; with `release` it completes on the release. |
| `/prompt2 [short\|medium\|long\|focus\|mp\|calm\|reaction]` | A hold of each standardized type, with its fill time; cycles without a name. |
| `/prompt3 [decay]` | A hold that fills by itself (4000 ms after a 570 ms hold); with `decay` it drains when idle. |
| `/prompt4` | A hold that never completes. |
| `/prompt5 [plain\|autofill\|resistance\|fail\|fast\|manual\|manualfail\|indefinite]` | A mash prompt of that variant. |
| `/prompt6 [visible\|enabled\|text]` | A hold whose visible, enabled or text changes live. |
| `/prompt7` | Toggles the urgent pulse. |
| `/prompt8 [native\|recreate]` | An auto fill hold and a mash restarted in place (default) or by recreating. |
| `/prompt9 [point\|entity\|volume\|resize\|delete]` | A prompt at a point, on a prop or in a volume; `resize` makes the radius 3; `delete` deletes the prop. |
| `/prompt10 [off]` | An entity group with the interaction lockon prompt; `off` unregisters it. |
| `/prompt11 [fixed\|empty\|title\|entity\|ambient\|stop]` | The kinds of groups. |
| `/prompt12 [tabs\|default\|lock]` | A group with tabs, a default tab or a locked range. |
| `/prompt13 [transport <0-2>]` | Two priorities on one control, or a transport mode. |
| `/prompt14 [frontend\|over\|plain\|a10\|a17\|hide]` | Type 0 prompts over a shop menu; only `frontend` (a frontend control) should draw. |
| `/prompt15 [off\|on]` | Disables the prompt's control every frame, or lets it back. |
| `/prompt16` | A hold that lets `INPUT_MOVE_UD` through. |
| `/prompt17 [check\|crash]` | Ten prompts and a group; after `restart example-prompts`, `check` counts what is left; `crash` makes a handler fail. |
| `/prompt18` | A hold on the key a shop's footer uses. |
| `/prompt19 [string\|unloaded\|loaded\|translated\|long]` | The texts a prompt takes. |
| `/prompt20 [handlers] [count]` | Many prompts, and the average frame time. |

The controls are `INPUT_CONTEXT_A`, `INPUT_CONTEXT_B` and `INPUT_CONTEXT_X`. The full list of what
to check at each step is in the [Prompts guide](../../../docs/site/lib/building/prompts.md).
