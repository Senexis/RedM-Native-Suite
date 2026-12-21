# The Bounty Line

The bounty line shows under the cash at the top right of the screen: red text on a black ink
stroke. It's a handle like the messages:

| Key | Shows | Value | Default |
| --- | --- | --- | --- |
| `visible` | Whether the line shows | `true` or `false` | `false` |
| `text` | The red text | A string or a [text value](/lib/building/texts) | Empty |

```lua
local bounty = NativeWanted.GetBounty()

bounty:Update({ visible = true, text = "$12.50" })
Wait(10000)
bounty:SetVisible(false)
```

![The WITNESS message with the line Investigating, and under it the bounty line: $25.00 in red on a black ink stroke](/screenshots/wanted/bounty-line.webp)

The line shows the text as given: format the amount yourself. The ink, color and font are the game's.

`/wanted bountyline [dollars|off]` in example-wanted shows it with an amount, the config's
`bountyDollars` by default, or hides it.
