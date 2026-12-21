# Layouts & Rows

A page's `layout` picks one of the overlay's five pages:

| Layout | Is | Rows |
| --- | --- | --- |
| `"generic"` (default) | A plain page of text. | 24, each with an optional struck-through copy (`strike`). |
| `"catalog"` | The catalog item's page, as [Native Catalog](/catalog/book/prompts#read)'s Read shows it. | 25, each with a divider under it (`divider`). |
| `"journal"` | A journal page. | 16, with dividers under the first 15. |
| `"newspaper"` | A newspaper article. | A heading, up to 4 sub-headings and up to 10 paragraphs. |
| `"minigame"` | The poker hands, from the best to the worst, each with its five cards. | None: the game's own text. You pick the card set (`deck`). |

## Rows

`rows` is a list. Each row is a text alone, or a table:

```lua
rows = {
    { text = "Canned Beans", style = "header", divider = true },
    "A hearty tin of beans.",                         -- a body row
    false,                                            -- an empty row, keeping the numbering
    { text = "Come home soon.", strike = "Come back." }, -- generic only
    { text = NativeTranslate.GetGameText("SOME_GAME_TEXT") },
}
```

| Key | Meaning |
| --- | --- |
| `text` | A string, a number, a translated text or a game text from `NativeTranslate.GetGameText(key)`, which shows in the game's language. |
| `style` | How the row looks, by name or number; see below. `"left"` by default. |
| `divider` | `catalog` and `journal`: a line under the row. |
| `strike` | `generic`: a second text drawn struck through under the row, in the row's style. |
| `strikeStyle` | `generic`: the struck-through text's own style. By default the auto-length style matching the row's (`leftAuto` for `left` and `justify`, `centerAuto` for `center`), which sizes the text to its words so the strike line covers only them; otherwise the row's. |

Rows past a layout's last are left out, with a warning. A row table without `text` leaves the row
empty. A key the layout doesn't take, such as `rows` on a newspaper page, warns when the page opens.

![A letter on the generic page: the heading A Letter From Home, three body rows, Come home soon. struck through with the line over its words only, and the centered sign-off Your brother, John](/screenshots/translate/letter.webp)

*A `generic` page: a `header` row, `left` rows, a row with a `strike` in its default `leftAuto` style, and a `center` row.*

## Styles

| Style | Number | Looks |
| --- | --- | --- |
| `"header"` | 0 | A heading. |
| `"subHeader"` | 1 | A smaller heading. |
| `"left"` | 2 | Body text, left-aligned. |
| `"center"` | 3 | Body text, centered. |
| `"justify"` | 4 | Body text, justified. |
| `"leftAuto"` | 5 | Body text, left-aligned, as wide as its text. |
| `"centerAuto"` | 6 | Body text, centered, as wide as its text. |

On the `catalog` page, sub-header rows are written as plain strings and other rows as text
labels.

![The catalog page: the brand Bailey's over the name Canned Beans, the price $0.75 between two dividers, and two rows of text](/screenshots/translate/catalog.webp)

*A `catalog` page: a `subHeader` brand, a `header` name and a `subHeader` price, each of the last two with a `divider`, then body rows.*

## Newspaper

```lua
NativeTranslate.Open({
    layout = "newspaper",
    heading = "THE NEW HANOVER GAZETTE",
    subheadings = { "Bank Robbed in Broad Daylight" },
    body = {
        "Outlaws struck the Valentine bank at noon.",
        { text = "Continued on page two.", style = "center" },
    },
})
```

`heading`, each sub-heading and each paragraph take a text or a row table; their styles default
to `"header"`, `"subHeader"` and `"left"`. Parts left out are hidden.

![The newspaper page: the heading The New Hanover Gazette, the sub-heading Bank Robbed in Broad Daylight, and three paragraphs, the last centered, with dividers between them](/screenshots/translate/newspaper.webp)

*A `newspaper` page with a heading, one sub-heading and three paragraphs; the page draws the dividers between its parts.*

### Several Articles

A newspaper page can hold several articles, which the player pages through: Previous Article (`INPUT_DOCUMENT_PAGE_PREV`) and Next Article
(`INPUT_DOCUMENT_PAGE_NEXT`) show while there is an article that way.

```lua
local page = NativeTranslate.Open({
    layout = "newspaper",
    articles = {
        { heading = "BANK ROBBED", subheadings = { "Masked Men Flee" }, body = { "Three riders..." } },
        { heading = "ON FISHING: THE PERCH", body = { "Small, easy to catch and tasty..." } },
    },
    article = 1,
})

page:SetArticle(2)
print(page:GetArticle()) -- 2, also after the player turns the page
```

Each article takes `heading`, `subheadings` and `body` as a single article does. `article` is
the one shown, 1 by default; a number past the articles warns and shows the nearest. A page with
`articles` ignores its own `heading`, `subheadings` and `body`.

The newspaper's datastore root (`Newspaper`) also holds the edition on a paper in the player's
hands ([native-documents](/documents/display/newspaper)), so closing the page removes only its
own article parts.

## Minigame

The `minigame` page is the chart of poker hands: a heading, then
each hand from a royal flush to a high card with its five cards, the cards that don't count
dimmed. Its text and cards are fixed in the game's UI files, so it takes no rows; the text shows
in the game's language (native-translate loads the poker text).

![The poker hands page: the heading Poker Hands over ten hands from Royal Flush to High Card, each with five card pictures, the cards that don't count dimmed](/screenshots/translate/poker-hands.webp)

*The `minigame` page with card set 1.*

The page shows no prompts. Back still closes it, but nothing on screen says so,
so tell the player how to close it.

What it does take is `deck`, the card set its cards are drawn from:

```lua
local opened = NativeTranslate.Open({ layout = "minigame", deck = 3 })

opened:SetDeck(5)            -- or opened:Set("deck", 5)
print(opened:GetDeck())      -- 5
```

| `deck` | Draws the cards from |
| --- | --- |
| `1` to `9` (`1` by default) | One of nine card sets (`card_set_1` to `card_set_9`). |
| a string | Any texture dictionary by name, such as one your resource streams. It needs a texture for each card the chart shows, named as the game's sets name them (`HEARTS_10`, `CLUBS_J`, `SPADES_A`...). |

The page shows once its card set loaded; a set that doesn't load within 5 seconds closes the page
with the reason `"error"`, and a name no texture dictionary has closes it at once, with a warning
in F8 either way. A new `deck` on an open page shows once it loaded, and the cards keep
the old set until then. A page's `deck` that is neither a card set number nor a name warns and uses
card set 1.
