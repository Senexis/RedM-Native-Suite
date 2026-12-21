# Formatting

The core writes out numbers, money, percentages, distances, speeds, weights, temperatures, times
of day and lengths of time for you, in every base game language and in the units in use: by default
the ones the player set in the game's own settings. Each `NativeShop.Format...` function returns a format value: put it
in any text field, or in a placeholder of one of your texts. The shop writes it out each time it
shows, so it follows a [language](./translations#picking-a-language) or [units](#units) change
while the menu is open.

```lua
{
    id = "camp",
    label = "Camp",
    rightText = NativeShop.FormatDistance(#(camp - GetEntityCoords(PlayerPedId()))),
    tooltip = NativeShop.GetText("camp.tooltip", { time = NativeShop.FormatAgo(secondsSinceVisit) }),
}
```

| Function | Gives, in English |
| --- | --- |
| `NativeShop.FormatNumber(value, decimals?)` | `1,234,567.5`, with the language's decimal mark and thousands separator (`1.234.567,5` in German). |
| `NativeShop.FormatMoney(dollars)` | `$12.50`, or `25¢` below a dollar, as the game writes money. |
| `NativeShop.FormatPercent(fraction, decimals?)` | `85%` for `0.85`. |
| `NativeShop.FormatDistance(meters)` | `150 m` and `12.4 km`, or `492 ft` and `7.7 mi` in imperial units. |
| `NativeShop.FormatSpeed(metersPerSecond)` | `36 kph`, or `22 mph` in imperial units. |
| `NativeShop.FormatWeight(kilograms, decimals?)` | `2.5 kg`, or `5.5 lb` in imperial units; 1 decimal by default. |
| `NativeShop.FormatTemperature(celsius)` | `21 °C`, or `70 °F` in imperial units. |
| `NativeShop.FormatTime(hours, minutes?)` | `15:05` on the 24-hour clock, or `3:05 PM` on the 12-hour clock. |
| `NativeShop.FormatDuration(seconds)` | The largest part and the one under it: `45 s`, `5 min 30 s`, `2 h 10 min`, `3 days 4 h`. A part that is zero is left out, so 2 hours is `2 h`. |
| `NativeShop.FormatAgo(seconds)` | How long ago, by its largest part: `just now` under a minute, then `5 min ago`, `2 h ago`, `3 days ago`. |

Each takes the game's own units: meters, meters a second (as `GetEntitySpeed` gives them),
kilograms, degrees Celsius, and hours from 0 to 23 (as `GetClockHours` gives them). Decimals are
rounded, never cut off. `decimals` is 0 by default, except 1 for `FormatWeight`. A value that is
not a number logs a warning and shows as 0. `FormatAgo` is written out from the seconds it was
given, so it doesn't count on by itself: give the row a new value to show a later time, such as from the menu's
`onTick`.

`NativeShop.ToString(value)` reads a format value as a string now, for anything that isn't a
shop text field, and `NativeShop.Translate` takes one as a placeholder value as well.

Money is the game's own cash text and percentages its `~1~%`. The unit names (feet, meters, miles,
kilometers, mph, kph, pounds and kilograms) and the rest are the core's own texts, translated into
every base game language, so they follow the language the player picks for the menus.

## Units

There are four units settings, and the formats read each one in this order: the player's own
pick, the server's, and the player's game settings.

| Setting | Formats | `true` | `false` | Game setting (native) |
| --- | --- | --- | --- | --- |
| `measurements` | Distance, speed | meters, kilometers, kph | feet, miles, mph | `SHOULD_USE_METRIC_MEASUREMENTS` |
| `weight` | Weight | kilograms | pounds | `_SHOULD_USE_METRIC_WEIGHT` |
| `temperature` | Temperature | Celsius | Fahrenheit | `_SHOULD_USE_METRIC_TEMPERATURE` |
| `clock` | Time of day | 24-hour clock | 12-hour clock | `_SHOULD_USE_24_HOUR_CLOCK` |

With nothing set, every player sees the units of their own game settings, and a player who
changes a game setting sees the new units the next time a menu shows. The game keeps each one
apart: a player can have distances in feet and temperatures in Celsius. The units don't follow
the language the player picks: a player who picks German while their game uses the 12-hour clock
sees `3:05 PM`, in that language's 12-hour form (`3:05 p. m.` in Spanish, `午後3:05` in Japanese).

A server can set any of them for every player in the core's
[`NativeLib.SetUnit`](/shop/reference/configuration), such as `NativeLib.SetUnit("measurements", true)` for metric
distances everywhere, and leave the others `nil` to follow the game.

The player picks their own in the core's [settings menu](./settings) (Units).
`NativeShop.SetUnits(setting, metric)` picks one for the player over both from script, and `NativeShop.SetUnits(setting, nil)` goes back to the server's or the game's. The
pick counts for every resource and is kept between sessions. What is open redraws in place at once, with no page turn, and
every resource gets the `units` event:

```lua
NativeShop.AddEventHandler("units", function(event)
    print(("%s is now %s"):format(event.setting, event.metric and "metric" or "imperial"))
end)
```

`NativeShop.GetUnits(setting)` returns the setting in use and where it comes from (`"player"`,
`"server"` or `"game"`), which a stepper needs to show the choice:

```lua
local metric, source = NativeShop.GetUnits("measurements")
local value = source ~= "player" and 1 or metric and 2 or 3 -- Default, Metric, Imperial
```

The demos' Content > Texts & Formats menu shows every format, and the demos' Settings > Units
menu picks each setting.
