# Languages & Units

Each player's language and units are kept once, by the running `native-lib` resource, for every
suite resource at once. A pick a player makes in one resource's menu, such as the shop's
[settings menu](/shop/guide/settings), holds in all of them, and is kept on the player's machine
between sessions.

## Language

Every suite resource shows its own texts in the game's language, unless the player picked
another. The shop and the library are translated into all 13 of the game's languages (with the
game's own texts first). The other resources use the game's own texts where it has them, and ship
the rest in English (`locales/en.lua`); a server adds a language by adding a file to the
resource's `locales/` folder. See the shop's [Translations](/shop/guide/translations) for how
language files are written; every suite resource reads them the same way.

The game's own texts stay in the game's language: only the resources' language files and the
formats follow the pick.

A server script's texts use the resource's `<resource>_language` convar, such as
`setr native_shop_language fr`, and English when it isn't set.

## Units

Distances, speeds, weights, temperatures and the time of day show in the units the player picked,
else in the resource's `NativeLib.SetUnit`, else in the player's game settings:

| Setting | `true` | `false` |
| --- | --- | --- |
| `measurements` | metric (meters and kilometers) | imperial (feet and miles) |
| `weight` | kilograms | pounds |
| `temperature` | Celsius | Fahrenheit |
| `clock` | the 24-hour clock | the 12-hour clock |

`nil` follows each player's game settings. The shop's [Formatting](/shop/guide/formatting) page
shows the formats themselves.

## Player settings

A resource can keep settings of its own for each player, also through the library, so they are
kept in the same place and last between sessions. A suite-style resource reads and writes them
with `NativeLib.Settings.Get(name, default)` and `NativeLib.Settings.Set(name, value)` (a string,
number or boolean; `nil` forgets the pick). To hear a change, set `NativeLib.Settings.OnChange` to a
function that takes `name` and `value`. With the
shop running, `NativeShop.AddSettings` puts the resource's own settings menu in the shop's
settings menu. See [Player Settings](/shop/guide/settings#adding-your-own-settings).
