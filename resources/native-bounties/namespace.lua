-- The resource's one global, NativeBounties: its name, its config and every
-- module hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeBounties = {
    NAME = "native-bounties",
}

NativeLib.Configure({ name = NativeBounties.NAME })
