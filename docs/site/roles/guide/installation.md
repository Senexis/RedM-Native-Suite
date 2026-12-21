# Installation

`native-roles` comes in every [release](https://github.com/Senexis/RedM-Native-Suite/releases)
of the suite. See [Installing the Suite](/lib/guide/installation) for the zips.

## Server setup

Put `native-lib` and `native-roles` in your resources folder and start them, in that order,
before anything that adds roles:

```
ensure native-lib
ensure native-roles
ensure my-resource
```

With the [all-in-one zip](/lib/guide/installation#all-in-one), `ensure native-suite` takes the place of the `native-lib` and `native-roles` lines.

Nothing shows until a resource adds a role.

## Using it from your resource

```lua
-- fxmanifest.lua
dependency "native-roles"
client_script "@native-roles/client/api.lua"
server_script "@native-roles/server/api.lua" -- only for OpenFor and CloseFor
```

The client API defines `NativeRoles` on your clients: your client script adds the roles and sets
them from what your server sends. See [Quick Start](./quick-start).

## Trying the example

The examples zip has `example-roles`: a Trader role with twenty ranks and a kit, a
locked Collector unlocked with gold, and a Lawman role of the server's own. Its server keeps each
player's XP, roles, rewards and items in its KVP, a wallet and an inventory in memory, and decides
every unlock and item; its client sets every property from that. Open the screens with `/roles`
or the pause menu's Progress tab.

| Command | Does |
| --- | --- |
| `/roles` | Opens the role cards. |
| `/roles <role id>` | Opens that role's page. |
| `/roles_admin xp <role> <n>` | Adds XP (negative takes it away), handing out the rewards it reaches. |
| `/roles_admin rank <role> <n>` | Sets your rank. |
| `/roles_admin unlock <role> [off]` | Gives you a locked role without paying, or takes it. |
| `/roles_admin own <role> <item> [off]` | Marks a kit item owned, or not. |
| `/roles_admin seen <role> [off]` | Marks the role as looked at, or not, so its card shows the star again. |
| `/roles_admin money <cash> [gold] [tokens]` | Sets your wallet. |
| `/roles_admin show <role>` | Prints your rank, XP, wallet, rewards, items and inventory. |

Add `@<player id>` to any admin subcommand to target another player. Allow the admin command with
`add_ace group.admin command.roles_admin allow`.

::: danger Never put the examples on a live server
The examples are made for learning and testing. See
[Installing the Suite](/lib/guide/installation#download).
:::

## Configuration

The client's settings (toasts, sounds and interrupts) are in
`native-roles/config.lua`. The roles aren't config: your resource adds them with
[`NativeRoles.AddRole`](/roles/roles/roles). See [Configuration](/roles/reference/configuration).
