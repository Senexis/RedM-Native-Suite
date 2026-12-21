# Introduction

`native-abilities` shows the game's own ability card UI, the Red Dead Online "Abilities" page,
on your server: a loadout of one Dead Eye card and three passive cards, a card browser for each
category, and an upgrade page with three tiers.

![The Ability Loadout page with a Dead Eye card and three passive cards in their slots](/screenshots/abilities/loadout.webp)

It only shows the UI. Every card, tier and slot is a handle with a setter for each thing the
page shows (`card:SetOwned(true)`, `card:SetLocked(false)`, `card:SetProgressMax(2500)`), and what
the player does (buy, upgrade, equip, unequip) arrives as an event with the card and slot. Nothing
changes until you set it: your server decides who owns what, what it costs, which ranks unlock it,
how progress is earned and where it is saved. The `example-abilities` resource shows one way.

## Concepts

| Word | Meaning |
| --- | --- |
| **Card** | One ability, such as Paint It Black, in a category. A handle: `NativeAbilities.GetCard("paint_it_black")`. |
| **Category** | `deadeye`, `combat`, `recovery` or `defense`. Dead Eye cards fit slot 1, the others slots 2 to 4. |
| **Tier** | A card's level, I to III, each with a price, a description, whether it can be bought (`ready`) and a note. A handle: `card:GetTier(2)`. |
| **Slot** | One of the loadout's four places, with the card in it. A handle: `NativeAbilities.GetSlot(1)`. |
| **Progress** | The bar on a card: a value between a minimum and a maximum, for whatever your server counts. |
| **Event** | What the player did, with the handles it is about. A handler sets what changed, or refuses with a text. |

The cards' effects are yours to apply too: `native-abilities` doesn't run them.

## Where to go next

- [Installation](./installation) to get the resource running.
- [Quick Start](./quick-start) to set the cards and answer the player.
- [Cards & Slots](/abilities/cards/cards) for every property.
