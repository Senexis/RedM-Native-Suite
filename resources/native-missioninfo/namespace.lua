-- The resource's one global, NativeMissionInfo: its name, its config and every
-- module hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeMissionInfo = {
    NAME = "native-missioninfo",
}

NativeLib.Configure({ name = NativeMissionInfo.NAME, logName = "NativeMissionInfo" })
