# Emote wheel

The `native-emotes` resource and `example-emotes`, round 3. Round 1 (EM1, 2026-11-29) and round 2
(2026-11-30: opening, the slots, focusing and cycling, using on release, favorites, Manage and its
Gun Spinning menu, a greeting answered, gun spinning) and this round's restarts (EM33-EM35) are logged in
[in-game-results.md](../notes/in-game-results.md); this file keeps only the open steps.

- The wheel is the game's own (the online gesture wheel): four slots, cycle prompt, Favor/Unfavor,
  Manage, the slot buttons, sounds and pointer are the game's.
- Since the UI-only redesign (2026-10-25) `native-emotes` plays, equips and keeps nothing: every
  press is an event. `example-emotes` plays the emotes, hands each slot's kit emote to the game's
  slot buttons (inventory + equip native), keeps favorites, makes people answer and spins guns.
  Its settings are in `example-emotes/config.lua`; change one, then `restart example-emotes`.
- **Opening the wheel on PC** (confirmed 2026-11-29). Unarmed (a drawn revolver turns right mouse
  into Aim), on foot, nobody in front (locking onto someone gives ped interactions). Hold right
  mouse, tap Tab (the emote list), then press and hold Tab (about 1 s) with right mouse still held:
  the game's prompt (type 55) fires and the wheel opens. A second Tab tap is Back; holding Tab
  without the list opens the weapon wheel. Keep holding right mouse while it is open; letting go
  closes it. Pointing at slots works best with a controller stick (or a real mouse moved by hand).
- **Manage on PC is the middle mouse button** (a click on the scroll wheel), with the wheel open.
  Its prompt icon shows a mouse with a lit button that looks like the left one; left click does
  nothing.
- Facing a horse, holding right mouse locks on to it (Show Info, Flee) and the wheel doesn't open:
  face away first.
- **Gun spinning on PC:** draw a revolver (not aiming), double-tap Tab, wait for the **Tricks**
  prompt, then hold right mouse: tricks mode lists the four equipped tricks on keys 1 to 4. Press
  a key too early (before the list shows) and it selects a weapon instead.
- **Only if that fails:** open it with `/native_emotes open 3`, close F8, then hold right mouse
  within the 3 seconds. The first time it needs a server `refresh`, as `client/commands.lua` is a
  new file. Opened without right mouse held, Backspace closes it. `/native_emotes` prints whether
  it loaded and is open. Every section after A runs with either way of opening.
- The open questions this set answers: does the game play the equipped emotes from
  the slot buttons, with the wheel open and shut (EM15, EM30), does the engine make people answer
  emotes by itself (EM36), and which playback mode reads best (EM14). Section I checks that every
  field of the wheel can be set (EM55 to EM60).
- The example has every Red Dead Online kit emote: 52 in Actions (the dances and Sit Down
  included; round 2 counted 52 in game), 21 Taunts, 28 Reactions and 18 Greets, sorted by id. Names and descriptions are the
  game's.

## Setup

1. Copy `native-lib`, `native-emotes` and `[examples]/example-emotes` from `resources/` on `main` (or the
   `native-emotes` branch) to the server.
2. In `server.cfg`, after the suite's other resources:
   ```
   ensure native-lib
   ensure native-shop
   ensure native-emotes
   ensure example-emotes
   ```
3. `setr native_emotes_trace 1` the whole time, and keep F8 in view.
4. For EM30 and section I, also add this throwaway resource as `test-emotes/`
   (`fxmanifest.lua` and `client.lua` below), `ensure test-emotes`. It logs, adds one Probe greet
   and sets fields on command, and is deleted after this run.

```lua
-- test-emotes/fxmanifest.lua
fx_version "cerulean"
game "rdr3"
rdr3_warning "I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships."
lua54 "yes"
dependency "native-emotes"
client_scripts { "@native-lib/client/init.lua", "@native-emotes/client/api.lua", "client.lua" }
```

