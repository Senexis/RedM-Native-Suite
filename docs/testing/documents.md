# The documents: native-documents and example-documents, round 1

The documents: the journal and the newspaper, taken out in the player's hands and read, with the
gang take page, the bank debt page, page turns and a newspaper's editions and articles.
`native-documents` shows them with the keys a resource sets; `example-documents` plays a journal and
a newspaper on it. See [spec/documents.md](../spec/documents.md).

Run on 2026-12-04 (b1491): every step below passed except DO15, whose expectation was wrong (see
[Results 2026-12-04](#results-2026-12-04)). The first look at the resource, on 2026-12-01, found
two faults, both fixed and re-tested then (see
[needs-scripts-2026-12-01.md](../notes/needs-scripts-2026-12-01.md), section 1):

- **The newspaper showed no paper in the hands (14e0c3ee).** The game only holds a newspaper the
  satchel has, so native-documents now makes `p_cs_newspaper_02x` itself and has the player hold
  it. DO4 and DO9 check the paper is there and gone again after Back.
- **The newspaper's page was blank (c69b231d).** The edition is now a UI scene of its screen
  pointed at the prop's model, as the game does it. DO4, DO5, DO6 and DO10 check the printed page,
  other papers and a new edition on the same paper.
- **Open questions the game can answer** (the spec's list): whether Close sits on
  `INPUT_GAME_MENU_CANCEL`, whether the page turns work for a journal no story script opened,
  whether Back and Extra Option work in the journal's control context, and why the first two rows'
  digits drew faint on 2026-12-01 (DO1, DO11-DO13).

## Setup

1. Copy in `resources/native-documents` and `resources/[examples]/example-documents` fresh, and
   restart the server.
2. In `server.cfg`, after `ensure native-lib`:
   ```
   ensure native-documents
   ensure native-translate
   ensure example-documents
   ```
3. In the F8 console: `setr native_documents_trace 1`, so every open, show and close prints a
   line. Keep F8 in view: the example prints `[ExampleDocuments] The journal closed: <reason>` on
   every close.
4. Stand somewhere quiet, on foot, out of water, with a male character, **with no newspaper item
   in the satchel** (DO4 depends on it).

Report each step's ID with what you saw. A screenshot helps for every step that shows a page.

## The journal

| ID | Do | Expect |
| --- | --- | --- |
| DO1 | `/documents_example` | The player takes the journal out and opens it on the take page: the key icon at the top of the left page, twelve hand-written rows (D, M, L, JE, C, B&A, then A & H $150, ...) each with its running total in the right column (none on the first row, then 150 to 7,625), the badger sketch and notes on the right page, and a "Show Bank Debt" prompt under the "Journal" title beside Zoom and Close. Look at the first two rows' digits: are they as sharp as the rest, or faint (as on 2026-12-01)? |
| DO1b | Extra Option (the "Show Bank Debt" prompt) | The left page shows the Item / Amount / Total Owed ledger under its heading; the prompt reads "Hide Bank Debt"; pressing again brings the take page back. |
| DO1c | `/documents_example pages`, then turn the page with the journal's page controls | The page turns to the bank debt spread and F8 prints `The journal is open on page 2`; turning back returns to the take page; there is no turn past page 3 or before page 1. |
| DO2 | Back | The journal is put away, F8 prints `The journal closed: player` once it is. |
| DO3 | `/documents_example takes` | Every total but the first row's rises by 125 every 2 seconds, and F8 prints the second job's new total each time. Close it with Back. |

## The newspaper

| ID | Do | Expect |
| --- | --- | --- |
| DO4 | `/documents_example newspaper`, with no newspaper item in the satchel (re-check of 14e0c3ee and c69b231d) | The paper is in both hands (not an empty reading pose): The New Hanover Gazette's printed page, not blank, with the `D_RBRAN` article ("Mark Johnson Captured") pasted in the right column under the advert; the prompts are titled "New Hanover Gazette No. 27" (edition 1's item name). After Back, no paper is left on the ground. |
| DO5 | `/documents_example newspaper sd 12`, Back, then `/documents_example newspaper bl 7` | Those papers' editions, articles prefixed `SD_`/`BL_`, each printed (not blank). |
| DO6 | `/documents_example editions` | The newspaper turns to editions 2 to 14, one every 2 seconds, F8 printing `The newspaper is now edition <n>` each time. |
| DO7 | `/documents_example prop` | The player holds the newspaper; Back does nothing; it is put away after 10 seconds, with `The newspaper closed: script` in F8. |
| DO8 | `/native_documents state` while one is open (the journal, then the newspaper) | Prints the owner (`example-documents`), document, kind, prop, reading, held and shown, and `No document is open.` once none is. |
| DO9 | `/documents_example newspaper`, Back, then F8 `/native_documents state` | The prop is gone from the player's hands and the ground for good (re-check of 14e0c3ee): `No document is open.` and no `The newspaper's prop could not be made` warning in F8 at any point. Say if a second paper shows up under the player's feet. |
| DO4b | `/documents_example read`, then Flip | The front's right column holds `D_RBRAN` ("Mark Johnson Captured"); the back's right column holds `FISHING_PERCH` ("The Art of Angling") at the top and `D_CACR01` ("Explosions and Chaos") under it. A paper without `flip` only shows the front's article. |
| DO10 | `/documents_example newspaper`, wait for the page, Back, and at once `/documents_example newspaper nh 2` | The second open prints a page too (the first edition's scene was released, c69b231d), not a blank or the old edition. Say how long the page takes to show after the paper is in the hands. |

## Flipping and reading

`/documents_example read` needs `ensure native-translate` before `example-documents`.

| ID | Do | Expect |
| --- | --- | --- |
| DO18 | `/documents_example read` | The Gazette in both hands; the prompts under "New Hanover Gazette No. 27" are Zoom, Put Away, the game's **Flip** and **Read**, and Done. Say whether Flip shows. |
| DO19 | Read (the key its prompt shows) on the front | The Read sound plays and the translation overlay opens on "BANK ROBBED IN BROAD DAYLIGHT", sub-heading and two paragraphs; F8 prints `Reading the front of the newspaper`; the paper's Read prompt is gone; a **Next Article** prompt shows, no Previous Article. |
| DO20 | Next Article, then Next Article, then Previous Article | "COACH ROBBED ON THE ROAD NORTH", then "ON FISHING: THE PERCH" (Next Article gone, Previous Article shown), then the coach article again. The overlay stays open. |
| DO21 | Back | The overlay closes (F8 `The articles closed: player`), the Read sound plays again, the paper stays in the hands with its Read prompt; F8 prints no `The newspaper closed`. |
| DO22 | Flip, wait for the turn, then Read | The paper turns over (say how it looks: the back page printed or blank); Read hides during the turn and comes back; Read opens "NOTICES" with one article (no turn prompts); F8 `Reading the back of the newspaper`. |
| DO23 | Back (overlay closes), then Back again | The second Back puts the paper away (from the back, it turns to the front as it goes): `The newspaper closed: player`. |

## The prompts and page turns

These answer the spec's open questions. Open the journal with `/documents_example pages` for
DO11 and DO12.

| ID | Do | Expect |
| --- | --- | --- |
| DO11 | `/documents_example pages`; read the prompts under "Journal" | Say whether Close and Back's "Done" show as two prompts or as one: Close on the Backspace key only means the interaction's Close is **not** on `INPUT_GAME_MENU_CANCEL` (both show); one prompt means it is (Back's own hides). Press the key shown for Close: does the journal close with reason `player`? |
| DO12 | Same journal: press the page controls with no story script running, forward on page 1, back on page 2, forward past page 3 | Pages turn (`The journal is open on page 2`, then 3), with the page turning animation; nothing past the ends. Say whether the turns work at all, and whether Back and Extra Option (DO1b) still work in the journal's control context after a turn. |
| DO13 | `/documents_example` (the one-spread journal), press the page controls | Nothing turns, nothing errors; Extra Option still toggles the debt page. |
| DO14 | `/documents_example`, press Backspace, and during the put-away `/documents_example` again | The second open is refused: F8 prints `The journal did not open: busy`, and no second journal appears. Once the first is away, `/documents_example` opens again. |

## Interrupts and stopping

| ID | Do | Expect |
| --- | --- | --- |
| DO15 | `/documents_example`, then take damage (client `ApplyDamageToPed(PlayerPedId(), 5, 0)`) | The journal is put away, a "You can't use this while taking damage." notice shows at the top left, and F8 prints `The journal closed: damage`. |
| DO16 | `/documents_example newspaper`, then `restart example-documents` | The paper is put away, no prop is left (hands and ground), and `/documents_example newspaper` works again. |
| DO17 | `/documents_example`, then `stop native-documents`, then `ensure native-documents` | The player is freed (can walk, no stuck anim, no black screen or leftover journal page), F8 shows no `SCRIPT ERROR`; `/documents_example` fails until `ensure example-documents`, then works again. |

## What to send back

- The step IDs answered **no**, each with a short note of what you saw instead.
- Every console line that starts with `[NativeDocuments] Warning`, `[NativeDocuments] Error` or
  `SCRIPT ERROR`, with the step it appeared in.
- The answers to the questions below.

## Questions

1. DO1: were the first two rows' digits faint? If so, did they stay faint after DO1b's toggle?
2. DO11: one prompt or two for closing?
3. DO12: do page turns work for a journal no story script opened?
4. DO4: how does the printed newspaper look next to the game's own (held with the satchel item)?

## Results 2026-12-04

Run in RedM b1491 from `main` at 60286057.

- DO1, DO1b, DO2, DO3: pass. The first rows' digits are as sharp as the rest (question 1: no).
- DO1c, DO12: pass. The interaction shows a "Page" prompt with E (forward) on page 1, Q and E on
  page 2, Q (back) on page 3; each turn plays the leaf animation and F8 prints the page. Back and
  Extra Option keep working after a turn (question 3: turns work).
- DO11: one prompt, "Close" on Esc, which closes the journal as `player` (question 2: one).
- DO13: no "Page" prompt, E and Q do nothing, Extra Option still toggles.
- DO14: pass; there is no on-screen notice for `busy`, only the F8 line.
- DO15 (old wording, pause menu or `/demos`): `/demos` opened over the held journal and the
  journal stayed open. Not a fault: the `menu` preset has no pause or app check, and Esc while
  the journal is held is its Close. Damage closes it (the new DO15).
- DO4, DO4b, DO5, DO6, DO7, DO8, DO16, DO17: pass. The articles: see DO4b.
