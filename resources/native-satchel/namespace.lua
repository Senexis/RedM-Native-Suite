-- The resource's one global, NativeSatchel: its name, its config and every module
-- hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeSatchel = {
    NAME = "native-satchel",
}

NativeLib.Configure({ name = NativeSatchel.NAME })
