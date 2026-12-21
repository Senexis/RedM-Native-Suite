# Gun Spinning

Gun spinning is part of the example (`client/spins.lua`), not of `native-emotes`. It only needs the
[inventory helper](./kit-emotes#the-game-s-slot-buttons). With a gun that can be spun in hand,
the game's own spin controls spin it once the player has the twirl kit
for the guns in hand (one gun, a gun from the left holster, or two guns) in their inventory and
equipped, with its four tricks:

```lua
NativeEmotes.AddToInventory(`KIT_EMOTE_TWIRL_GUN`, "SLOTID_EMOTE_TWIRL_GUN")
SetActiveGunSpinningEquipKitEmoteTwirl(ped, `KIT_EMOTE_TWIRL_GUN`)
SetActiveGunSpinningKitEmoteTwirl(ped, 0, trickHash) -- each of the four trick slots, with the kit's trick
```

The example looks at the guns in hand every half second and equips the kit they call for:

```lua
-- example-emotes/config.lua
Config.gunSpinning = {
    enabled = true,
    dual = true,              -- the two gun kit
    tricks = { 0, 1, 2, 3 },  -- each trick slot's trick
}
```

The tricks are: 0 Reverse Spin, 1 Spin Up, 2 Reverse Spin Up, 3 Alternating Flips,
4 Shoulder Toss, 5 Figure Eight, and -1 for none. The example's Manage menu lets the player pick
their own (`GunSpins.SetTricks`) or turn gun spinning off (`GunSpins.SetEnabled(false)`), kept
in their storage.
