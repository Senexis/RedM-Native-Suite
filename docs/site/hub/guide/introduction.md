# Introduction

`native-hub` opens two of the game's own Red Dead Online pages and fills them from your
resource. No NUI: only the game's UI files.

- **The hub page** (the `hub` app): its rewards tile shows your picture, a rank line in any
  color, the VIP title, and whether its prompt works; its coupons tile shows the first six coupons'
  icons with their star and timer badges.
- **The coupons page** (the `coupons` app): the list of every coupon, the focused coupon's card
  (large picture, name, description, where to use it or why it is locked) and the footer line
  with its timer icon. Holding a coupon's Use prompt sends a `use` event.

## How it works

- The rewards tile is one handle, `NativeHub.GetTile()`, with a setter for each key. Each coupon is a
  handle from `NativeHub.AddCoupon`, with a setter for each key. See
  [The Hub & Rewards Tile](/hub/pages/hub) and [Coupons](/hub/pages/coupons).
- `native-hub` decides nothing: a coupon's prompt only sends the `use` event, and the coupon stays as
  it is until your handler sets its keys, such as `enabled = false` once it is used.
- The hub's coupons tile opens the coupons page itself, and the rewards tile opens the game's
  `rewards` app, which [Native Rewards](/rewards/) fills when it runs.
- Some of the hub belongs to the game: the feed tiles, the balance tile and the rewards tile's
  lock. See [What the Game Keeps](/hub/pages/limits).

## Where to go next

- [Installation](./installation) to set it up.
- [Quick Start](./quick-start) for a first tile and coupon.
