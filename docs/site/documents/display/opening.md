# Opening & Closing

```lua
local opened, reason = NativeDocuments.Open(document, {
    -- entity = myProp,        -- hold or draw on a prop of yours instead (a poster needs it)
    read = true,               -- false: Back does nothing, it stays until closed
    interrupts = { combat = false }, -- over the resource's interrupts; false turns every check off
    onClose = function(event)
        print(event.reason, event.shown)
    end,
})
```

The player takes the document out: the journal through its item interaction,
which makes the prop, opens it and frames it. The game makes a newspaper's prop only for an edition
in the satchel, so the resource makes `p_cs_newspaper_02x` itself and has the player hold it in
the reading pose; no inventory item is needed, and the prop is deleted when the newspaper closes.
The document shows once the player holds it. Without `read`, the player still holds it, but Back
does nothing and no interrupts are checked.

`entity` is a prop you made: a journal (`s_playerjournal01x`) or newspaper (`p_cs_newspaper_02x`)
model, as the game draws only on those. While the player reads, the player holds it in the same
pose; with `read = false` the resource only draws on it, and opening, posing and lighting it are
up to you. The resource never deletes it.

A journal or newspaper opens only in the player's hand, so `Open` has no `coords` or `heading`: a
prop laid on the ground shows its closed or folded model. A [poster](./poster) is never held or
read: it needs `entity`, and `read` and the interrupts don't apply to it.

`Open` returns the document's handle, or `false` and a `reason`:

| `reason` | Means |
| --- | --- |
| `"busy"` | Another document is open, whichever resource opened it. |
| `"bad document"` | No table, or a kind, paper, edition or poster that doesn't exist. |
| `"bad place"` | `entity` is no entity that exists, or a poster has no `entity` or one that isn't a poster prop. |
| `"error"` | `native-documents` gave no answer. |
| `"disabled"` | A resource turned the suite's UIs [off](/lib/guide/interrupts#turning-every-ui-off). |
| `"stopped"` | `native-documents` isn't running. |
| an interrupt's name | One of the [interrupts](/documents/reference/configuration#library-settings) holds. The player is told why. |

## Changing an open document

The handle takes every setter form the suite's handles take. Each change replaces that key and
draws the document again once its new pictures have loaded; the kind stays as it opened.

```lua
opened:SetTop({ takes = { 40, 80 } })   -- or opened:Set("top", { ... })
opened:Update({ edition = 5, articles = { "D_UTP2" } }) -- a newspaper
print(opened:GetKind(), opened:GetObject())
opened:Close()                          -- or check opened:IsOpen()
```

Every method is in [the Document handle](/documents/reference/api/native-documents#document). `nil` as
a value reads as `false`, which empties a part. A journal's `page` and its `toggle`'s `shown` follow
the player, so `Get` gives what is on screen.

## Closing

Back puts away a document the player reads: the journal goes back in the satchel, the newspaper
folds up, and the document closes once that ends. `NativeDocuments.Close()` closes the one your
resource opened the same way, and `NativeDocuments.IsOpen()` tells whether any is open. A document
goes at once when the resource that opened it stops.

| Reason | Means |
| --- | --- |
| `"player"` | The player pressed Back, or put the document away some other way. |
| `"script"` | `Close()`. |
| `"disabled"` | A resource turned the suite's UIs off. |
| `"error"` | Its assets didn't load in `Config.loadTimeoutMs`, its flow block failed, or the player didn't take it out in `Config.showTimeoutMs`. |
| `"stop"` | `native-documents` stopped. When the resource that opened the document stops, it closes with `"stop"` and `onClose` isn't called. |
| an interrupt's name | An interrupt started while the player read. |

`event.shown` says whether it got on screen at all.
