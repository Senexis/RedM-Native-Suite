# Player Actions

What the player does on the page arrives as an event with the handles it is about. The page
changes nothing by itself: set what changed, or call `event:Refuse(text)` to show why nothing
did. The text shows as the tooltip in red until the focus moves, or under the purchase page's
text.

```lua
NativeRewards.AddEventHandler("skip", function(event)
    local ok, reason = MyServer.BuyRanks(event.rank.number)
    if ok then
        -- set the ranks and rewards from what your server sends
    else
        event:Refuse(reason)
    end
end)
```

Each handler runs in a thread of its own, so it may wait for your server. Every event has `pass`.

| Event | When | Fields |
| --- | --- | --- |
| `claim` | The player used a reward's prompt while its `prompt` is `"claim"` | `pass`, `rank`, `reward` |
| `skip` | The player used a reward's prompt while its `prompt` is `"skip"` | `pass`, `rank`, `reward` |
| `buyVip` | The player used the purchase page's buy prompt | `pass` |

Only a prompt the page shows sends its event: a reward whose `prompt` is something else, or whose
`promptEnabled` is `false`, sends none, and neither does the buy prompt while `buyEnabled` is
`false`. A reward's `"buyVip"` prompt sends no event: on a VIP slot it follows the game's link to
the purchase page.

Each reward has one prompt, held on Accept: the focused reward's prompt
shows beside the page's Pass Info and Back prompts. Give each reward the prompt for what the player
can do with it: `"claim"` on a reward that is ready, `"buyVip"` only on a VIP reward the VIP track
would unlock, and `false` on one that is claimed or an empty slot. Only the focused reward's prompt
shows; the page hides the others' itself. A prompt you change while the page is open shows at
once; the page inserts that list's rows again, as the game's prompt reads a row only when it goes
in.

When your handler sets the pass's `vip` to `true` while the purchase page shows, the page moves on
to the welcome page. The claim sound plays when a handler sets a reward's
`owned` to `true` while the page is open, and the VIP sound when it sets `vip`.

Other events tell you what the player looks at; they need no answer:

| Event | Fields |
| --- | --- |
| `open` | `pass` |
| `close` | `pass`, `reason`: `"back"`, `"script"`, `"interrupt"`, `"disabled"`, `"ended"` (the pass was cleared while it was open) or `"stopped"` |
| `focus` | `pass`, and `rank` and `reward` for the focused reward (none when nothing is focused) |
| `page` | `pass`, `page`: the season page's page, from 1 |
| `info` | `pass`, `page`: the VIP page that shows, `"purchase"`, `"welcome"` or `"info"` |
| `start` | `native-rewards` started again: set your pass and tile again |

`NativeRewards.AddEventHandler` returns a function that stops listening.
