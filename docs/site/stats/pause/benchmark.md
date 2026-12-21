# Benchmark Overlay

The game's benchmark overlay (`benchmark`, flow block `benchmark_flow`): a frame rate counter, and
an end screen with the minimum, maximum and average frame rates. `NativeStats.ShowBenchmark` shows it at any time.

```lua
NativeStats.ShowBenchmark()                          -- the live frame rate
NativeStats.ShowBenchmark({ value = "Round 2" })     -- your own text in its place
NativeStats.ShowBenchmark({ endScreen = true })      -- the end screen
NativeStats.HideBenchmark()
```

| Option | Meaning |
| --- | --- |
| `value` | A text shown in place of the frame rate. Without it the overlay shows the live frame rate, averaged over ten frames. |
| `endScreen` | Shows the end screen. Its minimum, maximum and average come from the engine's benchmark data, which is empty outside the game's benchmark. |

Calling `ShowBenchmark` while the overlay shows replaces its options (they aren't merged) and
makes the caller its owner. `ShowBenchmark` gives back `false` when `options` isn't a table.
`NativeStats.IsBenchmarkShown()` says whether it shows. The overlay goes when the resource that
showed it stops. If its flow block doesn't load within 2 seconds, a warning prints and the
overlay hides.
