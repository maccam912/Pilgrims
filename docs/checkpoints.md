# Pilgrims playtest log

## The first valley · Android 1.0.0

Built and installed a signed offline APK in a project-specific Android 15 ARM64 emulator. The original village, four climates, economic controls, excursions, weather, and opening charter are playable. Local saves use three slots and alternate between two generations each.

## The craft towns · Android 1.1.0

The model and simulation folders contain 68 building types including the settlers’ hall. The valley has 127 by 127 interior tiles, plus the outer ridge. New deposits, productive districts of farmland and woodland, roads, a two-bank river and ruins give different jobs to different parts of the map. Six types of natural sites support 30 additional workshops, services and homes. There are 49 inventory entries including silver and 36 discoveries.

- Loaded the 1.0.0 release save on the signed update. Selected the Sites tab. The signature, version code 2, ARM64 and ARMv7 libraries and lack of network permission were checked with `tools/verify.sh`.
- Ran `luajit tests/geography.lua 128` during the geography pass. 3,072 sites were reachable on foot with a bridge. Dry interior averaged 15,782 tiles.
- Ran `tests/balance.lua 24` with LuaJIT. At standard difficulty, all 24 prepared groups survived three years. No idle group survived a year. The five-building opening with limited follow-up survived one year on all maps, but only 4 of 24 lasted three. In Exile mode 22 of 24 prepared groups survived two years.
- Simulated 34 local years with the production player in each climate on standard difficulty. The seeds were 7346, 14692, 22038, and 29384. Review interval 3 days, population target 115. All four made 48 goods, learned all 36 discoveries and recovered all six relics. They finished with 117–118 residents, 132–134 structures, 82–115 path tiles and 5–9 deaths each, all of old age. They earned significant unspent silver. See `tests/steward.lua` and `tests/crafts.lua` for the exact decisions. The player receives no stock or resources outside game commands.
- Loaded the first state in the Android development app for [the winter screenshot](winter-town.png). The town view uses the same models and map as the signed app. The development collection can import a test state into slot three of its own package.
- Exercised 1,148 frames of touch controls and screen states in the GUI harness, including artificially dense scenes with 362 residents. 4,640 pooled nodes at peak. A tap on a roof and a separate tap in footprint mode selected the expected buildings on Android.

These are simulation and emulator checks. They do not measure human enjoyment, physical phone frame rates, battery life or how long a particular person will play.
