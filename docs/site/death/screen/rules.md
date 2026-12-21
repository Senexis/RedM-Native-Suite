# The Example's Rules

`example-death` shows the death screen when the
player dies and brings the player back with the Respawn prompt. The rules are in
`client/death.lua` (the screen and prompts) and `client/causes.lua` (the cause line).

## Who killed the player

| Killer | Killed by | Killer's name | Posse | Lines | Tally | Parley, Press Charges, Feud |
| --- | --- | --- | --- | --- | --- | --- |
| Another player | **Killed by** | The player's name | Theirs (none on RedM) | Shown | Shown once either number is above 0 | Shown, with the parley hint over the screen for 10 seconds |
| Anyone else | **Killed by** | **Stranger** | none | Shown | Hidden | Hidden |
| An animal | none | none | none | Hidden | Hidden | Hidden |
| Nobody (a fall, their own dynamite) | none | none | none | Hidden | Hidden | Hidden |

A woman gets the game's `_F` texts where it has them. The tally counts, this session, the kills
the player made of the killer and the player's deaths to them.

![The help text box reading Wade Barrow killed you. Parley with them to stop damage for 10 minutes, with the name in red](/screenshots/death/killer-help.webp)

*The parley hint over the screen after another player's kill.*

## How the player died

The cause line comes from the weapon that killed the player:

| Weapon | Line |
| --- | --- |
| A gun or bow | **Shot** with the weapon (**Shot with a Cattleman Revolver**), or **Headshot** for a shot to the head |
| A cougar, wolf, alligator or bear | **Mauled** by it |
| A lantern, torch, fishing rod or other kit | **Clubbed** with it |
| A small animal or a snake | **Bitten** by it |
| A horse or deer | **Trampled** by it |
| A knife | **Stabbed** with it |
| A hatchet, cleaver or hammer | **Struck** with it |
| Fire, a fire bottle | **Burned to death** |
| Dynamite, an explosion | **Blew up** |
| Poison, toxic moonshine | **Poisoned**, **Choked on Toxic Moonshine** |
| Fists | **Murdered in unarmed combat** |
| A wagon | **Hit by a vehicle** |
| Water, bleeding, a lasso | **Drowned**, **Bled out**, **Dragged to death** |
| A fall | **Dragged to death** when lassoed, **Fell** |
| Anything else | One of the game's twelve random lines |

When the game has no text for the weapon, the line says it without one (**Beaten to death**,
**Mauled to death**).

## The screen and the prompts

1. The kill cam looks at the killer (or at the player when nobody killed them). The screen shows
   once the cam has taken its picture, with the ink effect, and hides when the cam is done,
   after 20 seconds at most.
2. The prompts show with the screen, native-death holds them back until the
   screen shows. **Respawn** fills by itself 15 seconds later, or after a 570 ms hold.
3. **Toggle Respawn** shows when there is a camp in the config, and switches the Respawn prompt
   between **Respawn** (where the player died) and **Respawn at your Camp**.
4. Using **Parley**, **Press Charges** or **Feud** hides all three, and the help text box says what the player did. What it means for the two
   players (no damage for ten minutes, a bounty, a feud) is up to your server.
5. Respawn fades the screen out, brings the player back where Toggle Respawn says, hides
   everything and fades back in.

If the player is still dead `respawnFallbackMs` (30 seconds) after the screen showed, the example
brings them back nearby itself, so a Respawn prompt that never fills can't leave them dead. It
turns RedM's `spawnmanager` auto spawn off when it starts and again on every death, since other
resources (such as `basic-gamemode`) turn it back on and it would respawn the player about two
seconds after dying.

`/death show` shows the same screen for a made-up death without dying, on a kill cam of the
player (`sampleKillCam`) for its picture. It stays until it's hidden or Respawn is used. Dying
while it shows replaces it with the real death.

The ink effect stays on screen until something stops it, and the game has no native that ends a
kill cam, so the example stops the ink (every color) whenever the
screen hides, when the example stops, and when it starts, in case an earlier run left some.

## Making it yours

The example's own texts are in `locales/en.lua`; the game's death texts come from the game.
Copy `client/death.lua` and call `Death.Show` from your own death handling, or set the keys
yourself: see [The Screen](./screen) and [The Prompts](./prompts).
