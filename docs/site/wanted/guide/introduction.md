# Introduction

`native-wanted` shows the game's wanted display: the law's messages at the top right of the
screen, such as **WITNESS** over **Investigating**, or **WANTED** over **BOUNTY $12.50**, and
the **HUNTED** warning when bounty hunters ride out. Each part is a handle with a setter for
each property the game's HUD shows.

`native-wanted` decides nothing, and it never makes the player wanted: it doesn't touch the law,
witnesses or bounties. Your resource picks what the messages say and when they show.
`example-wanted` plays a sequence of steps that way, written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Message** | One of the panel's three law messages: a title, four lines (one shows at a time), pulses, a flash and a cooldown drain. They take the same spot, so one shows at a time. See [The Law Messages](/wanted/display/messages). |
| **Title** | The large text, **WANTED** by default, in white, red or dark red. |
| **Line** | One of the four texts under the title. `line` picks which one shows; changing it scrolls to it. |
| **Cooldown** | The title's color draining away, short or long |
| **Warning** | The bounty hunter warning, **HUNTED** with a skull and **Bounty Hunters**. See [The Bounty Hunter Warning](/wanted/display/warning). |
| **Bounty line** | Red text on black ink under the cash at the top right. See [The Bounty Line](/wanted/display/bounty). |
| **Steps** | What the messages say and when, the example's. See [The Example's Steps](/wanted/display/steps). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to show a message.
- [The Example's Steps](/wanted/display/steps) for the example's steps.
