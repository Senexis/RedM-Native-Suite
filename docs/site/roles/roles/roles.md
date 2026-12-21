# Roles, Ranks & Kits

A role is a card on the first page and a page of its own. Add one with
`NativeRoles.AddRole(definition)` from your client script; it gives the role's handle (`nil` when
the definition is refused), and goes away when your resource stops. The definition also takes
`ranks` and `kit`, shown below. Every key below can be in the definition and has its own setter
and getter: `role:SetLocked(true)` is `role:Set("locked", true)`. A refused value prints a warning
and changes nothing.

```lua
local lawman = NativeRoles.AddRole({
    id = "lawman",
    name = "Lawman",
    image = { "pm_roles_mp_index", "MP_ROLES_OVERVIEW_BOUNTY_HUNTER" },
    tiers = { "Deputy", "Marshal" },
    rankCount = 10,
    locked = true,
    unlockPrice = { cash = 50 },
    ranks = { [2] = { label = "Notes", icon = { "inventory_items", "folder_notes" } } },
    kit = { { id = "handbills", rank = 4, label = "Handbills", price = { cash = 5 } } },
})
```

## Role keys

![The Collector role card with its new star, description, rank badge and progress bar](/screenshots/roles/role-card.webp)

| Key | Default | Shows |
| --- | --- | --- |
| `id` | required | The role's id: a string of 1 to 64 characters. Only in the definition. A role added with an id that exists replaces it. |
| `style` | `false` | One of the game's roles (`"trader"`, `"bountyHunter"`, `"collector"`, `"moonshiner"`, `"naturalist"`), whose name, description, tooltip, card picture, badge, rank-up title and rank-up toast icon the role uses unless it sets its own. A role without one shows the Trader's toast icon. |
| `name`, `description`, `tooltip` | `false` | The card's texts. |
| `lockedTooltip` | `false` | The tooltip of the card while it is locked; the resource's "Unlock the ... Role" by default. |
| `rankUp` | `false` | The title of the rank-up toast. |
| `image`, `badge` | `false` | The card's picture and rank badge: `{ dictionary, texture }`. |
| `order` | `0` | Where the card goes: lower first, then the order roles were added in. |
| `rankCount` | `5` | How many ranks the page has, rounded up to a full tab of five (1 to 200). A new count that leaves a kit item past the last rank is refused. |
| `tiers`, `kits` | `false` | The names of each tab's tier and kit, a list of texts; the game's (Novice, Novice Kit, ...) by default. |
| `locked` | `false` | The card's lock. |
| `new` | `false` | The card's star. |
| `rank` | `0` | The rank the card and the page's title show, and the ranks the page's ruler lights. |
| `progress`, `progressMin`, `progressMax` | `0` | The card's bar: `progress - progressMin` out of `progressMax - progressMin`. |
| `progressText` | `false` | The line by the card's bar; the game's "250/1000XP" by default. |
| `totalText` | `false` | The total line on the role's page; hidden when `false`. |
| `unlockPrice` | `false` | The card's held Unlock prompt, while the role is locked: `{}` (free), `{ cash = dollars }` or `{ gold = bars }`; no prompt when `false`. |
| `unlockText` | `false` | The prompt's text; made from the price by default. |

### The fields the game's rules work out

These fields follow the game's rules from the keys above. Each has a key of its own that wins
over the rule; `nil` gives it back.

| Key | Kind | Field |
| --- | --- | --- |
| `enabled` | boolean | The card's `dynamic_list_item_enabled` (`true`) |
| `levelText` | text | The card's `level` (the `rank`) |
| `lockVisible` | boolean | The lock by the focused card's tooltip (`locked`) |
| `unlockVisible`, `unlockEnabled` | boolean | The held Unlock prompt (a locked role with an `unlockPrice`) |
| `submenuVisible`, `submenuEnabled` | boolean | The card's `role_submenu_visible`, `_enabled` (`false`) |
| `title` | text | The page's `roleName` (the resource's "Trader - Rank 3") |
| `tabText` | text | The page's `tabName` (the tab's tier) |
| `totalVisible`, `totalEnabled` | boolean | The total line's `rank_total_xp_visible` (a `totalText`), `_enabled` (`false`) |

