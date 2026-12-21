# Introduction

`native-location` shows the location bar: the place name that slides in at the top
center of the screen, with a line under it, such as **Valentine** over **8:05AM | 71°F**. The
bar is a handle with a setter for each property the HUD shows.

![The location bar: Valentine over The Heartlands, NH, a divider and the line 12:00PM | 9°C](/screenshots/location/banner.webp)

`native-location` decides nothing. It doesn't know where the player is, what time it is or when
to show the bar: your resource picks the place, the line and the moment. `example-location` runs
rules of its own that way, written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Bar** | The place name and the line under it. Its keys are `location`, `text` and `durationMs`. See [The Location Bar](/location/bar/bar). |
| **Location** | The place name's picture: a texture in the `feed_location` dictionary, such as `TOWN_VALENTINE`. The bar draws names as pictures, not text. |
| **Text** | The line under the name, which takes colors such as `~COLOR_RED~`. |
| **Rules** | Which place the bar names, the line under it and when it shows, as the example decides them. See [The Example's Rules](/location/bar/rules). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to show the bar.
- [The Example's Rules](/location/bar/rules) for the example's rules.
