# The Example's Briefing

`example-missioninfo` shows a mission on the screen: the mission's name, **MISSION** under it, its map card, what it is
about, **1-4 Players** and where it starts. The texts are the example's own, in its
`locales/en.lua`.

## The briefing

`/missioninfo` shows it, and hides it when it shows, with a sound (`show_info` from
`RDRO_COOP_Matchmaking_Sounds`). The lobby's panel stays hidden.

## The lobby

`/missioninfo lobby` shows the lobby's panel too:

1. The start timer, **Mission Start**, counts down from a minute (`countdownSeconds`); the lock
   timer, **Posse Locks**, runs out five seconds before it (`lockBeforeSeconds`).
2. The posse shows **1/4**: the player alone. The wallet and the ammo show too.
3. The example answers **Ready Up**: its text turns to **Not Ready**, the footer to **Waiting
   for the posse**, the posse to **2/4**, and the start timer drops to 10 seconds
   (`readyCountdownSeconds`) when more is left. Another press takes it back.
4. **View Profile** shows the player's name in the footer, as RedM has no profile screen.
5. When the start timer runs out, the screen closes, as the mission would start then. F8 prints
   why the screen closed, each time.

## Trying keys

`/missioninfo set <key> <value>` sets one key over the briefing until the screen closes, and
`/missioninfo clear <key>` gives one to native-missioninfo's default until then.
`/missioninfo reset <key>` gives a key back to the briefing's value. The value `long` writes a
long built-in text, as a chat line can't hold one.

The whole briefing is `client/briefing.lua`: copy what your server needs, and start the real
mission where the example closes the screen.
