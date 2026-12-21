# Debugging

## Warnings

A document part the game can't draw prints a warning in the F8 console and is left out: a
picture with no texture or no dictionary of its name, a gang take total that isn't a whole
number from 0 to 99999, more pictures, rows, articles or poster texts than the document has, a
key the kind doesn't take, or edition 1's second printing asked of another edition. A kind,
paper, edition or poster that doesn't exist keeps the document from opening (`"bad document"`).
A poster prop that isn't a poster model keeps a poster from opening (`"bad place"`). Assets that
don't load in `Config.loadTimeoutMs` close it with `"error"`.

## Tracing

`setr native_documents_trace 1` prints each document that opens, shows and closes, and why.

## The state command

`/native_documents state` prints which resource's document is open, its kind, its prop, whether
the player reads it and holds it, and whether it is closing.

## Common problems

| You see | It means |
| --- | --- |
| `reason = "busy"` | Another document is open, whichever resource opened it. |
| "The newspaper's prop could not be made" | `CreateObject` failed (for one, a server that blocks client-made entities), so the edition's item is taken out instead, which shows a paper only when the player has that item. |
| "The journal's flow block could not be entered" | The journal doesn't show; it closes with `"error"`. |
| `reason = "bad place"` | `entity` is no entity that exists, or a poster has none or a prop that isn't a poster model. |
| `reason = "error"` on close, never shown | The player didn't take the document out in `Config.showTimeoutMs`: the player is busy with another task the item interaction can't start over. |
| `reason = "disabled"` | A resource turned the suite's UIs [off](/lib/guide/interrupts#turning-every-ui-off). |
| A blank journal picture, with a warning | Its texture's dictionary doesn't exist: each journal picture is a dictionary of the same name, such as `journal_animal_badger_jn`. |
| Gang take totals with no names | A row's name is its `label` picture (`journal_gt_*`); a total alone draws only digits. |
| Take labels, the icon or the debt page missing, with a warning | The sheet's own pictures and those together pass 20 places. |
| The journal's pages don't turn | The journal has no `pages`, or the toggled sheet shows: turns are blocked then. |
| A blank newspaper article | The paper has no article by that name in its `<PAPER>_DYNAMIC_ARTICLES` dictionary. |
| A newspaper's prompts titled with another number than its edition | The title is the edition item's catalog name, which carries the paper's own issue number (edition 1 of the Gazette is "No. 27"). |
