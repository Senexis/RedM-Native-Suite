-- The resource's one global, NativeHub: its name, its config and every module
-- hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeHub = {
    NAME = "native-hub",
}

NativeLib.Configure({ name = NativeHub.NAME })
