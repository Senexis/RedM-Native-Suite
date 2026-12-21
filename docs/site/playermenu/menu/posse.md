# Posse

The root page's Posse row (`posseEnabled` on the [root page](/playermenu/menu/root)) opens the
posse pages. The menu shows what you set; forming, joining or leaving a posse is your resource's.

## Where the Posse row lands

The Posse row waits for a page to be picked. native-playermenu picks it from the
`posses` page's `landing`: `"list"` (the posses nearby), `"options"` (your posse's options) or
`"empty"` (the empty list). Unset, it lands on the list when `posses` has any, else on the empty
page. It sends `select` with `page` `"posses"`, `item` `"open"` and the `landing` it took.

## The posse list

`NativePlayerMenu.GetPage("posses")`

| Key | Default | What it shows |
| --- | --- | --- |
| `landing` | none | Where the Posse row lands, as above |
| `posses` | none | The posses, `{ { id, name, members, icon, checked, enabled, details }, ... }` |
| `title` | `""` | The list's header |
| `titleArrows` | `false` | The arrows either side of the header |
| `createEnabled` | `true` | The Form a Posse prompt, on the list and the empty page |
| `emptyText` | `""` | The empty page's text |

A posse is `{ id = "riders", name = "The Riders", members = "3/7", icon = "leader" }`: `members`
is the text after the name (hidden while `checked`), `icon` `"leader"` or `"deputy"` the overhead
mark before it, `checked` the tick, and `details` the description panel the list shows while the
posse is focused:

```lua
details = {
    leader = "Sadie",
    reputation = "Well Known",
    type = "Persistent",
    hostility = "Low",
    hostilityColor = "COLOR_GREEN",
    pictures = { { "dict", "texture" }, ... }, -- the members' head shots
}
```

Picking a posse sends `select` with `item` `"posse"` and its `id`, and opens its options; set the
`posse` page for it when you get the event. Form a Posse sends `item` `"create"` and opens the
Form a Posse page.

## A posse's options

`NativePlayerMenu.GetPage("posse")`

| Key | Default | What it shows |
| --- | --- | --- |
| `title` | `""` | The page's header |
| `titleArrows` | `false` | The arrows either side of the header |
| `details` | none | The description panel, as a posse's `details` |
| `memberCount` | `""` | The text on the Posse Members row |
| `members` | none | Posse Members' list, as the players list, each with `position`, `reputation`, `hostility` and `hostilityColor` for the member panel |
| `membersTitle` | `""` | Posse Members' header |
| `membersTitleArrows` | `false` | The arrows either side of it |
| `modes` | none | Posse Versus' modes, `{ { id, label, enabled, infighting }, ... }` |
| `positions` | none | Member Positions' list, as the players list, each with `position` on its second line |
| `promoteEnabled` | `false` | Member Positions' Promote prompt |
| `demoteEnabled` | `false` | Member Positions' Demote prompt |
| `changeTeam` | the game's `NM_MW_POSSE_VERSUS_CHANGE_TEAM` | Team Infighting's D-pad prompt |
| `changeTeamEnabled` | `true` | Shows that prompt |

Each row has `<row>Enabled` and `<row>Visible`:

| Row | Enabled | Visible | Sends `item` |
| --- | --- | --- | --- |
| `join` | `true` | `false` | `"join"` |
| `reform` | `true` | `false` | `"reform"` |
| `rejoin` | `true` | `false` | `"rejoin"` |
| `versus` | `true` | `true` | `"versus"` |
| `settings` | `true` | `true` | `"settings"` |
| `invite` | `true` | `true` | `"invite"` |
| `abandon` | `true` | `true` | `"abandon"` |
| `standDown` | `true` | `false` | `"standDown"` |

