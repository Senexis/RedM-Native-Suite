# Browsing the Board

While the player stands at the board, the board's own prompts can show.
`NativeBounties.Open(options)` shows them, and `NativeBounties.Close(reason)` takes them away:

| Prompt | Control | Name | What happens |
| --- | --- | --- | --- |
| **Next** | `INPUT_GAME_MENU_RIGHT` | `next` | The focus moves to the next slot that shows something, with the game's sound. |
| **Previous** | `INPUT_GAME_MENU_LEFT` | `previous` | The focus moves back. |
| **Choose Bounty Poster** | `INPUT_GAME_MENU_ACCEPT` | `pick` | The `pick` event. |
| **Read** | `INPUT_GAME_MENU_OPTION` | `read` | The camera blends to the focused poster (when the browse has a camera), and the `read` event. |
| **Change Poster** | `INPUT_GAME_MENU_UP` / `DOWN` | `up`, `down` | The `change` event, with `direction` `"up"` or `"down"`. |
| **Legendary Bounties** | `INPUT_GAME_MENU_EXTRA_OPTION` | `legendary` | The `legendary` event. |
| **Exit** | `INPUT_GAME_MENU_CANCEL` | `exit` | The prompts close, with the `close` event (reason `"exit"`). |

![The board with three posters, the first focused, and its eight prompts: Change Poster up and down, Previous, Next, Legendary Bounties, Read, Choose Bounty Poster and Exit](/screenshots/bounties/browse.webp)

The prompts show the game's texts and are registered at the game's critical priority (3). The game shows one prompt per control, so this keeps another
resource's prompt on the same control from taking it. Each event carries `slot` and `poster`: the
focused slot and the handle it shows (its wanted poster, legendary poster or advert). Nothing on the board changes
until a handler changes it. See [Events](/bounties/reference/events).

```lua
local ok, reason = NativeBounties.Open({
    focus = 1,                              -- the slot to start on
    entities = { [1] = prop1, [2] = prop2, [3] = prop3 }, -- each slot's prop, lit when focused
    prompts = { legendary = false, pick = "Take Poster" }, -- hide or rename prompts
    camera = true,                          -- the game's camera at the board (false for none)
})
```

| Option | Value | Default |
| --- | --- | --- |
| `focus` | The slot to start on, when it shows something | The first slot that shows something |
| `entities` | The poster props by slot (`{ [slot] = entity }`, slots 1 to 3): the focused slot's prop lights up | None: nothing lights up |
| `prompts` | By name: a text, `true` for the game's or `false` to hide the prompt | Every prompt with the game's text |
| `camera` | `false` for no camera, `true` for the default, or the prop the board's view frames from | The middle slot's prop from `entities`, else the first slot's prop it names. With no props, and no `camera` prop, there is no camera |

`Open` returns `true` on success, else `false` and a reason:

| Reason | Meaning |
| --- | --- |
| `"busy"` | Another resource (or this one) already browses the board. One browse at a time. |
| `"bad options"` | `entities` isn't a table of slots 1 to 3 to entity handles, `camera` isn't a boolean or an entity handle, or a `prompts` value isn't a text, `true` or `false`. |
| `"notRunning"` | `native-bounties` isn't started. |

Only the resource that opened the browse changes or closes it. `NativeBounties.SetPrompt(name,
value)` changes a prompt while it's open (`name` is one of the prompt names above; it returns
`false` for an unknown name, a bad value or when you don't browse), `NativeBounties.SetFocus(slot)`
moves the focus to a slot that shows something (`false` otherwise), `NativeBounties.GetFocus()`
gives the focused slot and its poster, and `NativeBounties.IsOpen()` tells whether anybody
browses.

## The focus

The focus moves only over slots that show something. When the focused slot empties, the focus
moves on to the next one that shows something; when none does, nothing has the focus and
**Choose Bounty Poster**, **Read** and **Change Poster** turn off. Each move sends `focus`.

## The camera

With the props named, the browse takes a camera at the board: it cuts to a view
of the three posters from in front of the middle one, and the player stands still. **Next** and
**Previous** only move the light; the camera stays, or blends back from a close view to the board's.
**Read** blends in over 750 ms to a close view of the focused poster. Both views are placed from the props `entities` names, so they follow the
board the props stand on. `Config.camera = false` turns the camera off for every
browse. Without props, and without a `camera` prop, there is no camera.

The camera cuts back to the gameplay camera when the browse closes. To keep the close view while
the poster is read, close with `NativeBounties.Close("read", { keepCamera = true })`, as the
example does: opening the board again blends back to the board's view, and another `Close()`
cuts back to the gameplay camera.

![Read on Hattie Moss's poster: the poster's text, WANTED, the name, REWARD $$ and the crime, in the translation overlay over the close view of the board](/screenshots/bounties/read.webp)

## Leaving

The prompts stay until the player uses **Exit** (Backspace on PC) or your resource calls
`NativeBounties.Close()`. Esc opens the pause menu over the board; the
board stays open under it. Close them when the player walks away from the board, as the example does. The `close` event's
`reason` is `"exit"` when the player used **Exit**. Give `Close` a reason of your own to tell
your closes apart, such as `NativeBounties.Close("distance")`; without one it is `"script"`. A
browse also closes, with `"stopped"`, when its resource or `native-bounties` stops.

Only the resource that opened the browse can close it: `Close` from any other resource, the
client console's `exports["native-bounties"]:Close()` included, does nothing (debug mode warns).
`/native_bounties close` closes whichever resource's browse is open, with the reason `"script"`.
