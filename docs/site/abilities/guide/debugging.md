# Debugging

## Warnings

The client API prints a warning in the F8 console when a value is refused, naming your resource,
the card, tier or slot, the key and what was wrong:

```
[NativeAbilities] Warning: A value was refused. Ignoring it.
  Resource: my-abilities
  Card: paint_it_black
  Key: tier
  Problem: tier should be a tier number from 1 to 3
```

## Debug mode

`setr native_abilities_debug 1` also warns about things that work but are probably not meant,
such as an `OpenFor` from the server that didn't open the page, and about handlers that hold up
the game longer than `NativeLib.SetSlowWarningMs` before their first `Wait`.

## Tracing

`setr native_abilities_trace 1` prints the resource's own steps to the F8 console.

## Common problems

| You see | It means |
| --- | --- |
| `Open` returns `false, "busy"` | Another UI app is up, or the game didn't allow the abilities app within `NativeLib.SetLaunchWaitMs`. |
| `Open` returns an interrupt's name, such as `"dead"` | That [interrupt](/lib/guide/interrupts) holds. Change it with `NativeLib.SetInterrupt` in the resource's `config.lua`, or for one open. |
| `Open` returns `false, "disabled"` | A resource turned every suite UI off. |
| Buy or Equip does nothing | No resource listens to the event, or its handler didn't set anything. See [Player Actions](/abilities/cards/actions). |
| A card or slot shows locked | A resource set it locked: nothing locks it for you. |
| Everything went back to the defaults | `native-abilities` restarted. Set your cards and slots again in the `start` event. |