| Call | Does |
| --- | --- |
| `NativeRoles.GetRole(id)`, `NativeRoles.GetRoles()` | A role's handle (`nil` when there is none), or every role's handle in the order the cards show. |
| `role:GetRank(number)` | The handle of one of its ranks, `1` to `rankCount` rounded up to a full tab. |
| `role:AddKitItem(definition)` | Adds a kit item, or replaces the one with its id; gives its handle. |
| `role:GetKitItem(id)`, `role:GetKitItems()` | Kit item handles. |
| `role:ShowRankUp(number)` | Shows the game's rank-up toast; its prompt opens the page on that rank. |
| `role:Remove()` | Removes the role. |

`role:GetRank(number)` is the rank's handle; the `rank` key is `role:Get("rank")`.

## Rank keys

A rank's keys go in the definition's `ranks` (`[number] = keys`) or through `role:GetRank(n)`.

![A Collector role page with the rank ruler, a partly filled rank meter and the focused rank's reward](/screenshots/roles/role-page-collector.webp)

| Key | Default | Shows |
| --- | --- | --- |
| `status` | `"locked"` | `"complete"` (the meter full, the tick when `given`), `"current"` or `"locked"`; picks the game's line under a focused rank. |
| `progress`, `progressMin`, `progressMax` | `0` | The rank's meter, as the card's bar. |
| `progressText` | `false` | The line under the focused rank; the game's "Rank 4 Progress - 250/1000XP" (or Complete, Locked) by default. |
| `given` | `false` | The reward's tick; a rank with no reward never shows it. |
| `label`, `description`, `icon`, `image`, `retail` | `false` | The reward: its name, description, icon on the track, large picture and retail line. A rank with no `label` and no `icon` shows no reward. |
| `tooltip` | `false` | The focused rank's tooltip; the resource's by default: earned, on its way (complete, not `given`), the role locked, or the rank that unlocks it (`"current"` or `"locked"`). |

| Rule key | Kind | Field |
| --- | --- | --- |
| `enabled` | boolean | `dynamic_list_item_enabled` (`true`) |
| `unlocked` | boolean | The meter's `unlocked`, which hides its lock (`status` is `"complete"`, or the rank has no reward) |
| `promptVisible`, `promptEnabled` | boolean | The rank's `dynamic_list_item_prompt_visible`, `_enabled` (`false`) |
| `lineVisible`, `lineEnabled` | boolean | The focused rank's line, `rank_xp_visible` (`true`), `rank_xp_enabled` (not `"locked"`) |
| `lockVisible` | boolean | The lock by the focused rank's tooltip |
| `retailText` | text | The focused reward's `retail_price` (made from `retail`) |

`nil` gives a rule key back to the game's rules.

## Kit item keys

A kit item shows on the tab of its `rank`.

![A rank track with two given rewards and the Novice Kit below it, one item with a token badge](/screenshots/roles/rank-track-kit.webp)

| Key | Default | Shows |
| --- | --- | --- |
| `id` | required | The item's id in its role: a string of 1 to 64 characters. Only in the definition. A kit item added with an id that exists replaces it. |
| `rank` | `1` | The rank whose tab shows it. |
| `unlocked` | `false` | Whether it has its prompts; a locked item shows the lock and says its rank. |
| `owned` | `false` | The tick; an owned item has no prompts. |
| `price` | `{}` | The accept prompt: `{}` is Claim (the `claim` event), `{ cash }` or `{ gold }` is Buy (the `buy` event); no accept prompt when `false`. |
| `tokens` | `false` | The token badge and the held prompt (the `tokens` event): a whole number. |
| `label`, `description`, `icon`, `image`, `retail` | `false` | Its name, description, icon, large picture and retail line. |
| `tooltip` | `false` | The focused item's tooltip, unless it is owned; the resource's by default. |

| Rule key | Kind | Field |
| --- | --- | --- |
| `enabled` | boolean | `dynamic_list_item_enabled` (`true`) |
| `tokenText`, `tokenVisible`, `tokenEnabled` | text, boolean | The token badge: `item_token_count` (`tokens`), shown while unlocked and not owned (a locked item shows only its lock) |
| `takeText`, `takeVisible`, `takeEnabled` | text, boolean | The accept prompt: Claim or Buy, shown while open with a `price` |
| `tokenPromptText`, `tokenPromptVisible`, `tokenPromptEnabled` | text, boolean | The held prompt: the game's "Unlock (~1~ Tokens)", shown while open with `tokens` |
| `lockVisible` | boolean | The lock by the focused item's tooltip |
| `retailText` | text | The focused item's `retail_price` (made from `retail`) |

`nil` gives a rule key back to the game's rules.

## Texts

Every text takes a string, or a game text from `NativeRoles.GetGameText(key)`. The game's own
texts come first wherever the screens have them.
