# Debugging

## Warnings

An emote that can't be added, or a key that isn't valid, prints a warning in the F8 console that
says what is wrong and what the wheel did about it, naming your resource:

```
[NativeEmotes] Warning: An emote needs a label, or a kit emote the game has a name for. Not adding it.
```

`NativeEmotes.AddEmote` then returns `nil`, and `AddEmotes` leaves that emote out of the list it
returns. A setter given a wrong value warns, changes nothing and returns `false`.

## Debug mode

`setr native_emotes_debug 1` (or `NativeEmotes.SetDebug(true)` from your resource) also warns
about handlers that hold up the game longer than `NativeLib.SetSlowWarningMs` before their first
`Wait`.

## Tracing

`setr native_emotes_trace 1` prints the wheel's own steps (opening, focus, equipping) to the F8
console, to follow what happened and in which order.

## Command

`/native_emotes` prints whether the wheel is ready, open and held. `/native_emotes open [seconds]`
opens it as the game's prompt does, after the wait (up to 10 seconds) so you can close the console
and hold the emote control; `/native_emotes close` closes it.

## Common problems

| You see | It means |
| --- | --- |
| The wheel doesn't open | An [interrupt](/lib/guide/interrupts) holds, such as crouching or the pause menu, or a resource turned it off. `NativeEmotes.Open()` returns the reason, or `"loading"` while the wheel isn't ready. |
| Using an emote does nothing | Nothing plays it: listen to `use` and play `event.kit` (see [Kit Emotes](/emotes/wheel/kit-emotes#playing)). |
| A slot button plays nothing | The slot is empty or its emote disabled, nothing plays the `use` event, or the game won't equip the kit emote you handed it (`NativeEmotes.Equip` returns `false`). |
| A picture is missing | Its texture dictionary didn't load in time; a warning names it. Kit emotes' pictures are in `multiwheel_emotes`. |
| The Favor prompt does nothing | Nothing set the emote's `favorite`: listen to `favorite` (see [Favorites & Manage](/emotes/wheel/favorites)). |
