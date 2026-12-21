-- The resource's one global, NativeRoles: its name, its config and every module
-- hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeRoles = {
    NAME = "native-roles",
}

NativeLib.Configure({ name = NativeRoles.NAME })
