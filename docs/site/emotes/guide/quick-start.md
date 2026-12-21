# Quick Start

## A first emote

```lua
-- fxmanifest.lua
dependency "native-emotes"
client_script "@native-emotes/client/api.lua"
client_script "client.lua"
```

```lua
-- client.lua

-- A kit emote: the game has its name, description and picture
NativeEmotes.AddEmote({
    id = "hat_tip",
    category = "greets",
    emote = "KIT_EMOTE_GREET_HAT_TIP_1",
    image = { "multiwheel_emotes", "EMOTE_GREET_TIP_HAT" },
})

-- Anything else: its own texts, and a handler
NativeEmotes.AddEmote({
    id = "sit",
    category = "actions",
    label = "Sit Down",
    description = "Sit on the ground.",
    image = { "multiwheel_emotes", "EMOTE_ACTION_LISTEN_1" },
    onUse = function(event)
        TaskStartScenarioInPlaceHash(PlayerPedId(), `WORLD_HUMAN_SIT_GROUND`, -1, true, 0, -1.0, false)
    end,
})
```

The player holds the game's emote control to open the wheel, points at a slot, cycles through
its emotes and lets go to use the one shown.

## Playing it

Using an emote plays nothing by itself: the `use` event says which emote and its kit emote, and
your resource plays it with the game's emote task:

```lua
-- The emote type of each slot's kit emotes (eEmoteType)
local EMOTE_TYPES = { reactions = 0, actions = 1, taunts = 2, greets = 3 }

NativeEmotes.AddEventHandler("use", function(event)
    if not event.kit or event.equipped then return end -- the game plays an equipped one itself

    -- The whole body (playback mode 2), until the player moves off
    TaskPlayEmoteWithHash(PlayerPedId(), EMOTE_TYPES[event.category], 2, event.kit, false, true, false, false, false)
end)
```

See [Kit Emotes](/emotes/wheel/kit-emotes) for playing on the upper body while the player walks,
and for handing the slots to the game's own buttons.

## Favorites

The Favor prompt sends `favorite`; set it to show it:

```lua
NativeEmotes.AddEventHandler("favorite", function(event)
    event.emote:SetFavorite(event.favorite)
end)
```

Keep one favorite per slot, and save it where your server keeps player data; see
[Favorites & Manage](/emotes/wheel/favorites).

## Where to go next

- [Emotes](/emotes/wheel/emotes) for every key of an emote.
- [The Wheel & Slots](/emotes/wheel/slots) for every other field the wheel shows.
- [Events](/emotes/reference/events) for everything the wheel tells your resource.
