# Checks & Results

A row's tooltip is where the shop tells the player why something can't be done, what just
happened when they pressed a prompt, and how long until they can press it again. You give the
reason, the result or the cooldown; the core colors it, shows it on the right row and clears it
again at the right time.

```lua
{
    id = "beans",
    label = "Canned Beans",
    enabled = stock > 0,
    reason = "Sold out until Monday", -- the tooltip, in red, while enabled is false
    tooltip = "Restocked every Monday",
    onSelect = function(event)
        if not buyOnServer("beans") then return false, "Not enough money" end -- red, with the error sound

        return true, "Bought" -- shown as is
    end,
}
```

## Why a row is disabled

A row with `enabled = false` grays out, and Select, Option and Toggle do nothing. Give it a
`reason` and that shows in red as its tooltip while it is disabled; once `enabled` is true again,
its own `tooltip` is back. Without a reason, a disabled row keeps its own tooltip.

```lua
item:Update({ enabled = false, reason = "Closed until Monday" })
item:Update({ enabled = true })
```

A grayed prompt can say why too. Its `reason` is the row's tooltip while the prompt is grayed out,
and the row's other prompts keep working:

```lua
prompts = {
    select = { label = "Ring", enabled = false, reason = "The bell is broken" },
    option = "Look",
}
```

The tooltip shows one reason, the first of:

1. A denied [permission](./permissions) of the row, its menu or one of its prompts.
2. A row that leads to a resource that is not started.
3. The progress of a [busy](./busy) row with no right text of its own, once it has one.
4. The countdown of a [cooldown](#cooldowns) on the row.
5. The row's [result](#results), if it has one.
6. The row's own `reason`, while it sets `enabled = false`.
7. The reason of its chosen [option](#options-that-can-t-be-used).
8. The `reason` of one of its grayed prompts.

A reason is shown in red unless it starts with a color of its own, such as `~COLOR_YELLOW~`.

## Options that can't be used

A stepper option can be a table instead of a text, with a `permission` or `enabled = false` and a
`reason`. The player can still step to it, but while it is chosen the stepper's text and arrows
gray out, Select, Option and Toggle do nothing, and the tooltip says why. Left and right keep
working, so the player can step away again.

```lua
NativeShop.SetPermission("storm", { allowed = false, reason = "Admins only" })

{
    label = "Weather",
    options = {
        "Sunny",
        "Rain",
        { label = "Storm", permission = "storm" },                        -- tooltip "Admins only"
        { label = "Snow", enabled = false, reason = "Too warm for snow" }, -- tooltip "Too warm for snow"
    },
    onSelect = function(event) ... end, -- not run while Storm or Snow is chosen
}
```

| Key | Type | Notes |
| --- | --- | --- |
| `label` | text | Required. What the stepper shows, and `event.option` in `onChange`. |
| `permission` | string | A [permission](./permissions); while it is denied, the option can't be used and the tooltip is the permission's reason. |
| `enabled` | bool | `false` keeps the option from use. |
| `reason` | text | The tooltip, in red, while `enabled` is false. |
| `description`, `tooltip`, `prompts` | | Shown in place of the row's while the option is chosen; see [Option details](./values#option-details). |

## Results

A result is a short line a row shows as its tooltip after something was done on it: as it is
when it worked, and in red with the shop's error sound when it did not. A handler of a row shows
one by returning `ok` and a text:

```lua
onSelect = function(event)
    if not hasMoney() then return false, "Not enough money" end

    buy()
    return true, "Bought"
end,
```

An input row's `validate` function answers the same way, see [Checks](./values#checks).
Returning `false` without a text shows "Something went wrong." in the player's language. Returning
`true` without a text, or nothing at all, shows nothing. Every handler of a row can do this:
prompts, `onChange`, `onAdjust` and the rest.

To show a result from anywhere else, such as when your server answers later, use the item's
handle:

```lua
item:ShowResult(true, "Saved")       -- as is
item:ShowResult(false, "Disk full")  -- in red, with the error sound
item:ShowResult(false)               -- "Something went wrong."
item:ClearResult()                   -- the row's own tooltip again
```

On a value row, a handler that returns `false` also puts the value back, see
[Value rows](./values#the-value). When the reason is that of a server call that failed or got no
answer, the prompt that made the call becomes Retry, see [Server actions](./server-actions#retry).

A result stays until the player leaves the menu, presses a prompt on the row again or moves its
value, so each press starts clean. The Search, Filter and Sort rows also drop theirs when the
search, filter or sort changes some other way (from script, Reset, or a search turning Sort to
Relevance). Only the menu on screen shows results: one for a menu the player has already left is
dropped, as when they moved on before your server answered.
`item:ShowResult` returns whether the result shows.

Use a result, not [`NativeShop.Notify`](/shop/features/extras#notices), for anything the player did in
the shop: the game holds feed notices back until the shop closes, so a notice would show only
after the player has left.

## Cooldowns

A cooldown keeps a row, or one of its prompts, from being used again for a while. Its prompts
gray out, and the row's tooltip counts down in red, "Wait 5 s before trying again.", until they
work again.

```lua
{
    label = "Ring the Bell",
    cooldown = 10000, -- every prompt on the row waits 10 seconds after one was used
    onSelect = ringBell,
},
{
    label = "Horse",
    prompts = {
        select = "Ride",
        option = { label = "Whistle", cooldown = 5000 }, -- only Whistle waits; Ride still works
    },
    ...
}
```

- A row's `cooldown` (milliseconds) covers every prompt that acts on the row: Select, Option,
  Toggle, Info, Modify and [key and extra prompts](./prompts#key-prompts). Adjust and Back are never
  held up, and neither are the shop's own switches of a price's [currency](./details#gold) or a
  details view.
- A prompt's `cooldown` covers that prompt only. In a menu's `prompts`, every row gets its own.
- A press starts the cooldown. A press that fails, whose handler returns `false` or raises an
  error, gives it back, so the player can try again at once.
- Cooldowns outlive the menu and the shop: leaving and coming back doesn't end them. They end
  when the resource that owns the menu restarts.

Start, read and end one from script with the item's handle:

```lua
item:StartCooldown(30000)           -- every prompt that acts on the row, for 30 seconds; a longer one running stays
item:StartCooldown(5000, "option")  -- Option only
item:GetCooldown("select")          -- the milliseconds Select still waits, 0 when it doesn't
item:GetCooldown()                  -- the longest wait on the row
item:ClearCooldown()                -- every cooldown on the row ends now
item:ClearCooldown("option")        -- Option's only
```

::: warning The server decides
A cooldown is what the player sees; a player can still call your server directly. Keep the real
limit on the server with a callback's `rateLimit`. A [server action](./server-actions) that the
server refuses for its `rateLimit` grays Select out on its row for as long as the server says,
with the same countdown, so the two agree. The refusal plays the error sound but isn't kept as
the row's result, so the row's own tooltip is back once the countdown ends.
:::

## When a handler fails

A handler of a row that raises an error never fails in silence. The error is printed with the
resource, menu, item and handler, the player hears the shop's error sound, and the row says
"Something went wrong." in red until they press it again or leave the menu. A value row's change
goes back too. Nothing is left busy: its prompts work again right away.

The same happens for an `items` builder that fails, with "This menu could not be opened." on the
row that opens it; see [When a builder fails](./navigation#when-a-builder-fails).
