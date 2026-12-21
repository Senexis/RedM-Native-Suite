---
beta: true
---

# Feed Messages

The game shows short messages on its feed: toasts and notices at the top left, tickers at the
middle right, transactions at the right, and shards, mission names and
alerts in the middle of the screen. They don't go through a databinding: each kind has a native
that takes two structs, and `NativeLib.Feed` fills them for you. One call posts one message; the
options say what it shows.

Every `Post` function gives back the message's id (0 when the game refuses it).
`NativeLib.Feed.Remove(id)` takes it off the screen early; it does nothing for id 0 or a message
that is already exiting or gone. For a ticker that is (unverified).

::: tip Try them
`example-feed` posts every kind below with `/feeddemo <name>`; `/feeddemo` lists them.
:::

## Which call for which message

| Call | Shows | Where |
| --- | --- | --- |
| `Feed.PostShard({ title, subtitle?, text? })` | A heading with up to two lines under it | Center |
| `Feed.PostGameUpdate({ text, color? })` | One colored line; only over a [native-hud](/hud/) HUD | Center |
| `Feed.PostMissionName({ text })` | A mission's name | Center |
| `Feed.PostReticleMessage({ text, special? })` | A short line by the reticle, plain or on a background (points, a time penalty) | Center |
| `Feed.PostVoiceChat({ text, color? })` | Who is talking, by a speaker icon; only while the voice chat setting is on | Center |
| `Feed.PostTransaction({ text, icon, negative?, color?, quality? })` | An item, payment or reward gained or lost | Right, at middle height |
| `Feed.PostToast({ title, text, icon, ... })` | A toast with an icon, title and text, and an optional prompt | Top left |
| `Feed.PostRankUp({ title, text, rank, icon? })` | A rank-up toast with a badge over its icon | Top left |
| `Feed.PostHelp(text, durationMs?)` | A short notice | Top left |
| `Feed.PostTicker(text, durationMs?)` | A ticker line; gives back its id | Middle right; a duration other than -1 shows for about 3 seconds |
| `Feed.PostAlert({ title, text, buttons, style? })` | A sticky alert the player answers with a button | Center, over everything |

Texts are strings, numbers or [text values](/lib/building/texts). Icons are
`{ dict = "...", texture = "..." }`, with an optional `color` (a color name such as
`"COLOR_GOLD"`). A `sound` is `{ name = "...", soundSet = "..." }`, or `false` for none.

## Shards and center messages

![A shard with the heading Supply Train and the line Event Over](/screenshots/feed/shard.webp)

```lua
local Feed <const> = NativeLib.Feed

Feed.PostShard({
    title = "Supply Train",
    subtitle = "Event Over",
    text = "Your posse won",
    sound = { name = "match_end", soundSet = "RDRO_Adversary_Sounds" },
})

Feed.PostGameUpdate({ text = "Team A took the lead", color = "COLOR_RED" })
Feed.PostReticleMessage({ text = "+5", special = true })
```

A shard shows a heading only, one line or two lines, depending on the text you give it. With only
`text` and no `subtitle`, the text is the one line under the heading. Without `durationMs` a
shard or center message shows for the game's usual time; a toast and `Feed.PostHelp` show for
5000 ms, a transaction for 450 ms and a ticker for 3000 ms. Center messages play no sound unless
you give one, and a game update's line is `COLOR_PURE_WHITE` unless you give a `color`.

Two center messages show only when the game's own conditions hold; otherwise they post nothing
and give id 0:

- A game update needs the score timer on screen, so show a [native-hud](/hud/) HUD first.
- Voice chat names show only while the player's voice chat setting (Settings, Audio, Voice Chat)
  is on. The name is colored with the player's posse color.

## Transactions

