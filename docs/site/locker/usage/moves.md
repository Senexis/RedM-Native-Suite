# Moves

Every row has four prompts:

| Prompt | Does | Off when |
| --- | --- | --- |
| Equip Sidearm / Equip to Shoulder | Equips the weapon to its first slot. | It is already there. |
| Equip Off-Hand Sidearm / Equip to Back | Equips it to its second slot. | As above. The off-hand prompt only shows with the off-hand holster and two or more one-handed guns. |
| Store in Locker | Puts it in the locker. | It is already there. |
| Stow on your horse | Puts it on the horse. | It is already there. Hidden when `horse` is `false`. |

A weapon's own `prompts` win over these: `{ store = { enabled = false } }` turns its Store
prompt off, and `toggle`, `option` and `stow` work the same way.

## The sidearm the player must keep

The locker decides which weapons may move. `example-locker` keeps a sidearm: the gun in the
sidearm slot can't be stored, stowed or moved to the off-hand, and the footer says "You always
need a Sidearm equipped" while an equipped one-handed gun is focused; the player changes their
sidearm by equipping another gun to the sidearm slot. The example applies the rule with each
weapon's `prompts` and `footer`, again after every move, and puts the player's weapons away when the locker opens:

```lua
local LOCKED <const> = { enabled = false }

local function keepSidearm()
    for _, weapon in ipairs(weapons) do
        local equipped = weapon.place == "equipped"
        weapon.prompts = nil
        weapon.footer = nil
        if equipped and weapon.slot == "sidearm" then
            weapon.prompts = { toggle = LOCKED, option = LOCKED, store = LOCKED, stow = LOCKED }
        end

        if equipped and isOneHanded(weapon) then
            weapon.footer = NativeLocker.GetGameText("WL_FOOTER_ALWAYS_SIDEARMS")
        end
    end
end

NativeLocker.AddEventHandler("open", function()
    HolsterPedWeapons(PlayerPedId(), false, false, true, false)
end)
```

## Taking a slot

Equipping a weapon to a slot another weapon holds moves that weapon too:

1. When the weapon that moves was equipped in its other slot, the two swap.
2. Else, when it takes its first slot and its second slot is free (and offered), the displaced
   weapon goes there: a new sidearm sends the old one to the off-hand, a new shoulder gun sends
   the old one to the back.
3. Else the displaced weapon goes on the horse, or in the locker when `horse` is `false`.

## The move event

Every prompt the player uses sends your `move` handlers the locker's plan for it. Nothing moves
until a handler moves it:

```lua
{
    weapon = weapon,       -- the handle of the weapon whose prompt was used (weapon.id)
    action = "equip",      -- "equip", "store" or "stow"
    slot = "shoulder",     -- for equip
    moves = {              -- every weapon that moves: one or two
        { id = "carbine", place = "equipped", slot = "shoulder", from = { place = "locker" } },
        { id = "springfield", place = "equipped", slot = "back", from = { place = "equipped", slot = "shoulder" } },
    },
}
```

- `NativeLocker.ApplyMoves(event.moves)` moves the weapons on screen, with the
  move's sound and, for an equip, the ticker ("Carbine equipped to
  Shoulder") unless `ticker` is `false`. Nothing calls it by default.
- Or move them your own way: `NativeLocker.GetWeapon(id):SetPlace("horse")`.
- `event.Refuse(reason)` (or `NativeLocker.ShowReason(reason)`) shows why not in the
  footer for `Config.reasonMs`, with the refused sound. Give the reason as plain text: the
  footer shows color tags as text and can't be colored.

Put the weapons where they belong in your resource too:

```lua
NativeLocker.AddEventHandler("move", function(event)
    NativeLocker.ApplyMoves(event.moves)
    for _, move in ipairs(event.moves) do
        MyInventory.SetWeaponPlace(move.id, move.place, move.slot)
    end
end)
```