```lua
-- test-emotes/client.lua: logs prompt events, the slot buttons and the wheel's events
local logging = false

RegisterCommand("test_emotes_log", function()
    logging = not logging
    print("[TestEmotes] logging", logging)
end)

for _, name in ipairs({ "open", "close", "focus", "cycle", "use", "favorite", "manage" }) do
    NativeEmotes.AddEventHandler(name, function(event)
        print("[TestEmotes] event", name, json.encode({
            reason = event.reason,
            interrupt = event.interrupt,
            category = event.category,
            by = event.by,
            held = event.held,
            kit = event.kit,
            open = event.open,
            equipped = event.equipped,
            favorite = event.favorite,
        }))
    end, { allResources = true })
end

-- Section I: one greet of our own, and every field of the wheel set on command
local probe = NativeEmotes.AddEmote({ id = "probe", category = "greets", label = "Probe", description = "A test emote.", order = 0 })
local fieldsOn = false

RegisterCommand("test_emotes_fields", function()
    fieldsOn = not fieldsOn
    local value = function(on)
        if fieldsOn then return on end
        return nil
    end
    NativeEmotes.GetWheel():Set({ hint = value("Hint from test-emotes") })
    NativeEmotes.GetSlot("greets"):Set({
        name = value("Hellos"),
        counter = value("Counter Text"),
        counterVisible = value(true),
        labelVisible = value(true),
        cycler = value(false),
    })
    NativeEmotes.GetSlot("actions"):Set({
        emptyImage = value({ "multiwheel_emotes", "EMOTE_ACTION_POINT" }),
        emptyLabel = value("Nothing Here"),
        emptyText = value("Empty text from test-emotes"),
    })
    probe:Set({ favorite = fieldsOn, favoriteText = value("Star It"), sample = value(false), favoritable = value(true) })
    print("[TestEmotes] fields", fieldsOn)
end)

RegisterCommand("test_emotes_nofavor", function()
    probe:SetFavoritable(probe:GetFavoritable() == false)
    print("[TestEmotes] favoritable", probe:GetFavoritable())
end)

RegisterCommand("test_emotes_manage", function()
    local wheel = NativeEmotes.GetWheel()
    wheel:SetManage(wheel:GetManage() == false and nil or false)
    print("[TestEmotes] manage", wheel:GetManage())
end)

local BUTTONS = { "INPUT_EMOTE_DANCE", "INPUT_EMOTE_TAUNT", "INPUT_EMOTE_COMM", "INPUT_EMOTE_GREET", "INPUT_INTERACT_LOCKON" }

CreateThread(function()
    while true do
        Wait(0)
        if logging then
            for index = 0, GetNumberOfEvents(0) - 1 do
                if GetEventAtIndex(0, index) == `EVENT_PLAYER_PROMPT_TRIGGERED` then
                    local data = NativeLib.DataView.ArrayBuffer(8 * 10)
                    if Citizen.InvokeNative(0x57EC5FA4D4D6AFCA, 0, index, data:Buffer(), 10) then -- GET_EVENT_DATA
                        print("[TestEmotes] prompt event, first field", data:GetInt32(0))
                    end
                end
            end

            for _, name in ipairs(BUTTONS) do
                if IsControlJustPressed(0, joaat(name)) or IsDisabledControlJustPressed(0, joaat(name)) then
                    print("[TestEmotes] pressed", name, "wheel open:", NativeEmotes.IsOpen())
                end
            end
        end
    end
end)
```

## A. Opening and closing

| Id | Do | Question |
| --- | --- | --- |
| EM7 | `ensure` a copy of example-emotes with every emote removed (or `stop example-emotes`), open | "No Emotes in any slot" under the wheel? Slots empty, no buttons on them? `start example-emotes` after. |

## B. Focusing, cycling, using

| Id | Do | Question |
| --- | --- | --- |
| EM9 | Point at Actions and cycle past the last ("52 of 52") | Back to 1? (Cycling itself passed.) |
| EM13 | Show Sit Down, let go on it | The player sits on the ground until they move? |
| EM14 | With the example's `playback = "auto"` (default): use Applause standing, then while walking, then on a horse | Standing: whole body, and walking off ends it? Walking: upper body only, you keep walking? On a horse: plays? Compare with the game playing it from the slot button (EM15). |
| EM14b | Try `"upperBody"`, `"upperBodyLoop"` and `"fullBody"` (`restart example-emotes` each time) | Which reads best? Does upper body loop keep going until you stop it? |
| EM15 | Open, show Point in Actions, press the Actions button (shown on each slot: on PC the keys under the slot icons) without pointing at it | Point plays (the game plays it: the example equipped it, `gameButtons = true`), the wheel closes, `use` with `by: button` and `equipped: true`? Does it play once, not twice? |
| EM15b | Only if EM15 played nothing: `gameButtons = false` in the example's config, `restart example-emotes`, repeat EM15 | Plays now (the example plays it, `equipped: false`)? |
| EM16 | Mouse and controller (if you have one): open, point at each slot | Pointer and stick both focus slots? Gutter between slots clears focus? |

## C. Favorites

| Id | Do | Question |
| --- | --- | --- |
| EM21 | Favor an Action in the wheel, close and open (it starts on it), then press Unfavor Emote on it, close, open | Starts on the first emote again? |
| EM22 | `stop example-emotes`, then open the wheel and point at each slot | Opens? Favor prompt off, "No Emotes in slot" under the wheel? `start example-emotes` after. |

