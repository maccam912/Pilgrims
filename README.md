# Pilgrims

A single-player settlement game for Android built with Defold. Twelve people have come to a mountain valley. Four of them have nowhere to sleep. Before the river freezes, you need a reliable source of food, warm homes and someone left to chop wood.

[Download the latest APK](https://github.com/maccam912/Pilgrims/releases/latest/download/Pilgrims.apk) · [Releases and checksums](https://github.com/maccam912/Pilgrims/releases) · [Playtest log](docs/checkpoints.md) · [Design](docs/design.md) · [Blender scene](art/Pilgrims.blend)

![Alder Falls in its thirteenth summer on Android](docs/alder-town.png)

## Play

GitHub releases appear as **Pilgrims Community** (`dev.maccam912.pilgrims.community`). They can coexist with the original local build (`dev.maccam912.pilgrims`). Each has its own saves.

Install the signed APK on an ARM Android device running Android 7 or newer. Play in landscape. The game works offline. Saves live in the app's private storage. Installing an update with the same signature keeps them. Uninstalling clears that storage.

- Press the wax seal on the [journal](docs/journal.png) to play. Once you have a town, the bound books open saved games and the green plus starts a new one. Try [Alder Vale at Settler difficulty](docs/valleys.png).
- Hold any main tool until its name appears. Slide along the strip to read the others, then release safely. The top left date opens the calendar. Tap the food basket to see how long supplies will last. Pause or cycle 1×, 3× and 8× at the top right.
- Tap the charter goal below the date. Each unfinished requirement opens the relevant building, workshop or record. Check the count at dawn. If a crew is already building your cabin, tap the beds goal to find the site.
- Build a cabin on clear land. Put a fishing pier on the highlighted bank and add a second fisher. Place any more piers over four tiles apart to avoid [sharing fishing water](docs/shared-fishing.png). Try a hunting lodge beside the trees, a woodcutter to split logs and a forester to keep the woods alive. Keep one adult free to build.
- Drag to pan and pinch to zoom. Use the eye to see through roofs and the house to find your hall. Tap a building for workers, priority, recipes and the reason work has stopped. Swipe across long lists to turn a page.
- Open Council → Knowledge to start a discovery. Each town studies one subject at a time and pays its knowledge and any silver grant up front. Tap the [progress bar](docs/research.png) in the village to see how much time remains. Studies take 2 to 10 local days and pause when the town clock stops.
- Tap the river and choose Plan bridge. A sawmill on the bank supplies planks. Watch the [waterwheel](docs/riverfront.png) to see when the mill is working. One order builds [the entire span](docs/bridge-plan.png). Tap the [finished bridge](docs/bridge.png) to visit the far landing or [plan a path](docs/bank-road.png) from the hall over that bridge. When the route is complete, [View hall path](docs/hall-path.png) traces it and shows how many of its tiles people wore in by walking. A landing can share a deposit. If [ruins block the way](docs/bridge-ruins.png), search them first. The Link both banks goal follows the crew and then suggests [a site across the river](docs/far-bank.png).
- Short on supplies? Choose a site, open [Materials](docs/materials.png), then pin it. Follow a missing good to its source. Choose [Pause when ready](docs/pause-site.png) to stop the clock once the site and materials are ready. A green check on Build means you can return and place the order. Each town remembers one pin and spends nothing until you build.
- Watch for [bootprints](docs/footprints.png) on busy routes. Regular travel wears a [permanent path](docs/footpath.png) into clear ground. Faint tracks grow over if abandoned. Tap a track to see its progress or keep that patch clear. Lift a completed path to prevent it returning. A [gold leaf](docs/kept-clear.png) marks protected ground when laying paths. Surveys go around it. You can allow paths again or draw a path by hand. If a [landing is kept clear](docs/landing.png), tap the bridge and choose View landing.
- Open Paths → Path book → [Footprints](docs/path-tracks.png) to find your busiest tracks. [New paths](docs/new-paths.png) lists the paths your villagers have worn into the ground since the town started keeping dates. Tap Find to [see one on the map](docs/path-origin.png). Learning [Cobbled paths](docs/cobbles.png) speeds up travel and lets [less frequent deliveries](docs/cobbled-tracks.png) wear new paths. A work trip each day takes 32 days to form a path at first and 13 after the discovery. When a [chapter needs more paths](docs/path-offer.png), open the Path book from the grant and preview a suggested route.
- Open Paths → Path book → [Map](docs/path-map.png) to see your whole network. Gold marks paths worn in by walking. Cream shows paths with no formation date, including the starting roads. Green shows tracks and coral marks tiles kept clear. Tap a path or a colour row, then Zoom or Find. Tap Path map on the tile to return.
- [Routes](docs/path-book.png) suggests links from the hall to workshops, crossings and deposits. A Path tiles goal opens the same book. If the ground shows no new tracks during a path goal, check Footprints for a [suggestion](docs/path-suggestion.png). Tap Preview to see the clearing and tool costs. Nothing changes until you choose Lay path.
- To draw a path, swipe over open land and lift your finger. Drag from an existing path to erase. Undo reverses up to 16 strokes while Paths stays open.
- Brush over trees, rocks and ruins with Gather. Start on a marked tile to cancel orders. Both brushes show the proposed changes until you lift your finger. Pinch to zoom and discard the stroke.
- For long connections, choose Paths, Connect, then [Map](docs/route-chart.png). Tap a destination. Clear land takes paths immediately. Workers gather the marked trees and rocks before finishing other sections. With Cobbled paths, workers can carve steps into a ridge.
- Open the [field guide](docs/guide.png) with the book in the pause menu or from the first six charter chapters. Tap a picture on First spring to plan a building, check its worksite or visit the finished building. Follow the charter or set your own pace. A town can keep growing after the charter and the final journey.
- Use the gear on the journal or in the pause menu to [adjust the sound and lighting](docs/mixer.png). Set the brass keys to change volume and use the switches to mute. The three lighting buttons select a slow cycle, daylight or [lamplight](docs/lamplight.png). Reduce motion freezes mill machinery and the automatic lighting and stops falling leaves and precipitation.

## Get through winter

Tap the food basket and open [Store forecast](docs/forecast.png). Tap a bar to see that day. The chart shows recent stocks and an estimate for the next 24 days if nobody brings anything in. Watch the last tool. Without it everyone works 39% slower. The forecast can take you to a smithy plan, an available outcrop, or an offer of ore when an iron deposit is out of reach.

The [meal forecast](docs/kingswood-food.png) accounts for spoilage and marks the first day of short rations without cooking or deliveries. If food crews are short of workers, Review jobs highlights the [vacant worksite](docs/worksite-vacancy.png). Tap its star or reduce posts elsewhere. Home heating includes coat wear and replacements from stores. In cold weather, baths and district halls leave your home fuel reserve alone.

When supplies run low, follow the hunger warning and choose [Plan next meal](docs/next-meal.png). Compare the rations and see how far a caravan purchase would go. Choose a ration to set it until you change it again. The price buttons ask before spending silver. Add workers below to keep food coming in.

Choose [roots, grain or flax](docs/choose-crop.png) before ordering a field. A pinned field remembers your choice. Finish sowing by Summer 12. Once sowing starts, changing the crop affects next spring.

The [farm book](docs/farm-book.png) is under Food & heat and on individual plots. Follow a [harvest notice](docs/harvest.png) to check all the fields it covers. Learn Crop rotation to set a [three-year plan](docs/planting-plan.png). Stagger the pattern across your fields to keep flour, roots and cloth coming each season. Planted crops stay put.

## Keep a workshop moving

Open Stores, select a good, then choose [Supply](docs/supply.png). Each material shows what is free and what a batch needs. Follow the links to an ingredient or to a workshop that uses it. Compare production methods with the arrows, then switch a workshop to that method. Choose Build to [start a new workshop](docs/smith-order.png) with the selected recipe. A pinned site remembers it. While construction is underway, [View site](docs/supply-site.png) lets you change the method without cancelling the order. See what happened when the [ink house was missing honey](docs/ink.png) and the surveyors [finished their charts](docs/soundings.png).

Tap a [workshop sign](docs/ore-sign.png) and follow the missing ingredient to its source. A [full granary](docs/pier-stores.png) can stop every pier even if you have very little fish. Out of tools and short of ore? Check [Store forecast → Tools](docs/tools-rescue.png). Tap a marked resource to check the [worker and progress](docs/gather-order.png). If no one can take the order, review job priorities or reserve more hands for work crews. A blast furnace can turn two steel and a plank into seven tools.

When placing a [market or well](docs/market-reach.png), green numbers count the people gaining access and brown numbers show households already served. The morale estimate counts only the additional benefit. Check the [resident goal](docs/visitor-date.png) in the charter for the next visit and how many beds to build.

Try [Find site](docs/lodge-site.png) for a hunting lodge, gathering hut, herbalist or forester. Compare the nearby trees and the walk to storage before you build. Choose [Plant only](docs/plant-only.png) to find space for new trees. When a forester runs out of trees, tap the building to see [when the saplings will mature](docs/forest-regrowth.png).

For mines and quarries, [Find site](docs/mine-site.png) suggests ground near an outcrop with a short walk to storage. Gold markers show which deposits support that spot. Tap another tile to compare. The site is only a preview until you choose Build. If you pin it, path surveys spare its last outcrop. You can still [gather the rock yourself](docs/pinned-ore.png) and choose another site.

After learning Trade guilds, issue a [guild order](docs/guild-order.png) to prioritise a chain for up to one year. Pay once, and keep the goods. Each town can have one active order. Only locally delivered goods count. The guild helps fill posts after starred jobs and reserved builders. Unstarred competitors leave one batch of materials for each link. A guild cannot change your recipes, use your protected stock or bypass manual production limits. Check the crate in Stores while work is underway.

Tap History in any good’s record. See up to four years of seasonal stocks, then tap a bar to find out who used the goods. The Past year view adds up the last four complete seasons. A [production goal](docs/bakery-pace.png) in Civic chapters uses recent local deliveries to estimate a finish. The guild starts with a suggested quantity based on what you still need in the current chapter.

When a workshop has [met its stock target](docs/surplus.png) but the chapter still needs more batches, try Sell surplus. Review the proposed amount to keep and the reserve before saving. Open Trade → Orders → Last caravan → [Unfilled](docs/caravan.png) to see what held up a purchase or sale. Tap the good to adjust its order.

## Balance the town’s books

Tap the silver in Stores or open Ledger → [Treasury](docs/treasury.png). Tap a recurring payment to review a service or a sale to adjust the order. Open Services → [Service year](docs/service-year.png) to compare annual bills with the last four seasons of automatic trade. The next payment comes before the next caravan.

When a grant is short, tap the [remaining amount](docs/grant-balance.png) for this season’s treasury, requests that earn knowledge or the missing item’s supply page. At a [port with reserved boats](docs/boats-reserved.png), tap the message to change the reserve. Turning renewal off leaves the paid term in effect.

Pick a season and crew. Hire uses silver alone. Local draws on your own materials and spare workers, and pays a lower wage. Use this crew all year copies that choice across a row. Save the plan to start next season. Benefits start one season after the work, so schedule roof repairs in autumn for warmer homes in winter.

## The people in the valley

Open People → Residents → [Health](docs/village-health.png) or follow a sickness alert. Tap a portrait for details. At dawn, a sick resident takes a tonic or uses herbs from stores. Herbs are saved when the illness will end that morning anyway. Several days of full meals and heating may be needed to recover from hunger or exposure.

When [a home has no builders](docs/home-crew.png), tap View home site and Make urgent. A cold resident can keep losing health after moving indoors. If the hearths are warm, Health offers an [extra fire](docs/extra-fire.png) for the most vulnerable sheltered resident still at risk. This ends exposure and leaves fuel for the next dawn at the current forecast. Health recovers over time.

At [the gate](docs/visitors.png), tap a portrait to choose a single visitor or welcome everyone if there are enough beds. Compare the remaining beds, food at the new daily rate and heating needs for the next 16 days. Auto checks for 21 days of meals, including spoilage and the scouts’ return, before welcoming new neighbours. Other [council choices](docs/axle.png) show what you would have left after paying. The Journal records outcomes. Tap a new arrival or birth notice to meet the resident.

Tap a home or open People to meet a resident. [Households](docs/household.png) stay put as neighbours come and go. Children can learn a trade at home. The [family record](docs/family.png) follows a parent, grandparents, children, siblings and grandchildren across valleys. Choose Keep this home to fix the current address, move the household together, or allow automatic upgrades. When a new home opens, separated children can rejoin a parent before other households move to warmer quarters.

Under Training, a job preference is free. It gives that person first choice of suitable work when there is a vacancy. A [school](docs/school.png) has two seats and a college has four. A master can help students learn faster. If a student is the only teacher, tap the school in their record to adjust staffing.

Choose [In class](docs/class-trail.png) to check progress and see when traveling students will return. Scouts keep their seats. At 67 practice the student earns a [certificate](docs/graduate.png) and frees their seat, even if the last practice came from an expedition. Workers keep previous trades when changing careers.

Choose Follow on a resident’s page to [follow their day](docs/follow.png). Gold dots trace [their next few steps](docs/follow-path.png). Tap the distance to see where they’re headed, or their portrait to return to their record. Drag the map to stop following. Workers can change course when a new path or bridge opens.

Open People → [Keepsakes](docs/keepsakes.png). Pick a maker and one of two stories. Working days count time spent at a suitable workplace. Keep a job open and supply it. The second task counts qualifying mornings at home or new goods made locally. You pay materials when you finish. Tap the tiny object on the People button to return to the work in progress.

Each village has room for seven keepsakes. A gift helps either the keeper’s neighbours or nearby workplaces in its trade. Open Choose home and use the target next to a free address to [preview the neighbourhood](docs/addresses.png). Each new valley has its own commission for one of the seven objects.

[Name a younger heir](docs/heir.png) and pass the gift on after two years, once they reach age 12. If the keeper dies or leaves, a named heir takes precedence over close family in the village. A child’s inheritance stays in the chest until they turn 12. The book preserves the maker and the most recent eleven keepers.

When a keeper dies while the heir is on an expedition, the gift waits in the chest. Tap the time left to see [the scouts and their route](docs/trail-party.png). The heir receives the gift when they come home. In Council → [Journal](docs/return-journal.png), tap a return or inheritance to reopen the expedition or keepsake.

Tap the date → [Good days](docs/prosperity.png) or open the Prosperous years goal. Each spring, the town earns one prosperous year if at least 75 days qualified. Pick a season to see how often each target fell short. A single day can miss several targets. Tap a target to check on the town now. The calendar keeps this year and three earlier years.

## A change in the wind

The date opens [the long season forecast](docs/long-seasons.png). A warning gives you two seasons to prepare. Insulate the town against two dangers, take a commission and exploit a new opportunity, or see how the valley fares on its own. A commission uses surplus goods made here while the season lasts. If the order falls short the goods come back. Protecting the town or filling an order can earn a [local custom](docs/customs.png) if you keep people warm, fed, housed and in good spirits.

## Across the passes

Each of thirteen valleys has its own river, resources, local conditions and calendar. The charter opens new towns. Founding parties take real people and goods from home. When you leave a town its people wait for you. Freight moves as time passes in any town.

For a Trading partners goal, open [the list of senders](docs/partners.png) in the town that needs the goods. Visit & load switches towns and opens a [wagon addressed back home](docs/wagon.png). Tap Trade min. for the smallest shipment worth at least 80 silver. Silver itself counts as a gift. Check the fee, adjust the load and press Send. Tap the shipment to find its destination. The town gets credit when it receives the goods.

If a town loses its last adult, choose [Find help](docs/relief.png). A living town needs 22 adults at home, ten eligible volunteers and enough supplies for the trip. Plan relief opens the list of volunteers and costs. You can change the supplies or cancel before departure. The returning settlers keep the buildings and discoveries and collect any waiting deliveries.

Regional chapters reward steady supplies, expertise and trade. Build [district halls](docs/district-halls.png), commission a [local landmark](docs/landmarks.png), issue merchant orders and decide how to pay for public services. Visit Services to see [which benefit is active](docs/district-renewal.png). You can change the next service or pause renewal without losing the days already paid for. Earn a council seat in each valley. On [the lantern relay](docs/relay.png) you decide which town to visit next, when to hurry and which gifts will get the party home. Compare the rations, fuel and days for each pace before you travel. The lowest costs appear in green. The High council keeps both your first homecoming and your fastest time.

## Settle beyond the town

After learning Heavy haulage, open [Map → Hamlets](docs/hamlets.png). Choose a distant resource and plan a hall. Connect it to the town, build the works on the site and settle at least four residents within seven tiles of the hall. The households page can find a family that fits.

Each site has two [patrons](docs/patron.png). A potter’s bank can ship clay and bricks to the stove builders or clay and jars to the ferry cooks. Only goods delivered from the site and its nearby workshops count. A full [horse cart](docs/cart.png) needs a continuous road home. Tap the hamlet hall to [follow the cart](docs/cart-follow.png). If it stops, [Check route](docs/cart-wait.png) shows where work is pending or lets you plan repairs. Silver and supplies arrive when it reaches town.

Keep a patron for three deliveries to learn a new skill. A twelfth brings mastery. The bonus works across this valley while the hamlet remains connected, settled and in business.

## Build and test

Install Git LFS before cloning. If the repo is already on disk, run `git lfs install` and `git lfs pull` inside it.

```sh
git lfs install
git clone https://github.com/maccam912/Pilgrims.git
cd Pilgrims
```

Open `game.project` in Defold or use the scripts from the project root. The scripts use the pinned Defold Bob archive, a JDK (tested with 25), curl and a POSIX shell with Bash. The first build downloads Bob unless `BOB` points to an existing jar. A macOS JDK in `.tools/jdk/Contents/Home` takes precedence over the system JDK.

```sh
tools/build.sh android
tools/verify.sh
tools/build.sh debug
luajit tests/ui.lua
luajit tests/research.lua
luajit tests/charter.lua
luajit tests/arrivals.lua
luajit tests/wards.lua
luajit tests/audio.lua
luajit tests/light.lua
luajit tests/storage.lua
luajit tests/balance.lua 24
luajit tests/relay.lua 300
luajit tests/turns.lua
luajit tests/bridges.lua 260
luajit tests/walking.lua 128
luajit tests/paths.lua 130
luajit tests/footpaths.lua 128
luajit tests/pathbook.lua 52
luajit tests/brush.lua 128
luajit tests/forecast.lua 128
luajit tests/meals.lua 5
luajit tests/care.lua
luajit tests/supply.lua
luajit tests/orders.lua
luajit tests/crops.lua
luajit tests/outlook.lua 128 controls
luajit tests/trails.lua
luajit tests/freight.lua
luajit tests/origins.lua
luajit tests/wildlife.lua 26
luajit tests/riverfront.lua 128
luajit tests/hamlets.lua
luajit tests/hamlet_sites.lua 130
luajit tests/accounts.lua
```

The signed APK and checksum go to `dist/`. The debug package uses a separate app ID and saves. Verification uses the Android SDK at `$ANDROID_HOME` or `~/Library/Android/sdk`, with build tools 36.0.0 by default. The local signing key and password file in `~/.android/pilgrims/` must be backed up together to sign future upgrades. A new machine creates a different identity unless the files are restored or the three signing variables used by `tools/build.sh` are set. Keep the key and password outside Git.

The simulation in `sim/` runs under LuaJIT and Defold. The Android controls are in `main/` and `view/`. See the [test notes](docs/checkpoints.md) for long campaigns and the difference between simulation, emulator and device evidence.

## Community releases

Each push to `main` builds the tip of the branch. You can also run [Android release](https://github.com/maccam912/Pilgrims/actions/workflows/android.yml) manually on `main`. The Android version code is 1000 plus the workflow run number. The workflow appends this number to the game version and tags the source as `build-<code>`. A rerun retains the original release once published.

Download `Pilgrims.apk` and `SHA256SUMS.txt` from the same release. Run `shasum -a 256 -c SHA256SUMS.txt` in their folder to check the download. The Community signing certificate has SHA-256 fingerprint `125d909f108502d3ddfeb31fdb4b14afb2b3c5191962c2142958c25705414e8f`.

The workflow fetches the game assets through Git LFS, checks the simulation and touch interface, and packages the release variant. A separate job uses an environment named `android-release`, restricted to the `main` branch. Its two secrets are `COMMUNITY_KEYSTORE_BASE64` (base64 PKCS12 keystore with alias `community`) and `COMMUNITY_STORE_PASSWORD`. The private signing identity must be retained for updates. Local builds continue to use the original package and signing setup.

## Art and sound

The [model gallery](docs/village-studio.png) uses one orthographic camera in Blender at 30 degrees elevation. Every building has a summer and a snow render. The checked-in sprites and atlases are ready to build. Regenerating them uses Blender 5.3, Node.js and `npm install --prefix .tools sharp@0.35.6`. Set `BLENDER` to the executable if Blender is installed outside the default macOS location.

```sh
tools/render.sh --winter
tools/render.sh --lights --winter
tools/render.sh --save --gallery --no-render
node tools/draw.cjs
node tools/pack.cjs
node tools/portraits.cjs
node tools/landmarks.cjs
tools/journal.sh --save
node tools/bindery.cjs
```

The [journal scene](art/Journal.blend) and buildings are modeled in Blender. The live menu adds buildings and inhabitants based on your save. The painted sign, seals, tools, landscapes, travel map, ending and portraits used ImageGen. Prompts and source sheets are in [art/source](art/source/). Original instrumental cues, ambience and sound effects used the Sound plugin. The processed audio ships with the project.

The typefaces are static instances of [Bitter](https://github.com/google/fonts/tree/main/ofl/bitter) and [Alegreya](https://github.com/google/fonts/tree/main/ofl/alegreya) under the SIL Open Font License. See [assets/fonts](assets/fonts/) for the licenses. To recreate the static fonts, run `python3 tools/fonts.py` with fonttools 4.69.1.