![A transaction reading Black Bear Pelt with the pelt's icon and quality stars](/screenshots/feed/transaction-item.webp)

*An inventory item transaction with `quality` stars.*

```lua
Feed.PostTransaction({
    text = "Lost 5 Arrows",
    icon = { dict = "ammo_types", texture = "ammo_arrow" },
    negative = true,
    color = "COLOR_RED",
})
```

The icon's dictionary picks its style: `inventory_items`, `inventory_items_tu`,
`inventory_items_mp`, `satchel_textures` and `multiwheel_emotes` show as inventory items,
`multiwheel_weapons` as a weapon, `ammo_types` as ammo, and every other dictionary
(`itemtype_textures`) as an item type.

- `negative = true` marks an item lost, usually with `COLOR_RED` or `COLOR_GREYMID`.
- `quality` shows 0 to 3 quality stars by the icon.
- A transaction shows for 450 ms in `COLOR_PURE_WHITE` with the game's transaction sound, unless
  you give a `color` or a `sound`.

## Toasts

`Feed.PostToast` makes every kind of toast the game has, from its options:

| Options | Kind |
| --- | --- |
| `title`, `text`, `icon` | A plain toast |
| `app`, `entry`, `interactionText` | Its prompt launches a UI app |
| `channel`, `hash`, `int`, `datastore` | Its prompt sends a UI event on that channel |
| `background` (`{ dict, texture, color }`) | A dual-layer toast: the icon over a picture |
| `collection` | A collector toast: its prompt opens that collector's category (`WEEKLY_COLLECTABLES`) |
| `appLink = true` | Posted as the compendium toast kind, with its app |
| `tip = true` | Posted as the tip toast kind |

::: details Plain toast
![A plain toast with a round icon, the title Example Toast and one line of text](/screenshots/feed/toast.webp)
:::

::: details Dual-layer toast
![A dual-layer toast with a fist icon over a yellow card background, the title Dual Layer and one line of text](/screenshots/feed/toast-dual.webp)
:::

`interactionText` is the toast's second line; it shows without an app or event too, and it shows
literally, so pass resolved text and not a label key.
A dual-layer toast always scrolls from its text to that line, so without an app or event it
shows `interactionText` there, or its `text` again when you give none.
`immediate = true` shows the toast at once instead of queuing it. `category` is the toast's feed message category, a whole number from 0 to 7 (0 by
default); another value is an error, as 8 and above never show. Observed in game: category 1
draws over the pause menu, the player menus and the Coupons,
Rewards and Role Progression apps, where any other toast waits until they close. Category 3 is
dropped while the HUD is hidden. `highPriority = true` is the same as `category = 1`, and
`category` wins when you give both. A toast plays the `Toast_On` sound unless you give a
`sound`.

A collector toast's prompt launches `COLLECTORS` at `COLLECTORS_BAG_DETAILS` unless `app` and
`entry` say otherwise. An `appLink` toast's native takes a last argument that is false unless
`flags[3]` is true.

```lua
Feed.PostToast({
    title = "Ability Card",
    text = "Slippery Bastard upgraded",
    icon = { dict = 370323314, texture = "ABILITY_CARDS_ICON_COMBAT" },
    background = { dict = 370323314, texture = "ABILITY_CARDS_BACKGROUND", color = "ABILITY_CARD_COMBAT_TIER_3" },
})

Feed.PostRankUp({
    title = "Rank Up",
    text = "Increased to 5",
    rank = 5,
})
```

The ability card's dictionary goes by its hash: its name isn't known. A rank-up toast's `rank` is
the badge over its icon, a number or a string. Its icon is `TOASTS_MP_GENERIC`'s `MP_RANK_TOAST`
by default and takes a `color` as a toast's does.
Its prompt takes the same keys as a toast's.

## Sticky alerts

A sticky alert stays in the middle of the screen until the player presses one of its buttons.
The press takes it off, then calls `onButton` with the button's name and the alert's id:

```lua
Feed.PostAlert({
    title = "Leave Posse",
    text = "Do you want to leave the posse?",
    buttons = { accept = "IB_YES", back = "IB_NO" },
    onButton = function(button, id)
        if button == "accept" then
            -- your resource leaves the posse
        end
    end,
})
```

