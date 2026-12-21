# Traveling

When the player picks a destination, the menu asks your `"before"` handlers first. If none
refuses it, the menu closes and tells `select`. That is all the menu does: it never moves the
player and never takes money. Your resource decides what a pick does, such as having its server
take the fare, and then moves the player.

## Refusing a pick

A `"before"` handler runs at once, before the menu closes. It refuses the pick by returning
`false` or calling `event:Cancel(reason)`; the reason shows in the footer until the player
focuses another destination. It must not wait.

![The footer The line to Saint Denis is closed today. under Saint Denis's description, after a refused pick](/screenshots/fasttravel/refused.webp)

```lua
NativeFastTravel.AddEventHandler("select", function(event)
    if event.destination == "saint_denis" and IsLineClosed() then
        event:Cancel("The line to Saint Denis is closed today.")
    end
end, { phase = "before" })
```

A destination the player can't go to at all, such as one they can't afford, is better
`disabled` before the menu opens (see [Destinations](./destinations)).

::: details A disabled destination
![The station list with Valentine and its fare grayed out between Tumbleweed and Van Horn](/screenshots/fasttravel/disabled-station.webp)
:::

## Moving the player

The move is your resource's. The example moves the player behind a screen fade:

1. The screen fades out.
2. The player is frozen above the position, with their horse if they ride one, until the ground
   around it has loaded, so they don't fall through it.
3. On foot, the player lands on the ground at the position. Ground well above or below the
   position's height doesn't count, so a roof over it isn't taken for the ground.
4. On a horse, the player lands on the closest road instead, facing along it, or at the position
   when there is no road nearby. A station's platform or roof can throw a rider off their horse, so
   the horse is placed on the road. A rider who came off is put back on the horse.
5. A wagon is placed with its draft horses, and the area around the position loads first. The
   wagon and its horses are set on the ground before anything else moves, and a driver who fell
   off the seat is put back on it.
6. With no ground found, the player stays where they were, and the example gives the fare back.
7. The screen fades back in.

```lua
NativeFastTravel.AddEventHandler("select", function(event)
    TriggerServerEvent("my-travel:pay", event.destination)
end)

RegisterNetEvent("my-travel:go", function(position)
    MyTravel.MoveBehindFade(position) -- your own move, such as the example's travelTo
end)
```

You can also move the player any other way, such as on a train. Don't open the menu again while
your trip runs.
