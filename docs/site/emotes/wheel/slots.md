# The Wheel & Slots

Every field of the wheel that isn't an emote's has a setter on the wheel's handle or a slot's.
Unset (nil), a field shows what the game's wheel shows. The last resource to set a key wins; when
it stops, the key goes back to nil.

![The wheel's four numbered slots around Actions, Air Banjo, 1 of 52, with the emote's line Strum your strings. under it](/screenshots/emotes/wheel-focus.webp)

```lua
local wheel = NativeEmotes.GetWheel()
local taunts = NativeEmotes.GetSlot("taunts")

wheel:SetHint("Pick an emote, then let go.")
taunts:Set({
    name = "Insults",
    emptyLabel = "No Taunts",
    emptyText = "Buy taunts at the general store.",
})
taunts:SetCycler(nil) -- back to the wheel's
```

Both take `Set(key, value)`, `Set<Key>(value)`, `Set(table)`, `Update(table)`, `Get(key)` and
`Get<Key>()`. `Get` gives what your resource set.

## The wheel

| Key | Field | Unset |
| --- | --- | --- |
| `manage` | `canOpenManageEmotes`: the Manage prompt | shown (a disabled one sends events and sounds while held, so `false` also stops the `manage` event) |
| `hint` | `bottom_info_text` while no slot is focused | the game's "Focus an Emote", or "No Emotes" while every slot is empty |

## A slot

| Key | Field | Unset |
| --- | --- | --- |
| `name` | `center_display_slot.focusedSlotName` while it is focused | the game's name (Actions, Taunts, Reactions, Greets) |
| `emptyImage` | `main_dictionary`, `main_image` while it is empty | an empty picture |
| `emptyLabel` | `center_display_slot.focusedPrimaryItemName` while it is empty | the game's "Empty" |
| `emptyText` | `bottom_info_text` while it is empty and focused | the game's "No Emote in this slot" |
| `cycler` | `slotCyclerVisible`: the cycle prompt | shown while it is focused and holds two or more |
| `counter` | `center_display_slot.focusedEntryCount` while it is focused | "1 of 3" |
| `counterVisible` | `center_display_slot.focusedEntryCountVisible` | shown while it holds an emote |
| `labelVisible` | `center_display_slot.focusedPrimaryItemVisible` | shown while it holds an emote |

The shown emote's own fields (its picture, star, button prompt and Favor prompt) are
[the emote's keys](./emotes).
