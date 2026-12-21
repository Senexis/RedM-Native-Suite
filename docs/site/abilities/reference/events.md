# Events

Every event is heard with
[`NativeAbilities.AddEventHandler(name, handler)`](/abilities/reference/api/client), which returns
a function that stops listening. Each handler runs in a thread of its own. Actions carry handles
and change nothing until a handler sets something; see [Player Actions](/abilities/cards/actions).

| Event | When | Fields |
| --- | --- | --- |
| `buy` | The player held Buy (or Claim) on a card | `card`, `tier` (tier I), `Refuse(text)` |
| `upgrade` | The player held Buy Upgrade | `card`, `tier`, `Refuse(text)` |
| `equip` | The player chose Equip | `card`, `slot`, `Refuse(text)` |
| `unequip` | The player chose Remove on a slot | `slot`, `card`, `Refuse(text)` |
| `open` | The page opened (by a resource or the game) | `remote` |
| `close` | The page closed | `reason`: `"back"`, `"script"`, `"interrupt"`, `"disabled"` (a resource turned the suite's UIs off) or `"stopped"` |
| `focus` | The focus moved | `page`, `card`, `slot`, `tier` (a number) |
| `category` | The browser's category changed | `category` |
| `start` | `native-abilities` started again, back on its defaults | none |

There are no server events: your own server code is where things change.
