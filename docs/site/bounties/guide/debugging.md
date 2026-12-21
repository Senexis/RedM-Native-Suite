# Debugging

## Debug mode

`setr native_bounties_debug 1` warns about handlers that hold up the game longer than
`NativeLib.SetSlowWarningMs`, and about calls for a browse your resource didn't open. A refused
value (an unknown key, or a value of the wrong kind) always warns in the F8 console, naming your
resource, and so does a board whose flow block doesn't load or enter, or a poster texture
dictionary that doesn't load within `Config.loadTimeoutMs`. `NativeBounties.SetDebug(true)` turns
debug mode on from script, without the convar.

## Tracing

`setr native_bounties_trace 1` prints every key a resource sets, with its handle, value and
resource, and every browse event, to the F8 console.

## The state command

`/native_bounties` prints whether the board shows and which resources show it, who browses it and
the focused slot, and every poster's keys with the resource that set each one.
`/native_bounties close` closes the open browse, whichever resource opened it, with the reason
`"script"`, and cuts back to the gameplay camera.

## Common problems

| You see | It means |
| --- | --- |
| `poster:Set` returns `false` | The key or the value was refused; the F8 console says why. |
| The board shows nothing | No resource shows it (`NativeBounties.Show()`), no bounty poster prop is near, no poster is visible, or the flow block didn't load (a warning says so). `/native_bounties` says which of the first three. |
| A prop shows only one poster | Each slot shows on its own model: slot 1 on `mp005_p_mp_bountyposter01x`, 2 on `02x`, 3 on `03x`. Stand all three. See [The Posters](/bounties/board/posters#the-props). |
| A stood prop can't be seen | It faces the wall or stands inside the board. A poster's front faces the model's +Y: give it the board's heading plus 180, just in front of the planks. |
| A poster has no picture | Its texture dictionary didn't load: the F8 console names it. Stream it, or name one the game has. |
| A slot shows the wrong poster | Its wanted poster and legendary poster are both visible: the wanted one shows. Show one at a time. |
| `NativeBounties.Open` returns `false, "busy"` | Somebody already browses the board. |
| `NativeBounties.Open` returns `false, "bad options"` | `entities`, `camera` or a `prompts` value has the wrong type. See [Browsing the Board](/bounties/board/browsing). |
| `NativeBounties.Open` returns `false, "notRunning"` | `native-bounties` isn't started. |
| There is no camera at the board | `Config.camera` is `false`, or `Open` named no props (and no `camera` prop). |
| A pick does nothing | Nothing answers it: a `pick` handler changes the board. |
| `Close` from the console does nothing | Only the resource that opened the browse closes it. Use `/native_bounties close`. |
| A board prompt is missing | Another resource turns its control off every frame (the game hides a turned-off control's prompt), or holds a prompt of its own on the same control at the critical priority. |
