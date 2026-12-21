# native-map

Status: **built** and tested in game ([in-game-results.md](../notes/in-game-results.md)). Open
points are under [Open questions](#open-questions).

`native-map` lets any resource use the game's own pause map the way Red Dead Online does: an
info card for a blip (the panel that opens beside the map, with a picture, a title, a subtitle and
a description, and on a job card a prompt and two stickers), a tag under the cursor for a town or
a region, the footer that names where the cursor is, and opening the map on a point. It is new to
the suite (there was no old resource) and built on [native-lib](lib.md), in v2's style.

Nothing here is NUI: the cards are the game's `map_card_*` templates, filled through the
databinding the game's own `map_app_event_handler` script uses.

## Contents

1. [At a glance](#at-a-glance)
2. [The game UI](#the-game-ui)
3. [Cards](#cards)
4. [Zones](#zones)
5. [Opening the map](#opening-the-map)
6. [Events](#events)
7. [Config](#config)
8. [Core design](#core-design)
9. [Resource layout](#resource-layout)
10. [Testing](#testing)
11. [Not in this resource](#not-in-this-resource)
12. [Open questions](#open-questions)

## At a glance

```lua
-- fxmanifest.lua
dependency "native-map"
client_script "@native-map/client/api.lua"
```

```lua
local blip = BlipAddForCoords(`BLIP_STYLE_CREATOR_DEFAULT`, coords.x, coords.y, coords.z)

NativeMap.SetCard(blip, {
    title = "Lost Mine",
    subtitle = "Heartlands",
    description = "An old silver mine. Nobody who went in last winter came back out.",
    image = { "pausemenu_textures", "map_card_lost_mine" },
})

-- the game's own town card
NativeMap.SetCard(valentineBlip, { town = "VALENTINE" })

-- a job card with a prompt: the player starts it from the map
NativeMap.SetCard(jobBlip, {
    type = "playlist",
    title = "Horse Race",
    description = "Five laps around Valentine.",
    prompt = { label = "Start Race" },
    stickers = { "STAMP_X2_XP" },
})

NativeMap.AddEventHandler("prompt", function(event)
    TriggerServerEvent("races:join", event.blip)
end)

-- a tag under the cursor over a town, and the map opened on a point
NativeMap.SetZone("VALENTINE", { tag = "~COLOR_RED~Weapons Forbidden" })
NativeMap.Open({ coords = coords, radius = 100.0 })
```

## The game UI

Everything below was read from the UI files (`map_launcher_flow`, `map_main_flow`, the
`pause/map_*` screens and the `pause/map_card_*` widgets) and the game's own handler script
(`map_app_event_handler`, single and multiplayer).

### App and channel

| | |
| --- | --- |
| App | `map` (entries `FromPauseMenu`, `FromHub`); the pause menu launches it, and so do the game's scripts, after `_SET_PAUSEMAP_COORDS_WITH_RADIUS` centers it |
| Flow | `map_main_flow` starts the event handler script on channel `MAP_MENU` |
| Transitions | `SHOW_INFO` (the card panel, `map_menu_info`) and `HIDE_INFO`, on the `map` app |

### Events on `MAP_MENU`

Each event's hash says what it is about and its int carries the thing itself:

| Hash | Event | Int | The game's script |
| --- | --- | --- | --- |
| `BLIP` | `ITEM_FOCUSED` | the blip | reads the blip's card data and requests its picture's dictionary; writes the card once it loaded and opens the panel (`SHOW_INFO`) |
| `BLIP` | `ITEM_SELECTED` | the blip | shows the written card (`SHOW_INFO`) |
| `BLIP` | `ITEM_UNFOCUSED` | the blip | unless another blip took focus that frame: clears the card and hides the panel (`HIDE_INFO`, asked again next frame when refused) |
| `ZONE` | `ITEM_FOCUSED` / `ITEM_UNFOCUSED` | the zone's hash | writes the cursor tag and the footer |
| `TOWN` | `ITEM_FOCUSED` | the town's hash (`VALENTINE`) | kept for the footer |
| `DISTRICT` | `ITEM_FOCUSED` | the district's hash (`HEARTLANDS`) | kept for the footer |
| `TEXT_WRITTEN`, `TEXT_PRINTED` | `ITEM_FOCUSED` | a text key's hash | the map's printed names, kept for the footer |
| `CARD` | `ITEM_SELECTED` | | the job card's prompt (`fwuiInputMessageMapToggleInfo`); online it starts matchmaking and closes the pause menu |

### Datastore

The root UI item list `MapFocus` (`_DATABINDING_ADD_UI_ITEM_LIST_FROM_PATH("", "MapFocus")`)
holds three fields of its own and the card:

| Field | Kind | What |
| --- | --- | --- |
| `Region` | string | the footer under the map's side panel (`map_menu_main`, `TIP_TEXT`) |
| `ItemHovered` | bool | shows the script's cursor tag (`CursorTagScript`), drawn only while the cursor is over no blip |
| `HoveredName` | string | the tag's rich text |

The card is one container, `BLIP`, inserted into `MapFocus` under the card's template alias:

| Field | Kind | Bound by |
| --- | --- | --- |
| `name` | label | the card's title (`TXT_CardTitle`) |
| `description_title` | label | the subtitle (`HEADER_TEXT`); the player card has none |
| `description` | label | the body (`TXT_Description`) |
| `imageTXD`, `imageTX` | hash | the picture (`IMG_Snapshot`); the game requests `imageTXD` as a streamed dictionary and writes the card only once it loaded |
| `startable` | bool | the job card's prompt shows and is enabled |
| `startPrompt` | label | the job card's prompt text (the game's `START_MATCHMAKING`) |

The game also writes `hint_name` and `hint_value`; no card binds them, so they are left out.

The job card's stickers are two root containers the landing page shares: `StickerA` and
`StickerB`, each `Visible` (bool) and `Texture` (hash), from the game's stamps: `STAMP_CASH`,
`STAMP_X2_CASH`, `STAMP_X3_CASH`, `STAMP_XP`, `STAMP_X2_XP`, `STAMP_X3_XP`, `STAMP_25`,
`STAMP_50`, `STAMP_GOLD`, `STAMP_LOCK`, `STAMP_LOCKED_RANK`, `STAMP_LOCKED_RANK_GOLD`,
`STAMP_NEW`, `STAMP_UNLOCKED_RANK` and `STAMP_WISHLIST`.

### Card templates

| `type` | Template | Looks |
| --- | --- | --- |
| `"mission"` (default) | `map_card_mission` | title, subtitle, picture, body; the game's mission and shop cards |
| `"town"` | `map_card_town` | the same layout; the game's town cards |
| `"job"` | `map_card_mp_mission` | the same layout; Red Dead Online's mission cards. Its subtitle and body bind `RawText` (the string), not a label key |
| `"player"` | `map_card_player` | title, subtitle (`HEADER_TEXT`: `$title` font, size 56, rich text, bound as `RawText`, so the string), and the body (a label key) around a picture between dividers |
| `"playlist"` | `map_card_mp_playlist` | the mission layout with the stickers over the picture and the prompt |

## Cards

A card belongs to a blip. The resource that sets it owns it; it goes when that resource stops, or
when the blip is gone. One blip has one card: setting it again replaces it, also from
another resource (a debug warning says so).

```lua
local card = NativeMap.SetCard(blip, card) -- the card's handle, or false when it can't be used
NativeMap.UpdateCard(blip, patch)      -- merges keys; NativeMap.unset clears one
NativeMap.RemoveCard(blip)
NativeMap.GetCard(blip)                -- a copy of this resource's card
NativeMap.GetCardHandle(blip)          -- the handle again, or nil
NativeMap.ClearCards()                 -- every card of this resource

card:Set("title", "Camp")              -- also card:Set(table), card:SetTitle(...), card:Update(table)
card:Get("title")                      -- also card:GetTitle(); nil or NativeMap.unset clears a key
card:Remove()
```

| Key | Type | Meaning |
| --- | --- | --- |
| `type` | string | the [template](#card-templates); `"mission"` by default |
| `title` | text | the card's title |
| `subtitle` | text | the line under the title (not on `"player"` cards) |
| `description` | text | the body |
| `image` | image | `{ dict, texture }`; the dictionary loads when the blip is hovered, and the card shows once it did (at most `Config.imageWaitMs`, then without the picture) |
| `town` | string | a town's name (`"VALENTINE"`, `"STDENIS"`, ...): the game's own town card, with its title, district, description and picture. Keys given next to it win |
| `prompt` | table | `"playlist"` only: `{ label = text, enabled = true, close = true }`. Using it fires the [`prompt`](#events) event; `close` closes the pause menu, as the game does when a job starts |
| `stickers` | table | `"playlist"` only: up to two stamp names, `{ "STAMP_X2_XP", "STAMP_NEW" }` |

Texts are strings, numbers or `NativeMap.GetGameText(key)` for the game's own text. Every text is
written as a label, as the game writes them, so a custom text gets a text entry of its own.

The town cards are the game's, for the eleven towns its script knows:

| `town` | Title | Subtitle | Description | Picture |
| --- | --- | --- | --- | --- |
| `ANNESBURG` | `ANN` | `ROA` | `MAP_CARD_ANN_DESC` | `ZONE_ANNESBURG` |
| `ARMADILLO` | `AMD` | `CHO` | `MAP_CARD_AMD_DESC` | `ZONE_ARMADILLO` |
| `BLACKWATER` | `BLA` | `GRT` | `MAP_CARD_BLA_DESC` | `ZONE_BLACKWATER` |
| `EMERALD` | `EMR` | `HRT` | `MAP_CARD_EMR_DESC` | `ZONE_EMERALD_RANCH` |
| `LAGRAS` | `LAG` | `BAY` | `MAP_CARD_LAG_DESC` | `ZONE_LAGRAS` |
| `RHODES` | `RHO` | `SCM` | `MAP_CARD_RHO_DESC` | `ZONE_RHODES` |
| `STDENIS` | `NBX` | `BAY` | `MAP_CARD_NBX_DESC` | `ZONE_SAINT_DENIS` |
| `STRAWBERRY` | `STR` | `BGV` | `MAP_CARD_STR_DESC` | `ZONE_STRAWBERRY` |
| `TUMBLEWEED` | `TBL` | `GAP` | `MAP_CARD_TBL_DESC` | `ZONE_TUMBLEWEED` |
| `VALENTINE` | `VAL` | `HRT` | `MAP_CARD_VAL_DESC` | `ZONE_VALENTINE` |
| `VANHORN` | `VHT` | `ROA` | `MAP_CARD_VHT_DESC` | `ZONE_VAN_HORN_TRADING_POST` |

The picture's dictionary and texture have the same name, as the game writes them.

**Showing.** As in the game (in-game 2026-10-28): hovering a blip with a card loads its picture,
writes the card and opens the panel. The map can focus the next blip before it unfocuses the old
one, so an unfocus naming another blip is ignored and the card is only cleared at the end of a
frame in which no blip took focus: moving from blip to blip keeps the panel open with the new
card. A card that changes while it shows is written again at once.

## Zones

```lua
NativeMap.SetZone("VALENTINE", { tag = "~COLOR_RED~Weapons Forbidden" })
NativeMap.SetZone("HEARTLANDS", { footer = "The Heartlands, Home of the Free" })
NativeMap.RemoveZone("VALENTINE")
-- SetZone returns the entry's handle (zone:Set, zone:Set<Key>, zone:Update, zone:Get,
-- zone:Remove); NativeMap.UpdateZone(zone, patch) merges keys, NativeMap.GetZoneHandle(zone)
NativeMap.ClearZones()
```

A zone is a town, a district or a state, named as the game's zones are (`"VALENTINE"`,
`"HEARTLANDS"`, `"NEWHANOVER"`) or by hash. While the cursor is over it:

| Key | Type | Shows |
| --- | --- | --- |
| `tag` | text | the tag under the cursor (`HoveredName`), while the cursor is over no blip; rich text, so `~COLOR_RED~` works; the game draws it only on a controller |
| `footer` | text | the footer, in place of the game's |

The town's entry wins over its district's, which wins over its state's. The newest entry for a
zone wins when two resources set one.

**The footer.** native-map writes the footer the game's script writes:
`"Town, District"` (`MAP_CARD_TOWN_FOOTER`, `~1~, ~2~`) over one of the eleven towns above,
otherwise `"District, State"`, such as "Heartlands, New Hanover", with the game's texts for the
16 districts and 6 states. The map's printed names (`TEXT_WRITTEN`) aren't used: the game shows
them only once discovered, which it tracks itself.

## Opening the map

```lua
NativeMap.Open()                                         -- as the pause menu opens it
NativeMap.Open({ coords = vector3(-281.0, 790.0, 118.0) }) -- centered on a point
NativeMap.Open({ coords = coords, radius = 50.0 })
NativeMap.Close()
NativeMap.IsOpen()
```

`Open` centers the map with `_SET_PAUSEMAP_COORDS_WITH_RADIUS` (`radius` is 100 m by default, as
the game's scripts use) and launches the `map` app, as the game's "show on map" toasts do. It
returns `false` and a reason: `"open"`, `"disabled"` (the suite's UIs are off), `"coords"` (the
coords aren't a vector3 or `{ x, y, z }`), `"busy"` (the game didn't launch it) or an interrupt's
reason. Cards and zones work however the map was opened. `Close` closes the map and the pause
menu it was opened from.

## Events

```lua
local off = NativeMap.AddEventHandler("select", function(event)
    print("the card of blip " .. event.blip .. " opened")
end, { allResources = false })
```

| Event | Fields | When |
| --- | --- | --- |
| `open` | | the map opened (by the player or `Open`) |
| `close` | `reason` | it closed: `"back"` (the player), `"script"` (`Close`), `"prompt"`, `"interrupt"` or `"disabled"` |
| `hover` | `blip`, `hovered` | the cursor moved onto (`true`) or off (`false`) a blip with a card |
| `select` | `blip` | the player selected the blip (not when hovering opens the panel, nor when the card changes while it shows) |
| `prompt` | `blip` | the player used a job card's prompt |

`hover`, `select` and `prompt` go to the card's owner; `allResources = true` hears every
resource's cards (`event.resource` names the owner then). Handlers run in their own thread.

## Config

| Setting | Default | Meaning |
| --- | --- | --- |
| `footer` | `true` | write the game's footer (`"Town, District"`); `false` leaves it to zones only |
| `closeOnPrompt` | `true` | a prompt closes the pause menu unless its own `close` says otherwise |
| `imageWaitMs` | `2000` | how long a card waits for its picture before it shows without it |
| `cardInfoType` | `200` | the map card type a blip with a card gets (`_SET_BLIP_MAP_CARD_INFO`), without which the map doesn't focus the blip |
| `openRadiusM` | `100.0` | the radius `Open` centers the map with when it gives none |
| `slowWarningMs`, `watchIntervalMs`, `launchWaitMs`, `units`, `interrupts` | | the library's settings, listed as in every suite resource |

The interrupts only apply to `Open`; the map is the game's own and opens wherever the pause menu
does, so every check is off by default.

## Core design

- **One session per open map.** A watch (`NativeLib.Watches`) notices the `map` app running, as it
  checks while any card or zone is set or the footer is on. The session makes `MapFocus`, then
  one loop drains `MAP_MENU` each frame, waits for a hovered card's picture, asks `HIDE_INFO` again
  when the game refused it, and ends when the app stops: the card and tag are cleared and the list
  emptied (never removed, as Bind keeps UI lists).
- **Cards are data.** The core keeps each card by blip with its owner. Writing a card clears the
  list, removes the old `BLIP` container, adds a new one and inserts it under the card's template,
  as the game's script does.
- **api.lua** keeps this resource's cards and zones and gives them to the core again when the core
  restarts, like the satchel's. Event handlers stay in the calling resource; the core calls its
  dispatcher (`NativeLib.Consumers`).
- **Library change**: `NativeLib.Bind` adds a top-level path marked as a list with
  `_DATABINDING_ADD_UI_ITEM_LIST_FROM_PATH`, for `MapFocus`.

## Resource layout

```
native-map/
  fxmanifest.lua
  config.lua            settings, with the library's
  client/
    card_types.lua      the card types and their templates
    zones.lua           the game's towns, districts and states: town cards and footer texts
    store.lua           cards and zones by owner
    render.lua          MapFocus, the card, the tag, the footer, the stickers
    map.lua             the session: watch, events, Open and Close
    bridge.lua          exports for api.lua, resource stops
    commands.lua        /native_map state
    api.lua             NativeMap, loaded by consumers
[examples]/example-map/
  /map_example         blips around the player with a card of every type, a town card, a job card
                       with a prompt and stickers, zone tags, and the map opened on them
```

## Testing

- `tests/native-map/`, `tests/example-map/`: cards (every type, town cards, validation, replace and remove, owner
  stop), the event flow (hover, select, unfocus, the prompt, a card that changes while it shows),
  pictures that load late or never, zones and the footer, `Open` and the core restarting.
- In-game: tested, see [in-game-results.md](../notes/in-game-results.md).

## Not in this resource

- The legend, the blip filters, waypoints and points of interest: the map runs them itself.
- Making blips: a resource makes its own with the game's natives.
- The player card's picture: Red Dead Online shows a downloaded pedshot there. A `"player"` card
  takes any picture.

## In-game answers

Round 1 (2026-10-25): the map sends its zone events, and a blip needs map card info
(`_SET_BLIP_MAP_CARD_INFO`, 0x02FF4CF43B7209D1: a card type and a number) before the map focuses
it, so `SetCard` gives its blip `Config.cardInfoType` (200) and removing the card takes it off.

Round 2 (2026-10-28):

- The game's own cards (a shop in Valentine) still open, and they open on hover: no select is
  needed (MAP3). Ours do the same, so `showOnHover` is gone.
- Moving from one blip straight to another closed the panel and it didn't come back until the
  cursor left every blip. Fixed as under Showing above.
- The footer only shows while native-map runs (MAP25): the game's script doesn't write it in
  RedM, so native-map keeps writing it.
- The example's tag over Valentine didn't show (MAP20). The tag (`CursorTagScript`) only renders
  while the map's own cursor has no item hovered (`PauseMap.Cursor.ItemHovered` inverted), and a
  town may count as one. The example now also tags Big Valley, outside any town, to tell.

Round 3 (2026-10-28):

- Cards open on hover, move from blip to blip in the open panel, close off every blip, and leave
  the game's own cards alone (MAP35-MAP37, MAP17). The player and race cards, the stickers and the
  Join Race prompt (LSHIFT, or Y on a controller) work; a joined race's prompt is hidden (MAP12 to
  MAP15). The Strangers picture looks right (MAP9).
- The map sends `ITEM_SELECTED` as soon as the cursor rests on a blip, after opening the panel
  itself, so asking for `SHOW_INFO` is refused. native-map took that as a failure: it traced "The
  map didn't open the card's panel" and sent no `select`, so the mine's count stayed at 1 (MAP6,
  MAP7). A refused open now counts as shown, and `select` comes with every hover.
- The job card (`map_card_mp_mission`) showed no subtitle or body (MAP11): its template binds them
  as `RawText`, so native-map now writes the strings there instead of label keys.
- The cursor tags show, in town and out, but only on a controller (MAP38-MAP40): a game limit.

## Open questions

1. Whether a picture from a resource's own streamed dictionary shows in the card.
2. Answered from the scripts: `map_app_event_handler` (mp, func_50) writes the player card's
   `description_title` as hash 0, so the game leaves the subtitle empty. It writes `name` (the
   player's name), `description` (`0xE5FAADBB`), `imageTXD` (the headshot), `hint_name` ("Player
   Rank") and `hint_value` (the rank, `_NETWORK_GET_RANK` for the local player); no template binds
   the hint fields, so the card shows no rank.
