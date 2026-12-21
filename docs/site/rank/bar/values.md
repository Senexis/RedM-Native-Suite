# The Bar's Keys

The bar takes one key for each field the weapon wheel reads. Each key is set in any of
these ways, which all do the same:

```lua
NativeRank.SetValue(13250)                                   -- Set<Key>(value)
NativeRank.Set("value", 13250)                               -- Set(key, value)
NativeRank.Set({ value = 13250, min = 12000, max = 14000 })  -- Set(table)
NativeRank.Update({ value = 13250, min = 12000, max = 14000 }) -- Update(patch)
print(NativeRank.GetValue(), NativeRank.Get("max"))          -- Get<Key>() and Get(key)
```

Keys your resource set before stay. A key nobody set shows its default, and `nil` in
`Set(key, nil)` (or `NativeRank.unset` in a table) gives a key its default back.

| Key | Kind | Default | Shows |
| --- | --- | --- | --- |
| `rank` | integer or text | `1` | The text in the rank shield. |
| `value` | number | `0` | The meter's value. |
| `min` | number | `0` | The meter's minimum. |
| `max` | number | `1` | The meter's maximum. |
| `text` | text or `false` | `nil` | The header. `nil` shows the player's name; `false` shows the game's "~1~ / ~2~ XP" with `value - min` and `max - min`. |
| `dimmed` | boolean | `false` | Whether the header shows faded. |
| `alpha` | integer | `nil` | The header's exact alpha, 0-100, over `dimmed` (100, or 40 dimmed). |

The bar shows from the moment `native-rank` starts, with every key on its default: rank 1, the
player's name as the header and an empty meter. Set `text = false` to show the game's XP header.

The bar knows nothing about XP: nothing is worked out from another key. The meter shows `value`
between `min` and `max` (past either end it shows empty or full), whatever your progress is
counted in: XP, medals, waves.

```lua
NativeRank.Set({ rank = 12, value = 13250, min = 12000, max = 14000, text = false }) -- "1,250 / 2,000 XP"
NativeRank.Set({ rank = 3, value = 40, max = 100, text = false })                    -- "40 / 100 XP"
```

## Texts

`rank` and `text` take any text: a string, a number, a game text from
`NativeRank.GetGameText(key)`, or one of your resource's own translated texts from
`NativeLib.Text.Translate`, which follows the player's language.

![The rank bar with rank 7 in the shield and the header Prestige 2](/screenshots/rank/rank-bar-prestige.webp)

```lua
NativeRank.Set({ rank = "IV", value = 10, max = 20, text = "Prestige 2" })
NativeRank.Update({ text = NativeRank.unset }) -- back to the game's header
```