![A warning alert asking Do you want to leave the posse? with Exit, Retry, Yes and No buttons](/screenshots/feed/alert-warning.webp)

*A `"warning"` alert with all four buttons.*

| Button | Key | Control |
| --- | --- | --- |
| `accept` | Enter, or A | `INPUT_STICKY_FEED_ACCEPT` |
| `back` | Esc, or B | `INPUT_STICKY_FEED_CANCEL` |
| `option` | Space, or X | `INPUT_STICKY_FEED_X` |
| `optionAlt` | Right Shift, or Y | `INPUT_STICKY_FEED_Y` |

Without `buttons`, an alert has one: `{ accept = "IB_OK" }`.

A button's text is a text key (`IB_ACCEPT`, `IB_BACK`, `IB_OK`, `IB_YES`, `IB_NO`,
`IB_CANCEL`, `IB_EXIT`, `IB_RETRY`, ...): the alert takes the key's hash, not a text.
`{ text = "IB_RETRY", held = true }` makes the player hold the button. The game sets the hold time, about 1.6 seconds.

- `onCleared(id)` runs when the game clears the alert itself.
- `style` is `"warning"` (the default), `"error"` or `"death"` (a title only).
- An alert plays no sound unless you give one.
- A press in the alert's first 250 ms doesn't count.
- An alert with no button can't be closed by the player: take it off with `Feed.RemoveAlert(id)`.

`Feed.UpdateAlert(id, { title, text })` changes an error or death alert while it shows; a warning
can't be changed. `Feed.IsAlertScreenActive()` says whether any alert shows, the game's own
included. `Feed.IsStickyChannelActive(channel)` says whether a sticky feed channel (a name in
`NativeLib.Enums.StickyFeedChannels`, such as `"WARNING"`, or its number) shows a message.

`Feed.GetAlertState(id)` gives the alert's state as a number from 0 to 6, the same one
`Feed.IsAlertShowing(id)` reads (it is true for 4 or lower). What each number means beyond that
is (unverified). It gives 6 for a missing id.

Show one alert at a time: every resource reads the alerts' buttons from the same channels.

## Channels and messages

The feed sorts its messages into channels, one per kind (`NativeLib.Enums.FeedChannels`:
`HELP`, `SHARDS`, `TOAST`, `TRANSACTION`, `RETICLE_MESSAGE`, ...; a name also matches with or
without a trailing S, and a name no channel has warns). A few calls work on them:

| Call | Does |
| --- | --- |
| `Feed.GetMessageState(id)` | A message's state: 0 initializing, 1 queued, 2 waiting, 3 entering, 4 showing, 5 exiting, 6 complete |
| `Feed.GetCurrentMessage(channel)` | The id of the message a channel shows now, or 0 |
| `Feed.ClearChannel(channel)` | Takes a channel's messages off the screen and out of its queue |
| `Feed.ClearAll()` | Takes every channel's messages off the screen |
| `Feed.FindHelp(text, flag?)` | The id of a notice that shows a text (one `Feed.PostHelp` posted, or a game text key) |

`Feed.ClearChannel(channel, flags)` passes the native's last two arguments from `flags`
(`{ true, false }` by default). What they change isn't known.

`Feed.IsChannelReady(channel)`, `Feed.SetChannelValue(channel, value, flag)` and
`Feed.FindMessage(text, flag)` wrap natives whose exact meaning isn't known. See their
[reference](/lib/reference/api/ui#nativelib-feed) entries before relying on them.

## Undocumented parameters

Every post also takes options for the parts of the native's data whose meaning isn't known, so
you can try them without changing the library:

| Option | Sets |
| --- | --- |
| `dataSlots` | A slot of the first (data) struct, by its 1-based number: `{ [4] = 1 }` |
| `displaySlots` | A slot of the second (display) struct, the same way |
| `flags` | The true-or-false arguments the native takes after its structs, in order; each is true unless you give `false` |

See [NativeLib.Feed](/lib/reference/api/ui#nativelib-feed) for each call's parameters.
