# Emotes

`NativeEmotes.AddEmote(definition)` adds one emote and returns its handle;
`NativeEmotes.AddEmotes(list)` adds several. An emote that can't be added prints a warning
saying why and returns `nil`.

Each key is a field the wheel shows while the emote is in its slot. Nothing is worked out from
anything else: the wheel shows what your resource set.

| Key | Type | Default | What the wheel shows |
| --- | --- | --- | --- |
| `id` | string | required | Nothing: unique within your resource. Another resource may use the same id. |
| `category` | string | required | Its slot: `"actions"`, `"taunts"`, `"reactions"` or `"greets"`. |
| `label` | text | the kit emote's name | The name in the wheel's center (`focusedPrimaryItemName`). |
| `description` | text | the kit emote's description | The line under the wheel while it is focused (`bottom_info_text`). |
| `image` | `{ dict, texture }` | an empty picture | The slot's picture (`main_dictionary`, `main_image`). |
| `emote` | string or hash | none | A kit emote (`KIT_EMOTE_*`): its name and description are the defaults above, and events carry it as `kit`. |
| `order` | number | the order added | Its place in the slot: lower first; equal orders keep the order added. |
| `disabled` | boolean or text | `false` | Shown, but using it does nothing. A text shows as its description. |
| `favorite` | boolean | `false` | The slot's star (`favoredIcon_Visible`) and the Favor prompt's Unfavor; the wheel starts the slot on its first favorite. |
| `favoritable` | boolean | `true` | `false` hides the Favor prompt while it is focused (`canFavorite`). |
| `favoriteVisible` | boolean | `nil` | Shows or hides the Favor prompt (`selectBehaviorFavorite_Visible`) apart from whether it works; `nil` follows `favoritable`. |
| `favoriteText` | text | the game's Favor or Unfavor | The Favor prompt's text while it is focused (`selectBehaviorFavorite_Text`). |
| `sample` | boolean | while it isn't disabled | The slot's button prompt (`sampleButtonVisible`). |
| `onUse` | function | none | Runs when it is used, with the use event. |

Every emote needs a name: its `label`, or a kit emote the game has a name for.

## Setting keys

Every key has its setter and getter, as every handle in the suite:

```lua
local wave = NativeEmotes.AddEmote({ ... })

wave:SetLabel("Big Wave")            -- wave:Set("label", "Big Wave")
wave:Set({ favorite = true, order = 1 })
wave:Update({ description = NativeEmotes.unset })
wave:Set("description", nil)         -- nil clears a key too
print(wave:GetFavorite())            -- wave:Get("favorite")
wave:Remove()
```

An open wheel shows the change at once. `NativeEmotes.GetEmote(id)`,
`NativeEmotes.GetEmotes(category?)` and `NativeEmotes.ClearEmotes()` work on your own emotes. A
resource's emotes go when it stops, and come back by themselves when `native-emotes` restarts.

## Texts

`label`, `description`, `favoriteText` and a `disabled` text take a plain string or
`NativeEmotes.GetGameText(key)` for one of the game's texts. Leave `label` and `description` out
of a kit emote to show the game's own: every `KIT_EMOTE_*` name is also its text key, and its
description is under `<name>_DESC` or `<name>_DESCRIPTION`.

## Pictures

`multiwheel_emotes` has a picture for every kit emote, named `EMOTE_*` (for example
`EMOTE_GREET_TIP_HAT` for `KIT_EMOTE_GREET_HAT_TIP_1`). Pictures from any other texture
dictionary load before the wheel opens.

## The shown emote

`NativeEmotes.GetShown(category)` gives the emote a slot shows now (its favorite, or the one the
player cycled to), its kit emote and whether it is usable:

```lua
local emote, kit, usable = NativeEmotes.GetShown("greets")
```

![The Greets slot focused: Greets, Flying Kiss, 2 of 18 in the wheel's center and Express your love. under it](/screenshots/emotes/slot-greets.webp)

::: details Other slots
![The Reactions slot focused: Reactions, Amazed, 1 of 28 in the wheel's center and Look on in awe. under it](/screenshots/emotes/slot-reactions.webp)

![The Taunts slot focused: Taunts, Best Shot, 1 of 21 in the wheel's center, with its description under it](/screenshots/emotes/slot-taunts.webp)
:::

`emote` is your own emote's handle, or `{ resource = ..., id = ... }` for another resource's.
