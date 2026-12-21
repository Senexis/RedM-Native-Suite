# Moonshine

The moonshine shack's panel: a mash bar, the flavor, and a bottles bar.

```lua
local board = NativeBusiness.Show({
    business = "moonshine",
    mash = { value = 30, maximum = 50 },
    flavor = "wildCider",
    bottles = { value = 12, maximum = 50, threshold = 50 },
    showCash = false,
})
```

![The moonshine board: the mash bar with the still icon, the flavor Wild Cider Moonshine, and the bottles bar with its divider](/screenshots/business/hud-moonshine.webp)

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `mash` | [bar](/business/boards/bars) | empty | The mash bar, with the still icon. |
| `flavor` | string | `"unflavored"` | The flavor's name, in the game's own text. |
| `flavoring` | [bar](/business/boards/bars) or `false` | `false` | The flavoring time bar. While it is set, it shows in the flavor name's place. Takes `track`. |
| `flavorLabel` | `"shown"` or `"hidden"` | none | Shows or hides the flavor's name; by default it shows while there is no `flavoring`. `false` gives it back. |
| `bottles` | [bar](/business/boards/bars) | empty | The bottles bar, with the moonshine icon. Takes `threshold`. |
| `showCash` | boolean | `false` | As for the [trader](/business/boards/trader). |

## Flavors

`NativeBusiness.GetFlavors()` lists them in this order:

![The moonshine board with the flavor Agarita Sunrise Moonshine between a part-filled mash bar and an empty bottles bar](/screenshots/business/hud-flavor.webp)

| `flavor` | Shown as |
| --- | --- |
| `"unflavored"` | Unflavored |
| `"agaritaSunrise"` | Agarita Sunrise Moonshine |
| `"appleBerryCrumb"` | Apple Berry Crumb Moonshine |
| `"berryCobbler"` | Berry Cobbler Moonshine |
| `"berryMint"` | Berry Mint Moonshine |
| `"evergreen"` | Evergreen Moonshine |
| `"poisonPoppys"` | Poison Poppy's Moonshine |
| `"spicedIsland"` | Spiced Island Moonshine |
| `"tropicalPunch"` | Tropical Punch Moonshine |
| `"wildCider"` | Wild Cider Moonshine |
| `"wildCreek"` | Wild Creek Moonshine |

## Adding a flavor

While a flavor is added, show its time bar; once it is in, set `flavoring = false` so the name
shows again:

```lua
board:Update({ flavor = "berryMint", flavoring = { value = 0, maximum = 600 } })
board:SetBar("flavoring", { value = 300 })
board:Update({ flavoring = false })
```
