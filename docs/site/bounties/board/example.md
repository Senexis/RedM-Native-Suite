# The Example's Board

`example-bounties` puts a bounty board beside the sheriff's office in Valentine: it loads the board's map piece
(`MP007_VALENTINE_BOUNTYBOARD`), and stands the three bounty poster props on it, one for each
slot, at the places in its `config.lua`. A prop the map already has there is used instead. Its bounties and how the board turns are in
`client/posters.lua`; the board, the prompts and the command in `client/main.lua`.

## Walking up

Within 40 meters (`showDistanceM`) the example shows the board (`NativeBounties.Show()`), and
further away hides it again. Within 2.5 meters (`useDistanceM`), the example's **Bounty Board**
prompt opens the board's prompts (`NativeBounties.Open`), focused on the first slot and lighting
the focused slot's prop. Walking further than 2.5 meters away closes them, with the close reason
`"distance"`.

## The posters

Slots 1 and 2 hold bounty posters, and slot 3 a bounty poster or a legendary bounty. The example
leaves the advert out: the game has no drawing for it (see [The Posters](./posters#the-advert)).
Each bounty has its own style, a **WANTED** or **DEAD OR ALIVE** header, a reward line that
counts its difficulty in dollar signs (**REWARD $** to **REWARD $$$**), its name and its text. Every key is set, `difficulty` and `difficultyVisible` among them. The
pictures are textures the game holds, a different one on each poster. Each texture
dictionary holds one texture of its own name, so `image` is `{ name, name }`:

| Poster | Picture | What it is |
| --- | --- | --- |
| Cyrus Bell | `bounty_target_03` | A mugshot (`ui_roles`) |
| Hattie Moss | `bounty_target_04` | A mugshot |
| Elias Crane | `bounty_target_05` | A front and profile mugshot |
| The De la Mare Gang | `bounty_target_set_valentine_0` | A sketch of three gang members, with their names |
| Amos Pike | `bounty_target_02` | A "Have you seen him" mugshot |
| Barbarella Alcazar (legendary, 3 stars) | `bounty_l_target_001` | Her whole legendary poster (`ui_itemviewer`) |
| Gene "Beau" Finley (legendary, 5 stars) | `document_poster_legend_bounty_801` | His whole legendary poster |

`ui_roles` holds `bounty_target_01` to `_40` and the gang sketches `bounty_target_set_<town>_0` to
`_3`; `ui_itemviewer` holds the legendary posters `bounty_l_target_001` to `_010` and
`document_poster_legend_bounty_801` to `_803`. A server can name any of them, or stream its own
mugshots and name those in `BOUNTIES`. A legendary poster shows only its picture and stars: the
name is drawn on it.

## What each prompt does

| Event | What the example does |
| --- | --- |
| `pick` | Takes the bounty: the player hunts it, its poster comes off the board and the next bounty hangs in its place, and the prompts close (reason `"pick"`). A legendary bounty is hunted the same way, and its poster stays up. One at a time: while the player hunts one, a pick says whom, and takes nothing. Each pick prints its slot and poster in the F8 console. |
| `read` | Closes the prompts (reason `"read"`) and reads the poster out in the translation overlay (`NativeTranslate.Open`, the generic page), then opens the board's prompts again on the same slot. |
| `change` | Turns the slot: slots 1 and 2 to the next bounty not on the board (`direction` makes no difference), slot 3 through its bounty and the legendary bounties, back for `"up"` and on for `"down"`. |
| `legendary` | Turns slot 3 to the first legendary bounty and focuses it. |
| `focus`, `close` | Print a line, for testing. |

`/bounties_example done` turns the bounty in, and `/bounties_example reset` hangs every bounty
again. A slot with no bounty left to hang shows nothing.
