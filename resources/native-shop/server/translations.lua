-- A server script reads its resource's texts with
-- exports["native-shop"]:Translate(key, values), in the server's language (the
-- native_shop_language convar)

exports("Translate", function(key, values)
    return NativeLib.Translations.Translate(GetInvokingResource(), key, values)
end)
