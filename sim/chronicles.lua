-- Six local chapters per land. Goals are checked against actual work, buildings
-- and people in sim/projects.lua. M means made here and never counts imports.
local function B(key,n) return {"build",key,n or 1} end
local function M(key,n) return {"make",key,n} end
local function T(key,n) return {"send",key,n} end
local function H(key,n) return {"hall",key,n or 1} end
local function A(key,n) return {key,nil,n} end
local function tale(name,icon,story,goals,goods)
    return {name=name,icon=icon,story=story,goals=goals,goods=goods}
end
local book={}
-- The founding valley
book[1]={
    tale("Room at the table","hall",
        "The first council met on upturned barrels. Tonight the children set a long table and ask for a seat for the next valley.",
        {A("charter",1),B("trade"),A("relics",3)},{bread=52,ale=16,plank=22}),
    tale("The winter mail","chart",
        "A letter from over the pass arrived wrapped in a child’s mitten. Set up a regular post so the next one arrives dry.",
        {B("station"),M("chart",22),A("departures",10)},{cart=5,chart=12,canvas=18}),
    tale("Ink in the snow","folio",
        "A traveller drew every safe bend on a scrap of cloth. Teach new surveyors to bind such knowledge in a public atlas.",
        {B("college"),M("folio",128),H("lyceum"),A("neighbours",2)},{folio=32,ink=40,glass=28}),
    tale("The measured road","clock",
        "Every valley rings noon a little differently. Set the hall clock by the first light on the pass, then send copies downstream.",
        {B("clocktower"),M("clock",55),T("clock",10)},{gear=30,steel=75,lens=12}),
    tale("A hall for strangers","hearthcourt",
        "A party has arrived bearing old letters of introduction. Restore their family names to the public rolls and make a place for their children.",
        {H("hearthcourt",2),A("grown",52),A("occupants",95),A("healed",60)},{coat=48,tonic=30,lantern=22}),
    tale("The open chair","scroll",
        "The oldest surviving page of the charter names no ruler. At the end of the council table, leave one well-lit chair empty for anyone coming up the road.",
        {A("seals",9),A("neighbours",7),A("mastery",32),A("districts3",2)},{clock=20,folio=96,chart=58})
}
-- Larchwake
book[2]={
    tale("Count the stumps","forester",
        "The first cutters marked each stump with an axe notch. Their children have started counting the saplings that replace them.",
        {B("forester",2),B("sawyer"),M("plank",200)},{log=65,plank=18}),
    tale("The deer path","hunt",
        "A hind leads her fawns along a lane of moss between the cabins. Leave the gamekeepers enough wood to protect the crossing.",
        {H("woodward"),A("trees",90),M("hide",180)},{hide=26,coat=15,tools=12}),
    tale("Timber by the tide","cart",
        "Plank bundles reach the next valley warped by rain. Put the best timbers under canvas and hire a crew to see them through.",
        {B("cartwright"),T("plank",125),A("far",6),M("cart",64)},{canvas=33,cart=12,steel=25}),
    tale("The living canopy","woodward",
        "Young foresters build a second seat among trees older than the town. No beam for it may come from the oldest stand.",
        {H("woodward",2),A("trees",188),B("forester",4)},{log=180,glass=56,plank=110}),
    tale("Rafts of spring","boat",
        "The thaw once swept the footbridge away. Send flat-bottomed rafts to the families who now guard both banks.",
        {B("bridge",3),B("boatyard"),T("boat",14),A("far",14)},{boat=9,barrel=43,canvas=60}),
    tale("The cedar pledge","fir1",
        "A box of cones has come back from the first distant grove. Plant the progeny of these trees in every clearing and carve the planters’ names.",
        {A("trees",302),A("districts3",3),A("grown",80),T("log",560)},{plank=260,folio=80,lantern=48})
}
-- Cinder Beck
book[3]={
    tale("Hot stone","bath",
        "The families dig a trench from a hot spring to their washhouse. End the climb with a warm bath and a dry coat for every miner.",
        {B("bath"),B("well",2),M("coat",48)},{firewood=85,cloth=23}),
    tale("Green on the pick","copper",
        "Green stains on a pick point to copper. The miners want an assayer to share the proceeds, and a dry room for the tools.",
        {B("copperpit"),M("copper",85),B("steelworks")},{tools=18,copper=34,plank=45}),
    tale("Windows in the ice","glassworks",
        "Steam fogs every pane except the one by the water trough. Cover a hot spring with a glass roof to keep fresh greens alive.",
        {B("wintergarden"),M("glass",160),A("outpost",2),H("artificers")},{glass=62,brick=87,gear=10}),
    tale("Copper exchange","gear",
        "The bellows wheel will turn all winter if the cogs mesh. Test the gears at home before the convoy crosses the pass.",
        {M("gear",176),T("gear",44),B("copperpit",2)},{steel=92,copper=110,tools=38}),
    tale("A bath for every lane","tonic",
        "The stone basins are quiet on a bitter morning. Run a circuit of visits to the old and the sick while the bakers lend their carts.",
        {H("hearthcourt",2),B("clinic",2),M("tonic",220),A("healed",100)},{tonic=72,herbs=120,cart=18}),
    tale("Gardens under snow","wintergarden",
        "The children have tasted an apple on the shortest day. Build a chain of glasshouses and send their fruit to the coldest settlements.",
        {B("wintergarden",4),M("apple",4200),T("apple",450),A("far",18)},{glass=172,steel=141,lens=49})
}
-- Nine Reeds
book[4]={
    tale("Lines in the shallows","fish",
        "The boat families stake out fishing water with willow poles. Give two crews their own reach and keep the old bend free.",
        {A("fisheries",2),M("fish",240),B("smoke")},{smoked=51,log=32}),
    tale("Dry barrels","barrel",
        "A cargo of fish went sour on the road. The cooper proposes a new barrel with a double rim of iron.",
        {B("saltpan"),B("preserve"),M("barrel",42)},{salt=42,barrel=18,ore=16}),
    tale("River pilots","port",
        "A warm spring set three sawmills adrift. Give the pilots a permanent mooring and put a second bridge above the flooded bend.",
        {H("quay"),B("bridge",2),B("port"),M("boat",20)},{boat=4,canvas=29,lantern=16}),
    tale("A fleet in convoy","sailmaker",
        "One long sail is hard to mend in a crosswind. Cut a hundred little ones so boats can travel in pairs.",
        {B("sailmaker",2),T("salted",220),A("neighbours",3)},{canvas=100,barrel=48,steel=65}),
    tale("Soundings","chart",
        "The river’s deepest channel has shifted again. Stop at each timber pier to measure it with lead and line.",
        {A("fisheries",5),M("chart",244),B("bridge",4),H("quay",2)},{chart=77,gear=45,lens=27}),
    tale("The reed regatta","boat",
        "People are carrying painted skiffs over the watershed. The oldest pilot has agreed to start the race at the first bell of summer.",
        {B("boatyard",3),T("boat",50),A("mastery",27),A("far",16)},{boat=20,ale=180,lantern=80})
}
-- Honeycomb Hill
book[5]={
    tale("First blossom","hives",
        "A swarm has taken up residence in the travellers’ bell. Give the bees an orchard before the watchman rings it again.",
        {B("orchard",2),B("hives",2),M("honey",66)},{honey=22,plank=36}),
    tale("The cellar stairs","barn",
        "The keeper of the ice cellar counts a week of heat ahead. Fruit must come down from the terraces before it spoils.",
        {A("ice",1),B("barn",3),H("grange"),M("apple",550)},{brick=86,salt=38,jar=22}),
    tale("A cup of mead","brewery",
        "The cider makers and beekeepers have made a wager over which drink will bring the first silver from abroad.",
        {A("mead",1),B("tavern"),M("ale",370),T("ale",110)},{honey=58,ale=65,barrel=35}),
    tale("The pollinators’ mile","orchard",
        "Red cloth ties the trees that flower together. Wind that cloth between the granges to join the hills into one spring orchard.",
        {A("pollinated",5),H("grange",2),A("roads",124)},{cloth=86,canvas=46,cart=13}),
    tale("The wax seal","lantern",
        "Letters arrive with a little pressed bee on the flap. The instrument makers want their lanterns to carry the same mark.",
        {M("lantern",340),T("honey",335),A("neighbours",4),A("mastersFood",6)},{copper=64,lantern=55,ink=68}),
    tale("Table of a thousand meals","food",
        "Open the cellar to the road and share the whole harvest. Leave one empty plate for the next person in from the rain.",
        {B("orchard",9),A("pantry",7),A("occupants",123),T("bread",650)},{bread=390,apple=350,ale=180})
}
-- Iron Choir
book[6]={
    tale("The first anvil","smith",
        "The ringing above the work yard has stopped. Renew the tool chest with tempered edges and open another seam.",
        {B("mine",2),M("tools",110),A("tempering",1)},{tools=24,coal=25}),
    tale("The ore stairs","mine",
        "The path out of the pit is too steep for a loaded wagon. Keep the approaches clear and carry the stone to the new guild.",
        {H("artificers"),A("roads",80),M("ore",500)},{stone=102,plank=40,steel=25}),
    tale("Red shift","steelworks",
        "Two furnaces take turns heating the great crucible. A lesson in restraint keeps their thirst for ore from emptying the smithy.",
        {B("steelworks",2),M("steel",310),T("tools",70),B("kiln",2)},{steel=95,coal=68,gear=9}),
    tale("One clear note","gearworks",
        "The smiths test every casting with a small hammer. Set aside the ones that strike a clear note for the new signal gear.",
        {H("artificers",2),M("gear",250),T("steel",230)},{gear=55,copper=100,lantern=27}),
    tale("Aprons on the wall","coat",
        "The oldest apprentice keeps a worn apron on the wall beside each new one. Leave the row unbroken through the next change of masters.",
        {A("mastersCraft",11),A("grown",66),H("lyceum",2),A("sites",6)},{coat=78,hide=106,folio=60}),
    tale("Song of the mountain","bell",
        "The mountain returns each note a fraction late. Space the hammers and listening posts so the whole ridge sounds as one choir.",
        {A("districts3",3),T("gear",220),B("mine",5),A("outpost",6)},{steel=221,clock=28,lantern=72})
}
-- Goldthread
book[7]={
    tale("A well in the flax","well",
        "Dye left to dry on the grass outlines three places where water still rises. Sink wells before the flax takes root.",
        {B("well",3),A("watered",3),M("flax",44)},{cloth=19,stone=69}),
    tale("Knot garden","weave",
        "A twist of flax holds the family patterns. A second loom will let children try their hands without losing the warp.",
        {B("weave",2),M("cloth",165),B("sailmaker")},{flax=36,cloth=45,plank=32}),
    tale("Threads of fire","saffron",
        "The scarlet threads of the autumn crocus are worth more than the rest of the crop. Shelter the pickers between the terraces.",
        {B("garden",2),M("saffron",120),A("outpost",3),T("cloth",128)},{saffron=47,canvas=41,tonic=12}),
    tale("The tent fair","canvas",
        "A guest from the frozen north demonstrates a clever seam that will shed a gale. Build a canvas street of sheltered stalls.",
        {B("market",4),T("canvas",200),A("roads",166)},{canvas=140,lantern=41,ale=72}),
    tale("Dyers of the high sun","jar",
        "The dyers keep a different colour in each glazed pot. Combine the apprenticeship rolls so no shade leaves with the last keeper.",
        {A("mastersCraft",9),H("lyceum",2),M("jar",540),T("saffron",170)},{jar=106,folio=64,ink=81}),
    tale("The map in the cloth","chart",
        "Every town sends one square of cloth. Stitch together the roads, every river and the people who once crossed them.",
        {A("neighbours",8),B("garden",4),T("coat",330),A("grown",82)},{cloth=230,saffron=117,chart=88})
}
-- Glass Tarn
book[8]={
    tale("The lake below","crystal",
        "A sheet of clear ice makes the lake look bottomless. The cutters ask for a route to the first quartz ridge, clear of the water.",
        {B("crystalpit"),B("bridge"),M("quartz",90)},{tools=21,quartz=38}),
    tale("A steady flame","glassworks",
        "The first panes broke in a cold draught. House the furnace fires together to keep one long steady heat.",
        {B("glassworks",2),M("glass",186),H("artificers")},{glass=66,coal=62,brick=80}),
    tale("The faint star","lens",
        "Two children spotted a star in daylight. Their teacher wants to show the whole class with a pair of polished lenses.",
        {B("optic"),M("lens",56),T("glass",144),B("college")},{lens=21,folio=30,steel=72}),
    tale("Moon tables","surveyor",
        "The moon touches a different peak each evening. Compare notebooks on both sides of the tarn to measure the seasons.",
        {H("lyceum",2),M("chart",186),A("far",12)},{chart=63,clock=12,ink=78}),
    tale("Ice lamps","lamp",
        "The lampwrights have set a star of green glass beside the ice. Keep a line of lights burning all the way from the lake to the farthest homes.",
        {B("lamp",4),A("lit",25),T("lantern",200),A("roads",178)},{copper=101,lantern=61,lens=45}),
    tale("The second sky","optic",
        "Old star charts have begun to disagree with the sky. Send a set of matched lenses along every road and invite a new generation to look up.",
        {T("lens",280),B("crystalpit",3),A("neighbours",7),A("districts3",3)},{lens=96,clock=27,folio=120})
}
-- Grey Shoals
book[9]={
    tale("The turning tide","brine",
        "The sea retreats farther every spring. Mark the warm shallows where a pan of brine turns to salt before the light fades.",
        {B("saltpan",2),M("salt",78),A("fisheries",2)},{salt=40,smoked=60}),
    tale("One good run","salted",
        "The merchants leave just as the great run of fish reaches the nets. Hold back a share for the winter boats.",
        {B("preserve",2),M("salted",100),H("quay")},{salted=80,barrel=16,plank=37}),
    tale("A road of staves","cooper",
        "Barrel staves found years after a wreck point to a safe path across the marshes. A good cooper can read the grain like a map.",
        {B("cooper",2),T("salt",255),M("barrel",288),A("roads",111)},{barrel=74,boat=6,tools=30}),
    tale("Deep keels","boat",
        "The old fleet draws too much water at low tide. Teach the yard to lay shallow keels and send the new boats inland.",
        {B("port"),M("boat",114),T("boat",24)},{steel=121,canvas=89,gear=40}),
    tale("Brine for the pass","pickles",
        "A village three ridges away has lost the root harvest. Pack the best vegetables under salt before the pass closes.",
        {M("pickles",1050),T("pickles",450),B("saltpan",4),H("grange",2)},{pickles=270,salt=132,jar=78}),
    tale("Lanterns for the lost","quay",
        "A line of small lights appears each year on the edge of the marsh. Leave a lantern for every name in the boatmen’s book.",
        {A("lit",32),H("quay",3),T("salted",820),A("neighbours",7)},{lantern=130,folio=82,boat=18})
}
-- Vellum Vale
book[10]={
    tale("The woodcut","ink",
        "A fallen tree has a curious mark in its heartwood. Preserve the print on paper before the rings begin to crack.",
        {B("papermill"),B("inkshop"),M("paper",100)},{paper=42,ink=15}),
    tale("The students’ ward","clinic",
        "The students cough through their recitations. Build a clean room near the well and put a nurse on the road.",
        {B("clinic",2),H("hearthcourt"),A("healed",10)},{herbs=39,cloth=27,folio=12}),
    tale("The borrowers’ oath","folio",
        "The library is out of space. Lend its books to other valleys and ask only for notes in the margins when they come back.",
        {B("binder",2),T("folio",76),H("lyceum"),B("college")},{folio=49,paper=83,ink=32}),
    tale("Page by page","paper",
        "Rain flooded the shelves beneath the west stairs. Retrace the pressed flowers and herb notes on a fresh run of paper.",
        {M("paper",1250),B("healer",3),M("tonic",180)},{paper=180,tonic=46,jar=52}),
    tale("A place in the margin","school",
        "The binders have left a wide margin beside the first chronicle. Invite every new apprentice to draw their trade there.",
        {A("grown",64),A("mastersCare",6),B("school",3),A("districts3",2)},{folio=112,ink=100,hide=92}),
    tale("The wandering shelves","cart",
        "Shelves are fitted to the sides of the spring wagons. At each stop the keeper will spend a night listening to the town’s own account of its founding.",
        {A("neighbours",8),T("folio",410),T("chart",215),B("station",3)},{cart=39,folio=162,lantern=73})
}
-- West Crag
book[11]={
    tale("A gust through the loft","mill",
        "The wind turned the mill through the night and the bread rose early. A second wheel could feed the whole slope.",
        {B("mill",2),M("flour",75),B("bakery")},{flour=22,bread=60}),
    tale("Wide hearths","firewood",
        "The north wall bows in a gale. Bring the families inside thicker walls before the wind carries the snow indoors.",
        {B("rowhouse",3),H("hearthcourt"),M("firewood",1800)},{brick=118,firewood=146,coat=26}),
    tale("A mason’s ladder","quarry",
        "Each morning a rope and a sledge bring stone down to the pass. Save a broad landing for the next stonecutters’ school.",
        {B("quarry",4),T("stone",360),A("outpost",4),B("station",2)},{steel=57,stone=162,cart=12}),
    tale("Turn with the wind","gear",
        "The new stone tower has a wooden cap that follows the wind. Teach the far bank to align its own wheels.",
        {M("gear",298),M("flour",880),T("flour",206)},{gear=63,canvas=81,glass=76}),
    tale("A ladder of fires","watch",
        "Smoke in the next valley gives no hint of its cause. Train a lookout for every skyline and lay out a patrol route.",
        {A("watch",85),B("watch",4),A("roads",192),B("bridge",3)},{lantern=58,tools=72,chart=62}),
    tale("Loaves for the climb","bread",
        "A pilgrim swears the aroma of baking bread carried her the last mile. Stock the stone shelters along that road before winter.",
        {B("bakery",4),M("bread",16000),T("bread",1240),A("mastersFood",10)},{bread=450,flour=160,firewood=242})
}
-- Ash Orchard
book[12]={
    tale("A green shoot","apple",
        "New leaves have broken through last year’s ash. Fence the first saplings and ask the orchard keepers to save the seeds.",
        {B("orchard",3),A("pollinated",2),M("apple",250)},{apple=95,log=40}),
    tale("Set the fruit aside","pickles",
        "The hills have begun to whisper again. Store one harvest under salt and the next under glass.",
        {B("pottery"),M("pickles",120),B("glassworks")},{pickles=70,glass=58,brick=67}),
    tale("The sheltered acre","wintergarden",
        "Falling cinders leave pinholes in the leaves. Fit a pair of frames above the springs and protect the most delicate beds.",
        {B("wintergarden",2),M("glass",360),A("outpost",4),H("grange")},{glass=120,gear=26,steel=61}),
    tale("A bitter cure","tonic",
        "The first remedy was bitter enough to turn a spoon black. The apothecaries will soften the next one with honey.",
        {B("apothecary",2),M("tonic",368),T("tonic",130)},{tonic=63,honey=80,saffron=56}),
    tale("The falling gardens","garden",
        "The terrace steps have begun to slip. Set the orchard walls again and leave room along the path for the crocus pickers.",
        {B("garden",3),A("watered",9),A("pollinated",7),A("roads",162)},{brick=215,tools=74,ale=112}),
    tale("Grafts and keepsakes","orchard",
        "The original apple tree has split in two. Keep its branches alive on younger roots and carry fruit from the new grove across the mountains.",
        {B("orchard",12),A("grown",110),T("apple",1700),H("grange",3)},{apple=520,honey=174,folio=102})
}
-- White Cairn
book[13]={
    tale("The long blue hour","coat",
        "Dusk comes early on the glacier. Set a basket of coats beside the last sheltered bend before the long walk home.",
        {B("tailor",2),M("coat",74),A("insulated",16)},{coat=32,firewood=116}),
    tale("Under one flame","hearthcourt",
        "A lantern in a window can guide the whole village home through a snow squall. Light the path from the quarry first.",
        {H("hearthcourt"),B("lamp",2),A("lit",10)},{lantern=34,brick=81,tonic=22}),
    tale("A clock for the dark","clock",
        "For days the sun fails to cross the rim of the valley. Mark the start of each watch with a bell and a warm meal.",
        {B("clocktower"),M("clock",44),H("lyceum"),T("lantern",108)},{clock=18,lens=26,gear=47}),
    tale("Two winters’ bread","barn",
        "A marker of stacked stone has vanished under fresh snow. The keepers fear the supply party may not see the road until next year.",
        {A("foodDays",56),A("fuelStock",580),A("insulated",90)},{bread=370,salted=160,firewood=296}),
    tale("Beyond the marker","lantern",
        "The scouts report smoke far beyond the cairn. Keep the depot lit at all hours and send the road families a set of matched clocks.",
        {T("clock",108),A("outpost",7),A("lit",42),A("districts3",3)},{lantern=110,chart=93,clock=24}),
    tale("A light to answer","clocktower",
        "For the first time a light answers from every inhabited pass. Let the young keepers hold the clock key through the longest night.",
        {A("seals",13),A("neighbours",9),T("clock",260),A("grown",105)},{clock=42,lens=84,lantern=144})
}
return book
