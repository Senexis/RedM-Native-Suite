# Kit Emotes

A kit emote is one of the game's own emotes. Give an emote one with its `emote` key: the wheel
shows the game's name and description for it, and the `use`, `cycle` and other events carry it
as `kit`. Your resource plays it.

## Names

The game's emote names are the `KIT_EMOTE_*` items:

| Names | Category |
| --- | --- |
| `KIT_EMOTE_ACTION_*`, `KIT_EMOTE_DANCE_*` | `actions` |
| `KIT_EMOTE_TAUNT_*` | `taunts` |
| `KIT_EMOTE_REACTION_*` | `reactions` |
| `KIT_EMOTE_GREET_*` | `greets` |

Every `KIT_EMOTE_*` name is also its text key, so a kit emote without a `label` or `description`
shows the game's own. `multiwheel_emotes` has a picture for each, named `EMOTE_*`. The
`example-emotes` resource lists all 118 with their pictures.

## Playing

Play a used kit emote with the game's emote task, as the emote type of its slot. The example
plays it on the upper body while the player walks or rides, so they keep going, and on the whole
body while they stand, until they move off:

```lua
local EMOTE_TYPES = { reactions = 0, actions = 1, taunts = 2, greets = 3 } -- eEmoteType
local UPPER_BODY, FULL_BODY = 0, 2                                         -- eEmotePlaybackMode

NativeEmotes.AddEventHandler("use", function(event)
    if not event.kit or event.equipped then return end

    local ped = PlayerPedId()
    local moving = GetEntitySpeed(ped) > 0.5 or IsPedOnMount(ped)
    local mode = moving and UPPER_BODY or FULL_BODY
    TaskPlayEmoteWithHash(ped, EMOTE_TYPES[event.category], mode, event.kit, moving, not moving, false, false, false)
end)
```

Mode 1 plays on the upper body in a loop. The example's `Config.playback` picks one for every
emote, and each of its emotes may have its own.

## The game's slot buttons

A slot button plays the kit emote equipped for its slot, with the wheel open or shut, and only
kit emotes in the player's inventory can be equipped. Two helpers fill the inventory and equip,
and nothing calls them by default:

```lua
NativeEmotes.AddToInventory("KIT_EMOTE_GREET_HAT_TIP_1", "greets") -- CHARACTER > EMOTE_ITEM > the greet slot
NativeEmotes.Equip("greets", "KIT_EMOTE_GREET_HAT_TIP_1")          -- the greet button plays it
NativeEmotes.Equip("greets", nil)                                  -- equips none
```

`Equip` asks the game first, as its wheel does, and returns `false` when the game won't equip it.
A `use` event from a slot button then says `equipped = true`: the game plays it, so don't play it
again. A new ped (after a spawn) has nothing equipped.

The example equips each slot's shown emote whenever it changes: on
`open`, `cycle`, `close`, `favorite` and `start`, and after each spawn:

```lua
local function equipShown()
    for _, category in ipairs({ "actions", "taunts", "reactions", "greets" }) do
        local _, kit, usable = NativeEmotes.GetShown(category)
        if kit and usable then
            NativeEmotes.AddToInventory(kit, category)
            NativeEmotes.Equip(category, kit)
        else
            NativeEmotes.Equip(category, nil)
        end
    end
end
```

`AddToInventory` also takes an inventory slot id, such as `"SLOTID_EMOTE_TWIRL_GUN"` for the
twirl kits of [gun spinning](./gun-spinning).
