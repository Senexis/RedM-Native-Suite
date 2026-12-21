# Opening the Screens

## From the game

The pause menu's Roles tile (on its Progress page) and the rank-up toasts' prompts open the
screens with no call needed: the resource takes over the game's own launch. A toast's prompt
opens on its role's page.

![The Collector rank-up toast with its Hold for details prompt](/screenshots/roles/rank-up-toast.webp)

## From a client script

Load the client API with `client_script "@native-roles/client/api.lua"`. It defines `NativeRoles`
on the client.

| Call | Does |
| --- | --- |
| `NativeRoles.Open(options?)` | Opens the role cards on the roles as they are set now; call it from a thread, as it waits for the cards' pictures. Returns `false` and a reason when it can't open. |
| `NativeRoles.Close()` | Closes it. |
| `NativeRoles.IsOpen()` | Whether it is open. |

| Option | What it does |
| --- | --- |
| `role` | Opens on this role's page instead of the cards; Back goes to the cards. |
| `interrupts` | Changes which of the [interrupts](/lib/guide/interrupts) in `NativeLib.GetInterrupts()` apply for this open: a table of check to mode, or `false` to turn them all off. |

```lua
CreateThread(function()
    local ok, reason = NativeRoles.Open({ role = "trader" })
end)
```

`Open` refuses with `"noRoles"` when no resource added a role, `"unknownRole"` for a `role` that
wasn't added, `"open"` when it is open already, `"busy"` when another UI app is up (the game decides
that), an interrupt's name such as `"dead"` while one holds, `"disabled"` while a resource has
turned the suite's UIs off, or `"stopped"` when `native-roles` doesn't run.

## From the server

Load `server_script "@native-roles/server/api.lua"`. The screens show the roles the player's
client has set.

```lua
NativeRoles.OpenFor(player, { role = "collector" })
NativeRoles.CloseFor(player)
```

## In the UI

Accepting a card opens its role's page, on the tab of the rank after the role's `rank`. The tab
bar moves between tiers of five ranks. A locked card with an `unlockPrice` has a held Unlock
prompt; an unlocked kit item has the prompts its `price` and `tokens` give it. When your handler
refuses something, its text shows in the tooltip until the focus moves (in red on the role cards,
plain on a role's page). The game's own texts come first; the ones the game words for one role
only are the resource's own, in `native-roles/locales/en.lua`.

![The Trader role page on its Novice tab, with the rank track, the kit and the focused reward's large picture](/screenshots/roles/role-page.webp)

![A refused purchase on a role's page: the focused Bandana's tooltip reads "You can't afford this." in plain text, above the Buy ($25.00) and Back prompts](/screenshots/roles/refusal.webp)
