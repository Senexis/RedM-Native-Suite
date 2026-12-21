# Tickers

A helper posts a feed ticker for each playstyle step, in the game's text for it when RedM has
it:

```lua
NativePlaystyle.PostTicker("enabling", 30)
```

![A playstyle ticker at the right of the screen: Defensive will disable in 30 seconds...](/screenshots/playstyle/ticker.webp)

| Step | Ticker |
| --- | --- |
| `"enabling"` | "Defensive will enable in 30 seconds..." |
| `"defensive"` | "Defensive enabled" |
| `"disabling"` | "Defensive will disable in 30 seconds..." |
| `"offensive"` | "Offensive enabled" |
| `"revoked"` | "Defensive disabled", in red |

The second argument is the delay in seconds, for `"enabling"` and `"disabling"`. The game's texts
say 30 seconds, so with another delay native-playstyle's own text says the real number (the delay
is rounded up to whole seconds). It returns `false` for an unknown step, with a warning in the
F8 console, and when `native-playstyle` isn't started.

Nothing posts a ticker by default. The example plays the sounds `Defense_Enabled` and
`Defense_Disabled` from the `RDRO_Notoriety_Sounds` sound set itself.
