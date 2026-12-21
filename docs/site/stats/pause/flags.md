# Pause Menu Flags

Eight bools at the root of the game's datastore show or enable items in the pause menu and the
player menu, and two more in the `pause_menu_root` container show the new-content stars. The game's `pause_menu` script adds them when the pause menu opens and removes them when it closes. `NativeStats.SetPauseFlags` sets them
from your resource.

```lua
NativeStats.SetPauseFlags({ photoMode = true, photoModeVisible = true })
NativeStats.SetPauseFlags({ photoMode = NativeStats.unset })  -- back to the game's value
```

| Flag | Datastore field | Read by |
| --- | --- | --- |
| `photoMode` | `bEnablePauseMenuPhotoMode` | The pause menu's first screen (`pause/indices/root_index`): whether the photo mode item can be picked. |
| `photoModeVisible` | `bPauseMenuPhotoModeVisible` | The same screen: whether the photo mode item shows. |
| `save` | `AllowedToSave` | The save game cards (`pause_gamesaves_index`). |
| `replay` | `bAllowedToReplay` | The player menu's mission log details (`log_mission_details`): the replay prompt. |
| `abandon` | `bAllowedtoAbandon` | The same screen: the abandon prompt. |
| `storyReplay` | `bPauseMenuAllowedToReplay` | The story progress mission rows (`progress_mission_list_item`): replaying a mission. |
| `checklist` | `bDisplayMissionChallengeChecklist` | The mission checklists of the story chapters and the co-op missions pages. |
| `checklistToggle` | `bAllowChecklistToggle` | The story mission rows: toggling the checklist. |
| `hubStar` | `pause_menu_root.hub_new_star_visible` | The pause menu's first screen: a gold star next to Benefits. |
| `progressStar` | `pause_menu_root.progress_new_star_visible` | The same screen: a gold star next to Progress. |

## How they are written

- A flag is written when it is set, then again every half second while the pause menu runs (its
  script adds the flags with its own values when it opens) and once after it closes (its script
  removes them).
- No game script makes `pause_menu_root`, so native-stats creates it with the first star. A star given back
  to the game, or whose resource stopped, is written `false`: hidden, as without the container.
- The last resource to set a flag owns it. When that resource stops, the flag goes back to the
  game: nothing writes it any more, and the pause menu's script gives it its own value the next
  time the pause menu opens.
- A key that isn't a flag above, or a value that isn't a boolean or `NativeStats.unset`, is skipped
  with a warning, and `SetPauseFlags` gives back `false`.
- `NativeStats.GetPauseFlags()` gives back the flags set, by name. `/native_stats state` prints
  them.
