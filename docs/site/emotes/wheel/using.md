# Opening & Using

## Opening and closing

The wheel opens when the player holds the emote control (`Config.openOnGamePrompt`), or when you
call `NativeEmotes.Open()`. Letting go of the control closes it. The wheel doesn't open
while the player can't emote (see [below](#when-it-stays-closed)), and `Open` then returns `false`
and the reason: an interrupt's name, `"loading"` (native-emotes isn't ready yet), `"busy"` (the
wheel's scene is still moving), `"canceled"` (a `"before"` handler said no) or `"stopped"`
(native-emotes isn't running). It returns `true, "open"` when the wheel opens or already is. A
wheel opened by `Open` while the emote control isn't held closes with Back.

![The Actions prompt list: Back and Emote Wheel on Tab, then the four quick emotes Air Banjo, Flying Kiss, Amazed and Best Shot on 1 to 4](/screenshots/emotes/actions.webp)

*The emote list shown before the wheel opens.*

| Close reason | When |
| --- | --- |
| `"released"` | The player let go of the emote control. |
| `"canceled"` | The player pressed Back, for a wheel opened by `NativeEmotes.Open()` without the control held. |
| `"used"` | The player pressed a slot's button. |
| `"manage"` | The player pressed Manage. |
| `"interrupted"` | The player can't emote anymore; the close event's `interrupt` says why. |
| `"closed"` | `NativeEmotes.Close()`. |
| `"stopped"` | `native-emotes` stopped. |

## Using an emote

Letting go with a slot focused uses that slot's emote (`Config.useOnRelease`). Each slot's button
uses its emote at once, focused or not, and closes the wheel when it was used. The
buttons work with the wheel shut too: each uses its slot's shown emote (its favorite, or the one the slot last
showed). An empty or disabled slot does nothing.

Using an emote runs its `onUse`, then sends the `use` event with `kit` (its kit emote), `by`
(`"release"` or `"button"`), `open` (whether the wheel was open) and `equipped` (whether the game
plays it from the button itself). Nothing plays until your resource does; see
[Kit Emotes](./kit-emotes#playing).

## When it stays closed

The wheel stays closed, and closes, while the pause menu or a
blocking app is up, while any resource has it off (`NativeEmotes.SetEnabled(false)`), and while
the player is dead, fighting in melee, getting on a vehicle, crouching, in cover, swimming,
sliding, climbing, falling, hogtied or lassoed, carrying something, looting, or the cinematic
camera is on. Riding, being hurt and a fight nearby don't count: the player can emote on a
horse. These are the suite's [interrupts](/lib/guide/interrupts), the same ones every suite UI
uses; `client/config.lua` sets each one and how it applies to the wheel.

## Turning the wheel off

`NativeEmotes.SetEnabled(false)` keeps the wheel closed (and closes it) while your resource has it
off, such as during a cutscene of yours; `NativeEmotes.SetEnabled(true)` lets it open again.
Another resource that turned it off keeps it off, and `NativeEmotes.IsEnabled()` says whether no
resource has it off. A stopped resource's setting is dropped.

An `open` handler with the [before phase](/emotes/reference/events#before-events) can also keep it
closed, case by case.
