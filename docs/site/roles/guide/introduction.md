# Introduction

`native-roles` shows the game's own role progression screens on your
server: a page of role cards, and for each role a page with its rank track, the reward each rank
shows, the role's kit (items on its ranks), the lines under the focused rank and a large picture
of the focused item. Locked roles show their lock and an Unlock prompt.

![The role cards page with Trader, Collector and a locked Lawman card focused, showing its Unlock prompt](/screenshots/roles/roles.webp)

`native-roles` only shows what your resource sets. Every role, rank and kit item is a handle with
a setter for each property the screens read: locked, rank, progress, given, owned, price and so
on. Nothing is worked out from anything else, and there is no XP, money or saving inside it. When
the player does something (unlocks a role, claims or buys a kit item, takes one with tokens), your
resource hears an event with the handles and sets what changed, so your server decides every rule.
`example-roles` shows a whole server built this way.

## Concepts

| Word | Meaning |
| --- | --- |
| **Role** | A card, and its page. A role can use one of the game's five roles' texts and pictures. |
| **Rank** | A step on the role's page. Ranks show five to a tab, one tier each (Novice, Promising, ...), each with a status (complete, current or locked), a meter and an optional reward. |
| **Kit item** | An item on one of the role's ranks, with an accept prompt (claim or buy) and a held prompt (tokens). |
| **Handle** | What `NativeRoles.AddRole`, `role:GetRank` and `role:GetKitItem` give you: `role:SetLocked(false)`, `rank:SetGiven(true)`, `item:SetOwned(true)`. |
| **Event** | What the player did, with the handles it is about: `unlock`, `claim`, `buy`, `tokens`, plus `focus`, `page`, `open` and `close`. |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) for a first role.
- [Roles, Ranks & Kits](/roles/roles/roles) for every property.
