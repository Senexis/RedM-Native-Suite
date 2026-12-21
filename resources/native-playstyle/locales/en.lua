-- native-playstyle's own texts in English. The feed tickers use the game's texts
-- first; these show when RedM doesn't have one, or when a delay isn't the 30
-- seconds the game's texts say. {seconds} is the delay

return {
    ticker = {
        enabling = "Defensive will enable in {seconds} seconds...",
        defensive = "Defensive enabled",
        disabling = "Defensive will disable in {seconds} seconds...",
        offensive = "Offensive enabled",
        revoked = "~COLOR_ENEMY~Defensive disabled~s~",
    },
}
