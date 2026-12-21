# Debugging

## Warnings

Your resource's F8 console shows a warning when `native-roles` refused something:

| Warning | It means |
| --- | --- |
| A value was refused. Ignoring it. | A definition or a setter had a key that doesn't exist or a value of the wrong kind. The warning names the role, rank or item, the key and what was wrong, and the call returns `false` (or `nil` for `AddRole` and `AddKitItem`). |
| The role progression app has no event by this name. Not listening. | `NativeRoles.AddEventHandler` got a name that isn't one of the [events](/roles/reference/events). |

## Debug mode

`setr native_roles_debug 1` also warns about things that work but are probably not meant, such as
an `OpenFor` from the server that didn't open the screens, a game launch the resource closed, and
handlers that hold up the game longer than `NativeLib.SetSlowWarningMs` before their first `Wait`.

## Tracing

`setr native_roles_trace 1` prints the client's own steps to the F8 console, and the UI events
the app sends while the resource hasn't taken it over.

## Common problems

| You see | It means |
| --- | --- |
| `Open` returns `false, "noRoles"` | No resource added a role. |
| `Open` returns `false, "unknownRole"` | `options.role` isn't the id of an added role. |
| `Open` returns `false, "open"` | The app is already open. |
| `Open` returns `false, "disabled"` | A resource turned every suite UI off. |
| `Open` returns `false, "stopped"` | `native-roles` isn't running. |
| `Open` returns `false, "busy"` | Another UI app is up, or the game didn't allow the role progression app within `NativeLib.SetLaunchWaitMs`. |
| `Open` returns an interrupt's name, such as `"dead"` | That [interrupt](/lib/guide/interrupts) holds. |
| A kit item has no prompt | It isn't `unlocked`, it is `owned`, or its `price` and `tokens` are both `false`. |
| Pressing a prompt does nothing | Nothing set a property in the event's handler. `native-roles` changes nothing by itself. |
| The roles are gone after `restart native-roles` | Listen to the `start` event and add them again, as the example does. |
