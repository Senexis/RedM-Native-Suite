# Events

Listen with `NativeDeath.AddEventHandler(name, handler)`, which returns a function that stops
listening. Every resource that listens to a prompt's event hears it.

| Event | Fields | When |
| --- | --- | --- |
| `respawn` | `name`, `screen`, `prompt` | Respawn was held until it filled, or filled by itself. |
| `switchRespawn` | `name`, `screen`, `prompt` | Toggle Respawn was pressed. |
| `parley` | `name`, `screen`, `prompt` | Parley was held until it filled. |
| `pressCharges` | `name`, `screen`, `prompt` | Press Charges was held until it filled. |
| `feud` | `name`, `screen`, `prompt` | Feud was held until it filled. |
| `start` | none | native-death started again. Your API has given it the keys you set first. |

`screen` is the screen's handle and `prompt` the prompt's, so a handler can change either:

```lua
NativeDeath.AddEventHandler("respawn", function(event)
    -- bring the player back, then
    event.screen:SetVisible(false)
    event.prompt:SetVisible(false)
end)
```

An event changes nothing by itself: when nothing answers, the screen and the prompt stay as
they are.
