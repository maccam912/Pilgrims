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

## The Lantern Roads · Android 1.2.0

- Version code 3 upgrades the signed 1.1.0 APK and opens the original 1.0.0 settlement in the Android 15 ARM64 emulator. Verified APK v2 and v3 signatures, both ARM libraries, API 24 minimum, API 36 target and only the wake lock permission.
- There are 13 valleys, 78 authored civic chapters, 13 regional landmarks and 6 types of district halls. Each valley has its own map. Inactive towns stop their local clock. Freight uses a shared calendar. The large save stores closed towns separately and keeps independent backup copies.
- Across 240 seeds abroad, the geography check reached all 6,720 tested sites. District tests measured about 23% lower fuel demand, 21% higher field yield and 50% lower tool wear with the corresponding services.
- The automated player ran a single campaign through two development builds. The first ran 1,471 combined years, made 258 qualifying deliveries, founded the thirteenth town in year 501 and earned seven council seats. With public services enabled, the same campaign continued to 1,626 combined winters and twelve seats. West Crag finished its food chapter after a further 54 days of food imports and workshop priorities. The network had 1,760 people. That is about 282 hours of unpaused simulation at 1× or 35 at 8×. This run measures a particular strategy, including its inefficiencies, in an evolving build. It is neither a minimum completion time nor a human playtest.
- To repeat the campaign on the current code, use LuaJIT with `-Omaxtrace=6000,maxmcode=32768` and run `tests/progress.lua 7346 155 13 .tools/full.json`. An optional continuation takes `tests/progress.lua 7346 52 13 .tools/long-return.json 1 2 .tools/full.json`. The targeted test `tests/bakers.lua` is specific to the West Crag shortfall in the original run. Outcomes will change as strategies and the simulation change.
- In 300 synthetic eligible networks per strategy, the 13-stop journey succeeded 0 times in index order, 111 at a dash, 150 at walking pace and 300 when the player adapted to the route, meals and fuel. The average adaptive time was 117.9 days, with a limit of 148. The shorter circuits offer smaller challenges.
- Imported the real campaign into the Android test package. Verified that a three-town circuit resumed at the same gift choice after a forced stop. On the full network, played [The Long Return](relay.png) by tapping each leg and choosing gifts. All thirteen towns completed in 117 days. The player could continue, restart the app and reopen [the ending](homecoming.png) from the council. The import tool is excluded from release builds.
- GUI harness exercised 4,981 frames including every civic chapter and a crowded stress scene. 5,084 pooled nodes at peak under a 6,144 node budget.

## Households and apprentices · Android 1.3.0

- Added 96 painted portraits covering four life stages, family teaching, seven trades, job preferences and formal courses. A resident keeps their older skills. A house has a [list of people](household.png) and a fuel bill. New births and founding groups keep family links. The game does not guess unknown parents in older saves.
- In the saved year 138 West Crag, before the last grant, five new students reached Food mastery in 23 days. Enrolled the five on the Android development build. The [grant](train-result.png) correctly showed 10 masters and a remaining shortfall of 946 loaves. Paid lessons cannot stand in for production.
- The GUI harness exercised 5,056 frames. On the emulator at 2,133 by 1,600 pixels, used [the 4:3 view](tablet.png) to open the household and follow a relative. Placed a cabin and watched it finish with four residents. Restored the original display afterwards.
- Ran `luajit tests/homes.lua` with 1,920 pairs arriving across 20 maps, forced displacement, a family move, pinning, a death and an archived relative. `luajit tests/training.lua` covered fees, an interrupted course, rebuilding and retaining older skills. Storage recovery and four-town tests passed again.
- After the skill and housing changes, 48 prepared groups survived three standard years with no deaths and 48 survived two Exile years. Of 48 basic groups, all made it to the first thaw and six lived to the third. No idle group reached the end of the first year.
- The signed version code 4 installed over 1.2.0, retained the original save and opened the Food training roster. Both signature schemes and ARM libraries passed. The manifest still only requests the wake lock permission.

## Long seasons

- Each town draws its own forecasts from 32 authored changes in weather, disease, trade and work. New groups enter as the valley matures. Choose from eight customs, with slots opening after one, five and twelve successful seasons.
- `luajit tests/turns.lua .tools/rime.json .tools/rime-after.json` tested all three approaches for all 32 forecasts. In year four at Larkspur, all three approaches kept the town comfortable for 144 days. Insulation and the order both taught Banked fires. The order also sold ten new coats for 400 silver. Incomplete commissions return their supplies. Imported both saves into the development app, deferred [the warning](long-seasons.png), reopened it, took the order and inspected the resulting history and [customs](customs.png).
- The GUI test reached 5,842 frames and 5,078 pooled nodes. Of 128 prepared groups, all survived three standard years and 119 survived two Exile years. All 128 basic openings survived one standard year and 13 survived three. No idle group finished a year. These short tests mostly cover the time before the first forecast.
