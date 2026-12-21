# Introduction

`native-camera` shows the game's camera display: the lines the HUD shows while the player holds
a camera, the camera roll (photos taken over the roll's room, such as **12 / 30**) and under it
four photo mode lines (such as **Filter: Noir** and **Intensity: 60%**). The display is a handle
with a setter for each line.

`native-camera` decides nothing: it takes no photos and opens no camera. Your resource says what
the lines say and when they show. `example-camera` raises a camera with a roll and filter lines,
written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Display** | The camera's HUD lines. `visible` shows them. See [The Camera Display](/camera/display/display). |
| **Roll** | The top line: the game writes the photos on the roll over its room. |
| **Lines** | The four photo mode lines under it, `label1` to `label4`. |
| **Example** | What the lines say in `example-camera`. See [The Example's Camera](/camera/display/example). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to show the display.
- [The Camera Display](/camera/display/display) for every key.
