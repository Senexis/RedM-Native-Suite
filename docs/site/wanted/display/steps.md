# The Example's Steps

`example-wanted` plays the wanted display in steps for a crime.
It only sets the messages' keys: nothing makes the player wanted, and no law comes. Each step is
a function in `client/steps.lua`, and `/wanted` runs them.

| Step | Message | What it shows |
| --- | --- | --- |
| Witness | 1 | **WITNESS** in dark red over **Investigating**, then, 2 seconds later, the crime. The game's `Witness` sound. |
| Reported | 2 | **WANTED** in dark red over **Crime Reported**, its title pulsing for an unknown suspect. After 4 seconds **Investigating**, then **Unknown Suspect**. |
| Spotted | 3 | A flash, then **WANTED** in red over the law's name for the player (**Outlaw**). After 4 seconds the crime, and after 4 more it scrolls back up to the bounty (**BOUNTY $12.50**, **No Bounty** or **Dead or Alive**). The game's `Wanted_Spotted` sound, once, with the flash. |
| Searching | 3 | **Law Searching**, its title pulsing for a known suspect. |
| Cooldown | all | The title's color drains away from left to right, for 10 seconds (short, while the law doesn't know the player) or 35 (long, once it does), then the message hides. |
| Hunters | warning | The bounty hunter warning at the top center, for 4 seconds. |

`/wanted` plays them in order, as one crime: the witness, the report, the spotting, the search
and the short cooldown. A new command stops the show that runs.

## Making it yours

The texts are the example's own, in `locales/en.lua`. Copy `client/steps.lua` and call the steps
from your own law, or set the messages' keys yourself: see [The Law Messages](./messages).
