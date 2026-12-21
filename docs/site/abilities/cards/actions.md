# Player Actions

What the player does on the page arrives as an event with the handles it is about. The page
changes nothing by itself: set what changed, or call `event:Refuse(text)` to show why nothing did.
The text shows in the page's footer as a warning until the focus moves.

```lua
NativeAbilities.AddEventHandler("upgrade", function(event)
    local ok, reason = MyServer.Upgrade(event.card.id, event.tier.number)
    if ok then
        event.card:SetTier(event.tier.number)
        event.card:SetProgress(0)
    else
        event:Refuse(reason)
    end
end)
```

Each handler runs in a thread of its own, so it may wait for your server.

| Event | When | Fields |
| --- | --- | --- |
| `buy` | The player held Buy (or Claim) on a card | `card`, `tier` (tier I) |
| `upgrade` | The player held Buy Upgrade on the upgrade page | `card`, `tier` (the tier asked for) |
| `equip` | The player chose Equip on a card in the browser | `card`, `slot` (the slot being filled) |
| `unequip` | The player chose Remove on a slot | `slot`, `card` (the card in it) |

After `equip`, the page goes back to the loadout once the slot is set to the card. The prompts
follow the properties you set: Buy shows on a card that isn't owned or locked, Buy Upgrade is on
for a `ready` tier, and Equip shows on an owned card that fits the selected slot.

Other events tell you what the player looks at; they need no answer:

| Event | Fields |
| --- | --- |
| `open` | `remote` (the name, for another player's loadout) |
| `close` | `reason`: `"back"`, `"script"`, `"interrupt"`, `"disabled"` or `"stopped"` |
| `focus` | `page` (`"loadout"`, `"browse"` or `"upgrade"`), `card`, `slot`, `tier` (a number, on the upgrade page) |
| `category` | `category`: the browser's category id |
| `start` | `native-abilities` started again: set your cards and slots again |

`NativeAbilities.AddEventHandler` returns a function that stops listening.