## D. What keeps it closed

For each, try to open and, where you can, start it with the wheel open (hold the control). Note
the `close` event's `interrupt`.

| Id | Do | Question |
| --- | --- | --- |
| EM24 | Get in cover; swim; climb a ledge; fall; slide down a slope | Each keeps it closed (`cover`, `water`, `moving`)? (Crouching passed.) |
| EM25 | Melee an NPC; get hogtied or lassoed (second player or NPC); hogtie someone | `melee`, `restrained`? |
| EM26 | Carry a carcass or a hogtied NPC; loot a body | `carrying`, `looting`? |
| EM27 | On a horse: open the wheel, use Applause | Plays on horseback? (Round 3: it opens and focuses; the use wasn't seen.) Getting onto a horse or wagon: `vehicle`? |
| EM29 | `setr native_emotes_trace 1`, die with the wheel open | Closes with `dead`? (Round 3: it goes in the first frame of the fall; the reason wasn't printed.) |

## E. Manage, buttons with the wheel shut, restarts

| Id | Do | Question |
| --- | --- | --- |
| EM30 | Favor Coin Flip in Actions and close the wheel. `/test_emotes_log`, then press each slot button (`INPUT_EMOTE_DANCE`, `_TAUNT`, `_COMM`, `_GREET`) with the wheel shut | Does F8 print `pressed ...` with `wheel open: false`? Does the Actions button flip the coin (the game plays the equipped favorite)? `use` with `by: button`? Each other button plays its slot's favorite or first emote? |
| EM30a | Without the throwaway test resource: `setr native_emotes_trace 1`, `restart native-emotes`, press each slot button with the wheel shut, then cycle a slot in the wheel and press again | Each plays the slot's emote (the example put it in the inventory and equipped it again after the restart)? Any "didn't take kit emote" trace (fine after a restart: it is in the inventory already)? Round 3, restarting while mounted, traced four (2433519474, 1582069421, 4246372565, 1329464356); round 4, on foot with the Cattleman in hand, five (3872447825 as well), so it isn't the horse: do those slots still play? Respawn, wait a second and press again: still plays? |
| EM30b | Same, with the example's `gameButtons = false` | Plays now if EM30 didn't? Nothing plays twice? |
| EM30c | Cycle Actions to Sit Down, close, press the Actions button | You sit (our handler runs; the game has nothing equipped for it)? |
| EM30d | Pause menu, or crouch, then press a slot button with the wheel shut | Nothing plays from our side (`use` doesn't fire)? Does the game still play its equipped emote? |
| EM32d2 | Manage > Actions, Favor an emote you unequipped (round 2 unequipped Blow Kiss) | Favoring it equips it again with the star? Unequip another, `restart example-emotes`: it stays out? (Unequip itself passed: Actions read 1 of 51.) Then `restart native-emotes`: is Blow Kiss still out (round 3 read 52 again after a native-emotes restart)? |
| EM32e2 | Manage > Gun Spinning, turn the Gun Spinning toggle Off, draw a revolver | The tricks gray out, and the spin controls don't spin? On again: spins (within a second)? Kept after `restart example-emotes`? |
| EM32d | `stop example-emotes`, open the wheel, press Manage | The wheel closes and nothing opens, no errors (the `manage` event has no listener)? `start example-emotes` after. |

## F. People around

For a hand check: the test driver can't aim at people reliably. Stand in a town with people
about (Valentine's main street). EM37 (a greeting answered) passed in round 2.

| Id | Do | Question |
| --- | --- | --- |
| EM36 | `reactions.enabled = false` in the example's config, `restart example-emotes`. Face someone close, use a greet (Hat Tip), a taunt (Flip Off) and an action (Point) | Does anyone answer by themselves (the game's own reactions)? Note what they do. Turn it back on after. |
| EM38 | Hat Tip again every 3 s at the same person, four times | Familiar greeting, then "acting weird" (they turn to you), then "cut that out" and they walk off? Note what each says. |
| EM39 | Wait 30 s, find someone else, use Flip Off four times, 3 s apart | Insult, worse insult, a shouted final warning, then a curse and they walk off? |
| EM40 | Use Throat Slit at several people, each up to three times, 3 s apart, unarmed | Each takes it one way: scared ("don't want trouble", then they run), cursing back (insult, warning, then a fist fight) or squaring up (a warning, then a fist fight)? Roughly half scared? Nobody pulls a gun? |
| EM40d | Throat Slit someone until they warn you, then walk away | Nothing more happens; they don't come after you? |
| EM40a | Get someone to run off (EM40), watch them, then go after them and Hat Tip | They run far and keep running (don't stop after a few seconds and go back to normal)? They don't answer the Hat Tip? |
| EM40b | Get into a fist fight (EM40) | They fight with fists, even if they carried a gun (weapons taken, as the game's street fights do)? Does it end like a normal brawl (they give up or are knocked down)? |
| EM40c | The example's `reactions.brawl = false`, `restart example-emotes`, Throat Slit at a few people | Nobody fights; the cursing ones say "good riddance" (or similar) and walk off? |
| EM41 | Use Applause at someone, then a dance, then Air Banjo, then Point | Thanks for Applause, cheering for the dance and Air Banjo (not "acting weird"), a look only for Point? |
| EM42 | Draw a revolver, use Hat Tip at someone | "Put that away" (or similar), and fright on the next ones? With a taunt: frightened? |
| EM43 | Lock on to someone with another person nearer in front, use Hat Tip; also try with the person behind you and nobody near | The locked-on one answers; nobody behind or far answers? |
| EM44 | Face another player and use Hat Tip; use Sit Down facing someone | Nothing happens to the player; nobody answers Sit Down (`reaction = false`)? |
| EM45 | With EM36 in mind | If the game answers by itself too, does ours double it? Any lines that never play (the voice lacks them all)? |

## G. Every emote

| Id | Do | Question |
| --- | --- | --- |
| EM46 | Cycle through every emote in each slot, by hand (the stick held on a slot while RT is pressed; the test driver's stick push lets go before RT) | Every one has a name, a description and a picture (none blank or a placeholder)? Note any that don't. |
| EM47 | Use a few from each slot, including two dances, Smoke Cigar and a hat emote without a hat | They play? Note any that do nothing, or need an item the player doesn't have. |
| EM48 | Press a slot button with an emote shown that the character doesn't own in Red Dead Online terms (any; RedM has no catalog ownership) | Does the game play it from the button, or only from the wheel? |

## H. Gun spinning

`setr example_emotes_trace 1` for these (gun spinning is the example's). Round 2 passed EM49
and EM50: the kit traces, tricks mode lists the four tricks picked in Manage and keys 1-4 play
them. Spin as in the PC note at the top (gun drawn, double-tap Tab, hold right mouse once the
Tricks prompt shows, then 1-4).

| Id | Do | Question |
| --- | --- | --- |
| EM51 | Two revolvers (one in the left holster): draw both | The dual kit's tricks? Draw only the left one: the left holster kit? |
| EM52 | A rifle or a repeater; a bow | No kit (trace prints 0), nothing spins? |
| EM53 | The example's `gunSpinning.tricks = { 5, 4, 3, 2 }`, reset the tricks in Manage > Gun Spinning (or clear the KVP), `restart example-emotes`, draw a revolver | Figure Eight, Shoulder Toss, Alternating Flips, Reverse Spin Up? |
| EM54 | Only if nothing spins: `setr native_emotes_trace 1`, `restart example-emotes`, draw a revolver | Any "didn't take kit emote" trace? (Tells whether the twirl kit's inventory slot is right.) |

## I. Every field has a setter

With `test-emotes` running. Its Probe greet is the first in Greets.

| Id | Do | Question |
| --- | --- | --- |
| EM55 | `/test_emotes_fields`, open the wheel without focusing | The line under the wheel reads "Hint from test-emotes"? |
| EM56 | Point at Greets (on Probe) | Center title "Hellos", counter "Counter Text", no cycle prompt on the slot, the favorite star on it, the Favor prompt reads "Star It", and no button prompt on the slot? |
| EM57 | `/test_emotes_nofavor`, point at Greets again | The Favor prompt is gone? `/test_emotes_nofavor` again: back? |
| EM58 | `stop example-emotes`, open the wheel, point at Actions (now empty) | The Point picture on the empty slot, "Nothing Here" in the center, "Empty text from test-emotes" under the wheel? `start example-emotes` after. |
| EM59 | `/test_emotes_fields` again (off), open the wheel | Everything back to the game's: hint, "Greets", "1 of 19", cycle prompt, Favor/Unfavor texts? |
| EM60 | `/test_emotes_manage`, open the wheel, press Manage | The Manage prompt is gone (or does nothing) and the wheel stays open? `/test_emotes_manage` again: Manage closes the wheel and the example's menu opens? Then `stop test-emotes`: Probe and every field it set go away? |

## What to send back

The answers by id (EM15, EM30, EM36 and EM48 decide how slot buttons and reactions stay; EM55 to
EM60 that every field can be set), anything printed in F8 with `[NativeEmotes]` (warnings or
errors), and a
screenshot of an empty slot (EM22).
