# The Example's Playstyle

`example-playstyle` runs a Defensive and an Offensive playstyle, written for a
server to copy (its `client/playstyle.lua`). native-playstyle only shows the icon; each step
below sets the icon's keys, posts a ticker and plays a sound.

The playstyle is always in one of five modes:

| Mode | Icon `state` | Passive flag | What it is |
| --- | --- | --- | --- |
| `offensive` | hidden | off | The default. |
| `enabling` | `pending` | off | Going Defensive; done after `enableDelayMs` (30 s). |
| `defensive` | `defensive` | on | Defensive. |
| `disabling` | `pending` | on | Leaving Defensive; done after `disableDelayMs` (30 s). |
| `revoked` | `revoked` | off | Defensive was taken away; back to `offensive` after `revokedShowMs` (3 s). |

`ExamplePlaystyle.GetMode()` returns the mode and, while a delay runs, the ms left.
`ExamplePlaystyle.IsDefensive()` is `true` in `defensive` and `disabling`, while the passive flag
is on.

## What each step does

The ticker posts only with `tickers = true`, and the sound is the one in `sounds`.

| Step | Ticker (`PostTicker`) | Sound |
| --- | --- | --- |
| to `enabling` | `"enabling"` | |
| to `defensive` | `"defensive"` | `Defense_Enabled` |
| to `disabling` | `"disabling"` | |
| to `offensive` | `"offensive"` (not after a revoke) | `Defense_Disabled` |
| to `revoked` | `"revoked"` | |

## The passive flag

In `defensive` and `disabling` the example sets the passive flag
(`NETWORK_SET_PLAYER_IS_PASSIVE`) and turns it off when it
stops. `setPassive = false` only shows the icon.

## Revoking

`ExamplePlaystyle.Revoke()` takes Defensive away from `enabling`, `defensive` or `disabling`.
With `revokeOnAttack = true` the example also revokes when the player hurts another player (the
`EVENT_ENTITY_DAMAGED` event). Hurting animals or
other peds, or being hurt, doesn't count, and nothing is watched while the player is Offensive.

See [Switching](./switching) for the requests, blocking, remembering and the server.
