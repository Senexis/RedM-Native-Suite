# Favorites & Manage

## Favorites

The Favor prompt sends the `favorite` event, with `favorite = true` to favor the focused emote or
`false` to unfavor it. Nothing changes until your resource sets the emote's `favorite` key: the
star and the Unfavor prompt show what it set, and the wheel starts each slot on its first
favorite.

The example keeps one favorite per slot in the player's storage:

```lua
local favorites = {} -- category -> emote id

NativeEmotes.AddEventHandler("favorite", function(event)
    local previous = favorites[event.category]
    if previous and NativeEmotes.GetEmote(previous) then
        NativeEmotes.GetEmote(previous):SetFavorite(false)
    end

    favorites[event.category] = event.favorite and event.emote.id or nil
    event.emote:SetFavorite(event.favorite)
    SaveFavorites(favorites) -- the player's storage, or your database
end)
```

Set `favoritable = false` on an emote to hide the Favor prompt for it, and `favoriteText` for
the prompt's own text.

## Manage

The wheel's Manage prompt closes the wheel and sends the `manage` event, for example to open
your own emote menu:

```lua
NativeEmotes.AddEventHandler("manage", function()
    OpenMyEmoteMenu()
end)
```

`NativeEmotes.GetWheel():SetManage(false)` hides the prompt. The example opens a native-shop menu:
a row per slot that names its favorite, the slot's emotes to
equip (put in the wheel) or unequip and to favor (marked with the wheel's star), and Gun Spinning
to turn it off or equip up to four tricks.
