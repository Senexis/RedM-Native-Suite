-- The resource's one global, NativeMap: its name, its config and every module
-- hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeMap = {
    NAME = "native-map",
}

NativeLib.Configure({ name = NativeMap.NAME })
