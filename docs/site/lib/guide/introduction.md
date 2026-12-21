# Introduction

`native-lib` is the shared library of the suite. Every suite resource (see
[the full list](./installation#download)) is built on it, so they look up texts the
same way, close for the same reasons and share each player's picks.

It is two things at once:

- **A library** that each suite resource loads into its own scripts. It has no config of its own:
  each resource gives it its config, so every setting that applies to a resource is in that
  resource's config file.
- **A small service**, the running `native-lib` resource, that keeps what must be one per player
  for the whole suite: the language and units the player picked, each resource's player
  settings, and whether a resource turned every suite UI off.

## Who needs what

| You are | You need |
| --- | --- |
| A server owner | To start `native-lib` before the suite's resources. See [Installing the Suite](./installation), then [Shared Settings](./settings) and [Interrupts](./interrupts) for what each resource's config holds. |
| Writing a resource that uses a suite resource | Nothing from this section: use that resource's own API, such as `NativeShop` or `NativeSatchel`. A few things here apply to them all, such as [Languages & Units](./languages). |
| Writing a suite-style resource of your own | [Building on It](/lib/building/overview) and the [reference](/lib/reference/api/native-lib). |

## Concepts

| Word | Meaning |
| --- | --- |
| **Suite resource** | One of the resources above, each a folder at the root of the release. |
| **Consumer** | A resource that loads the library into its own scripts (every suite resource does). |
| **Shared settings** | The settings the library reads from each consumer's config: `slowWarningMs`, `watchIntervalMs`, `launchWaitMs`, `units`, `interrupts` and `walletHidden`. |
| **Interrupt** | A check on the player, such as `dead` or `water`, that keeps a UI from opening or closes it. |
| **Service** | The running `native-lib` resource, which keeps each player's picks for every consumer. |

## Where to go next

- [Installing the Suite](./installation) to get every resource running.
- [Shared Settings](./settings) for what each resource's config shares with the library.
- [Interrupts](./interrupts) for every check and how each resource uses it.
