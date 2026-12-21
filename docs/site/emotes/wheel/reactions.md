# People Around

The people around answering an emote is part of the example, not of `native-emotes`. The example's
`use` handler calls `Reactions.Answer(reaction, category)` (`client/reactions.lua`), with the kind
its emote list gives each kit emote. Copy it, or answer in your own way.

When the player uses an emote, the person they're locked on to, or else the nearest one in front
of them (within `Config.reactions.radius`), looks at them and answers in their own voice. Other players never answer.

What they say depends on the emote's kind, and on how often they've been met with it lately:

| Kind | Emotes | They answer |
| --- | --- | --- |
| `greet` | Greets, Blow Kiss, Beckon | a stranger's greeting, then a familiar one, then odd looks, then "cut that out" and they walk off |
| `taunt` | Taunts, sneering reactions (Slow Clap, Point and Laugh) | an insult, a worse one, a final warning, then a curse and they walk off |
| `threat` | Throat Slit, War Cry, Frighten and other threatening taunts, gun tricks | one of three, picked once per person: scared ("I don't want trouble", then they run far off), cursing back (an insult, a warning, then a fist fight), or squaring up (a last warning, then a fist fight); walk away after a warning and they leave it there |
| `praise` | Applause, Thanks, Nod | thanks, then puzzled, then they walk off |
| `jolly` | Dances, Air Banjo, Prospector Jig, Yeehaw, Jovial Laugh | cheering, then cheering again, then teasing, then they walk off |
| `weird` | Hissy Fit, Howl, Spooky, Spit, Hurl and other odd ones | "you're acting weird", then annoyed, then they walk off |
| `look` | Other actions and reactions | a look; after a few, annoyed, then they walk off |

A player holding a gun scares them: a taunt becomes a threat nobody squares up to, and anything else
gets "put that away", then fright, then running off. A person who runs off goes far and stays away.
A person answers again after `cooldownMs`, escalates when met again within `escalateWithinMs`, and
forgets after that.

```lua
-- example-emotes/config.lua
Config.reactions.threats = { scared = 50, curse = 30, brawl = 20 } -- how likely each is
Config.reactions.brawl = false -- nobody starts a fight
```

Only the world's own people fight, never one a resource spawned. An emote without a kind answers
as its slot's (greets greet, taunts taunt, the rest get a look), and `false` means nobody answers.
`Config.reactions.enabled = false` turns it all off, `escalateWithinMs = 0` turns escalation off
and `leave = false` keeps people where they are.
