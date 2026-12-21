# Value Rows

A value row holds one value, shows it on the right and lets the player change it: a list of
[options](./adjustables#options), a number range, a toggle or a typed input. The core keeps the
value, draws it, checks it and runs `onChange` when it changes, so your code only reacts.

```lua
items = {
    { id = "god", label = "God Mode", toggle = true, onChange = function(event) setGodMode(event.value) end },
    { id = "speed", label = "Speed", range = { min = 0.5, max = 3, step = 0.5, format = "{value}x" }, value = 1 },
    { id = "name", label = "Name", input = { title = "Horse Name", maxLength = 20, required = true } },
    { id = "spot", label = "Teleport", input = { placeholder = "x, y, z" }, validate = "coords" },
}
```

![The admin menu's World page: Weather, Time and Wind option rows reading Natural, Freeze Time On, and Player Blips and Player Names Off](/screenshots/shop/values-steppers.webp)

A row has one value: the first of `options`, `range`, `toggle` and `input` it sets. In
[debug mode](/shop/guide/debugging) a row that sets more than one, or a palette or quantity with them,
logs a warning.

## The value

`value` holds the row's value, for every kind:

| Kind | `value` | Shows as | Changed with |
| --- | --- | --- | --- |
| `options` | the chosen option, 1-based | the option's label | left and right, or [Type](#typing-a-value) on long lists |
| `range` | a number, `min` by default | the number in its `format` | left and right, or [Type](#typing-a-value) |
| `toggle` | `true` or `false` (default) | On or Off | Select, left and right |
| `input` | a text or a number, none by default | what was typed, as the right text | Select, then the keyboard |

Read it with `item:Get("value")` and set it with `item:Set("value", ...)` or `item:Update`; the
row updates while it shows. Every event of a value row carries `event.value`, and a change runs
`onChange` (the item's, else the menu's) and the `change` [event](/shop/reference/events) with:

- `value`: the new value. An input with `validate = "coords"` hands over a `vector3`, or a
  `vector4` when a heading was typed.
- `previous`: the value before.
- `text`: what the row shows now, on a range or toggle; what the player typed, on an input.

To keep the value in your own data instead, [bind](./bound#two-way-binding) the row to a store
key: `bind = "godMode"` shows the store's value and writes the player's changes into it.

A change shows on the row at once, before `onChange` has done anything. When `onChange` returns
`false` (with a reason to show as a [result](./results#results)) or raises an error, the value goes
back by itself to what it was before the change, and `change` fires again with
`rolledBack = true`, so a [bound](./bound) store follows. `onChange` may wait, for a server for
example: the row keeps the new value until the answer comes.

```lua
{ id = "lamp", label = "Lamp", toggle = true, onChange = function(event)
    return NativeShop.Request("setLamp", event.value) -- false and a reason puts the toggle back
end }
```

If the player changes the row again before the answer, a refusal leaves the newer value alone;
should the newer change be refused too, the row goes back to the value before both. A call that
failed or got no answer also turns Select into Retry, whether the change came from Select or from left and right; see
[Server actions](./server-actions#retry). On every value row, `serverAction` does this
without a handler.

A disabled value row (`enabled = false`) keeps its value: its arrows gray out, left and right do
nothing and Adjust grays out, unless the row has an `onAdjust`.

## Defaults & Restore Default

`default` is the value a row goes back to. A row with a `default` and no `value` starts on it, and
it knows whether the player changed it: every event of the row carries `event.changed` (`true`
while the value differs from the default), and `item:IsChanged()` reads the same.

While the value differs from its default, Option reads the game's **Restore Default** and puts the
default back. That runs as any change: the "before" `change` handlers can keep the value, then
`onChange` and `change` run with `event.reset = true`, and a refused reset rolls back.

```lua
{ id = "speed", label = "Speed", range = { min = 0.5, max = 3, step = 0.5 }, default = 1, onChange = function(event)
    setSpeed(event.value) -- event.reset is true after Restore Default
end }
```

Restore Default shows only where Option is free: not when the row or the menu has an `onOption`,
or the row, its chosen option or the menu sets `prompts.option`. A disabled row grays it out.

From script, `item:Reset()` resets one row and `menu:ResetValues()` every row of the menu with a
default; both run the same change and return whether, or how many, rows changed. A Reset All row is
one line:

```lua
{ id = "reset", label = "Reset All", onSelect = function(event) event.menu:ResetValues() end }
```

## Remembered values

`remember` keeps a row's value after the shop closes, so the player finds it as they left it,
without a store of your own:

| `remember` | Kept |
| --- | --- |
| `true` or `"session"` | in the core, for the game session: across closing and reopening, and restarts of your resource |
| `"kvp"` | saved in the core's KVP on the player's machine: across reconnects and restarts too |

Set it on a menu to apply to every value row of the menu; a row's own `remember` (`false` too)
wins. The value a row is defined with is only its first one: once the row has a remembered value,
every new definition of it (a rebuild, a `Refresh`, a resource restart) starts on that value.
Changes from script (`item:Set("value", ...)`) are remembered too. A remembered value that no
longer fits the row, such as a number on a row that became a toggle, is ignored.

```lua
{ id = "mode", label = "Mode", options = { "Normal", "Noclip", "God" }, default = 1, remember = true,
  onSelect = function(event) setMode(event.value) end }
```

Remembered values are kept per menu id and item id, so give such rows an `id`. Use `remember` or a
[bound](./bound) store for a row's value, not both: the store's value wins whenever it changes.

## Toggles

```lua
{ id = "lights", label = "Lights", toggle = true, value = true }
{ id = "names", label = "Names", toggle = { on = "Shown", off = "Hidden" } }
```

A toggle shows the game's On or Off in the stepper's place, or the texts you give it. Select
flips it, and its label says what it does: Enable or Disable. Left and right flip it too. On a
toggle row Select only flips the value; `onSelect` does not run.

![The admin menu's Toggles page on its Horse tab: God Mode and Full Bars read On, the other toggles Off](/screenshots/shop/values-toggles.webp)

## Ranges

```lua
{
    id = "radius",
    label = "Radius",
    range = { min = 10, max = 500, step = 10, format = "distance" },
    value = 50,
}
```

| Key | Type | Notes |
| --- | --- | --- |
| `min`, `max` | number | Required. The lowest and highest value; `max` is not below `min`. |
| `step` | number | How far left and right move it; above 0, 1 by default. |
| `decimals` | int | The decimals shown, 0 to 6; by default those of `step` (or `min`). |
| `format` | text or format kind | How the number reads: a text with `{value}`, such as `"{value}x"`, or one of `"number"`, `"percent"`, `"money"`, `"weight"`, `"distance"`, `"speed"`, `"temperature"`, `"duration"`. |

A format kind reads the value as [NativeShop.Format...](/shop/guide/formatting) does, in the player's
language and units: meters for `distance`, meters per second for `speed`, kilograms for `weight`,
degrees Celsius for `temperature`, seconds for `duration`, dollars for `money` and a fraction
(0.25 for 25%) for `percent`. The value always snaps to a step. It stops at the ends unless the
item sets `wrap = true`.

Select types a number straight in; see [Typing a value](#typing-a-value).

A range is not a [quantity](./items#quantity): a quantity multiplies the price and shows in the
label as "3x", while a range is a setting. Both step the same way.

## Inputs

```lua
{
    id = "bounty",
    label = "Bounty",
    input = { title = "Bounty", description = "In dollars", min = 1, max = 1000 },
    validate = "integer",
}
```

Select (labeled Edit) shows the game's keyboard (the game hides the shop while it is up), with
the row's value already typed. What the player types is trimmed and checked; once it passes, it becomes the row's value,
shows as its right text and `onChange` runs. When it does not pass, the row's tooltip says why in
red, with the shop's error sound, and the value stays. Canceling the keyboard changes nothing.

| `input` key | Type | Notes |
| --- | --- | --- |
| `title` | text | The keyboard's title; the row's label by default. |
| `description` | text | The keyboard's description. The game shows it on consoles only, not on PC. |
| `placeholder` | text | The right text while nothing is typed. |
| `maxLength` | int | The most characters the keyboard takes, 1 to 255 (60 by default). |
| `type` | string | The keyboard's text type, as [NativeShop.ShowKeyboard](/shop/features/extras#keyboard) takes it. `"numeric"` also checks for a number. |
| `min`, `max` | number | The numbers a number input allows. |
| `required` | bool | Refuses an empty text. Without it, typing nothing clears the value. |

Input rows show their value as the right text, so they use the `text` [style](./styles).

### Checks

`validate` picks what the text must be:

| `validate` | Passes | Value |
| --- | --- | --- |
| `"integer"` | a whole number within `min` and `max` | the number |
| `"number"` | any number within `min` and `max` | the number |
| `"coords"` | three or four numbers, split by commas or spaces, optionally in `vector3( )` | the text, written out evenly; `event.value` is a vector |
| a function | what it does not refuse | the text |

A function gets the row's event, with what was typed as `event.value`. It answers as a
[check](./results): return `false` and a reason to refuse, and anything else to keep the text.
It may wait, such as to ask your server; the row is [busy](./busy) meanwhile.

```lua
validate = function(event)
    if #event.value < 3 then return false, "Use 3 letters or more." end
    if not isNameFree(event.value) then return false, "That name is taken." end
end,
```

The core's own reasons ("Enter a whole number.", "Enter a number from 1 to 10.") read in the
player's language.

## Option details

An option table can carry its own `description`, `tooltip` and `prompts`. While it is chosen they
show in place of the row's, so each choice explains itself:

```lua
{
    label = "Weather",
    description = "Changes the weather for everyone.",
    options = {
        { label = "Sunny", description = "Clear skies.", tooltip = "Warm" },
        { label = "Storm", description = "Rain, thunder and wind.", prompts = { select = "Summon" } },
        "Fog", -- shows the row's own description
    },
}
```

Option tables also take `permission`, `enabled` and `reason`, see
[Checks & Results](./results#options-that-can-t-be-used).

## Typing a value

A range row, and an options row with 10 options or more, gets a Type prompt that opens the game's
keyboard, to jump straight to a value instead of stepping to it:

- On a range, the player types a number. The keyboard starts with the value now, and its
  description says the range ("Enter a number from 0 to 500."), though the game shows that only
  on consoles; on PC the player sees the range once a number outside it is refused. The number is read in the player's
  language (a decimal comma works too), snapped to a step, and refused with a reason on the
  row's tooltip when it is outside the range. A format kind is typed in its unit as the player
  reads it: whole percents for `percent` (35 for 0.35), meters or feet for `distance`,
  kilometers or miles an hour for `speed`, kilograms or pounds for `weight`, degrees Celsius or
  Fahrenheit for `temperature`, seconds for `duration` and dollars for `money`.
- On options, the player types an option's name, its start or any part of it, or its number in
  the list. A whole name wins over a part of one ("Storm" over "Sandstorm"), and case doesn't
  matter. When nothing matches, the tooltip says so.

The value then changes as left and right would change it: the "before" change handlers can keep
the old one, and `onChange` runs. Canceling the keyboard, or typing nothing, changes nothing.

Type uses Select when Select does nothing else on the row (no `onSelect`, `opens`, picker or
`prompts.select`). Otherwise it moves to Option, as long as Option is free too (no `onOption`, no
`prompts.option`, and no `default` to restore). With neither free, the row has no Type prompt.

`typeIn` on a row, or on a menu for all its rows, turns it on or off: `true` gives Type to an
options row of any length, `false` takes it away from a range. Server owners change how many options
a list needs in [`Config.typeInOptions`](/shop/reference/configuration).

```lua
{ id = "hour", label = "Hour", range = { min = 0, max = 23 }, typeIn = false } -- left and right only
{ id = "size", label = "Size", options = { "Small", "Medium", "Large" }, typeIn = true }
```

## Debounce

`debounce` (in ms, 0 to 60000) holds a row's `onChange` until the player has stopped changing its value for
that long, so stepping through a long range runs one change instead of one per step:

```lua
{ id = "time", label = "Hour", range = { min = 0, max = 23 }, debounce = 300, onChange = function(event)
    setClock(event.value) -- once the player stops, with previous from before the first step
end }
```

The held change runs at once when the player leaves the row, the menu or the shop. It works on
every value a row steps: options, ranges, toggles, palettes, sliders and quantities.
