# The Hub & Rewards Tile

`NativeHub.Open()` opens the game's hub page, the `hub` app. Of its tiles, two are filled from
your resource: the rewards tile and the coupons tile.

![The hub page: the coupons tile in focus with its first four coupon icons, the rewards tile with its picture, Club Rewards and Rank 12](/screenshots/hub/hub.webp)

## The rewards tile

`NativeHub.GetTile()` gives the tile's handle. Each key has a setter (`tile:SetText("Rank 12")`)
and a getter (`tile:GetText()`); `tile:Update(keys)` sets several.

| Key | Type | Default | What it shows |
| --- | --- | --- | --- |
| `image` | `{ dictionary, texture }` | `{ "pm_hub", "MULTIPLAYER_HUB_CLUB_REWARDS" }` | The tile's picture. |
| `text` | text | `""` | The rank line under the title, such as `"Rank 12"`. |
| `color` | `"COLOR_..."` | `"COLOR_WHITE"` | The rank line's color, such as `"COLOR_VIP"`. |
| `vip` | boolean | `false` | The title in the VIP color. |
| `enabled` | boolean | `true` | Whether the tile's select prompt works. |

A text is a string, a [game text](/lib/building/texts) or a translated text. The tile is reset to these
defaults when the resource that set it last stops.

![The rewards tile: its picture, the title Club Rewards and the rank line Rank 12](/screenshots/hub/rewards-tile.webp)

Selecting the tile opens the game's `rewards` app, the season pass page. [Native Rewards](/rewards/)
takes that page over when it runs; without it the game's own page opens.

## The coupons tile

The coupons tile shows the icons of the first six coupons, each dimmed when
the coupon's `enabled` is `false`, with its star and timer badges (`star`, `time`). With no coupons
it shows the game's empty coupon picture. Selecting the tile opens the coupons page; see
[Coupons](./coupons).

![The coupons tile: four coupon icons, the locked one dimmed, with star and timer badges, over Offers & Rewards](/screenshots/hub/coupons-tile.webp)

## The fields

| Key | Field the game's UI reads |
| --- | --- |
| `image` | `hub_root.hubRewardsTileTextureDictionary`, `hub_root.hubRewardsTileTexture` |
| `text` | `hub_root.hubRewardsTileRankText` |
| `color` | `hub_root.hubRewardsTileRankTextColor` |
| `vip` | `hub_root.hubRewardsTileHasVipPass` |
| `enabled` | `hub_root.hubRewardsTilePromptEnabled` |
| coupon `icon`, `enabled`, `star`, `time` | `hub_root.offer_tile_list` entries (`coupon_small_entry`): `textureTxd`, `textureName`, `enabled`, `star_icon_visible`, `time_icon_visible` |
