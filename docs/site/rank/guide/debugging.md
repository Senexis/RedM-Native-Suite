# Debugging

## Refused keys

`NativeRank.Set` (in every form) and `NativeRank.SetFor` return `false` and a problem text when a
key is wrong: an unknown key, a value of the wrong kind, or `max` below `min`. `SetFor` also
returns `false, "unknownPlayer"` for a server id nobody has. The bar doesn't change.

```lua
local ok, problem = NativeRank.Set({ xp = 12 })
-- false, "The rank bar has no key xp: it takes rank, value, min, max, text, dimmed and alpha."
```

## Debug mode

`setr native_rank_debug 1` also prints those problems to the console, and says when a `Clear`
did nothing because another resource owns the bar.

## Tracing

`setr native_rank_trace 1` prints every write of the bar to the F8 console: the rank, the header
and the meter.

## The state command

`/native_rank state` prints which resource owns the bar and what it shows.

## Common problems

| You see | It means |
| --- | --- |
| No bar in the weapon wheel | The bar shows in the weapon wheel only. Check that a rank is set with `/native_rank state`. |
| Another rank than yours | Another resource set a rank after yours. `/native_rank state` names it. |
| Keys you didn't set show their defaults | Another resource owned the bar in between: its keys went, and so had yours. Set every key again. |
