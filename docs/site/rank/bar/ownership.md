# Who Owns the Bar

There is one rank bar, so there is one rank on it at a time. Whichever resource set the rank on the
bar owns it.

- The last resource to set a key (with any of `Set`, `Set<Key>`, `Update` or `SetFor`) owns the
  bar. Its own keys from before stay; another resource's keys go, so a key it didn't set shows
  its default.
- `NativeRank.Clear` puts the bar back on its defaults (rank 1, the player's name, an empty meter),
  and only acts on your own rank: on another resource's it returns `false`.
- `NativeRank.Get()` gives the rank on the bar, with `owner`, the resource that set it.
- When your resource stops, its rank goes and the bar is back on its defaults.

Most servers have one leveling system, so one resource sets the rank. A resource that shows a
rank of its own for a while, such as a role or a minigame, can set it and set the main rank again
when it is done.
