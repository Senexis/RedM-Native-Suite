# Texts & Translations

A suite-style resource never puts its own words in code. It reads the game's texts by key where
the game has them, and keeps the rest in its own language files, so every text follows the
player's [language](/lib/guide/languages).

## Language files

Your resource keeps its texts in a `locales/` folder, one file per language, as every suite
resource does. The format is the shop's: see
[Translations](/shop/guide/translations#language-files) for the file layout, the language codes,
the English fallback and plural groups. List the files in your manifest:

```lua
files {
    "locales/*.lua",
}
```

## Reading texts

| Call | Gives |
| --- | --- |
| `NativeLib.Text.Translate(key, values?)` | One of your texts now, as a string, with its `{name}` placeholders filled. |
| `NativeLib.Text.GetText(key, values?, resource?)` | A text value that reads the text each time it shows, so it follows a language change. |
| `NativeLib.Text.GetGameText(key)` | A text value for one of the game's own texts, by its text key. |
| `NativeLib.Text.GetGameString(key, fallback?)` | One of the game's texts now, as a string. |
| `NativeLib.Text.ToString(value)` | What any text reads as now: a string, a number, a game text, one of your texts or a [format](/lib/reference/api/texts#nativelib-format). |

```lua
local Text <const> = NativeLib.Text

-- locales/en.lua: return { wheel = { title = "Emotes", count = { one = "{count} emote", other = "{count} emotes" } } }
local title = Text.Translate("wheel.title")
local count = Text.GetText("wheel.count", { count = #emotes })
local back = Text.GetGameText("IB_BACK")

print(Text.ToString(count)) -- "3 emotes", in the player's language
```

Hand a text value, not a string, to anything that stays on screen, so it changes along with the
player's language.

## Numbers

`NativeLib.Format` writes numbers the way the player reads them: `Number`, `Money`, `Distance`,
`Speed`, `Weight`, `Temperature`, `Time`, `Percent`, `Duration`, `Timer` and `Ago`, in the
player's language and [units](/lib/guide/languages#units). `NativeLib.Format.Create(kind, value)`
makes a format value that is written when it shows, for text that stays on screen.
`NativeLib.Format.GetTypingUnit(kind)` gives the unit a player types a number in: the small unit
of the units in use (meters or feet, kilometers or miles an hour, kilograms or pounds, degrees
Celsius or Fahrenheit), whole percents, dollars or seconds, and
`NativeLib.Format.ParseNumber(text)` reads back a number the player typed in any language.
For the game's money fields, which show dollars and cents apart, `NativeLib.Format.ToCents`,
`SplitMoney` and `SplitMoneyTexts` round an amount the way `Money` does.

```lua
local Format <const> = NativeLib.Format

print(Format.Money(12.5))        -- "$12.50"
print(Format.Distance(1500))     -- "1.5 km", or in miles for a player on imperial units
print(Format.Timer(245))         -- "4:05"
```

See [Texts & Formats](/lib/reference/api/texts) for every call.
