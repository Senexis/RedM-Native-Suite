# Destinations

`NativeFastTravel.Open` takes the menu's destinations, in the order they show:

```lua
NativeFastTravel.Open({
    destinations = {
        {
            id = "valentine",
            label = NativeFastTravel.GetGameText("STATION_VALENTINE"),
            description = NativeFastTravel.GetGameText("NFT_VALENTINE_DESC"),
            price = 6.5,
            region = "new_hanover",
            position = vector3(-175.067, 640.543, 114.133),
            heading = 90.0,
            data = { post = 3 },
        },
        {
            id = "rhodes",
            label = NativeFastTravel.GetGameText("STATION_RHODES"),
            price = 12.25,
            region = "lemoyne",
            -- your resource knows the player's cash; the menu doesn't
            disabled = NativeFastTravel.GetGameText("NFT_CANT_AFFORD_SHORT"),
        },
        { id = "camp", label = "Camp", disabled = "You do not have a Camp placed." },
    },
})
```

![The destination list: Annesburg, Armadillo, Blackwater, Colter, Emerald Station, Lagras, MacFarlane's Ranch and Manzanita Post with their fares, and the page count 1 of 15](/screenshots/fasttravel/destinations.webp)

| Key | Value | Shows |
| --- | --- | --- |
| `id` | a string or an integer, one of its own | Nothing: events name the destination by it. Required |
| `label` | a text: a string, a number, `NativeFastTravel.GetGameText(key)` or a translated text | The row's name. Required |
| `description` | a text | Under the list while the destination is focused |
| `price` | dollars, 0 or more, such as `6.5` | The fare on the right of the row. Left out, `$0.00` |
| `region` | a region's id | Which [region](./regions) lists it |
| `position` | a `vector3` | Nothing: the menu keeps it, and events don't give it. Look it up by the id when your resource [moves the player](./traveling) |
| `heading` | degrees | Nothing, as `position` |
| `disabled` | `true`, or a text | The row is gray and can't be picked; a text shows in the footer while it is focused. The game's `NFT_CANT_AFFORD_SHORT` is "You can't afford this route" |
| `footer` | a text | The footer while it is focused, in place of "Travel to ...". Such as the game's `NFT_VOUCHER_FOOTER` ("A Reward has been applied.") |
| `color` | a color's name, such as `"COLOR_YELLOW"` | The row's color. Left out, `"COLOR_WHITE"` |
| `prompt` | a text | The select prompt's text. Left out, the game's "Travel" (`IB_TRAVEL`) |
| `dollars`, `cents` | whole numbers | The fare's dollars and cents on their own, over `price` (which events still give) |
| `visible` | `false` | The row's contents hidden. Left out, `true` |
| `data` | anything | Nothing: events give it back |

The game's own station names are `STATION_<NAME>` and their descriptions `NFT_<NAME>_DESC`, for
`ANNESBERG`, `ARMADILLO`, `BLACKWATER`, `COLTER`, `EMERALD`, `LAGRAS`, `MACFARLANES`, `MANZANITA`,
`RHODES`, `SAINT_DENIS`, `STRAWBERRY`, `TUMBLEWEED`, `VALENTINE`, `VAN_HORN` and `WAPITI`. Its camp
and moonshine shack rows are `NFT_LOCATION_TYPE_CAMP_DESC` ("Camp") with `NFT_CAMP_DESC`, and
`NFT_LOCATION_TYPE_MOONSHINE_DESC` ("Moonshine Shack") with `NFT_MOONSHINE_DESC`.

## The menu's other keys

| Key | Value | Shows |
| --- | --- | --- |
| `header` | a text | The header; "Fast Travel" (the game's `NFT_BLIP`) by default |
| `regions`, `region` | see [Regions](./regions) | The filter above the list |
| `bounty` | a text | A red line under the description |
| `interrupts` | a table of checks, or `false` | The [interrupts](/lib/guide/interrupts) over `NativeLib.GetInterrupts()` for this menu |

![Annesburg's description with the red line Bounty: $25.00 under it](/screenshots/fasttravel/bounty-line.webp)

## The footer

While a destination is focused, the footer says, in this order: why the last pick of it was
refused, its own `footer`, its `disabled` text, or "Travel to" and its label ("Travel to
Valentine.").

![Annesburg's description over the footer Travel to Annesburg](/screenshots/fasttravel/description-footer.webp)

## Changing an open menu

`NativeFastTravel.Update(keys)` merges `header`, `destinations` and `bounty` into the menu
your resource has open. A new `destinations` list replaces the old one, and the focus stays on its
destination when it is still there. `false` clears `bounty`. The menu works nothing out on its own: to enable a destination the player
can now afford, send the list again with its `disabled` cleared. It answers `false` when your
resource has no menu open.

The suite's other setter forms do the same: `NativeFastTravel.Set("header", text)`,
`NativeFastTravel.Set({ ... })`, `NativeFastTravel.SetHeader(text)` and
`NativeFastTravel.Get("header")` (or `GetHeader()`) for the menu, and a handle for one destination:

```lua
local rhodes = NativeFastTravel.GetDestination("rhodes")
rhodes:SetDisabled(false)                 -- or rhodes:Set("disabled", false)
rhodes:Set({ price = 12, footer = nil })  -- or rhodes:Update({ ... })
print(rhodes:GetPrice())
```

## Opening

`Open` answers `true`, or `false` and why: `"open"` (a menu is open already), `"disabled"` (the
suite's UIs are off), `"empty"` (no valid destination), `"busy"` (the game didn't let the menu
launch), `"options"`, `"stopped"` (`native-fasttravel` isn't running) or an
[interrupt's](/lib/guide/interrupts) reason. Call it from a thread: it waits for the game to
let the menu launch.

`NativeFastTravel.Close()` closes the menu your resource opened, and `IsOpen()` says whether any is
open. Back closes it too.
