# Stables

The [Stables page](/playermenu/menu/root#stables) opens the horses and the vehicles. Each has the
owned list, the specialty (default) pages, which show the same list, and the access steppers. The
menu shows what you set; which horse is active is your resource's.

## Horses

`NativePlayerMenu.GetPage("horses")`

![The Owned Horses list with Buck ticked and Dusty focused, above the rings and the stats block](/screenshots/playermenu/owned-horses.webp)

| Key | Default | What it shows |
| --- | --- | --- |
| `horses` | none | The horses, `{ { id, name, subtitle, icon, checked, enabled, stats }, ... }` |
| `access` | none | The Horse Access stepper |
| `cargoAccess` | none | The Cargo Access stepper |
| `leading` | none | The Allow Leading stepper |
| `dismountEnabled` | `false` | Dismount, usable (on the vehicles page too) |
| `filter` | "Owned Horses" | The list's header |
| `filterIcons` | `false` | The arrows either side of the header |
| `name` | `""` | The horse options page's name |
| `dismissEnabled` | `true` | The horse options page's Dismiss |
| `summary` | `""` | The horse summary line |
| `statsPromptVisible` | `true` | The stats / info toggle prompt (on the vehicles list too) |
| `statsPromptText` | "Info" | Its text |
| `statsVisible` | `true` | The stats block (on the vehicles list too) |

::: details The Horses page
![The Horses page: Owned Horses, Specialty, the Horse Access and Cargo Access steppers on Owner, Allow Leading on No, and Dismount grayed](/screenshots/playermenu/horses-options.webp)
:::

A horse is `{ id = "buck", name = "Buck", subtitle = "Lv 4", checked = true, stats = { ... } }`:
`icon` replaces the owned-horse blip, `checked` ticks it and `enabled = false` grays it.
Focusing a horse fills the stats block from its `stats`:

```lua
stats = {
    view = "stats", -- or "info": the stats or the info view
    speed = 6, speedEquipment = 1, speedCapacity = 8, -- bars, 0 to 10
    acceleration = 5, accelerationEquipment = 1, accelerationCapacity = 7,
    handling = "Standard", type = "Race", breed = "Morgan", coat = "Bay", gender = "Male",
    health = { value = 0.8, max = 7, core = 15, overpowered = false, expiring = false, preview = { value = 0.9, core = 15 } },
    stamina = { value = 0.6, max = 6, core = 12 },
    bonding = 2, -- the bonding ring's level, 0 to 4
}
```

A ring's `value` is the meter (0 to 1, empty shows depleted), `max` the unlocked most as a state,
`core` the core's state, `overpowered` and `expiring` its overpower marks, and `preview` an item's
effect shown over it. `bonding` picks the third ring's icon; without it that ring stays empty.

The Info prompt turns the stats block between the stats and the info view, for every row until
the menu closes (`view` in `stats` is only where it starts). It sends `select` with `item`
`"view"`, the `view` it turned to and the focused row's `id`; on the vehicles list `page` is
`"vehicles"`. The specialty pages have no Info prompt.

Owned Horses and Dismount move on by themselves, sending `select` with `item` `"open"` and
`"dismount"`. Picking a horse sends `item` `"horse"` and its `id`; turning a stepper sends `change`.

## Vehicles

`NativePlayerMenu.GetPage("vehicles")`

| Key | Default | What it shows |
| --- | --- | --- |
| `vehicles` | none | The vehicles, as the horses |
| `access` | none | The Vehicle Access stepper |
| `filter` | `""` | The list's header |
| `filterIcons` | `false` | The arrows either side of the header |
| `name` | `""` | The vehicle options page's name |
| `dismissEnabled` | `true` | The vehicle options page's Dismiss |

A vehicle's `stats` are `{ view, maxSpeed, acceleration, steering, description }`, each a text.
Picking a vehicle sends `item` `"vehicle"` and its `id`. The vehicles page's rows send `focus` and
`select` with `item` `"vehicles"`, `"access"` and `"dismount"`, as the horses page's do; both
pages' specialty rows send `"specialtyRace"`, `"specialtyCoop"`, `"specialtyCompetitive"` and
`"specialtyFreeroam"`.

The game's vehicle stables have no Specialty row, though the flow links its specialty pages: with
the menu on the vehicle stables, `NativePlayerMenu.Show("vehicleSpecialty")` moves it there. They
are the horse specialty pages' screens (SPECIALTY, with Race, Story Mission, Competitive and Free
Roam).
