# Hub Example

A tour of every Native Hub feature, written only against the public API: the game's hub page with a rewards tile showing a rank, and the coupons page with four sample coupons (one with a star and a timer, one locked) that each have a card and a footer. Holding a coupon's Use prompt marks it used.

## Setup

```
ensure native-lib
ensure native-hub
ensure example-hub
```

## Commands

| Command | What it does |
| --- | --- |
| `/hub` | Opens the hub: the rewards tile says "Rank 12", the coupons tile shows the four coupons' icons. |
| `/hub coupons` | Opens the coupons page: the list, the focused coupon's card and its footer. Hold Use on a coupon to mark it used. |
| `/hub vip` | Turns the tile's VIP title and gold rank text on or off. |
| `/hub rank <n>` | Sets the tile's rank line, such as `/hub rank 30`. |
| `/hub lock` | Turns the rewards tile's prompt off or on again. |
| `/hub add` | Adds a bonus coupon at the end. The hub's coupons tile shows the first six. |
| `/hub remove <n>` | Removes the coupon at place `n`. |
| `/hub use <n>` | Marks the coupon at place `n` used, as holding its prompt does. |
| `/hub clear` | Removes every coupon: both pages show the game's empty coupon. |
| `/hub reset` | Gives the sample tile and coupons back. |
| `/hub off` | Closes the coupons page and the hub. |
