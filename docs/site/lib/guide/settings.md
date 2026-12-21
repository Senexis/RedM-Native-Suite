# Shared Settings

The library's settings have one method each, on `NativeLib`. A resource's `config.lua` calls the
ones it changes, so a server owner changes a setting for one resource by editing or adding a call
there. Two resources can be set differently: the emote wheel follows different
interrupts than the shop. A setting nothing sets keeps its default.

| Method | Default | Meaning |
| --- | --- | --- |
| `NativeLib.SetSlowWarningMs(limitMs)` | `5` | In debug mode, how long a resource's handler may run before its first `Wait` without a warning. |
| `NativeLib.SetWatchIntervalMs(intervalMs)` | `50` | How often the library's one shared loop runs the checks that are made while nothing is open, such as a bound key or the handheld catalog. |
| `NativeLib.SetLaunchWaitMs(waitMs)` | `3000` | How long opening a UI app waits for the game to allow it before it gives up. |
| `NativeLib.SetUnit(kind, metric)` | all `nil` | The units one kind of number shows in for players who didn't pick their own: `"measurements"` (distances and speeds), `"weight"`, `"temperature"` or `"clock"`, with `true` for metric (or the 24-hour clock), `false` for imperial (or the 12-hour clock), or `nil` to follow each player's game settings. See [Languages & Units](./languages). |
| `NativeLib.SetInterrupt(check, mode)` | off | One check that keeps the resource's UI from opening or closes it. See [Interrupts](./interrupts). |
| `NativeLib.SetInterruptApps(apps)` | `{}` | The UI apps the `app` check looks for. |
| `NativeLib.SetInterrupts(preset, checks)` | `"none"` | Every check at once: a preset, `"none"` or `"menu"`, and checks over it. |
| `NativeLib.SetWalletHidden(hidden)` | `false` | Hides the game's cash, gold and token display. See [Hiding the wallet](#hiding-the-wallet). |

Each has a `Get` to read it back: `NativeLib.GetSlowWarningMs()`, `GetWatchIntervalMs()`,
`GetLaunchWaitMs()`, `GetUnit(kind)`, `GetInterrupts()` and `GetWalletHidden()`.

```lua
-- native-crafting/config.lua
NativeLib.SetInterrupts("menu", {
    melee = true,
    mounted = true,
    apps = { "shop_menu", "satchel", "abilities" },
})

-- Added by a server owner: metric distances for this resource only
NativeLib.SetUnit("measurements", true)
```

A method given a setting, check, preset or value that doesn't exist, most likely a typo, warns
once in the console and changes nothing.

## Hiding the wallet

RedM leaves the game's own wallet empty, so wherever the game shows the player's cash, gold or
tokens, it shows zeros. `NativeLib.SetWalletHidden(true)` hides that display by adding the game's
`HUD_CTX_IN_GUARMA_AND_BROKE` HUD context.

```lua
-- Added by a server owner to any one suite resource's config.lua
NativeLib.SetWalletHidden(true)
```

Unlike the other settings, the wallet is one display for the whole game, so it isn't set per
resource: it stays hidden while **any** running resource hides it, and shows again once none
does, whether each called `NativeLib.SetWalletHidden(false)` or stopped. It also shows again when
`native-lib` stops. Setting it in one resource's config is enough.

The context hides the display during play, such as next to the HUD and when the HUD reveal key is
pressed. Some UI apps, such as the abilities page, draw their own wallet and may still show it.

## Each resource's config

| Resource | Its configuration page |
| --- | --- |
| `native-abilities` | [Configuration](/abilities/reference/configuration) |
| `native-bounties` | [Configuration](/bounties/reference/configuration) |
| `native-business` | [Configuration](/business/reference/configuration) |
| `native-camera` | [Configuration](/camera/reference/configuration) |
| `native-crafting` | [Configuration](/crafting/reference/configuration) |
| `native-death` | [Configuration](/death/reference/configuration) |
| `native-documents` | [Configuration](/documents/reference/configuration) |
| `native-emotes` | [Configuration](/emotes/reference/configuration) |
| `native-fasttravel` | [Configuration](/fasttravel/reference/configuration) |
| `native-fishing` | [Configuration](/fishing/reference/configuration) |
| `native-honor` | [Configuration](/honor/reference/configuration) |
| `native-hub` | [Configuration](/hub/reference/configuration) |
| `native-hud` | [Configuration](/hud/reference/configuration) |
| `native-huntmap` | [Configuration](/huntmap/reference/configuration) |
| `native-inspect` | [Configuration](/inspect/reference/configuration) |
| `native-leaderboard` | [Configuration](/leaderboard/reference/configuration) |
| `native-ledger` | [Configuration](/ledger/reference/configuration) |
| `native-lobby` | [Configuration](/lobby/reference/configuration) |
| `native-location` | [Configuration](/location/reference/configuration) |
| `native-locker` | [Configuration](/locker/reference/configuration) |
| `native-map` | [Configuration](/map/reference/configuration) |
| `native-minigames` | [Configuration](/minigames/reference/configuration) |
| `native-missioninfo` | [Configuration](/missioninfo/reference/configuration) |
| `native-objectives` | [Configuration](/objectives/reference/configuration) |
| `native-playermenu` | [Configuration](/playermenu/reference/configuration) |
| `native-playstyle` | [Configuration](/playstyle/reference/configuration) |
| `native-quickselect` | [Configuration](/quickselect/reference/configuration) |
| `native-rank` | [Configuration](/rank/reference/configuration) |
| `native-rewards` | [Configuration](/rewards/reference/configuration) |
| `native-roles` | [Configuration](/roles/reference/configuration) |
| `native-satchel` | [Configuration](/satchel/reference/configuration) |
| `native-shelf` | [Configuration](/shelf/reference/configuration) |
| `native-shop` | [Configuration](/shop/reference/configuration) |
| `native-stats` | [Configuration](/stats/reference/configuration) |
| `native-tithing` | [Configuration](/tithing/reference/configuration) |
| `native-wanted` | [Configuration](/wanted/reference/configuration) |
