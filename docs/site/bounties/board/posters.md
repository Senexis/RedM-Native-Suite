# The Posters

The bounty board is drawn on the bounty poster props in the world. The board has three slots. Each slot
holds a wanted poster and a legendary bounty poster, and the third slot the bounty hunter advert
too; a slot shows one of them at a time.

## The props

Each slot shows on its own poster model, one sheet of paper each:

| Slot | Model |
| --- | --- |
| 1 | `mp005_p_mp_bountyposter01x` |
| 2 | `mp005_p_mp_bountyposter02x` |
| 3 | `mp005_p_mp_bountyposter03x` |

The three models share the one drawing of the board, and each shows its own part of it. So a
board needs all three props, and every prop of a model near the player shows the same poster.
The map's boards (`mp005_p_mp_bountyboard01x`) have no poster props: stand them yourself, as the
example does. The example stands them side by side about 0.4 m apart, slot 1 on the left,
about 1.4 m above the foot of the board. A poster's front faces the model's +Y, so it faces out
from a board with the board's heading plus 180.

## Wanted posters

`NativeBounties.GetPoster(slot)` gets a slot's wanted poster (`nil` for a slot other than 1, 2
or 3):

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the poster shows | `true` or `false` | `false` |
| `style` | The poster's layout: where the header, reward, picture, name and text sit, and which of the game's two poster fonts each takes | `1` to `5` | `1` |
| `header` | The line at the top, such as **WANTED** | A string or a [text value](/lib/building/texts) | `""` |
| `reward` | The reward line, such as **REWARD $$** | A string or a text value | `""` |
| `name` | The name under the picture | A string or a text value, which takes markup | `""` |
| `body` | The text at the bottom | A string or a text value, which takes markup | `""` |
| `image` | The picture | `{ dict, texture }` from a streamed texture dictionary, or `false` | `false` |
| `difficulty` | Nothing: the board holds the field, but no poster shows it | A whole number from `0` | `0` |
| `difficultyVisible` | Nothing: the board holds the field, but no poster shows it | `true` or `false` | `false` |

```lua
local poster = NativeBounties.GetPoster(1) -- 1, 2 or 3

poster:SetName("Cyrus Bell")              -- Set<Key>(value)
poster:Set("reward", "REWARD $$")         -- Set(key, value)
poster:Set({ header = "WANTED" })         -- Set(table)
poster:Update({ style = 3 })              -- Update(table)
poster:Get("body")                        -- Get(key)
poster:GetVisible()                       -- Get<Key>()
poster:SetVisible(true)
```

The picture waits for its texture dictionary to load, and shows nothing until then. A dictionary that doesn't load within `Config.loadTimeoutMs` warns in
the F8 console and the poster shows no picture.

Textures the game holds that fit the poster: the mugshots `bounty_target_01` to
`bounty_target_40` and the gang sketches `bounty_target_set_<town>_0` to `_3` (such as
`bounty_target_set_valentine_0`). Each dictionary holds one texture of its own name, so the
picture is `{ "bounty_target_03", "bounty_target_03" }`.

## Legendary posters

`NativeBounties.GetLegendaryPoster(slot)` gets a slot's legendary bounty poster. Its picture is
the whole poster, with the stars drawn over its top. It shows no text, so put the bounty's name in
the picture:

![The bounty board with two wanted posters, Cyrus Bell and Hattie Moss, beside Barbarella Alcazar's legendary poster with three stars, and the board's prompts](/screenshots/bounties/board-legendary.webp)

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the poster shows | `true` or `false` | `false` |
| `header` | Nothing: the board holds the field, but the poster doesn't show it | A string or a text value | `""` |
| `image` | The whole poster's picture | `{ dict, texture }` or `false` | `false` |
| `stars` | The difficulty: the first star always shows, and the others up to the number | `0` to `5` | `0` |

Textures the game holds that carry the name on the poster: `bounty_l_target_001` to
`bounty_l_target_010` and `document_poster_legend_bounty_801` to `_803`, each a dictionary
holding one texture of its own name.

## The advert

`NativeBounties.GetAdvert()` gets the third slot's bounty hunter advert. It takes `visible` only.
The game has no drawing for it: the board's flow asks for an advert template that no file in the
game holds, so the slot shows a blank sheet.

## One poster a slot

A slot shows its wanted poster when that is visible, else its legendary poster, else (in the
third slot) the advert. Show one at a time: the game hides the others when it turns a slot. The
browse's focus and events go by the same order. See [Browsing the Board](./browsing).

## Showing the board

`NativeBounties.Show()` draws the board on the props: it loads the game's flow block for it. `NativeBounties.Hide()` takes it off again.
The board shows while any resource shows it. Keys can be set any time, shown or not.

## Who sets it

Each setter returns `false` when it refused the key or the value, with a warning in the F8
console. While `native-bounties` isn't running, a setter keeps the value and returns `true`. `nil`
(or `NativeBounties.unset` in a table) gives a key back to its default. The last resource to set
a key wins, and `Get` returns the key as it shows, whoever set it. When a resource stops, the
keys it set go back to their defaults and its `Show` ends. When native-bounties restarts, each
resource's API gives it the keys that resource set, and its `Show`, again.
