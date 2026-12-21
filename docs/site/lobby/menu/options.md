# Options & Outfits

## The game options

The **Game Options** row opens a page of steppers, one for each game option. Show the row
(`rows = { options = { visible = true } }`) and each option you offer. `NativeLobby.GetOption(id)`,
or a definition's `options`, gives each one's keys.

| Option | The game's label |
| --- | --- |
| `targetWins` | **Target Wins** |
| `targetScore` | **Target Score** |
| `timeLimit` | **Time Limit** |
| `timeOfDay` | **Time of Day** |
| `weather` | **Weather** |
| `cameraLock` | **Camera Lock** |
| `timeCycle` | **Time Cycle** |

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `label` | The option's label | A string or a text value | The game's |
| `values` | The values the stepper steps through | A list of strings or text values | `{}` |
| `index` | The value shown, from 1 | A whole number | `1` |
| `tooltip` | The footer while it is focused | A string, a text value or `false` | The game's; `timeOfDay` has none |
| `visible` | Whether it shows | `true` or `false` | `false` |
| `enabled` | Whether it can be turned | `true` or `false` | `true` |

Turning one changes its `index` and sends `option` with the `option`, the `index` and the
`value`. What the option does to the match is your resource's. A host-only option is one you
disable for everyone else.

```lua
NativeLobby.GetOption("weather"):Update({
    visible = true,
    values = { "Sunny", "Rain", "Fog" },
    index = 2,
})
```

## Outfits

The **Outfits** row opens a list of outfits, a list your resource gives like the
[players](/lobby/menu/players).

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `label` | The outfit's name | A string or a text value | `""` |
| `icon` | The picture at the end of the row, such as a tick on the one worn | An image, `{ dict, texture }`, or `false` | `false` |
| `tooltip` | The footer while it is focused | A string, a text value or `false` | `false` |
| `visible` | Whether it shows | `true` or `false` | `true` |
| `enabled` | Whether it can be picked | `true` or `false` | `true` |

Picking one sends `select` with the `outfit`. Changing clothes is your resource's.
