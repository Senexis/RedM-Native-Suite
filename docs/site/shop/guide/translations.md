# Translations

Your resource keeps its own texts in a `locales` folder, one file per language, and the core shows
them in the player's language. Texts the game already has (`NativeShop.GetGameText`) are in the
game's language anyway.

## Language files

Each file is named after a language code and returns a table of texts. Nested tables make dotted
keys, so the file below has `store.title` and `store.beans.label`:

```lua
-- locales/en.lua
return {
    store = {
        title = "GENERAL STORE",
        beans = {
            label = "Canned Beans",
            tooltip = "{count} left",
        },
    },
}
```

List the files in your manifest so clients can read them:

```lua
files {
    "locales/*.lua",
}
```

The codes are the game's languages:

| Code | Language | Code | Language |
| --- | --- | --- | --- |
| `en` | English | `pl` | Polish |
| `fr` | French | `ru` | Russian |
| `de` | German | `ko` | Korean |
| `it` | Italian | `zh-Hant` | Chinese (Traditional) |
| `es` | Spanish | `ja` | Japanese |
| `pt-BR` | Portuguese (Brazil) | `es-MX` | Spanish (Mexico) |
| `zh-Hans` | Chinese (Simplified) | | |

English is the fallback: a text that the player's language has no file or key for shows in
English, and a key that English lacks shows as the key itself, with a warning in the console.
Language files are data only: they run without access to any globals.

Only the core ships every language. The examples and demos ship `en.lua` alone: a resource of your own
can add the other languages it needs, and the admin menu and world states examples' English files
show the layout.

## Using texts

`NativeShop.GetText(key, values?)` stands for one of your texts in any text field: titles, labels,
tooltips, descriptions, prompts and notices. The shop reads it when it shows, so
it follows a language change while the menu is open.

```lua
NativeShop.CreateMenu({
    id = "store",
    title = NativeShop.GetText("store.title"),
    items = {
        {
            id = "beans",
            label = NativeShop.GetText("store.beans.label"),
            tooltip = NativeShop.GetText("store.beans.tooltip", { count = stock }),
        },
    },
})
```

`NativeShop.Translate(key, values?)` gives the text as a string right away, for anything that
isn't a shop text field, such as a chat message or building a longer string. A string doesn't
follow a later language change; an items builder that uses it runs again when the language
changes, so its rows do.

`NativeShop.ToString(text)` reads any text (a string, a `GetText`, a `GetGameText` or a
[format](./formatting) value) as a string now.

### Placeholders

`{name}` in a text takes `values.name`, which may itself be a text (a `GetText`, `GetGameText` or
[format](./formatting) value). A placeholder without a value stays as written. Use placeholders
for numbers, names and what the player typed, never for parts of a sentence: word order and
grammar differ between languages, so give each sentence its own key instead.

```lua
-- Good
tooltip = NativeShop.GetText("store.left", { count = 3 }) -- "{count} left"

-- Not this: "Closed because {reason}" can't be translated well
```

## Texts by convention

Rather than three `GetText` calls per row, give a menu or item a `textKey`: the core takes the
texts under that key for the fields the definition doesn't set. An item gets `<key>.label`,
`<key>.description` and `<key>.tooltip`, and a menu `<key>.title` and `<key>.subtitle`.
`textValues` fills their placeholders.

```lua
-- locales/en.lua
return {
    store = {
        title = "GENERAL STORE",
        subtitle = "Valentine",
        beans = {
            label = "Canned Beans",
            description = "A can of beans. {count} left on the shelf.",
            tooltip = "Restores a little health",
        },
    },
}
```

```lua
NativeShop.CreateMenu({
    id = "store",
    textKey = "store",
    items = {
        { id = "beans", textKey = "store.beans", textValues = { count = 3 } },
        { id = "rope", textKey = "store.rope", tooltip = "Sold out" },
    },
})
```

A key can have any of the texts: the fields it lacks stay empty, or keep what the item sets. A
field the definition or a later update sets wins over the text, and setting it back to
`NativeShop.unset` brings the text back. On an item with `itemDatabase`, the texts win over what
the game's item fills. A `textKey` with none of its texts warns in the console, to catch a typo.

## Plurals

A text can be a group of plural forms. `NativeShop.GetText` and `NativeShop.Translate` pick the
form that `values.count` takes in the player's language:

```lua
-- locales/en.lua
return {
    players = {
        online = { zero = "Nobody Online", one = "{count} Player Online", other = "{count} Players Online" },
    },
}
```

```lua
subtitle = NativeShop.GetText("players.online", { count = #players })
```

The forms are the ones [CLDR](https://cldr.unicode.org/index/cldr-spec/plural-rules) names for
whole numbers, and each language uses only the ones it needs:

| Forms | Languages |
| --- | --- |
| `one`, `other` | English, German, Italian, Spanish (both) and, with 0 as `one`, French and Portuguese (Brazil) |
| `one`, `few`, `many` | Polish and Russian (`few` is 2 to 4, 22 to 24 and so on; `many` is 0, 5 to 20, 25 to 30 and so on) |
| `other` | Chinese (both), Japanese and Korean |

`other` is required, and is also used for a count with a fraction (`1.5`) and when there is no
count. `zero` is optional, in any language: it is used for a count of 0 when the group has it,
for a text such as "Nobody Online". A language file translates only the forms its language uses,
such as `one`, `few` and `many` in `ru.lua`.

## Picking a language

The game's language is used by default. The player picks another one in the core's
[settings menu](./settings) (Language), and `NativeShop.SetLanguage(code)` picks one from script for
every resource's texts; `NativeShop.SetLanguage(nil)` goes back
to the game's. The choice is kept between sessions. What is open redraws in place at once, with no page turn, and every
resource gets the `language` event:

```lua
NativeShop.AddEventHandler("language", function(event)
    print("Texts now show in " .. event.language)
end)
```

`NativeShop.GetLanguage()` returns the code in use, and whether it was picked or is the game's,
which a stepper or list needs to show the choice:

```lua
local language, picked = NativeShop.GetLanguage()
local rightText = picked and language or "Game"
```

The game's own texts stay in the game's language: only resources' language files and the
core's [formats](./formatting) follow the pick. A font may lack the letters of a language the game isn't set to, such as Japanese in an
English game. The demos' Settings menu has a Language list that does this.

## Server scripts

A server script reads its resource's texts with `exports["native-shop"]:Translate(key, values?)`,
in the language of the `native_shop_language` convar (English by default), for text the server
shows itself, such as a kick message. For a callback's reasons and results, the server's
`NativeShop.GetText` and `NativeShop.GetGameText` mark a text for the player's client instead (see
[Server actions](/shop/menus/server-actions#texts-from-the-server)).