![The Riders' options: Join Posse, Posse Members with 2/7, Posse Versus, Settings and Invite to Posse grayed, and the panel with Leader Sadie Adler, Reputation Well Known, Type Persistent and Hostility Low in green](/screenshots/playermenu/posse-options.webp)

On the posse options page, hiding the row the focus is on, such as `joinVisible = false` from
Join's `select`, rebuilds the page, and the focus moves to a row that still shows. The rebuild sends
no second `select` with `item` `"open"`. On other pages, hide a row once the focus has left it.

Posse Members shows `members` in the list the players page uses, with `membersTitle` in its
header; focusing a member fills the member panel, and picking one sends `select` with `item`
`"member"` and its `id` and opens their [player options](/playermenu/menu/players#player-options).
Invite to Posse shows the players page's players again. Picking a Posse Versus mode sends
`item` `"mode"` and its `id`; a disabled mode stays in the list.

### Team Infighting

A mode with `infighting = true` opens Team Infighting (`posse_versus_infighting`, TEAM
INFIGHTING) by its own link, as the game's infighting mode does. The page lists `members` in the
players list with the D-pad prompt `changeTeam`; pressing it sends `select` with `item`
`"swapTeam"`. Leaving the page gives the players list its own D-pad prompt back.

### Member Positions

No row of the game's posse settings opens Member Positions (`posse_member_positions`): with the
menu on the posse settings, `NativePlayerMenu.Show("positions")` moves it there, by the settings
screen's own link. It lists `positions` with each member's `position`, under `membersTitle`.
Promote and Demote send `select` with `item` `"promote"` or `"demote"` and the `id` of the member
last focused or selected; picking a member sends `item` `"position"` and its `id`.

```lua
NativePlayerMenu.GetPage("posse"):Update({
    positions = {
        { id = "you", name = "SleepyDuck", position = "Leader" },
        { id = "sadie", name = "Sadie Adler", position = "Member" },
    },
    promoteEnabled = true,
    demoteEnabled = true,
})
NativePlayerMenu.Show("positions")
```

Going back from the options sends `item` `"back"`: the menu returns to the posse list when the
options were opened from it, otherwise to the root page.

## Posse settings

`NativePlayerMenu.GetPage("posseSettings")`

| Key | Default | What it shows |
| --- | --- | --- |
| `name` | `""` | The Name row's text (and the hierarchy page's title) |
| `type` | `""` | The Type row's text |
| `privacy` | none | The privacy stepper |
| `outfit` | none | The outfit style stepper |
| `friendlyFire` | none | The friendly fire stepper |

The rows `camp`, `rename`, `disband` and `abandon` have `<row>Enabled` (`true`) and
`<row>Visible` (`abandon` hidden, the others shown). The Camp row shows the
[camp page's](/playermenu/menu/camp) `district`.

## Form a Posse

`NativePlayerMenu.GetPage("posseCreate")`

| Key | Default | What it shows |
| --- | --- | --- |
| `type` | none | The posse type stepper |
| `privacy` | none | The privacy stepper |
| `friendlyFire` | none | The friendly fire stepper |
| `camp` | `""` | The Camp row's text |
| `campEnabled` | `true` | The Camp row, usable |
| `name` | `""` | The Name row's text |
| `nameEnabled` | `true` | The Name row, usable |
| `submitEnabled` | `true` | Form a Posse, usable |
| `submitVisible` | `true` | Form a Posse, shown |
| `fee` | none | The admin fee: dollars, or a text such as `"Free"`; none hides it |
| `feeEnabled` | `true` | The fee shown as affordable |

Form a Posse sends `select` with `item` `"submit"`; Camp `"camp"` and Name `"name"`. Going back
sends `item` `"back"`.

## View Posse

View Posse on the player options opens the posse options page: it sends `select` with `page`
`"playerOptions"`, `item` `"openPosse"` and `player`, then `page` `"posse"`, `item` `"open"`. Set
the `posse` page for that player's posse when you get the first. A player's own `posse` (a
`details` table on the players list) fills the description panel when the player is picked.
