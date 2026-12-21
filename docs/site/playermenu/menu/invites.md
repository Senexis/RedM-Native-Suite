# Invites

`Open({ page = "invites" })`, `NativePlayerMenu.GetPage("invites")`

The game's Invites page: the invites as rows, an optional tab filter over them and a details card
per invite. The menu shows what you set; joining a race or a posse is your resource's.

![The Invites page with three invites, Valentine Sprint focused, under the All tab](/screenshots/playermenu/invites.webp)

While an invite is focused the prompts are View Profile, Delete, View and Back.

![The invites prompts: View Profile on Tab, Delete on F, View on Enter and Back on Esc](/screenshots/playermenu/invites-prompts.webp)

| Key | Default | What it shows |
| --- | --- | --- |
| `invites` | none | The invites as rows; none shows "You have no pending invites." |
| `tabs` | `{}` | The tab filter's tabs, `{ text, ... }`; none hides it |

An invite is a table:

| Field | What it is |
| --- | --- |
| `id` | Your id for it; the events carry it |
| `title` | The row's first line |
| `subtitle` | The row's second line |
| `image` | The row's picture, `{ dict, texture, color? }`; the color tints it |
| `enabled` | `false` grays the row |
| `tab` | The tab it shows on, from 1, or a list of tabs; without one it shows on every tab |
| `profile` | `true` shows the View Profile prompt (Tab) while the row is focused |
| `details` | Its details card; without one the row has Select instead of View |

The details card is `{ title, image, description, players, from }`: its title (the invite's by
default), a picture, the description, the player count line and the sender, shown with the
invite-sent icon. The card follows the focused invite and shows when the player picks View.

![The details card: Valentine Sprint, the sender Sadie Adler with the invite-sent icon, the description and 3/8 Players](/screenshots/playermenu/invite-card.webp)

The card's prompts are Decline, Accept and Back.

![The details card's prompts: Decline on F, Accept on Enter and Back on Esc](/screenshots/playermenu/invite-card-prompts.webp)

```lua
NativePlayerMenu.GetPage("invites"):Update({
    tabs = { "All", "Game Invites", "Posse Invites" },
    invites = {
        {
            id = "race",
            title = "Valentine Sprint",
            subtitle = "Race Invite",
            image = { "blips_mp", "BLIP_MP_PLAYLIST_RACES" },
            tab = { 1, 2 },
            profile = true,
            details = {
                description = "A point to point race from the Valentine stables.",
                players = "3/8 Players",
                from = "Sadie Adler",
            },
        },
    },
})
```

While the page shows, the menu is titled INVITES (`INVITES_HEADER`); see
[the page headers](/playermenu/menu/root#the-frame). The root page's Invites row shows the number
of invites as its count; turn it on with the main
page's [`invitesEnabled` and `invitesBadge`](/playermenu/menu/root).

## Events

| What the player does | Event | `item` |
| --- | --- | --- |
| Moves onto an invite | `focus` | `"invite"` |
| View on an invite with a card | `select` | `"view"` |
| Select on an invite without one | `select` | `"invite"` |
| Accept on the details card | `select` | `"accept"` |
| Decline on the card, Delete (F) on the list | `select` | `"delete"` |
| View Profile (Tab) | `select` | `"profile"` |
| Turns the tab filter (Q / E) | `change` | `key` `"tabs"`, `index` and the tab's text |

Each `focus` and `select` carries the invite's `id`. The page doesn't remove an invite: accepting
or declining one sends the event and leaves it, so set `invites` again without it. When the invite
the details card shows is gone, the menu goes back to the list; Decline goes back by itself. The
list is built again when the player is back on it, as rows built under the details card lose
their prompts.

## The single player Log

`Open({ page = "log" })`, `NativePlayerMenu.GetPage("log")`

The game's single player Log (launcher entry `sp`), titled LOG (`LOG_HEADER`). It has four tabs:
Tasks, Challenges, Notifications and Invites. Its Invites tab lists this page's `invites` with the
same rows, prompts and events; the other tabs show the game's own log.

| Key | Default | What it shows |
| --- | --- | --- |
| `tab` | `"tasks"` | The tab it opens on: `"tasks"`, `"challenges"`, `"notifications"` or `"invites"` |

```lua
NativePlayerMenu.GetPage("log"):Set("tab", "invites")
NativePlayerMenu.Open({ page = "log" })
```

The Log's View Profile prompt follows the focused invite's `profile`, as the rows' own prompt
does on the Invites page.

## Notes

- Accept on the details card stays on the card: the menu leaves the card once you remove the invite.
- The tab filter writes no tab index back: Q and E only say which way it turned, and the menu
  keeps the tab.
- The card's picture (`IMG_LOCATION`) sizes itself to its texture, and no game script writes it.
  In game the picture didn't show with `menu_camp_textures` textures; the other fields do.
- The game's single player Log binds `isLastFocusedInviteFromPlayer` to its View Profile prompt;
  the menu writes it from the focused invite's `profile`.
- The Log draws in black and white, and the Tasks,
  Challenges and Notifications tabs show the game's own log data.
