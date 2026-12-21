# native-hub

Status: **built**, test pending in game. The user docs are under `docs/site/hub/`.

`native-hub` opens the game's Red Dead Online hub page (`hub` app) and coupons page (`coupons` app)
and fills the parts a script can write: the hub's rewards tile and coupons tile, and the coupons
page's list, card and footer. A coupon's hold prompt sends a `use` event and changes nothing; what
using a coupon does stays in the resource that added it (UI only).

Sources: `Screens/hub/hub_details_ymt.xml`, `Screens/coupons/coupons_details`, the widget
`coupons_item`, the flows `hub_launcher_flow`, `hub_menu_flow`, `coupons_launcher_flow`,
`coupons_menu_flow`, and the decompiled scripts `hub.c` and `hub_offers.c`.

## The game's data

| Container | Field | Written by | native-hub |
| --- | --- | --- | --- |
| `hub_root` | `hubRewardsTileTexture`, `hubRewardsTileTextureDictionary` | `hub.c` (season tile) | tile `image` |
| `hub_root` | `hubRewardsTileRankText`, `hubRewardsTileRankTextColor` | `hub.c` | tile `text`, `color` |
| `hub_root` | `hubRewardsTileHasVipPass` | `hub.c` | tile `vip` |
| `hub_root` | `hubRewardsTilePromptEnabled` | `hub.c` | tile `enabled` |
| `hub_root` | `offer_tile_list` (`coupon_small_entry`: `textureName`, `textureTxd`, `enabled`, `star_icon_visible`, `time_icon_visible`) | `hub.c`, at most 6, else the `COUPON_OFFER_NO_VALUE` placeholder | the first 6 coupons, else the same placeholder |
| `hub_coupons_data` | `largeTextureName`, `largeTextureTxd`, `enabled`, `item_name_raw_text`, `item_description_label_hash`, `item_use_location_label_hash`, `item_locked_reason_label_hash`, `tooltipRawText`, `tooltip_time_icon_visible` | `hub_offers.c` on `ITEM_FOCUSED`; its empty card when there are none | the focused coupon's card, or the same empty card |
| `hub_coupons_data` | the paged list `WRPCouponItems` (`uiDynamicItemScriptPagedSource` on `ui_event_channel_offers`, template `coupon_entry`) | `hub_offers.c` (rows in its own `coupon_list`) | rows under `hub_coupons_data.native_rows` |

Engine-owned (documented in `docs/site/hub/pages/limits.md`): the `hubFeed` tiles, balance tile and
tooltip context (`StateHubRegistration`), and the rewards tile's lock and darkening
(`progress.Rewards.isUnlocked`, set by `StateProgressSelection` in `hub_launcher_flow`).

## Design

- The hub's flow starts `hub` and the coupons flow `hub_offers` (`StateScriptHost`), which write the
  same fields. native-hub writes the open page's fields again through `Bind.ForceSet` every
  1000 ms and the card once more on the frame after a focus. In-game check pending.
- `to_coupons` in `hub_menu_flow` launches the coupons app itself; its session adopts the launch,
  and a list the UI made before (`COLLECTION_INITIALIZED`) is kept and taken over.
- The card's two label fields (`item_use_location_label_hash`, `item_locked_reason_label_hash`) are ints, as
  `hub_offers.c` adds them: the page's visibility conversions compare an int, and a hash field leaves the
  lock icon always shown and the location hidden. A field that exists as another type keeps it.
- A reset list is not sized first: `SetVirtualCollectionSize` before `ResetVirtualCollection` leaves the list
  empty; the size is set when the UI answers the reset.
- A coupon's row prompt sends `ITEM_SELECTED` with `HO_UI_EVENT_ITEM_COUPON`, as the game's rows do.

## Open questions

- Whether the game's `hub` and `hub_offers` scripts run under RedM and how often they write; whether
  the 1000 ms rewrite is visible.
- Whether the coupons list asks for rows with the script's own rows container under
  `hub_coupons_data`, or needs them at another path.
