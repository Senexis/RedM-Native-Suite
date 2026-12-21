# Introduction

`native-fishing` shows the game's fish info card: a title, such as **2.3 lb Bluegill**, over a few
lines about the fish. The card is a
handle with a setter for each property it shows.

`native-fishing` decides nothing: it catches no fish and gives none. Your resource says what the
card shows and when. `example-fishing` shows a catch with a weight, a name and a description,
written for a server to copy.

## Concepts

| Word | Meaning |
| --- | --- |
| **Card** | The fish info card. It shows from `card:Show()` until `card:Hide()`. See [The Fish Card](/fishing/card/card). |
| **Title** | The large line at the top: the catch's weight and name. |
| **Text** | The paragraph under it: the fish's description. |
| **Example** | What the card says for a catch, and when it goes. See [The Example's Catch](/fishing/card/example). |

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to show the card.
- [The Fish Card](/fishing/card/card) for every key.
