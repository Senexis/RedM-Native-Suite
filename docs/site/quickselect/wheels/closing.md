# Keeping the Wheels Closed

The game opens the wheels when the player holds the wheel key. Your resource can keep them
closed, close an open one, or let the suite's interrupts close them.

## Blocking

```lua
NativeQuickSelect.SetBlocked(true) -- during a cutscene of yours, a duel, a minigame ...
NativeQuickSelect.SetBlocked(false)
```

While any resource blocks, the wheel key does nothing and an open wheel closes (`close` with
`reason = "blocked"`). Each resource's block is its own: the wheels open again once every resource
that blocked them unblocks, or stops. `NativeQuickSelect.IsBlocked()` says whether any does.

## Closing

`NativeQuickSelect.Close()` closes an open wheel (`reason = "script"`). After any close of ours the
key stays off until the player lets it go, so the wheel doesn't open again while it is still held.

## Interrupts

The suite's [interrupts](/lib/guide/interrupts) are set with `NativeLib.SetInterrupt`, all off by default, so
nothing closes the wheels until you turn one on. A check that is `true` or `"close"` closes an open wheel when it
starts; `true` or `"open"` closes the wheel as soon as it opens while the check holds
(`reason = "interrupt"`). For example, `water = "close"` closes the wheel when the player starts
swimming.

When any resource turns the suite's UIs off (`NativeLib.Interrupts.Disable`), the wheels close and
stay closed until they are turned on again (`reason = "disabled"`).
