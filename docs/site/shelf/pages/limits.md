# What the Game Keeps

A script answers the shelves' questions, but some parts are the game's alone.

| Part | Why |
| --- | --- |
| The examine card's name, description, effect icons and quantity | The game fills them for the good the player picked up. |
| Whether the player can afford a good | The game checks the price against the player's money and dims Buy when it is short, whatever `buyEnabled` says. |
| Which props are on the shelves | The goods are the store interior's entity sets. `native-shelf` doesn't turn them on, so a script does (the example does for Valentine). |
| The prop leaving the shelf | Taking or stealing a good takes the prop off the shelf before the event arrives. |
| Where the ammo line sits | The card draws it over the effect icons. |
| Steal's bounty and the player's money | Nothing changes either: `native-shelf` charges, gives and adds bounty for nothing. |

## Each good's answer

The game asks for a good's prompts when the player looks at it, and keeps the answer. After a
change `native-shelf` makes every good ask again, so a change shows within a frame.
