# Cards

A card belongs to a blip: the panel that opens beside the map when the player hovers it. The
resource that sets the card owns it, and it goes when that resource stops or the blip is
removed. A blip has one card; setting it again replaces it, also from another resource. Setting a card
also gives its blip the map card info the map needs to focus it. Removing the card takes that
info off again.

```lua
local card = NativeMap.SetCard(blip, card) -- the card's handle, or false when it can't be used
NativeMap.UpdateCard(blip, patch)      -- changes keys; NativeMap.unset clears one
NativeMap.RemoveCard(blip)
NativeMap.GetCard(blip)                -- a copy of your card
NativeMap.GetCardHandle(blip)          -- the card's handle again, or nil
NativeMap.ClearCards()                 -- every card of your resource
```

The handle takes every setter form the suite's handles take:

```lua
card:SetTitle("Camp")                  -- or card:Set("title", "Camp")
card:Set({ title = "Camp", subtitle = "Home" }) -- or card:Update({ ... })
card:Set("subtitle", nil)              -- clears a key, as NativeMap.unset does
print(card:GetTitle(), card:Get("subtitle"))
card:Remove()
```

## Keys

| Key | Type | Meaning |
| --- | --- | --- |
| `type` | string | The [card type](#card-types); `"mission"` by default. |
| `title` | text | The card's title. |
| `subtitle` | text | The line under the title; on a `"player"` card, a larger line in the title font. |
| `description` | text | The body. |
| `image` | image | `{ dict, texture }`. The dictionary loads when the blip is hovered, and the card shows once it did. |
| `town` | string | One of the game's towns: its own [town card](./towns). Keys you give next to it win. |
| `prompt` | table | `"playlist"` only: `{ label = text, enabled = true, close = true }`. Without a `label` the game's matchmaking text shows; without a `prompt` the card's prompt is disabled. |
| `stickers` | table | `"playlist"` only: up to two of the game's stamps, such as `{ "STAMP_X2_XP", "STAMP_NEW" }`. |

Texts are strings, numbers or `NativeMap.GetGameText(key)` for a text the game has.

## Card types

::: details Mission
![A mission card: title, subtitle, picture and body](/screenshots/map/card-mission.webp)
:::

::: details Job
![A job card for a hunting job, in the mission layout](/screenshots/map/card-job.webp)
:::

::: details Player
![A player card with the subtitle in the title font and the picture between dividers](/screenshots/map/card-player.webp)
:::

::: details Playlist
![A playlist card for a race series, with two stickers over the picture](/screenshots/map/card-race.webp)
:::

| `type` | The game's template | Looks |
| --- | --- | --- |
| `"mission"` | `map_card_mission` | Title, subtitle, picture and body. |
| `"town"` | `map_card_town` | The same layout. |
| `"job"` | `map_card_mp_mission` | The same layout. |
| `"player"` | `map_card_player` | Title, a larger subtitle in the title font, and the body around a picture between dividers. |
| `"playlist"` | `map_card_mp_playlist` | The mission layout with two stickers over the picture and a prompt. |

## When it shows

Hovering a blip with a card loads its picture, writes the card and opens the
panel. Moving straight to another blip shows that blip's card in the open panel; moving off every
blip closes it. Selecting the blip sends `select`; in game the map selects a blip as soon as the
cursor rests on it, so `select` comes with every hover. A card that changes while it shows is written
again at once, so a `select` handler can update its own card. A picture that doesn't load
within `Config.imageWaitMs` is left out.

## The prompt

A `"playlist"` card's prompt shows while its panel is open. Using it fires the
[`prompt`](/map/reference/events) event, and closes the pause menu unless `close = false`. `enabled = false` shows it grayed out:

```lua
NativeMap.AddEventHandler("prompt", function(event)
    NativeMap.UpdateCard(event.blip, { prompt = { label = "Joined", enabled = false } })
end)
```

## Stickers

`STAMP_CASH`, `STAMP_X2_CASH`, `STAMP_X3_CASH`, `STAMP_XP`, `STAMP_X2_XP`, `STAMP_X3_XP`,
`STAMP_25`, `STAMP_50`, `STAMP_GOLD`, `STAMP_LOCK`, `STAMP_LOCKED_RANK`,
`STAMP_LOCKED_RANK_GOLD`, `STAMP_NEW`, `STAMP_UNLOCKED_RANK` and `STAMP_WISHLIST`.

![A playlist card's picture with the STAMP_X2_XP and STAMP_NEW stickers](/screenshots/map/card-stickers.webp)
