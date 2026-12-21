# Bait Counter

The line in the top right corner that shows the bait or lure on the line, how many are left, and
a bobber or lure icon. `NativeHud.GetBaitCounter()` gives its one
handle. It has nothing to do with the [match HUD](/hud/parts/layouts): it shows and hides on its
own, with or without a HUD.

![The bait counter: Bread Bait, a count of 10 and the bobber icon](/screenshots/hud/bait.webp)

```lua
local bait = NativeHud.GetBaitCounter()
bait:Set({ name = "Bread Bait", count = 12 })
bait:Show()

-- After a cast
bait:SetCount(11)
```

## Showing it

| Call | What it does |
| --- | --- |
| `bait:Show()` | Shows the counter. It stays until a resource hides it, or the resource that showed it stops. |
| `bait:Hide()` | Hides the counter. |
| `bait:IsShown()` | Whether the counter is up, whichever resource showed it. |

The counter shows while the game's fishing HUD context is on, which `Show` enables
([`Config.baitHudContext`](/hud/reference/configuration)). That context also hides the
ammo, cash and honor and fades the radar out. Other
HUD contexts still hide the counter, as they hide the rest of the HUD: menus, photo mode and
cutscenes.

## The keys

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the line shows while the counter is up | `true` or `false` | `true` |
| `name` | The bait or lure, on the left | A string, a number, a [text value](/lib/building/texts) or `NativeHud.GetGameText(key)` | Empty |
| `count` | How many are left, in large text | The same as `name`; a number shows as a number | Empty |
| `icon` | The icon on the right | A texture name (or hash) of the game's `ammo_types` dictionary | `"FISHING_TYPE_BOBBER"` |

Every key has its setter and getter (`bait:SetCount(...)`, `bait:GetCount()`).
`bait:Set(key, value)`, `bait:Set({ ... })` and `bait:Update({ ... })` set any of them, and
`NativeHud.unset` clears one in a patch (`bait:Update({ count = NativeHud.unset })`), since a nil
in a patch leaves the key as it is; `bait:Set(key, nil)` clears one too. The last resource to set a key wins; when it stops, the
key goes back to its default. When `native-hud` restarts, each resource's API gives its keys
again and shows the counter again if it showed it.

## The fishing wheel's icon

The counter's `icon` is the same field of the game's data as the
[fishing wheel](/quickselect/wheels/fishing)'s tackle icon, which `native-quickselect` sets with
`SetTackle`. Both write the same field, so the last one written shows in both.

## The example

`/huddemo bait` in `example-hud` keeps a tackle box of three baits and a lure. `cast` uses one
bait and puts the next tackle on the line when it runs out, `next` changes the tackle, and `rod`
shows the counter only while you hold a fishing rod. See
[Installation](/hud/guide/installation#trying-the-example).
