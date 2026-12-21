-- The resource's one global, NativeShop: its name, its config and every module
-- hang off it, so nothing else becomes a global. Loads first, and gives the
-- library the resource's name for its logs, convars and text keys

NativeShop = {
    NAME = "native-shop",
}

NativeLib.Configure({ name = NativeShop.NAME, labelPrefix = "NSHOP" })
