# The Horse Panel

The horse item wheel shows a panel above it for the closest horse (the game picks it: the one the
player rides or stands next to):

- **Speed** and **acceleration**, each with its equipment and capacity bars, from the horse's own
  attributes.
- **Bonding**: the bonding level icon, owned or temporary.
- **Name**, **coat** and **handling**, which only your server knows, from your resource.

```lua
NativeQuickSelect.SetHorseInfo(horse, {
    name = "Buttercup",
    coat = "COAT_PALDAP", -- the game's text key: "Palomino Dapple"
    handling = "HORSE_HANDLING_STANDARD", -- "Standard"
    owned = true, -- the owned bonding icon
})
```

`horse` is the horse's entity; give the info when your resource spawns it. `coat` and `handling`
take the game's text keys (`COAT_*`, and `HORSE_HANDLING_HEAVY`,
`_STANDARD`, `_RACE` or `_ELITE`). `NativeQuickSelect.SetHorseInfo(horse, nil)` forgets the horse,
and info for a horse that no longer exists is dropped. A horse nobody gave info for shows its stats
and a temporary bonding icon. Mules and donkeys show no panel.

What the panel reads from the horse can be given too, and wins over the game's attributes:

| Key | Value | Shows |
| --- | --- | --- |
| `speed`, `acceleration` | `{ value, equipment, capacity }`, each 0-10 | The stat's three bars. |
| `bonding` | 0-4 | The bonding level on the icon. |

`NativeQuickSelect.SetHorsePanel(false)` leaves the panel to another resource, and `nil` gives it
back to native-quickselect.
