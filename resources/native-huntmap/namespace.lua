-- The resource's one global, NativeHuntMap: its name, its config and every module
-- hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeHuntMap = {
    NAME = "native-huntmap",
}

NativeLib.Configure({ name = NativeHuntMap.NAME, logName = "NativeHuntMap" })
