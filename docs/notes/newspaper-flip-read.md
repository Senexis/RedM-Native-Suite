# Flipping and reading a newspaper

How story mode lets the player turn a held newspaper over and read its articles in the translation
overlay, from the decompiled scripts (`Assets/Scripts/script_rel`), the UI files (`Assets/UI`)
and the American text (`Languages/american/global.txt`). RedM runs none of these scripts:
native-documents and native-translate do the UI, and example-documents joins them
(`/documents_example read`).

## The flip

- `doc_newspaper.c:698-715` (func_22): when the held item has `CI_TAG_ITEM_ENABLE_FLIP`, the
  script sets the ped blackboard bool `GENERIC_DOCUMENT_FLIP_AVAILABLE` to true (duration -1),
  else false. `generic_document_inspection.c:688-694`, `doc_book.c` and
  `doc_coach_robbery_note.c` do the same.
- No script sets a flip state or makes a Flip prompt. The interaction flips the item itself and
  shows its own prompt: `VI_FLIP` ("Flip") sits beside `VI_AWAY` ("Put Away") and `VI_READ`
  ("Read") in `global.txt:103049-103073`, and no script names `VI_FLIP` or `VI_AWAY`.
- The script reads the interaction state with `GET_ITEM_INTERACTION_STATE` (`doc_newspaper.c:68`)
  and compares it per paper tag: `DOCUMENT_INSPECT@NEWSPAPER_BASE` (front, func_24 at `:732`,
  case at `:802-803`), `DOCUMENT_INSPECT@NEWSPAPER_FLIP_TO_BACK` (func_90, `:3735`),
  `DOCUMENT_INSPECT@NEWSPAPER_FLIPPED_BASE` (back, func_86 at `:3550`, case at `:3621`) and
  `DOCUMENT_INSPECT@NEWSPAPER_FLIP_TO_FRONT_OUTRO` (put away from the back, `:1067`). There is no
  separate flip to front in the scripts.
- `short_update.c:6727-6735`: when no document script runs any more, it deletes the four shared
  prompts and sets `GENERIC_DOCUMENT_FLIP_AVAILABLE` back to false.
- No camera or anim scene is made for the flip; the first-person light rig
  (`doc_newspaper.c:69-82`) is the same as for the front.

native-documents: the newspaper key `flip = true` sets the flag once the paper is held and clears
it when the paper closes or `flip` is set false. `document:GetSide()` maps the two resting states
to `"front"` / `"back"`, `nil` between them.

## The Read prompt

- `short_update.c:6683-6704` (func_181): the shared document prompts. `Global_36622[3]` is
  `VI_READ` on `INPUT_CONTEXT_X`, standardized hold `SHORT_TIMED_EVENT`, put in group
  `0x4E18FD04` (`item_interaction_prompts`, `short_update.c:11749` func_324). Next / Previous
  (`DOCUMENT_INSPECTION_NEXT_DOC` / `_PREV_DOC`) and Satchel are the other three.
- `doc_newspaper.c:3535-3548` (func_85): Read is enabled on the front unless the item has tag
  `0x3EA891A5`, and on the back only when it has tag `0x23D4FF27` (names unknown).
  `doc_newspaper.c:931-980` (func_27) disables all four prompts while the interaction is between
  resting states (mid-flip) and enables them again once it rests.
- `doc_newspaper.c:254-256`, `:351-353`: a just-pressed Read calls func_33.

native-documents: the `onRead` option adds a press prompt on `INPUT_CONTEXT_X` with `VI_READ` in
the same group, shown while the paper rests on a side and no `TRANSLATION_OVERLAY` runs. Which
side has something to read is the caller's: `onRead` gets `{ side }`.

## Launching the overlay

- `doc_newspaper.c:1117-1134` (func_33): a newspaper (`CI_TAG_ITEM_NEWSPAPER`) launches
  `TRANSLATION_OVERLAY` at entry `NEWSPAPER`, other documents at `GENERIC`; on success it plays
  `READ` / `HUD_SHOP_SOUNDSET` and fills the page (func_94, `:3822-3856`).
