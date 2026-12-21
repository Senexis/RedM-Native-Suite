# The Fish Card

The fish info card is a large title over a paragraph, on the game's info card background. It sits at the bottom left of the
screen, over the radar, and its background is see-through: the radar and the core icons show
through it. `NativeFishing.GetCard()` gives its one handle.

![The fish info card with the title 4.9 lb Sockeye Salmon over a two-line description, between dividers](/screenshots/fishing/catch-card.webp)

```lua
local card = NativeFishing.GetCard()
card:Set({ title = "2.3 lb Bluegill", text = "A small, oily sunfish." })
card:Show()
```

## Showing it

| Call | What it does |
| --- | --- |
| `card:Show()` | Puts the card on screen. The game loads its flow block first, so it comes up a moment later (within a second; the first show after a restart can take about 2 s). If the block hasn't loaded after `Config.flowTimeoutMs` (5000 ms) the card doesn't show, `card:IsShown()` says `false` and F8 warns. It stays until a resource hides it, or the resource that showed it stops. Returns `false` when `native-fishing` doesn't run. |
| `card:Hide()` | Takes the card down at once. Returns `false` when `native-fishing` doesn't run. |
| `card:IsShown()` | Whether the card is on screen or on its way, whichever resource showed it. `false` while another UI has the card (see below). |
| `card:GetHolder()` | What has the card while it was shown but another UI took it: a resource name, `app shop_menu` or `state machine 0xA872702B`. `nil` otherwise. |

The card takes no input: the player can walk, look around and open the weapon wheel while it
shows, and it stays on screen over the wheel.

## The keys

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the panel shows while the card is up | `true` or `false` | `true` |
| `title` | The large line at the top | A string or a [text value](/lib/building/texts) | Empty |
| `text` | The paragraph under it | A string or a text value | Empty |

Every key has its setter and getter (`card:SetText(...)`, `card:GetText()`).
`card:Set(key, value)`, `card:Set({ ... })` and `card:Update({ ... })` set any of them, and
`NativeFishing.unset` clears one in a patch. `card:Set(key, nil)` gives a key back to its default.
They return `false` when a key or value is refused (F8 says why; an unknown key or a value of the
wrong kind), and `Update` when any key was. The last resource to set a key wins; when it stops,
the key goes back to its default. Keys set while the card shows are written at once.

## The shop's cards

The fish card is the same info card native-shop shows with
[`NativeShop.ShowCard`](/shop/features/extras#info-cards): both write the game's `InfoBox`
container and load the shop browsing flow block, each with its own state machine (the fishing one
here). The game has one card, so only one shows at a time, and **the other UI always wins**:

- While a shop menu is open, a shop card shows, native-catalog's item panel is up or
  native-ledger's book is open, the fish card steps back. `card:IsShown()` says `false`, and
  `card:GetHolder()` says what has the card.
- A shop card takes the card before it goes up, so it shows over a fish card as it does without
  one.
- Once the other UI is done (for a shop card, once the shop it hid is closed too), the fish card
  comes back by itself, with its keys, after `Config.resumeDelayMs` (1 s).
- A card shown while another UI has the card waits, and comes up once it's free.

Another resource's UI that uses the same card can do the same: take the library's `InfoBox` hold
with `NativeLib.Holds.Take("InfoBox")` before it shows and give it back with
`NativeLib.Holds.Give("InfoBox")` after, or add its UI app or state machine to
[`Config.yieldTo`](/fishing/reference/configuration).
