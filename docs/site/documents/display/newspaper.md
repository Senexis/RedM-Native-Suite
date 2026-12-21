# The Newspaper

![The New Hanover Gazette's printed page held in both hands, with the prompts titled New Hanover Gazette No. 27](/screenshots/documents/newspaper.webp)

A newspaper is one of the game's printed editions, set on the newspaper prop, with up to two
dynamic articles and a fishing article pasted in.

```lua
NativeDocuments.Open({
    kind = "newspaper",
    paper = "sd",
    edition = 12,
    articles = { "D_RBRAN", "D_CACR01" },
    fishing = "FISHING_PERCH",
})
```

| Key | Default | Meaning |
| --- | --- | --- |
| `paper` | `"nh"` | `"bl"` (Blackwater Ledger), `"nh"` (New Hanover Gazette) or `"sd"` (Saint Denis Times). |
| `edition` | `1` | The edition, from 1 to 14. |
| `alternate` | `false` | Edition 1's second printing (`newspaper_<paper>_01_b`). |
| `articles` | none | Up to two dynamic articles, by name; `false` leaves one out. |
| `fishing` | none | The fishing article, by name. |
| `flip` | `false` | The player can turn the paper over. |

An article's texture is the paper's prefix and its name (`NH_D_RBRAN`), from the paper's
`<PAPER>_DYNAMIC_ARTICLES` dictionary. The edition is drawn on the prop in the player's hands,
by the game's newspaper scene, which loads its own page and article pictures. A new edition
replaces the scene, and closing releases it.

Each article has its place in the paper's right-hand column: the first dynamic article on the
front, under the advert, and the fishing article and the second dynamic article on the back, one
above the other. The back only shows when the player turns the paper over, so set `flip` when
the paper has a second article or a fishing article.

While the player holds it, the prompts take their title from the game's name for the edition,
which carries the paper's issue number: edition 1 of The New Hanover Gazette reads "No. 27".

## Flipping and Reading

A newspaper can be turned over and its articles read in the translation overlay.
native-documents gives the paper both, and leaves what the player reads to you:

```lua
NativeDocuments.Open({
    kind = "newspaper",
    articles = { "D_RBRAN", "D_CACR01" },
    flip = true,
}, {
    onRead = function(event)
        -- event.side is "front" or "back": the side up when the player pressed Read
        NativeTranslate.Open({
            layout = "newspaper",
            articles = myArticles[event.side],
        })
    end,
})
```

- `flip = true` lets the game's item interaction flip the paper. The interaction shows its own
  Flip prompt beside Zoom and Put Away, and plays the turn itself. `document:GetSide()` gives the
  side up: `"front"`, `"back"`, or `nil` while it turns over.
- `onRead` adds the game's Read prompt to the paper's prompts. It shows while the paper rests on
  a side and no translation overlay is up. Pressing it plays the game's Read sound and calls
  `onRead` with `{ side }`.
- With the overlay up, Back closes the overlay and leaves the paper in the player's hands. The
  next Back puts the paper away.

Read only works for a newspaper the player reads (not `read = false`). A
[translation overlay page](/translate/pages/layouts#newspaper) of several `articles` pages
between them with the game's Previous and Next Article prompts.

`/documents_example read` shows the whole flow.

The names the newspaper accepts:

- Dynamic articles: `D_CACR01` to `D_CACR04`, `D_STAGE4`, `D_CRN1`, `D_DST5`, `D_MUD5_1`,
  `D_MUD5_2`, `D_BNTYSNK`, `D_PRNBG`, `D_RBRAN`, `D_RBT05`, `D_RBT15`, `D_RBT18A`, `D_RBT18B`,
  `D_RBT23A` to `D_RBT23D`, `D_RCDIN2`, `D_RCAL13`, `D_RCLDN1`, `D_RFMA3`, `D_RFMA4`, `D_RHNTN6`,
  `D_RKTTY5`, `D_RMASN5`, `D_RMAYR3A`, `D_RMAYR3B`, `D_RNATV1`, `D_RRTL7`, `D_RSKLR`, `D_UTP2`.
- Fishing articles: `FISHING_BLUEGILL`, `FISHING_BULLHEAD_CATFISH`, `FISHING_CHAIN_PICKEREL`,
  `FISHING_CHANNEL_CATFISH`, `FISHING_LAKE_STURGEON`, `FISHING_LARGEMOUTH_BASS`,
  `FISHING_LONGNOSE_GAR`, `FISHING_MUSKIE`, `FISHING_NORTHERN_PIKE`, `FISHING_PERCH`,
  `FISHING_REDFIN_PICKEREL`, `FISHING_ROCK_BASS`, `FISHING_SOCKEYE_SALMON`,
  `FISHING_STEELHEAD_TROUT`, `FISHING_STRANGE_DISAPPEARANCE`.
