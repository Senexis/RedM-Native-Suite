-- The resource's one global, NativeFastTravel: its name, its config and every
-- module hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeFastTravel = {
    NAME = "native-fasttravel",
}

NativeLib.Configure({ name = NativeFastTravel.NAME, logName = "NativeFastTravel" })
