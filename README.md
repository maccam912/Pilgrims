# Pilgrims

A single-player settlement game for Android built with Defold. Twelve people have come to a mountain valley. Four of them have nowhere to sleep. Before the river freezes, you need a reliable source of food, warm homes and someone left to chop wood.

[Android APK, version 1.5.0](dist/Pilgrims-1.5.0.apk) · [Playtest log](docs/checkpoints.md) · [Design](docs/design.md) · [Blender scene](art/Pilgrims.blend)

![Alder Falls in its thirteenth summer on Android](docs/alder-town.png)

## Play

Install the signed APK on an ARM Android device running Android 7 or newer. Play in landscape. The game works offline. Saves live in the app's private storage. Installing an update with the same signature keeps them. Uninstalling clears that storage.

- Press the wax seal on the [journal](docs/journal.png) to play. Once you have a town, the bound books open saved games and the green plus starts a new one. Try [Alder Vale at Settler difficulty](docs/valleys.png).
- Hold any main tool until its name appears. Slide along the strip to read the others, then release safely. The top left date opens the calendar. Tap the food basket to see how long supplies will last. Pause or cycle 1×, 3× and 8× at the top right.
- Build a cabin on clear land. Put a fishing pier on the highlighted bank and add a second fisher. Try a hunting lodge beside the trees, a woodcutter to split logs and a forester to keep the woods alive. Keep one adult free to build.
- Drag to pan and pinch to zoom. Use the eye to see through roofs and the house to find your hall. Tap a building for workers, priority, recipes and the reason work has stopped. Swipe across long lists to turn a page.
- For long connections, choose Paths, Connect, then [Map](docs/route-chart.png). Tap a destination. Clear land takes paths immediately. Workers gather the marked trees and rocks before finishing other sections. With Cobbled paths, workers can carve steps into a ridge.
- Open the [field guide](docs/guide.png) with the book in the pause menu. Follow the charter or set your own pace. A town can keep growing after the charter and the final journey.

## The people in the valley

Tap a home or open People to meet a resident. [Households](docs/household.png) stay put as neighbours come and go. Children can learn a trade at home. The [family record](docs/family.png) follows a parent, grandparents, children, siblings and grandchildren across valleys. Move a family into a spare house to keep them there, or allow moves to newly built, warmer homes.

Under Training, a job preference is free. It gives that person first choice of suitable work when there is a vacancy. A teacher can also train two apprentices at a school or four at a college. A master can help them learn faster. Workers keep previous trades when changing careers.

## A change in the wind

The date opens [the long season forecast](docs/long-seasons.png). A warning gives you two seasons to prepare. Insulate the town against two dangers, take a commission and exploit a new opportunity, or see how the valley fares on its own. A commission uses surplus goods made here while the season lasts. If the order falls short the goods come back. Protecting the town or filling an order can earn a [local custom](docs/customs.png) if you keep people warm, fed, housed and in good spirits.

## Across the passes

Each of thirteen valleys has its own river, resources, local conditions and calendar. The charter opens new towns. Founding parties take real people and goods from home. When you leave a town its people wait for you. Freight moves as time passes in any town.

Regional chapters reward steady supplies, expertise and trade. Build [district halls](docs/district-halls.png), commission a [local landmark](docs/landmarks.png), issue merchant orders and decide how to pay for public services. Earn a council seat in each valley. On [the lantern relay](docs/relay.png) you decide which town to visit next, when to hurry and which gifts will get the party home.

## Build and test

Open `game.project` in Defold or use the scripts from the project root. The scripts use the pinned Defold Bob archive, a JDK (tested with 25), curl and a POSIX shell with Bash. The first build downloads Bob unless `BOB` points to an existing jar. A macOS JDK in `.tools/jdk/Contents/Home` takes precedence over the system JDK.

```sh
tools/build.sh android
tools/verify.sh
tools/build.sh debug
luajit tests/ui.lua
luajit tests/storage.lua
luajit tests/balance.lua 24
luajit tests/relay.lua 300
luajit tests/turns.lua
luajit tests/paths.lua 130
```

The signed APK and checksum go to `dist/`. The debug package uses a separate app ID and saves. Verification uses the Android SDK at `$ANDROID_HOME` or `~/Library/Android/sdk`, with build tools 36.0.0 by default. The local signing key and password file in `~/.android/pilgrims/` must be backed up together to sign future upgrades. A new machine creates a different identity unless the files are restored or the three signing variables used by `tools/build.sh` are set. Keep the key and password outside Git.

The simulation in `sim/` runs under LuaJIT and Defold. The Android controls are in `main/` and `view/`. See the [test notes](docs/checkpoints.md) for long campaigns and the difference between simulation, emulator and device evidence.

## Art and sound

The [model gallery](docs/village-studio.png) uses one orthographic camera in Blender at 30 degrees elevation. Every building has a summer and a snow render. The checked-in sprites and atlases are ready to build. Regenerating them uses Blender 5.3, Node.js and `npm install --prefix .tools sharp@0.35.6`. Set `BLENDER` to the executable if Blender is installed outside the default macOS location.

```sh
tools/render.sh --winter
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
