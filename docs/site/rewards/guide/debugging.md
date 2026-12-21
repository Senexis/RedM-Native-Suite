# Debugging

## Warnings

The client prints a warning in the F8 console when a resource gives a value `native-rewards`
refuses: a key it doesn't have, or a value of the wrong kind, such as `reward:SetPrompt("buy")`.
The warning names the resource, the key and what it should be, and the call returns `false`.

## Debug mode

`setr native_rewards_debug 1` also warns on the client about things that work but are probably
not meant, such as an `OpenFor` from the server that didn't open the page, and about handlers that
hold up the game longer than `NativeLib.SetSlowWarningMs` before their first `Wait`.

## Tracing

`setr native_rewards_trace 1` prints the client's own steps to the F8 console.

## Common problems

| You see | It means |
| --- | --- |
| `Open` returns `false, "open"` | The app is already open. |
| `Open` returns `false, "disabled"` | A resource turned every suite UI off. |
| `Open` returns `false, "unknownPage"` | `options.page` isn't `"vip"`, `"buy"` or `"info"`. |
| `Open` returns `false, "stopped"` | `native-rewards` isn't running. |
| `Open` returns `false, "noPass"` | No resource has set a pass, or it was cleared. |
| `Open` returns `false, "busy"` | Another UI app is up, or the game didn't allow the rewards app within `NativeLib.SetLaunchWaitMs`. |
| `Open` returns an interrupt's name, such as `"dead"` | That [interrupt](/lib/guide/interrupts) holds. |
| A reward shows no prompt | Its `prompt` is `false`: set it to `"claim"`, `"skip"` or `"buyVip"`. |
| Claiming changes nothing | Nothing changes until your `claim` handler sets the reward's `owned` (and its `prompt`). |
| The tile doesn't open the page | Its `enabled` is `false`, or no pass is set. |
