-- The resource's one global, NativePlayerMenu: its name, its config and every
-- module hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativePlayerMenu = {
    NAME = "native-playermenu",
}

NativeLib.Configure({ name = NativePlayerMenu.NAME, logName = "NativePlayerMenu" })
