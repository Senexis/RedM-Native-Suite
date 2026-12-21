# Opening the Page

## From the game

The pause menu's Progress tile opens the page while its `enabled` key is `true`, and a toast's
prompt opens it too, with no call needed: the resource takes over the game's own launch. It
closes again when no pass is set or an interrupt holds.

## From a client script

Load the client API with `client_script "@native-rewards/client/api.lua"`. It defines
`NativeRewards` on the client.

| Call | Does |
| --- | --- |
| `NativeRewards.Open(options?)` | Opens the page on the pass as it is set now; call it from a thread, as it waits for the page's pictures. Returns `false` and a reason when it can't open. |
| `NativeRewards.Close()` | Closes it. |
| `NativeRewards.IsOpen()` | Whether it is open. |

| Option | What it does |
| --- | --- |
| `page` | Opens a VIP page instead of the season page: `"vip"` (the purchase page, then back to the season page), `"buy"` (the purchase page alone) or `"info"` (the pass's info). |
| `rank` | Opens the season page on this rank. |
| `interrupts` | Changes which of the [interrupts](/lib/guide/interrupts) in `NativeLib.GetInterrupts()` apply for this open: a table of check to mode, or `false` to turn them all off. |

```lua
CreateThread(function()
    local ok, reason = NativeRewards.Open({ rank = 10 })
end)
```

`Open` refuses with `"noPass"` when no pass is set, `"open"` when it is open already, `"busy"`
when another UI app is up (the game decides that), an interrupt's name such as `"dead"` while one
holds, `"disabled"` while a resource has turned the suite's UIs off, `"unknownPage"` for a `page`
it doesn't have, or `"stopped"` when `native-rewards` doesn't run.

## From the server

```lua
NativeRewards.OpenFor(player, { page = "vip" })
NativeRewards.CloseFor(player)
```

`OpenFor` takes the same options as `Open`, on the pass the player's client has set.

## Texts

The game's season texts come from data RedM doesn't load, so the texts a resource leaves unset
are the resource's own, in `native-rewards/locales/en.lua`.
