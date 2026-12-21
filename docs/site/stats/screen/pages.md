# Pages

The screen has six pages, each a plain table, plus `index` for the first screen. The game fills
each page first; [builders](./builders) change it after.

| Page | Card | Opened by | The game fills |
| --- | --- | --- | --- |
| `general` | General | its card, or `Open({ page = "general" })` | Overview with all three cores. |
| `health` | Health | its card, or `Open({ page = "health" })` | The card's core line, Overview with the Health core, Progression with the level, points and the most it can reach. |
| `stamina` | Stamina | its card, or `Open({ page = "stamina" })` | The same for Stamina. |
| `deadeye` | Dead Eye | its card, or `Open({ page = "deadeye" })` | The same for Dead Eye. |
| `stats` | General Stats | its card | Nothing. Its card shows once a builder gives it rows. |
| `horse` | the horse's tile | the tile, or `Open({ page = "horse" })` | Overview with the horse's health and stamina rings, bonding, speed and acceleration bars; its bonding, health and stamina levels. |

The horse is the player's own horse as the game knows it, else the one they ride, else the last
one they rode. Without one the horse page still opens, with an empty Overview.

## A page

```lua
{
    title = "Health",            -- the detail page's title
    tooltip = "Cooking meals ...", -- the hint at the bottom, unless a row's info has its own
    hidden = false,              -- true: no card (no tile for the horse), and Open refuses it
    card = { ... },              -- the card on the player's page (not for horse)
    info = { ... },              -- the info box every row starts from
    rows = { ... },              -- the detail page's rows, in order
}
```

![The General page as the game fills it: the picture, the Overview title and text with the three core rings in the info box, the Overview and Temperature Fair rows, and the tooltip at the bottom](/screenshots/stats/general.webp)

### The card

![The General, Health and Stamina cards, each with a picture and its lines](/screenshots/stats/character-cards.webp)

| Key | Meaning |
| --- | --- |
| `label` | The card's title. |
| `image` | The card's picture: `{ dict, texture }`. |
| `icon` | The small icon by the title: `{ dict, texture }`, or nil. |
| `lines` | Up to 8 lines: `{ label, value, accent, endIcon, rank }`. `accent = true` colors the line's value as a warning; `endIcon` shows an icon after it: `{ dict, texture, color }`, or a texture name in `pausemenu_player`. `rank` is written, but a card shows no rank badge (rows do). |
| `conditions` | The condition icons at the bottom: `weight`, `temperature`, `toxicity` and `wellbeing`, each `true` (shown) or `"active"` (shown and lit). `temperatureImage` picks the temperature icon, such as `"rpg_cold"` or `"rpg_hot"`. |
| `footer` | The footer text. With conditions and no footer it says the game's "Conditions". |
| `locked` | `true` shows the card locked. |

### Rows

A row is a group heading or a stat:

```lua
{ group = "Statistics" }
{
    label = "Progression",
    value = "Level 3",      -- on the right
    active = true,          -- false dims the row
    accent = false,         -- true colors its value as a warning (the label stays white)
    image = { "pausemenu_player", "rpg_cold" }, -- an icon by the value
    rank = "12",            -- a rank badge with this text
    info = { ... },         -- the info box while the player is on it
}
```

### The info box

A row's `info` is laid over the page's `info`, and its label is the row's label unless it names
its own.

| Key | Meaning |
| --- | --- |
| `label` | The box's title. |
| `description` | The text under it. |
| `image` | The picture: `{ dict, texture }`. |
| `tooltip` | The hint at the bottom of the screen. |
| `cores` | `{ health = true, stamina = true, deadeye = true }`: the player's core rings to show. The game fills them itself. |
| `horse` | The horse's rings: `{ health = ring, stamina = ring, bonding = true }`, a ring being `{ value, core, max }` with `value` from 0 to 1 (the level out of 10), `core` from 0 to 15 and `max` the unlocked most. `bonding = true` shows the bonding item; its icon is the game's, from the bonding level of the player's horse (a level written here has no effect on it). |
| `progression` | A level icon over the rings: `{ dict, texture }`, such as `{ "toast_rpg_level_health", "TOAST_RPG_LEVEL_3_0" }`. There is a texture for each level from 2 to 10. |
| `attributes` | Lines under the description: `{ label, value, icon, active, accent, bar, endIcon }`. `icon` is a texture in `pausemenu_player` (such as `"RPG_Health"`) or `{ dict, texture }`; `bar = { value, equipment, capacity }` shows a bar instead of a value, as the horse's speed (values out of 100; the game's bar has 10 pips, but only 8 fit in the box); `endIcon` shows an icon after it (from `pausemenu_player_update` unless named). |

## The first screen

The `index` page holds the first screen:

| Key | Meaning |
| --- | --- |
| `playerName` | The player's tile. The player's name by default. |
| `characterName` | The player's page's title. The player's name by default. |
| `playerImage` | The player's tile picture, the game's (`{ "pm_player_mp", "MULTIPLAYER_PLAYER" }`) by default. |
| `horseName` | The horse's tile. The game's "Horse" by default. |
| `horseImage` | The horse's tile picture, the game's (`{ "pm_player_mp", "MULTIPLAYER_PLAYER_HORSES" }`) by default. |
| `horseEnabled` | Whether the horse's tile can be picked: always by default, also without a horse (its page then shows an empty Overview). A builder can set it to `false`. |
| `deleteAvailable` | Enables the game's Delete Character hold prompt (`isCharacterDeleteAvailable`), which goes to the game's own delete screen; `false` by default. native-stats sends no event for it. |
