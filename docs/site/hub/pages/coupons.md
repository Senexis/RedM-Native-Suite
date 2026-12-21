# Coupons

`NativeHub.Open({ page = "coupons" })` opens the game's coupons page, the `coupons` app; the hub's
coupons tile opens it too. Its list shows every coupon; the focused one's card shows its large
picture, name, description, and where to use it or why it is locked, and the footer shows its
tooltip line.

![The coupons page: the Stable Coupon's card with its large picture, name, description and where to use it, the list of four coupons and the footer Expires in 2 days](/screenshots/hub/coupons.webp)

![The Stable Coupon's card](/screenshots/hub/coupon-card.webp)

## Adding coupons

```lua
local coupon = NativeHub.AddCoupon({ name = "Stable Coupon", prompt = "Use" })
local first = NativeHub.AddCoupon({ name = "Tailor Coupon" }, 1) -- at the top
```

`AddCoupon(definition, position)` takes any key below, and puts the coupon at `position` (from 1,
kept within the list) or at the end. It returns the coupon's handle, or `nil` with a warning when a
key is refused.

A coupon goes away when the resource that added it stops. `NativeHub.GetCoupons()` gives every
coupon's handle in the order the pages show them, `NativeHub.ClearCoupons()` removes the ones your
resource added and returns how many, `coupon:Remove()` removes one (`false` when it is gone
already) and `coupon:Exists()` says whether it is still on the pages.

## The keys

Each key has a setter (`coupon:SetLocked("Reach Rank 20.")`) and a getter; `coupon:Update(keys)`
sets several. A `nil` value, or `NativeHub.unset` in `Update`, sets the key to `false`; a key that
takes no `false` (such as `name`) refuses it.

| Key | Type | Default | What it shows |
| --- | --- | --- | --- |
| `name` | text | `""` | The card's title. |
| `description` | text or `false` | `false` | The card's description. |
| `location` | text or `false` | `false` | Where to use it, under the description. The game hides it while `locked` is set. |
| `locked` | text or `false` | `false` | Why it is locked, on the card's lock line. |
| `icon` | `{ dictionary, texture }` | the game's empty coupon | The picture in the list and on the hub's coupons tile. |
| `image` | `{ dictionary, texture }` or `false` | `false` | The card's large picture; `false` shows `icon`. |
| `enabled` | boolean | `true` | `false` dims the coupon in the list, on the hub tile and on the card. |
| `star` | boolean | `false` | The star badge. |
| `time` | boolean | `false` | The timer badge. |
| `tooltip` | text | `""` | The footer line while the coupon has the focus. |
| `tooltipTime` | boolean | `false` | The timer icon before the footer line. |
| `prompt` | text or `false` | `false` | The hold prompt's text; `false` hides the prompt. |
| `promptEnabled` | boolean | `true` | Whether holding the prompt does anything. |

A text is a string, a [game text](/lib/building/texts) or a translated text. `description`,
`location` and `locked` are written as labels, so a game text shows in the player's language.

A locked coupon shows its lock line instead of where to use it, and the footer shows its tooltip.

![The locked Fence Coupon's card: the padlock picture, the description and the lock line Reach Rank 20 to use this coupon](/screenshots/hub/coupon-locked.webp)

## Using a coupon

Holding a coupon's prompt sends a [`use` event](/hub/reference/events) with the coupon, when its
`prompt` shows and `promptEnabled` is `true`. Nothing changes on the page until a handler sets the
coupon's keys:

```lua
NativeHub.AddEventHandler("use", function(event)
    event.coupon:Update({ enabled = false, prompt = false, tooltip = "You used this coupon." })
end)
```

## No coupons

With no coupons, the card shows the game's empty coupon: its picture, the game's
`COUPON_OFFER_NO_VALUE` name and `COUPON_OFFER_NO_VALUE_DESC` description, dimmed, with no footer.

## The fields

| Key | Field the game's UI reads |
| --- | --- |
| `image` (else `icon`) | `hub_coupons_data.largeTextureTxd`, `hub_coupons_data.largeTextureName` |
| `name` | `hub_coupons_data.item_name_raw_text` |
| `description` | `hub_coupons_data.item_description_label_hash` |
| `location` | `hub_coupons_data.item_use_location_label_hash` |
| `locked` | `hub_coupons_data.item_locked_reason_label_hash` |
| `enabled` | `hub_coupons_data.enabled`, and each row's `enabled` |
| `tooltip` | `hub_coupons_data.tooltipRawText` |
| `tooltipTime` | `hub_coupons_data.tooltip_time_icon_visible` |
| `icon`, `star`, `time` | each row's `textureTxd`, `textureName`, `star_icon_visible`, `time_icon_visible` |
| `prompt`, `promptEnabled` | each row's `dynamic_list_item_raw_text_entry`, `dynamic_list_item_prompt_visible`, `dynamic_list_item_prompt_enabled` |

The list is the page's paged list (`coupon_entry` rows on `ui_event_channel_offers`): the page asks
for windows of rows and `native-hub` writes each row under `hub_coupons_data.native_rows`.
