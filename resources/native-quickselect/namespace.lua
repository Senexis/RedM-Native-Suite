-- The resource's one global, NativeQuickSelect: its name, its config and every
-- module hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeQuickSelect = {
    NAME = "native-quickselect",
}

NativeLib.Configure({ name = NativeQuickSelect.NAME, logName = "NativeQuickSelect" })
