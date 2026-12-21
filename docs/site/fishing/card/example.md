# The Example's Catch

`example-fishing` shows the card for a catch. It only sets the card's keys: no fish is caught or
given. `/fish` runs it.

| Key | What the example writes |
| --- | --- |
| `title` | The weight and the fish's name, such as **2.3 lb Bluegill**, or **2.3 lb poisoned Bluegill** for a fish caught with poisoned bait. The weight is in the player's units, picked at random in the fish's range (`client/fish.lua`). |
| `text` | The fish's description, the example's own in `locales/en.lua`. |

The card stays while the player holds the fish, until the **Keep** or **Throw Back** prompt is
used (or `/fish keep` and `/fish release`). The prompts are the example's own, made with
`NativeLib.Prompts` on `Config.controls`: `INPUT_CONTEXT_Y` (E on a keyboard) and
`INPUT_CONTEXT_B` (F). While the pause menu is open the card and the prompts go, and they come
back when the menu closes.

![The example's Throw Back and Keep prompts](/screenshots/fishing/prompts.webp)

The card ends with a divider and nothing under it, since the card has no footer key to set.

The example catches nothing, so it doesn't give the fish or put it in the satchel or the water.

## Making it yours

Copy `client/main.lua` and `client/fish.lua` and show the card from your own fishing, or set
the keys yourself: see [The Fish Card](./card).
