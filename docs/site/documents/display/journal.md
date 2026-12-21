# The Journal

The player journal's render target holds two sheets, `top` and `bottom`, each a spread of two
pages 1500 wide and 1000 high: the left page from x 0 to 750, the right page from 750 to 1500.
Each sheet has 20 picture places and 17 gang take rows. The player sees the top sheet; the bottom
one shows under a page while it turns.

```lua
NativeDocuments.Open({
    kind = "journal",
    top = {
        images = {
            { texture = "journal_animal_badger_jn", top = 120, left = 820, width = 520, height = 380 },
            { texture = "journal_animal_badger_ar", top = 540, left = 820, width = 520, height = 360 },
        },
        takesIcon = true,
        takes = {
            { label = "journal_gt_winter_4" },
            { label = "journal_gt_home_rob", total = 150 },
            { label = "journal_gt_odriscoll_2", total = 450 },
            { label = "journal_gt_mudtown_3b", total = 1200 },
        },
    },
    toggle = { sheet = { debt = { body = "journal_beechers_debt_a_4" } }, prompt = "debt" },
})
```

## Pictures

| Key | Meaning |
| --- | --- |
| `texture` | The picture's texture. The journal binds a picture's texture and dictionary to the same name, so it is a dictionary with one texture of that name (`journal_animal_*_jn`, `journal_chap2_*`, ...). |
| `top`, `left` | Where its top left corner sits on the sheet, in the sheet's units. |
| `width`, `height` | Its size in the sheet's units; 1 each when left out. The picture stretches to it. |

Up to 20 per sheet, in order; `false` leaves a place empty. The pictures load before the journal
shows, and again before a change draws. A texture with no dictionary of its name leaves its place
empty with a warning. Anything past the sheet's edge is cut off.

## The take page

The take page writes nothing as text: each row's name and share are a picture, and only
the running total is drawn in digits. `takes` holds up to 17 rows, one per line down the left
page, each either a total alone or `{ label, total }`:

| Key | Meaning |
| --- | --- |
| `label` | The row's picture, drawn across the left page (x 42 to 726, from y 71, 52 apart): `journal_gt_home_rob`, `journal_gt_odriscoll_2`, ... each holds a job's name and a share. |
| `total` | A whole number from 0 to 99999, drawn in the journal's hand-written digits (`journal_gt_numbers_<n>a`) in the row's right column (x 572 to 660); the thousands digit of a total over 999 carries the comma. Left out, the row has no digits. |

![The take page: the key icon over twelve hand-written rows of job names, shares and running totals up to 7625, with the Zoom, Show Bank Debt and Close prompts](/screenshots/documents/journal-take.webp)

`takesIcon = true` adds the take page's key icon at the top of the left page (`gang_takes_icon`);
`"special"` the epilogue's (`gang_takes_special_icon`). `false` in `takes` leaves a row empty.

The example's `client/main.lua` has a set of rows with running totals.

## The bank debt page

`debt = { body, page }` lays the epilogue's bank debt ledger on a page of the sheet: the heading
`journal_beechers_debt_a` over the body, a `journal_beechers_debt_a_<n>` or
`journal_beechers_debt_b_<n>` picture (`_a_1`, `_a_4`, `_a_7` to `_a_9`, `_b_1`, `_b_2`, `_b_5`,
`_b_8` to `_b_10`), each in its place for its layout. `page` is `"left"` (the default) or
`"right"`.

The take labels, the icon and the debt page's two pictures use the sheet's picture places after
its own pictures (debt, icon, then the labels in row order), so all of them together fit in 20.

## The toggle

`toggle = { sheet, prompt, shown }` gives the journal a "Show Bank Debt" prompt on Extra
Option, with the journal's own Zoom and Close under the "Journal" title. Pressing it shows `sheet`
on top in place of the top sheet, and the prompt then reads "Hide Bank Debt". Pressing again shows
the top sheet again. `prompt = "takes"` reads "Show Gang Savings" / "Hide Gang Savings" instead.
`shown = true` opens on the toggled sheet.
`document:GetToggle().shown` says which the player has open.

![The bank debt ledger shown by the toggle: Loan from WE Co-operative Bank, with land, house, tools and labor rows; the prompt reads Hide Bank Debt](/screenshots/documents/journal-debt.webp)

## Pages

`pages` (a list of sheets) and `page` (the one it opens on, 1 by default) make a journal the
player turns with the journal's page controls. The open page shows
on both sheets; a turn forward lays the next page under the turning leaf, a turn back lays the
previous one on top, and at the turn's end both sheets show it. The journal blocks the turns past
the first and last page, every turn while the toggled sheet shows, and the chapter turns.
`document:GetPage()` says which page is open, and `document:SetPage(n)` opens another. A journal
with `pages` ignores `top` and `bottom`.

## Text

The journal's page has no text fields: its screen places only the 20 pictures and the gang take
digits. For captions, `native-translate`'s `journal` layout shows a page in the translation overlay.