- `doc_newspaper.c:496-502` (func_11): once the overlay no longer runs, `READ` plays again.
- `doc_newspaper.c:93-96`: every frame the overlay runs, `HUD_CTX_TRANSLATE_OVERLAY` is enabled
  (native-translate's `Config.hudContext`).
- `doc_newspaper.c:121-124` (func_1): the script closes the overlay when it ends.
- `UI/Flows/translate/flow_newspaper_translate_ymt.xml`: the entry loads
  `translate/translate_newspaper`, sets input context `TRANSLATION_PAGE` and exits backward on
  Back, so the overlay closes itself and the paper stays in the hands.

## The article text

- `doc_newspaper.c:7887-7940` (func_228): article `f_135` of the item (0 to 11) is written under
  the root `Newspaper` from the item database's localization labels
  (`_ITEMDATABASE_LOCALIZATION_GET_VALUE`), 15 parts, through func_385 (`:14345-14359`):
  container `func_558(i)` with `style` (hash field), `isVisible` and `text` (a label hash, 0 when
  hidden). Edition 1's second article is skipped in both directions (func_219 / func_222,
  `:7576-7660`).
- `doc_newspaper.c:18347-18425`: parts 0-14 are `ArticleHeading`, `ArticleSubHeading1-4`,
  `ArticleBody1-10`; their styles (func_559) are 0, 1, 3, 3, 3, then 4 for every paragraph
  (native-translate's defaults are `header`, `subHeader` and `left`; a row's `style` sets the
  game's).
- `doc_newspaper.c:7592-7625` (func_220) and `:14279-14297` (func_382): past the item's own
  articles come the dynamic articles' texts (up to two) and the fishing column, from the story's
  globals.
- `UI/Screens/translate/translate_newspaper_ymt.xml`: binds those 15 containers under
  `ScriptDatastoreRoot.Newspaper`.

The same root holds the edition's `DynamicArticle_01`, `DynamicArticle_02` and `FishingArticle`
(`doc_newspaper.c:13729-13790` func_363). The game never removes the root, so native-translate
now removes only its 15 article parts when a page closes, and native-documents only its three.

## Paging

- `doc_newspaper.c:3760-3815` (func_92): while the overlay runs, `NEWS_PREV_ARTICLE` ("Previous
  Article") on `INPUT_DOCUMENT_PAGE_PREV` shows when there is an article before, and
  `NEWS_NEXT_ARTICLE` ("Next Article") on `INPUT_DOCUMENT_PAGE_NEXT` when there is one after.
  They are made with func_217 (`:7531`, func_381 at `:14173`): ungrouped, priority 3, standardized
  hold `SHORT_TIMED_EVENT`, removed once there is nothing that way or the overlay closes.
- A press moves the index and rewrites the page in place (func_220); the overlay stays open.

native-translate: a newspaper page takes `articles` (each a heading, subheadings and body) and
`article`, shows both prompts as press prompts while there is an article that way, and rewrites
the page on the control.

## Back

The overlay's flow exits on Back. The paper's own close is the interaction's (Put Away), so in
the game Back never reaches the paper while the overlay is up. Our paper closes on
`INPUT_GAME_MENU_CANCEL` too, so native-documents ignores Back while `TRANSLATION_OVERLAY` runs
and in the frame after it stops.

## The articles missing from the printed page (UI sweep WP12, DO4)

The 2026-12-03 sweep saw the edition printed but not its two dynamic articles or the fishing
column, not even their white boxes (`RECT_WhiteSpaceArticle*`, bound to the same `Visible` fields
in `UI/Screens/newspapers/newspaper_nh_01_ymt.xml:107-349`). The field paths, names, kinds and
textures match `doc_newspaper.c:13729-13790`. The one difference in order: the game writes them
after the interaction holds the prop (`doc_newspaper.c:1992-2001` func_40, then func_187 at
`:6888`) and `short_update` requests the scene the next frame (`short_update.c:6785`).
native-documents wrote them before starting the interaction and, as the values were cached,
never wrote them again. It now writes them fresh (containers removed and added again) once the
prop is held, just before it requests the scene. Whether this was the cause needs DO4 again.
