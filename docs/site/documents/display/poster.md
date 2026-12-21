# The Wanted Poster

A wanted poster is one of the game's poster scenes, drawn on a poster prop of yours: the scene's
text and suspect picture are written to the poster's datastore, and its movie view renders onto
the prop's model. The player does not hold it, and it takes no prompts: `read` and the interrupts
don't apply. You make the prop (a `p_cs_wantedalive01x`, or `p_cs_wantedalive01x_copy` or
`p_cs_poster2horfold`, which sample the same render target) and pass it as `entity`.

```lua
NativeDocuments.Open({
    kind = "poster",
    poster = "chaingang",
    header = "WANTED",
    headline = { "ARTHUR MORGAN", "FOR ESCAPING A CHAIN GANG" },
    footer = { "REWARD $500", "Last seen near Valentine", "Armed and dangerous", "Inquire at the sheriff's office" },
    suspect = "wanted_arthur_morgan",
}, { entity = prop })
```

| Key | Meaning |
| --- | --- |
| `poster` | The poster kind, below. |
| `header`, `headline`, `footer` | A text, or a list of texts in field order (`Header0`, `Header1`, ...). `false`, `nil` or `""` leaves a field empty. More texts than the kind has fields are warned about and ignored. |
| `suspect` | The suspect's picture, a texture of the poster screen's own dictionary. `""` or `nil` clears it. |

| Poster | Screen | Header | Headline | Footer |
| --- | --- | --- | --- | --- |
| `chaingang` | `wantedposters/wantedchaingang` | 1 | 2 | 4 |
| `deadoralive` (unverified) | `0xAB51A0F8` | 2 | 2 | 3 |
| `capture` (unverified) | `0xE0318133` | 1 | 2 | 4 |
| `lightning` (unverified) | `wantedposters/wantedridethelightning` | 1 | 2 | 4 |
| `blueprints` (unverified) | `wantedposters/poster_marstonblueprints` | 1 | 2 | 4 |
| `general` (unverified) | `0xF9AF4A6E` | 1 | 2 | 2 |

Only `chaingang` has been tried in game. A text is a string, a number, a game text or a
translated text. A text field the game binds as a label takes the text through a label key made
with `AddTextEntry` (unverified for the poster); a raw text field (the first footer on most
posters) takes the string.

The suspect picture binds a texture name only, so the game looks it up in the screen's own
`document_textures` dictionary: `wanted_arthur_morgan` is the one known to draw. Another name
draws nothing, and the poster keeps the previous picture until it is cleared with `""`.

`document:Set` and `document:Update` change texts, the suspect or the `poster` kind of the open
poster. Closing releases the scene and removes the poster's datastore; the prop stays yours.

## Limits

- One poster is open at a time. A second `Open` returns `false, "busy"`, from the same or another
  resource.
- All poster prop models (`p_cs_wantedalive01x`, `p_cs_wantedalive01x_copy`,
  `p_cs_poster2horfold`) share one render target, so every one of them shows the same open poster,
  and different props cannot show different posters.
- The last frame stays on the props after `Close`. Open a blank poster (every text `""`, `suspect`
  `""`) before closing to leave blank paper behind.

`/documents_example poster [kind]` spawns the prop in front of the player and shows each kind.
