# Installation

`native-rewards` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-rewards` in your resources folder and start them, in that order,
before anything that sets the pass:

```
ensure native-lib
ensure native-rewards
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-rewards` lines.

Nothing shows until a resource sets a pass.

## Using it from your resource

```lua
-- fxmanifest.lua
dependency "native-rewards"
client_script "@native-rewards/client/api.lua"
server_script "@native-rewards/server/api.lua" -- only for OpenFor and CloseFor
```

The client API defines `NativeRewards` on your clients, where you set the pass; the server API has
`OpenFor` and `CloseFor`. See
[Quick Start](./quick-start).

## Trying the example

The examples zip has `example-rewards`: a sample pass of twenty ranks that started a day
ago, whose XP, claims, rank and VIP purchases and dates its server decides and saves in its KVP,
with a wallet and an inventory kept in memory. Open the page with `/rewards` or the pause menu's
Progress tile.

| Command | Does |
| --- | --- |
| `/rewards` | Opens the season page. |
| `/rewards vip`, `/rewards buy`, `/rewards info` | Opens the VIP purchase page, the purchase page alone, or the pass's info. |
| `/rewards <rank>` | Opens the season page on a rank. |
| `/rewards_admin xp <n>` | Adds XP (negative takes it away). |
| `/rewards_admin rank <n>` | Sets your rank. |
| `/rewards_admin vip [off]` | Gives you the VIP track without paying, or takes it. |
| `/rewards_admin money <cash> [gold]` | Sets your wallet. |
| `/rewards_admin reset [reward id]` | Marks a reward unclaimed again, such as `3_free_1` or `4_vip_2`, or every reward (and shows the new pass's toast again). |
| `/rewards_admin ends <days>` | Moves the pass's end: `1` shows the tile's countdown, `-1` ends the pass. |
| `/rewards_admin starts <days>` | Moves the pass's start: a positive number hasn't started yet and makes it a new pass, so every player's rank, VIP track and claims start over. |
| `/rewards_admin show` | Prints your rank, XP, VIP, wallet, claims and inventory. |

Add `@<player id>` to any admin subcommand to target another player. Allow the admin command with
`add_ace group.admin command.rewards_admin allow`.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The client's settings (sounds, the screen effect and interrupts) are in
`native-rewards/config.lua`. The pass isn't config: a resource sets it with
[`NativeRewards.SetPass`](/rewards/pass/passes). See
[Configuration](/rewards/reference/configuration).
