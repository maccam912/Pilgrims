# Pilgrims · The Lantern Roads

## Design target

A village where a bad decision in July can be felt by a particular household in December. Mountain settlements live on different stretches of the same old trail. A few plumes of hearth smoke on the far side of the pass turn out to be people with their own winters to survive. The long game is about making a home that can look after other homes.

Keep the player close to the ground. A delivery means a villager carrying something down a road. A policy should be visible in the ledgers, the skyline or the people. A useful building should have an opportunity cost even with full stores. The camera needs to stay legible while half a dozen things are moving at once.

## Campaign plan

This is the design target. The game guide and release notes describe features in the build.

1. **The first thaw.** Four starting climates, three difficulties, twelve named settlers, immediate problems of shelter and heat. A short sequence of optional tasks teaches how to keep a wood and balance walking time against the number of producers. The game pauses for decisions and menus.
2. **The river charter.** Trade, harvesting, better homes, a bridge, interdependent work and journeys. Keep an expanding town warm through eight winters. The charter hands off to regional projects and a network of valleys instead of a victory screen.
3. **The high roads.** Found daughter towns with real people and stock, choose the next land, and specialize. An active valley continues on its local calendar. A closed valley keeps all its people and stock. It cannot multiply cargo offscreen. A route takes real surplus from one town and delivers it to another.
4. **The craft towns.** Find useful ground across the map. Stack processing steps to make durable material, woven goods, glass, devices and books. Develop water, transport, seed and fuel systems. Regional conditions should change which solution is cheapest. Preserve a viable small town for players who want to stay put.
5. **The long winters.** Later generations face changing weather, land use and civic needs. The council can take on competing commitments. Regional projects consume surpluses in stages. Long projects should make factories that were once optional matter again.
6. **The great works.** Late chapters ask multiple towns to supply each other. Leave an enduring change on the map and a record of the people who made it possible. Leave play open after the last project.

## Pacing tests

A day takes 6.5 seconds at normal speed. Four seasons of 24 days are 10.4 minutes per local year. A hundred hours is about 577 active years at that speed before pauses and decisions. At 3× and 8× the same play covers much more time. Measure progression both by local years and by player actions, with and without fast-forward. Long campaigns should support over a thousand years across the network, while a single valley should feel rewarding after one evening.

Use outcomes, exports, district infrastructure and generational milestones to open later content. Let people work toward several of these at once. A shortage should give a player time and choices to respond. A missed harvest or a council refusal should never permanently block a chapter. Avoid years of repeated popups, waiting for a clock with no choices, and repeated founding tutorials.

Track automated play separately from human experience. Seeded runs can disprove balance assumptions. They cannot prove hundreds of hours of enjoyment.

## Constraints on implementation

- Gameplay logic lives in Lua modules with fixed steps, deterministic random state and no dependency on the renderer. Headless runs use the same public actions as the game.
- Recreate terrain from a seed and keep only changes in the save. Keep old saves and a backup generation available on an interrupted write.
- Every building is modeled and rendered in Blender using the shared orthographic camera. Give new industries their own silhouettes with snow versions. Use a common ground projection and a single sun.
- Menus pause the simulation. Make the cause of an idle workshop visible. Touch and mouse interactions use the same command handlers. Each new screen needs a way back to its source.
- Android is the primary target. Test on an emulator at several landscape aspect ratios, exercise the release APK without a network permission, and keep local signing material outside the repository.
