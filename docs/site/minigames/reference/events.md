# Events

Listen with `NativeMinigames.AddEventHandler(name, handler)`, which returns a function that
stops listening.

| Event | Fields | When |
| --- | --- | --- |
| `start` | none | native-minigames started again. Your API has opened your table again and given it the keys you set first. |

The table HUD only shows, and draws no prompts, so it sends no other events. Your resource reads
the player's choices with prompts or commands of its own, as the example does.
