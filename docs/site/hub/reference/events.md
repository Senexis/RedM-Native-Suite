# Events

Listen with `NativeHub.AddEventHandler(name, handler)` on the client. Each handler gets the event in
a thread of its own.

| Event | When | Fields |
| --- | --- | --- |
| `open` | A page opened, by `Open` or by the game (the hub's coupons tile, the pause menu) | `page`: `"hub"` or `"coupons"` |
| `close` | A page closed | `page`, `reason`: `"back"`, `"script"`, `"interrupt"`, `"disabled"` or `"stopped"` |
| `focus` | A coupon has the focus on the coupons page | `coupon` |
| `use` | A coupon's hold prompt was held; not sent when its `prompt` is `false` or its `promptEnabled` is `false` | `coupon` |
| `start` | `native-hub` started again: set your tile and coupons again | none |

`coupon` is the coupon's handle. Every resource that listens hears the pages' events, not only the
one that opened a page.

```lua
NativeHub.AddEventHandler("use", function(event)
    print(("Used %s"):format(event.coupon:GetName()))
end)
```
