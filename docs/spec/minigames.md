# native-minigames

Status: **built** and tested in game: the in-game test set ran on 2026-11-29
and round 2 ([in-game-results.md](../notes/in-game-results.md)). What they showed is under
[In-game answers](#in-game-answers). The turn meter by eye, side pots, the dominoes and fillet
rules menus and card set 5 are still open in [testing/minigames.md](../testing/minigames.md).

`native-minigames` shows the game's table game HUD (`minigames/minigames_preloader_flow`), the one
the poker, dominoes and five finger fillet scripts show: the player stack (a seat per player with
its picture, money, a line, the dealer button, a turn timer and a hand of cards, tiles or lives),
the totals stack (poker's community cards and the pot rows), the score timer and the rules menu
(`minigames/minigames_menu_flow`). The core is UI only: one table at a time, for the resource that
opened it, with a handle per part and a key per datastore field. It plays no game. The translation
overlay's minigame page (`translate_minigame`) is native-translate's, not this resource's.
`example-minigames` plays Texas hold'em against bots on it, and shows dominoes and fillet tables.

## The game's UI

### Flow blocks

- `minigames/minigames_preloader_flow` loads `minigames_hud`, `menu_textures`, the player stack
  item and `money_with_text` templates and `minigames_ui_flow`, then by entry point:
  - `card_set_1` to `card_set_9`: the card templates (`single_card` as `single_game_token`,
    `single_card_big` as `single_game_token_big`, `community_cards`) and the set's dictionary.
  - `dominos_set_1` to `dominos_set_6`: `single_domino` as `single_game_token` and the set's
    dictionary.
  - `fivefingerfillet`: `single_life` as `single_game_token`.
  Each then hosts `minigames/minigames_ui_flow`, which loads the score timer templates
  (`timer_and_scores`) and shows the scene `minigames_hud/minigames_root` under `HUDManager`.
- The scripts request it by `joaat("MINIGAMES/MINIGAMES_PRELOADER_FLOW")` (`tg_p`, `poker_sp`,
  `dominoes_sp`, `fillet_sp`), so its name's hash is the one to request (we pass the name).
- Poker and dominoes enter it at `joaat("card_set_<n>")` / `joaat("dominos_set_<n>")` and create
  UI state machine `-1631983120`; fillet enters it at `joaat("FIVEFINGERFILLET")` and creates
  `-1399811580`. The machines' names aren't known. `tg_p` turns on the HUD contexts
  `HUD_CTX_IN_MINIGAME` (and `_WITH_MP_GAME_UPDATES`, `HUD_CTX_MP_MINIGAME_SHOW_PLAYER_CASH`,
  `_POKER_INTRO` by its state) while at the table; we turn on `Config.hudContext`
  (`HUD_CTX_IN_MINIGAME`) while a table shows. They close it with
  `UI_STATE_MACHINE_DESTROY`, `_UIFLOWBLOCK_RELEASE`, then `_DATABINDING_REMOVE_DATA_ENTRY` on the
  root (`tg_p` `func_435`). The datastore is built before the flow block is entered.
- `minigames/minigames_menu_flow` has entries `menu_poker`, `menu_dominos` and
  `menu_five_finger_fillet`: a side menu (`sidemenus/host` on `LEFT_HAND_MAIN`) with
  `minigames_hud/minigames_menu_root` (header, sub header, footer) and, for poker,
  `minigames_hud/minigames_menu_poker` (a picture and a description). The dominoes and fillet
  entries host the older base-game flow blocks `menu_dominos_flow` / `menu_fivefingerfillet_flow`:
  game mode lists (**All Fives**, **All Threes**, **Draw Game**, **Block Game**;
  `minigames_menu_fivefingerfillet` likewise) whose root waits for a `next` link no script sends
  and whose screens hang off `HUDManager.SIDEMENU_HOST...`, a path the side menu does not have
  (poker's page uses `LEFT_HAND_MAIN.SIDEMENU_HOST.SCREEN_DIVIDER.VB_LHM_SCALE.LM_MENU_HOST`).
  Entered, they show nothing (MG22, MG25), so every game's rules menu enters `menu_poker`, whose
  page reads everything it shows from `gameSettings.menu`. On poker's page they show (2026-11-30):
  **DOMINOES** / **Block Game** with a domino picture, and **FIVE FINGER FILLET** with the game's
  `five_finger_classic` picture (a stopwatch with a lightning bolt); a second `rules` closes
  them. **No script opens this flow**: the
  state machine we create on it (`joaat("native_minigames_menu")`) is our own id.

### MinigamesDataStore

Built by `tg_p` `func_344` / `func_933` (and the same functions in `poker_sp` and `dominoes_sp`;
fillet builds a smaller set in `func_606` / `func_543` / `func_544`). Fields the UI reads:

| Path | Type | Read by | What it does |
| --- | --- | --- | --- |
| `gameSettings.gameTokenSetTextureDictionary` | string | every token template | the tokens' dictionary (`card_set_<n>`, `dominos_set_<n>`, `minigames_hud`) |
| `playerStack.isVisible` | bool | `STACK_PlayerStack` | the player stack |
| `playerStack.playerList` | item list | `player_stack_item_creator` | one `player_stack_item` per seat, context `playerStack.playerData.<n>`; the stack draws the first at the bottom |
| `totalsStack.isVisible` | bool | `STACK_Totals` | the totals stack |
| `totalsStack.totalsItemArray` | item list | `totals_item_creator` | `community_cards` (context `totalsStack`) first, then a `money_with_text` per row (context `totalsTextItemData.<n>`) |
| `totalsStack.communityGameTokenItemArray` | item list | `community_cards` | a `single_game_token_big` per card (context `communityGameTokenItemData.<n>`) |
| `centralScoretimer.*` | | `timer_and_scores` | `isVisible`, `timerString`, `isTimerLow`, `timerMessageString`, `isTimerMessageLow`, `score.leftScoreVisible`, `leftScore`, `leftScoreColor`, `leftScoreTextColor` and the right ones |
| `gameSettings.menu.*` | | menu scenes | `textHeader`/`rawTextHeader`, `textSubHeader`/`rawTextSubHeader`, `textFooter`/`rawTextFooter`, `textDescription`/`rawTextDescription`, `textureDictionary`, `texture` |

Each seat (`player_stack_item`, all relative):

| Field | Type | What it does |
| --- | --- | --- |
| `isVisible` | bool | the row |
| `isEnabled` | bool | style `MINIGAMES_PLAYER_STACK_ITEM_ENABLED` / `_DISABLED` |
| `isActivePlayer` | bool | `player_stack_active_player_enter` / `_exit` |
| `isCurrentPlayer` | bool | the shade's `player_portrait_shade_fade_out` / `_fade_in` |
| `isDealer` | bool | `minigames_hud/dealer_icon` |
| `stateText` | string | `TXT_PlayerStateLabel` |
| `moneyText` | string | `TXT_PlayerMoney` |
| `isMoneyTextVisible` | bool | the money; the hand (`PAN_GameTokens`) shows when it's false (`invert_bool`) |
| `playerIconTextureDictionary`, `playerIconTextureName` | string | the picture; the scripts default to `minigames_hud` / `avatar_generic` |
| `turnTimerValue` | int | `MTR_TurnTimerMeter`; the scripts write `round(fraction * 100)`, -1 when no turn |
| `enableTurnTimerPulse` | bool | `minigames_turn_timer_pulse` |
| `backgroundVisible` | bool | `minigames_hud/FIVE_FINGER_HAND_BG` behind the hand (fillet) |
| `playerHandList`, `secondPlayerHandList` | item lists | a `single_game_token` per token, contexts `playerHandData.<n>` / `secondPlayerHandData.<n>` |

Tokens: cards and dominoes read `textureName`; lives (`single_life`) read `handTextureName`,
`crossTextureName` and `state` (0: alpha 10, 1: alpha 100, 2: alpha 30 with the cross).
`money_with_text` reads `text` and `moneyText`.

Not read by any UI file: `bettingControl.*` (`isVisible`, `text`, `isLeftArrowVisible`,
`isRightArrowVisible`), which every script adds; we leave it out. The `PLAYER_MONEY` element in
the totals stack reads the game's own wallet (`playerInfo.wallet`), not this datastore.

### Counts and defaults

From the scripts' struct sizes (the HUD's only real limits):

| Game | Seats | Tokens a seat | Second hand | Community | Rows | Defaults the script writes |
| --- | --- | --- | --- | --- | --- | --- |
| Poker (`tg_p`, type 2) | 6 | 2 | none (only type 0, a card game with no shipped script, adds one of 1) | 5 | 6 | seats hidden, money shown, `stateText` " " |
| Dominoes (`dominoes_sp`, type 1) | 4 | 15 | none | none (list of 1, unused) | 2 | as poker |
| Fillet (`fillet_sp`) | 2 | 5 lives (`FIVE_FINGER_HAND_n`, `FIVE_FINGER_STRIKE_n`) | none | none | 4 | dictionary `minigames_hud`, `backgroundVisible` true, no money field |

### What the scripts write when

- Cards: `func_1530` names a card `<SUIT>_<RANK>` (`HEARTS`, `DIAMONDS`, `SPADES`, `CLUBS`; `2`
  to `10`, `J`, `Q`, `K`, `A`), or `BACK`; `""` clears a slot. See
  [Face down tokens](#face-down-tokens).
- Pot rows: `MGPKR_UI_POT` (**Pot**), or `MGPKR_UI_MAINPOT` and `MGPKR_UI_1ST_SIDEPOT` to
  `_6TH_SIDEPOT`, with `MGPKR_UI_CASH` amounts, re-added with `_DATABINDING_ADD_DATA_STRING`.
- Seat lines: `MGPKR_INFO_*` (**~1$~, Called**, **Folded**, **~1$~, Big blind**, **Your turn...**,
  **Waiting to reveal...**), hands `MGPKR_HND2_*` (**Pair of ~1~**), wins
  `MGPKR_INFO_OUTCOME_WON` (**~1p~, wins ~2$~**).
- The turn: `func_663` sets `isCurrentPlayer` and fills the timer to 1.0; `func_1254` writes the
  timer and turns the pulse on below 1.0; `func_674` clears them. `isActivePlayer` is set on one
  seat at a time (`func_1059`).
- Showdown: `func_1069` swaps a seat between money (`isMoneyTextVisible` true) and cards.

## The API

```lua
local tableHandle = NativeMinigames.Open("poker", set) -- "dominoes", "fillet"; set 1-9 / 1-6
tableHandle:GetPlayer(n)          -- seat: GetToken(m), GetSecondToken(1), GetIndex()
tableHandle:GetCommunityCard(m)   -- token
tableHandle:GetTotal(n)           -- total row
tableHandle:GetTimer()            -- score timer
tableHandle:GetMenu()             -- rules menu
tableHandle:GetLimits()           -- { players, tokens, secondTokens, community, totals, sets }
NativeMinigames.Close(), NativeMinigames.GetTable(), NativeMinigames.GetOpen()
NativeMinigames.AddEventHandler("start", handler)
```

Every handle takes `Set(key, value)`, `Set<Key>(value)`, `Set(table)`, `Update(table)`,
`Get(key)` and `Get<Key>()` (U12). The keys:

| Handle | Key -> field |
| --- | --- |
| table | `playersVisible` -> `playerStack.isVisible` (written `false` while the rules menu shows, which sits over the stack), `totalsVisible` -> `totalsStack.isVisible`, `tokenDictionary` -> `gameSettings.gameTokenSetTextureDictionary` |
| seat | `visible`, `enabled`, `active`, `current`, `dealer`, `state`, `money`, `moneyVisible`, `iconDictionary`, `icon`, `turnTimer` (-1 to 100), `turnTimerPulse`, `background` |
| token | `texture`, `faceDown` (writes the layout's back, `BACK`, to `textureName` in place of `texture`; refused for dominoes and fillet, which have none), `hand`, `cross`, `state` (`"dim"`, `"lit"`, `"struck"` -> 0, 1, 2) |
| total | `visible` (in the list or not: the list is rebuilt), `text`, `money` |
| timer | `visible`, `text`, `low`, `message`, `messageLow`, `left`/`rightScoreVisible`, `left`/`rightScore`, `left`/`rightScoreColor` (hash by name), `left`/`rightScoreTextColor` (written only once set) |
| menu | `visible` (opens or closes the menu flow), `header`, `subHeader`, `footer`, `description` (a game text writes the `text*` label field and empties `rawText*`; any other the raw one), `textureDictionary`, `texture` |

Only the owner sets keys; a refused value warns and returns false. The owner stopping closes the
table; `native-minigames` stopping closes it too, and on its restart the API opens it again with
every key. There are no player-action events: the HUD has no input of its own (the game's table
scripts read prompts), so the example uses prompts and commands.

## The example

`example-minigames` (see the docs site's [The Example's Poker](../site/minigames/hud/poker.md)):

- `/poker [set]`: Texas hold'em, you and four bots, $20.00 each, blinds 25¢/50¢. Dealer button,
  blinds, the five community cards face down from the start of the hand, two cards each (every
  seat in the hand shows its cards in place of its money: yours face up, the bots' face down),
  four betting rounds with the flop, turn and river turning the community cards face up, side
  pots, the showdown with the seats still in turning their cards face up and naming their hands,
  and the winners' lines. A bot that folds, is out or wins by folds shows its money. Your
  turn has prompts on the game's poker controls (Fold on `INPUT_MINIGAME_POKER_FOLD`, Check or
  Call on `INPUT_MINIGAME_POKER_BET`, Raise on `INPUT_MINIGAME_POKER_CHECK_FOLD`) and
  `/poker fold|call|raise`; the timer drains over 20 s, then it checks or folds for you. While
  it waits it sets the control context `minigamepoker` each frame, as `tg_p` does at the table.
- `/dominoes [set]`: a block game for four with the game's `DOMINO_a_b` textures; your tiles in
  your seat, the bots' points as their money, the open ends and edge score as total rows.
- `/fillet`: two seats with five lives each, the score timer counting rounds down with both
  scores; a random slip strikes a life each round (the knife play is the game's own).
- `/<game> rules` toggles the rules menu, `/<game> leave` closes the table.

Choices the game doesn't settle: your own cards in your seat (the game shows them on the table
in 3D), the bots' face down cards in their seats, the face down community cards, and a seat's
tiles for dominoes. Round 1 showed your cards and tiles in your row with the bots' money; since
2026-12-02 the bots' rows show their face down cards while they're in the hand (Senexis: the
game shows closed cards until they're revealed), and the turn and river show face down until
dealt.

### Face down tokens

How the HUD shows a card or tile that isn't revealed (2026-12-02, from the UI files, `tg_p`'s
string table and CodeX's texture index; the scripts weren't disassembled while the game ran):

- No UI file has a hidden, face down or revealed field. `single_card`, `single_card_big` and
  `single_domino` are a `UIImage` each, binding `TextureDictionary` to
  `MinigamesDataStore.gameSettings.gameTokenSetTextureDictionary` and `Texture` to `textureName`,
  nothing else. A face down card is a texture.
- `card_set_<n>.ytd` (`textures_1.rpf\textures\ui\ui_minigames.rpf`) holds the 52 faces and
  `back`. `tg_p`'s string table has the names `func_1530` builds from: `HEARTS_`, `DIAMONDS_`,
  `CLUBS_`, `SPADES_`, `BACK`, `2` to `10`, `J`, `Q`, `K`, and next to them `Bank` and `Cards`,
  the values of its enum `POKER_UI_PLAYER_VIEW`: a seat's view is its money or its cards.
- `dominos_set_<n>.ytd` holds only the 28 faces `domino_0_0` to `domino_6_6`, and
  `minigames_hud` has no tile back (its domino pictures are the rules menu's `domino_block_game`,
  `domino_draw_game`, `domino_draw3`, `domino_draw5`). The HUD can't show a face down tile, so
  the bots' tiles and the boneyard don't show; `faceDown` is refused for dominoes.
- `community_cards` lists one `single_game_token_big` per entry of
  `communityGameTokenItemArray`, a fixed 54 x 78 image. An entry whose `textureName` is `""`
  keeps its place and draws nothing: a gap. We always list five, so an undealt card is a gap
  unless it's face down.
- `player_stack_item`'s `PAN_GameTokens` shows on `isMoneyTextVisible` inverted, so a seat
  with face down cards shows no money.

Unverified: which slots `tg_p` itself fills with `BACK` (undealt community cards, other players'
hands before the reveal, or only the reveal's wait), for a CodeX look at `func_1530`'s callers
with the game closed.

## In-game answers

From the in-game sets of 2026-11-29 (round 1 MG1-MG28, MG3 not needed; round 2 MG7, MG10,
MG12, MG15, MG17 and MG29 passed; MG8 inconclusive; MG16, MG22 and MG25 not run):

- The flow block loads by its name, and entering it with the scripts' state machines shows the
  HUD within a second, with no input context and no other setup. While a table shows, the radar
  and the core icons hide (`HUD_CTX_IN_MINIGAME`); they come back when it closes.
- The player stack sits at the bottom left, the first seat at the bottom (`reverseContentOrder`).
  Each row has a round silhouette picture, its money and its line (**25¢, Small blind**).
- `isMoneyTextVisible` false shows the hand in place of the money: your row shows your two cards
  (6♣ 7♦) face up. The bots' rows keep showing their money until the showdown.
- `isActivePlayer` and `isCurrentPlayer` light up the acting row (its picture brighter).
- The dealer icon shows on the bottom-right corner of the row's picture.
- The totals stack sits at the **top right**, not the bottom right: `SVB_Totals` is aligned right
  and top, under the HUD's own cash slot (`PLAYER_MONEY`). The flop (7♣ A♥ 3♦) shows there over
  **Pot $2.25**, and the rows repaint when written with `Bind.Set`.
- The rules menu opens at the left with our own state machine id: **Poker**, **Texas Hold'em**,
  the dealer icon picture, the rules text and **Blinds 25¢ & 50¢**. The game keeps running
  behind it, and it closes when toggled again.
- Dominoes: four rows, your tiles in your row (six after playing 2|2), the bots at **0 points**,
  **Open Ends 2|2** and **Edge Score 4** at the top right. Played tiles leave your row.
- Fillet: the score timer at the top center (**0:08**), a blue **0** on the left and a red **0**
  on the right (the template's own text colors), two rows of five hand pictures. Rounds count up
  and a row reads **Clean** between them.
- Leaving closes everything and the HUD comes back. `/native_minigames` lists the game, the set,
  the resource and every key.
- Stopping native-minigames closes the table with no error, and stops example-minigames (a hard
  dependency, as for every resource). So the API's reopen on a restart can't happen for a resource
  with a hard dependency.

### The turn meter

No meter showed around any line (MG8, MG10), and round 2 saw no draining fill in 250 ms frames
over 1.75 s (MG8, inconclusive): only a gray chip behind the acting row's line (**Checked**,
**50¢, Bet**). It isn't a ring: `MTR_TurnTimerMeter` is a fill (`INKROLLER_1A`,
`COLOR_MENU_ITEM`, alpha 25, pulsing to 60) inside the line's own background, next to
`IMG_PlayerStateBG`. `player_stack_active_player_enter` turns that background from black to
white and the line's text from white to black, so a light fill on the acting row's white
background is faint by design. We write `turnTimerValue` as an int from 100 down, as `tg_p`
`func_1254` does (`round(fraction * 100)`). Round 3 (MG8) looks by eye.

### The turn prompts

Round 1 showed no Fold, Check or Raise prompt on your turn (MG10); `/poker call` worked (MG11).
Round 2 answered it: with the game's poker control context set, they show and work. This is the
example's, not the HUD's:

- The HUD draws no prompts. `tg_p` makes its own: `func_1003` registers them through `func_1133`
  / `func_1561` (`_UI_PROMPT_REGISTER_BEGIN`, standard mode) on `INPUT_MINIGAME_POKER_BET`,
  `_FOLD`, `_CHECK_FOLD` and `INPUT_MINIGAME_QUIT`, in the prompt group `0x25E620FB`, and shows
  the group each frame with `_UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME` titled
  `MGPKR_UI_PRETURN_MENU_MP`. `poker_sp`, `dominoes_sp` and `fillet_sp` register theirs the same
  way.
- `tg_p` `func_14` sets the control context `minigamepoker` (slot 4) every frame at the table.
  The `INPUT_MINIGAME_POKER_*` controls aren't mapped without it. The example sets it while it
  waits for your turn, and then the prompts show at the bottom right: **Raise to $1.00 [G]**,
  **Fold [F]** and **Call 50¢ [Enter]** (Check in place of Call when nothing is bet). Call and
  Check work from the keys (**50¢, Called**). Doing nothing for about 20 s folds (**Folded**,
  the row grays).

So `native-minigames` doesn't make prompts: they aren't part of the table HUD, and a resource
reads its players' choices with its own (the [UI-only rule](../notes/ui-only.md)).

### The rest of poker

- Your two cards and the five community cards are real faces (MG7).
- The showdown shows each row's two cards face up with its hand (**Three 7s**, **Full house 7s
  over Aces**, **Four 7s, wins $2.00**) (MG15).
- The next hand clears the community cards and the cards, updates the money and moves the dealer
  icon to the next row (MG17).
- Stopping example-minigames mid-hand removes the table HUD and brings the radar and icons back;
  `/native_minigames` then says **No minigame table is open.** (MG29).
- The community cards and the Pot at the top right overlap the HUD's wanted box when one shows;
  so do dominoes' Open Ends and Edge Score (2026-11-30).
- Card set 5's hole cards are real faces too (light cards, large index numerals and a suit pip;
  MG7 round 3).

## Unverified

- The rules menu over the seats (2026-12-01): the seat rows showed through the rules panel at the
  bottom left. `playerStack.isVisible` is the only switch the UI files give, so the player stack
  hides while the menu shows. No game script opens the menu, so there is no script behaviour to
  match. `minigames_menu_root` has no divider over its footer (`sidemenu_pm` places
  `pm_footer_divider`, this file doesn't), so poker's **Blinds 25¢ & 50¢** has none. A seat
  shows its money or its hand, never both (`PAN_GameTokens` shows on `isMoneyTextVisible`
  inverted), so the example's own stack is a **Your stack** totals row under the pots.

1. That the turn meter's fill drains where it can be seen (MG8, by eye).
2. Side pots' **Main pot** and **First side pot** rows (MG16).
