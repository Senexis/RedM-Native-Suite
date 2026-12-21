# Introduction

`native-playstyle` shows the passive icon: the small shield at the bottom left next to the
minimap. The icon is a handle with a setter for each binding the HUD reads, and a helper posts
playstyle tickers.

![The minimap with the white Defensive shield at its bottom left](/screenshots/playstyle/defensive.webp)

*The shield in its `defensive` state. It shows with the rest of the HUD, such as while the weapon wheel is open.*

`native-playstyle` switches nothing. It doesn't time a switch, set the passive flag, or
revoke Defensive on an attack: your resource decides what the icon means and when it changes.
`example-playstyle` runs an Offensive and a Defensive playstyle that way, written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Icon** | The shield. Its keys are `visible` and `state`. See [The Passive Icon](/playstyle/playstyle/icon). |
| **State** | How the shield shows: `pending` (pulses), `defensive` or `revoked` (red). |
| **Ticker** | The feed line posted for a playstyle step. See [Tickers](/playstyle/playstyle/tickers). |
| **Playstyle** | Offensive or Defensive, as the example runs it. See [The Example's Playstyle](/playstyle/playstyle/modes). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to show the icon.
- [The Example's Playstyle](/playstyle/playstyle/modes) for the example's rules.
