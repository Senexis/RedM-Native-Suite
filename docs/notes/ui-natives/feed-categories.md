# Feed message categories

What the first display slot of the feed toast struct does, and which toast feeds draw which
messages. Sources: the UI XML (`Widgets/hud/feeds`, `Screens`, `Flows`), the decompiled scripts
and the in-game run of 2026-12-03, which wins where it differs. Follows
[log-notifications.md](log-notifications.md#toasts-over-menus).

## Display +0 is a category index

The toast display struct's slot +0 (`Feed.PostToast`'s `highPriority`) is a feed message category
index, not a boolean. The game's scripts write only 0 and, on invite toasts, 1 (every direct
constant and every struct-driven post in `script_rel` and `script_mp_rel`: 7941 paths of 0 and 2
of 1 through `_UI_FEED_POST_SAMPLE_TOAST`, 96 dispatcher sites that never set it and 39 that set
1). A sweep of the value in game (plain toast, 6 s, state read 1.3 s after the post):

| +0 | Pause menu open | Free roam |
| --- | --- | --- |
| 0 | queued (state 1), never drawn | drawn at the top left |
| 1 | drawn over the menu | drawn, same look as 0 |
| 2 | queued | drawn |
| 3 | state 4 but never drawn; ran out unseen | drawn |
| 4 to 7 | queued | drawn |
| 8, 9, 10, 255, -1 | queued | state 1 forever, never drawn |

- Every value that draws looks the same (position, background, color) and plays the same toast
  sound; 9 played none. Values 8 and above stay queued without a sound; do not write them.
- The eight names of `eFeedMessageCategory`, taken from the game's string tables by the CodeX
  name lists, are General, ItemGained, ItemLost, KillStreak, LevelUp, Death, FME and Invite. The
  numeric values are not in any file and the list order does not follow the numbers seen: the
  sweep shows 1 behaves like Invite (the one the over-menu feed takes) and 3 like FME (consumed
  while hidden), inferred from behavior only.
- FME means Free Mode Event, shown to players as "Free Roam Event". The scripts post an event's
  opt-in toast through the invite builder (`fme_archery.c:13524-13580`), with display +0 = 1,
  title `FME_TOAST_OPT_IN_TITLE`, body `FME_PI_MENU_BODY` and prompt
  `NM_TI_VIEW_INVITE_FREE_MODE_EVENT`.

## What a category decides

In the UI files only three attributes use categories; no sort order, sound, visual or template
depends on one:

| Attribute | Place | Effect |
| --- | --- | --- |
| `CategoryFilterFlags` Invite and FME | LHM feed, `lhm_toast_feed_ymt.xml:85`, in the top-most HUD movie `HudTopMost` (`hud_ymt.xml:906-923`) | The panel takes only messages of those categories; it draws over menus |
| `CategoryFilterFlags` Invite and FME | attach feed, `attach_toast_feed_ymt.xml:56`, in the Coupons, Rewards and Role Progression hosts (`*_app_host_ymt.xml:117`) | Same, inside those apps |
| `CategoriesToConsumeWhileHidden` FME | ordinary feed, `toast_feed_ymt.xml:32` | An FME message is not kept queued while the feed is hidden: it plays out unseen |

No native reads a message's category back: the post natives return the id, and `GetMessageState`,
`GetCurrentMessage`, the find natives and the sticky natives return only ids, states and flags.

In game:

- With the HUD hidden (`DisplayHud(false)`, free roam), a toast with +0 = 0 or 1 stays queued
  and shows after the HUD returns; +0 = 3 goes to state 4 at once and its timer runs unseen
  (about 4 s later it showed for the rest of its 6 s). Under the pause menu a 3 ran out
  entirely, never drawn.
- Over the pause menu only 1 draws, whatever the event hash (778915895, 1511356879 or none),
  the FME title, color and prompt, the app link or the prompt text; the same FME opt-in toast
  with +0 = 0 stayed queued. No visible difference between Invite and FME was found.
- **`GetMessageState` 4 does not mean visible:** a +0 = 3 toast reads 4 while drawn nowhere.
  A toast can also draw while reading 3.

## The apps' attach feeds

Coupons (activity 1821104826, page "OFFERS & REWARDS"), Rewards (2736600648, "EXAMPLE PASS") and
Role Progression (1476690286, "ROLES") launch in RedM (`CanLaunch` true, `Launch` 0). With each
open, a toast with +0 = 0 stays queued and one with +0 = 1 draws at the top left (state 4), the
same behavior as over the menus. The attach feed and the LHM feed have the same layout, so
a screenshot cannot say which drew it. The one structural difference is that the LHM panel has
the visibility slot `HUD_VISIBILITY_SLOT_FEED_LHM_TOAST` and the attach panel has none:

- With `DisplayHud(false)` over the pause menu, a +0 = 1 toast stayed queued and drew over the menu
  once `DisplayHud(true)` came back.
- With `DisplayHud(false)` inside each of the three apps, a +0 = 1 toast still drew (state 4).
  So the apps' own attach feeds work in RedM and ignore the HUD flag. Whether the LHM slot is
  still hidden inside an app was not confirmed.

## Unknown

- The numeric values of the enum beyond the sweep, and what 2, 4, 5, 6 and 7 mean (they draw in
  free roam and wait over menus).
- What the engine reads to give a message the category: only display +0 is shown to matter.
- Whether Death, General, ItemGained, ItemLost, KillStreak and LevelUp are posted by anything in
  this game build.
- Whether the HUD top-most layer takes the message or the attach feed does, inside an app.
