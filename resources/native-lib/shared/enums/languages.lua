-- The game's languages, as GetCurrentLanguage returns them. StampSuffix is the
-- language's suffix on the text stamp dictionaries, and Code names the language's
-- files in each resource's locales folder; NativeName is the language's name in
-- itself, as a settings menu lists it

local Languages <const> = NativeLib.Enum.New({
    ENGLISH = 0,
    FRENCH = 1,
    GERMAN = 2,
    ITALIAN = 3,
    SPANISH = 4,
    PORTUGUESE = 5,
    POLISH = 6,
    RUSSIAN = 7,
    KOREAN = 8,
    CHINESE_TRADITIONAL = 9,
    JAPANESE = 10,
    MEXICAN = 11,
    CHINESE_SIMPLIFIED = 12,
})

Languages:AddAttribute("StampSuffix", {
    ENGLISH = "en",
    FRENCH = "fr",
    GERMAN = "de",
    ITALIAN = "it",
    SPANISH = "es",
    PORTUGUESE = "pt",
    POLISH = "pl",
    RUSSIAN = "ru",
    KOREAN = "ko",
    CHINESE_TRADITIONAL = "zh-Hant",
    JAPANESE = "ja",
    MEXICAN = "mx",
    CHINESE_SIMPLIFIED = "zh-Hans",
})

Languages:AddAttribute("Code", {
    ENGLISH = "en",
    FRENCH = "fr",
    GERMAN = "de",
    ITALIAN = "it",
    SPANISH = "es",
    PORTUGUESE = "pt-BR",
    POLISH = "pl",
    RUSSIAN = "ru",
    KOREAN = "ko",
    CHINESE_TRADITIONAL = "zh-Hant",
    JAPANESE = "ja",
    MEXICAN = "es-MX",
    CHINESE_SIMPLIFIED = "zh-Hans",
})

Languages:AddAttribute("NativeName", {
    ENGLISH = "English",
    FRENCH = "Français",
    GERMAN = "Deutsch",
    ITALIAN = "Italiano",
    SPANISH = "Español",
    PORTUGUESE = "Português (Brasil)",
    POLISH = "Polski",
    RUSSIAN = "Русский",
    KOREAN = "한국어",
    CHINESE_TRADITIONAL = "繁體中文",
    JAPANESE = "日本語",
    MEXICAN = "Español (México)",
    CHINESE_SIMPLIFIED = "简体中文",
})

NativeLib.Enums.Languages = Languages
