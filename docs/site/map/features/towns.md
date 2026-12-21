# Town Cards

`{ town = "VALENTINE" }` gives a blip the game's own card for a town: its title, its district as
the subtitle, its description and its picture. Any key you give next to `town` wins, so
`{ town = "VALENTINE", description = "Closed for the night." }` keeps the rest of the game's card.

![Valentine's town card: its title, Heartlands subtitle, picture and the game's description](/screenshots/map/card-town.webp)

| `town` | Title | Subtitle | Description | Picture |
| --- | --- | --- | --- | --- |
| `ANNESBURG` | `ANN` | `ROA` | `MAP_CARD_ANN_DESC` | `ZONE_ANNESBURG` |
| `ARMADILLO` | `AMD` | `CHO` | `MAP_CARD_AMD_DESC` | `ZONE_ARMADILLO` |
| `BLACKWATER` | `BLA` | `GRT` | `MAP_CARD_BLA_DESC` | `ZONE_BLACKWATER` |
| `EMERALD` | `EMR` | `HRT` | `MAP_CARD_EMR_DESC` | `ZONE_EMERALD_RANCH` |
| `LAGRAS` | `LAG` | `BAY` | `MAP_CARD_LAG_DESC` | `ZONE_LAGRAS` |
| `RHODES` | `RHO` | `SCM` | `MAP_CARD_RHO_DESC` | `ZONE_RHODES` |
| `STDENIS` | `NBX` | `BAY` | `MAP_CARD_NBX_DESC` | `ZONE_SAINT_DENIS` |
| `STRAWBERRY` | `STR` | `BGV` | `MAP_CARD_STR_DESC` | `ZONE_STRAWBERRY` |
| `TUMBLEWEED` | `TBL` | `GAP` | `MAP_CARD_TBL_DESC` | `ZONE_TUMBLEWEED` |
| `VALENTINE` | `VAL` | `HRT` | `MAP_CARD_VAL_DESC` | `ZONE_VALENTINE` |
| `VANHORN` | `VHT` | `ROA` | `MAP_CARD_VHT_DESC` | `ZONE_VAN_HORN_TRADING_POST` |

The texts are the game's text keys, so they show in the player's language. The pictures are
texture dictionaries whose one texture has the same name.
