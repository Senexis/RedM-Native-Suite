# The wanted display: native-wanted and example-wanted, round 4

The wanted display: the law's messages at the top right of the screen and the bounty hunter
warning. `native-wanted` shows them with the keys a resource sets; `example-wanted` plays Red Dead
Online's steps on them. Nothing in either makes you wanted. See
[spec/wanted.md](../spec/wanted.md).

WN1-WN27 ran on 2026-11-29 and WN32 (the spotted sound plays once, measured with the companion's
audio recording) on 2026-11-30 (see [in-game-results.md](../notes/in-game-results.md)). This round
checks what's left:

- **The flash (WN22-WN23).** No flash was ever seen. The core wrote the flash field true and
  false in the same frame, which the HUD never sees; it now writes false a frame later. The
  game's flash turns the message's dark background white in a tenth of a second and fades it
  back in less than half a second, with the `Wanted_Spotted` sound. Round 4's screenshots, 100 ms
  apart over half a second, saw no flash; it may fall between frames, so look by eye or record a
  video.
- **The warning's texts (WN26-WN27).** The warning seems to keep the texts it first shows in a
  game session: round 1 set them after it had shown (the game's showed), round 2 before (yours
  showed, and stayed after going back to `false`). This round checks both ways in one session,
  and whether a rejoin gives the game's texts back. In debug mode the core now warns on a text
  change after the warning has shown.

## Setup

1. Copy in `resources/native-wanted` and `resources/[examples]/example-wanted` fresh.
2. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-wanted
   ensure example-wanted
   ```
3. In `example-wanted/config.lua`, `warningTitle` and `warningText` both `false`.
4. In the F8 console: `setr native_wanted_debug 1`.
5. Stand somewhere quiet, away from lawmen, with the HUD on.

Report each step's ID with what you saw. A screenshot helps for every step that shows a message.

## The flash

| ID | Do | Expect |
| --- | --- | --- |
| WN28 | `/wanted spotted` | As the message slides in, its dark background flashes white and fades back within half a second. It no longer flashes as it scrolls back up to **BOUNTY $12.50**. Say whether you saw the flash (by eye or in a video, not screenshots). |
| WN29 | `/wanted spotted`, and again 3 s later | The background flashes as each one starts. |

## The warning's texts

| ID | Do | Expect |
| --- | --- | --- |
| WN30 | Quit to the server list and join again. `/wanted hunters`: **HUNTED** and **Bounty Hunters**. Then in `example-wanted/config.lua` set `warningTitle = "WATCH OUT"` and `warningText = "Pinkertons"`, `restart example-wanted`, and `/wanted hunters` again | Still **HUNTED** and **Bounty Hunters** the second time, and F8 prints a debug line that the warning keeps the texts it showed. |
| WN31 | With the config from WN30, quit to the server list and join again, then `/wanted hunters`. Then set both back to `false`, `restart example-wanted`, `/wanted hunters`. Then quit and join again, and `/wanted hunters` | **WATCH OUT** and **Pinkertons** after the first rejoin; still those after going back to `false` (with the debug line); the game's **HUNTED** and **Bounty Hunters** after the second rejoin. Say which texts each `/wanted hunters` showed. |

## Questions

1. WN28: does the flash look like the game's?
2. WN31: if the custom texts stay even after a rejoin, should the warning's `title` and `text`
   keys go?
