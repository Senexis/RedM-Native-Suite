-- The API reference pages of native-camera. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "camera",
    pages = {
        {
            file = "client.md",
            title = "NativeCamera (Client)",
            source = "resources/native-camera/client/api.lua",
            intro = {
                "The global `NativeCamera` table that `@native-camera/client/api.lua` defines in your",
                "resource's client side, and the camera display's handle that `NativeCamera.GetDisplay()`",
                "returns. Its keys are on [The Camera Display](/camera/display/display).",
            },
            tables = {
                { name = "NativeCamera", call = "NativeCamera.", separator = "." },
                { name = "Display", call = "display:", separator = ":", heading = "Display" },
            },
        },
    },
}
