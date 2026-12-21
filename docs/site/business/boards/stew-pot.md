# Stew Pot

The camp stew pot shares the trader's panel: it is the panel's status line alone, with the
stew's quality and no bars.

```lua
NativeBusiness.Show({ business = "stewPot", quality = "high" })
```

![The stew pot status line at the top right: Stew Quality: Superior, with the camp icon](/screenshots/business/stew-pot.webp)

| Key | Type | Default | What it does |
| --- | --- | --- | --- |
| `quality` | string | `"base"` | The stew's quality, as the game's text says it. |
| `showCash` | boolean | `false` | As for the [trader](/business/boards/trader). |

| `quality` | Line | Text | Icon |
| --- | --- | --- | --- |
| `"base"` | Base | red | red |
| `"low"` | Low | white | red |
| `"medium"` | Medium | white | white |
| `"high"` | High | white | white |
| `"best"` | Superior | white | yellow |
| `"daily"` | Cripps' Special | white | yellow |

The Text and Icon columns give the color of the line's text and of its icon.

Since the stew pot and the trader are one panel, showing one replaces the other.

The lines are the game's own texts, in the player's language. When the first stew board shows,
`native-business` requests their text blocks (`CAMP` and `GCMP`) and, once they load (up to 2
seconds), writes the status line again so it reads them.
