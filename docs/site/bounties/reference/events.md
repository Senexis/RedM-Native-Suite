# Events

Listen with `NativeBounties.AddEventHandler(name, handler, options)`, which returns a function
that stops listening. A handler hears the browses its resource opened; with
`{ allResources = true }` it hears every resource's.

| Event | Fields | When |
| --- | --- | --- |
| `focus` | `slot`, `poster` | The focus moved: Next, Previous, `SetFocus`, opening, or the focused slot emptied. Both are `nil` when no slot shows anything. |
| `pick` | `slot`, `poster` | The player used **Choose Bounty Poster**. |
| `read` | `slot`, `poster` | The player used **Read**. |
| `change` | `slot`, `poster`, `direction` | The player used **Change Poster**: `direction` is `"up"` or `"down"`. |
| `legendary` | `slot`, `poster` | The player used **Legendary Bounties**. |
| `close` | `reason`, `slot`, `poster` | The prompts closed: `reason` is `"exit"` (the player), `"stopped"` (a resource stopped), or the reason your resource gave `NativeBounties.Close(reason)`, `"script"` when it gave none. |
| `start` | none | native-bounties started again. Your API has given it the keys you set and your `Show` first. |

`poster` is the focused slot's handle: its wanted poster, legendary poster or advert, whichever
shows. Nothing on the board changes until a handler changes it:

```lua
NativeBounties.AddEventHandler("pick", function(event)
    if not event.poster then return end

    NativeBounties.Close("pick")
    event.poster:SetVisible(false)
end)
```
