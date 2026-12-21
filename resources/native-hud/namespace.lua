-- The resource's one global, NativeHud: its name, its config and every module
-- hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeHud = {
    NAME = "native-hud",
}

NativeLib.Configure({ name = NativeHud.NAME })
