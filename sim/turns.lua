-- Local almanac. Each entry has two pressures, an opportunity, a defence and
-- a commission. Effects are the source of both the simulation and the labels.
local Y={bands={{},{},{},{}},byid={},list={}}
local function add(band,key,title,icon,seasons,observed,risks,gain,defence,cost,work,good,amount,custom,closing)
    local t={id=key,band=band,title=title,icon=icon,seasons=seasons,observed=observed,risks=risks,gain=gain,
        defence=defence,cost=cost,work=work,good=good,amount=amount,custom=custom,closing=closing}
    assert(not Y.byid[key])
    Y.byid[key]=t
    Y.list[#Y.list+1]=t
    local group=Y.bands[band];group[#group+1]=t
end
-- A small town can prepare for the first changes with ordinary materials.
add(1,"rime","Rime on the sill","snow",6,
    "Goose feathers freeze to the glass. The first ice has come down from the high lakes. A weaver is buying coats for the pass.",
    {{"temperature",-5},{"heat",35}},{"tailor",45},"Line the walls",{log=24,stone=12},"Dress the porters","coat",16,"hearth",
    "The last ice hangs in the eaves like a row of teeth. Children keep a piece in a bucket until noon.")
add(1,"willows","The thirsty willows","well",7,
    "Bark peels from the willows. Gardeners can save a plot with a well. The low water is exposing seams of iron in the bank.",
    {{"dry",-46},{"temperature",4}},{"mine",52},"Dig cisterns",{stone=22,tools=2},"Sell exposed ore","ore",42,"water",
    "When the rain comes, someone scratches a mark for the low water on the first stone of the well.")
add(1,"shoal","The river turns brown","fish",6,
    "A landslip upstream has filled the nets with silt. Game flushes from the tangled alder. The boatmen would trade for smoked meat.",
    {{"fish",-55},{"sawyer",-38}},{"hunt",38},"Clear the channel",{log=18,tools=3},"Provision barges","smoked",90,"pantry",
    "The boats come back white at the waterline. There are bright little fish in every quiet eddy.")
add(1,"woodworm","Hollow branches","forester",8,
    "A white beetle tunnels through the timber. Even the good logs split on the saw. Fallen crowns make excellent firewood.",
    {{"forester",-43},{"sawyer",-35}},{"cutter",42},"Peel the bark",{tools=2,firewood=34},"Light the camps","firewood",150,"work",
    "Finches find the last grubs. Carpenters save a piece of lacework bark for the school.")
add(1,"rain","A summer of rain","rain",6,
    "The hillside is slick with runoff. Grain sweats in the loft. The wet woods have filled with good mushrooms.",
    {{"pace",-31},{"rot",110}},{"gather",54},"Lay duckboards",{log=22,stone=12},"Gather baskets","berries",134,"roads",
    "A wet sock on a stick becomes the flag of the little market that springs up at the end of the duckboards.")
add(1,"smoke","The charcoal haze","kiln",8,
    "Smoke from the lower valley has settled on the roofs. The healers are worried about coughs and want bundles of fresh herbs.",
    {{"sick",135},{"mood",-9}},{"healer",55},"Open a clean ward",{cloth=4,herbs=6},"Supply the ward","herbs",39,"care",
    "The first blue morning, everyone comes out to look. A flock of geese traces a line across the light.")
add(1,"stony","Knots in the grain","tools",5,
    "The first new timber twists around nails. Tools break in the hands of good joiners. Smiths offer to work a second shift.",
    {{"wear",110},{"builders",-24}},{"smith",41},"Brace the frames",{stone=14,plank=12},"Sharpen blades","tools",26,"work",
    "The smith hangs a ring of broken blades above the door. Every visitor has a theory about the grain.")
add(1,"tables","A thousand places","tavern",6,
    "Families from the low villages arrive for a season of weddings. They eat at the common table and bring good barley for the brewers.",
    {{"meals",22},{"purse",-28}},{"brewery",60},"Open a guest kitchen",{roots=44,plank=8},"Brew wedding ale","ale",56,"feast",
    "One table is left out in the rain. It will stand on the green for as long as people remember the names of the couples.")
-- Charter years. Pressure moves from the river into the workshops.
add(2,"lanes","The broken road","cart",8,
    "The mountain road slips half a yard whenever the bells ring. Caravans are light. Timber rafts can still reach the sawmills.",
    {{"purse",-60},{"pace",-25}},{"sawyer",53},"Shore up the pass",{plank=30,tools=5},"Replace decking","plank",96,"roads",
    "The first heavy cart carries a wheel to stand at the crossroads. Every driver touches it for luck.")
add(2,"mildew","The speckled loaf","bread",7,
    "Bakers are finding black spots in the flour. The dry salt beds outside town have never been so busy.",
    {{"bakery",-53},{"rot",160}},{"saltpan",60},"Dry the bins",{brick=24,coal=16},"Salt for the road","salt",67,"pantry",
    "The bakers slice the first clean loaf thin enough for everyone to get a piece.")
add(2,"reed","Whistling reeds","wind",8,
    "The reed beds sing through the night. Gusts carry sparks and drive the millstones hard enough to grind a second harvest.",
    {{"heat",51},{"builders",-35}},{"mill",70},"Hang wind screens",{cloth=22,log=35},"Mill for the pass","flour",168,"hearth",
    "At the last turn of the sails the miller pours a line of meal across the threshold for the birds.")
add(2,"herds","Deer on the move","hunt",10,
    "The herds have crossed the ridge and taken the hunters with them. Shepherds have the deep meadows to themselves.",
    {{"hunt",-62},{"gather",-28}},{"fold",78},"Cut forest tracks",{tools=6,smoked=34},"Fleece for the guild","wool",51,"feast",
    "The deer return at dusk at the heels of the last shepherd. The first fawn sleeps in the sheepfold.")
add(2,"looms","The dyers’ strike","weave",6,
    "The foreign dyers refuse to take another bolt until their wages are paid. Potters are firing jars to hold the unspent dye.",
    {{"weave",-51},{"tailor",-36}},{"pottery",58},"Pay the dyers",{coin=248,ale=23},"Bottle the dye","jar",54,"work",
    "On market day the dyers unroll a length of blue cloth from one end of the street to the other.")
add(2,"banks","The river climbs","bridge",9,
    "The current is cutting a new bank under the towpath. Fish swim between the trunks. The river crews need food that travels well.",
    {{"sawyer",-63},{"pace",-29}},{"fish",60},"Drive piles",{plank=38,stone=47},"Feed the crews","fish",205,"water",
    "A high mark is cut into the gate. A small boat is found in the fork of a tree.")
add(2,"cinders","Red on the snow","coal",8,
    "A glowing seam on the mountain gives off clouds of fine ash. Root crops taste of smoke. The kiln crews have found new fuel.",
    {{"harvest",-38},{"sick",93}},{"kiln",48},"Cover the fields",{cloth=26,plank=24},"Fill the coal bins","coal",130,"care",
    "A child brings the first clean carrot into the hall. It is six fingers long and twisted into a knot.")
add(2,"mail","An empty postbag","scroll",7,
    "The postmaster has vanished with the winter letters. Lessons falter. A search party needs paper to print the missing notices.",
    {{"study",-52},{"mood",-14}},{"papermill",66},"Hire new riders",{coin=225,coat=9},"Print the notices","paper",91,"books",
    "The postmaster comes home with a bandaged ankle. Some of the letters bear small round otter bites.")
-- A connected economy makes more demanding choices possible.
add(3,"bell","The silent bell","clocktower",9,
    "A hairline crack runs through the tower bell. Nobody agrees on the time to start a shift. Gear cutters know a way around the problem.",
    {{"craft",-34},{"pace",-24}},{"gearworks",68},"Cast the bell",{copper=37,steel=22},"Make escapements","gear",42,"work",
    "The new bell rings once at sunrise. By nightfall everyone claims to have heard it first.")
add(3,"brass","Copper fever","copper",8,
    "Word of green stone has filled the hills with prospectors. They pay handsomely for ore but leave their broken tools where they fall.",
    {{"wear",136},{"meals",17}},{"copperpit",70},"Hire stewards",{coin=570,cart=6},"Serve the foundries","copper",132,"roads",
    "A necklace of the first polished stones goes to the person who found the spring below the diggings.")
add(3,"longnight","The long blue night","lantern",11,
    "Even at noon the lamps are lit. White moths sleep on the north windows. The chandlers have perfected a cold, clear flame.",
    {{"temperature",-7},{"mood",-16}},{"lanternwright",68},"Glaze the shutters",{glass=45,brick=64},"Light the streets","lantern",53,"hearth",
    "On the first clear dawn the lamplighters put their ladders down and climb the hill to see the sun.")
add(3,"seals","A quarrel over seals","chart",8,
    "Two courts claim the same bridge toll. The traders keep their purses shut until someone can draw a new map of the border.",
    {{"purse",-73},{"builders",-25}},{"surveyor",68},"Buy a right of way",{coin=910,folio=9},"Map the boundary","chart",38,"books",
    "They settle the boundary at the old pear tree. When the tree flowers each court sends the other a basket.")
add(3,"brood","The missing queens","hives",9,
    "Empty hives are found with the honey untouched. The orchard keepers fear a poor harvest. Groups of picklers come up from the flats.",
    {{"hives",-69},{"fruit",-48}},{"preserve",57},"Bring in new queens",{jar=37,honey=95},"Fill the crocks","pickles",206,"pantry",
    "A swarm hangs from the sign above the tavern. Everyone eats outside until the bees have gone to bed.")
add(3,"fever","A stranger’s fever","tonic",7,
    "A fever that starts with a red ear has reached the lower houses. The apothecaries need saffron for a new cordial.",
    {{"sick",320},{"mood",-12}},{"apothecary",69},"Set up infirmaries",{cloth=43,herbs=58},"Brew the cordial","tonic",36,"care",
    "The wash line comes down from the infirmary. Clean sheets are folded and sent to the newest parents.")
add(3,"rebuild","The kiln road","brick",10,
    "A high road is being laid across the valley. The builders have first pick of the stone. A travelling kiln is firing brick in a single night.",
    {{"quarry",-64},{"wear",100}},{"brickworks",87},"Lease a second face",{steel=29,tools=31},"Pave the road","brick",315,"roads",
    "Someone presses a thumb into the last soft brick. The mark fills with rain.")
add(3,"tide","The homeward fleet","boat",7,
    "A fleet waits at the river mouth for a fair wind. Every dry room is full of hungry sailors. The sail lofts are taking on helpers.",
    {{"meals",28},{"rot",96}},{"sailmaker",73},"Moor winter barges",{barrel=34,salted=77},"Sew spare sails","canvas",56,"feast",
    "The sailors leave singing. That summer every small boat flies a scrap of white cloth from its bow.")
-- Long established towns can take on letters from further afield.
add(4,"frostline","The glacier walks","ridge",12,
    "Across the valley a boulder appears in a field where none stood last spring. The ice has moved a hand’s span in a night.",
    {{"temperature",-9},{"heat",60}},{"steelworks",82},"Raise a stone skirt",{brick=155,cart=17,glass=46},"Forge ice shoes","steel",185,"hearth",
    "When the ice withdraws it leaves a pale scar above the road. Travellers lay their mittens on the warm rock.")
add(4,"comet","The ragged star","lens",8,
    "A second moon seems to drag a silver brush across the sky. Night watches have taken a toll on the workers. Every court wants a lens.",
    {{"pace",-37},{"mood",-19}},{"optic",81},"Share night watches",{lantern=44,ale=84},"Grind star lenses","lens",64,"books",
    "On the last night a boy draws the tail of the star across the margin of a ledger. The keeper leaves the page open.")
add(4,"redwater","The rust spring","watergate",9,
    "The water runs red in the upper village. Old pipes have split. The coopers are testing a new iron hoop for fresh water barrels.",
    {{"sick",292},{"dry",-59}},{"cooper",85},"Lay new pipes",{copper=96,gear=24,brick=97},"Send fresh water","barrel",98,"water",
    "The first cup from the new spring is passed from door to door. It tastes faintly of apples.")
add(4,"fire","Bells in the pines","watch",7,
    "Lookouts stand above a belt of burned forest. The forest road is closed to wagons. Salvage crews are building boats from the fallen pine.",
    {{"forester",-61},{"purse",-48}},{"boatyard",91},"Cut a firebreak",{tools=60,cart=14,coat=39},"Ferry the timber","boat",19,"care",
    "On the first black stump above the village a child finds a cup of green moss.")
add(4,"clock","Seven minutes slow","clock",10,
    "Every clock east of the pass has fallen seven minutes behind. Forges wait for parts. A clockmaker offers a winter of teaching.",
    {{"craft",-43},{"wear",84}},{"clockmaker",90},"Rebuild the works",{gear=48,lens=22,coin=1050},"Set the clocks","clock",31,"work",
    "The clockmaker leaves a case of seven tiny files, each worn to a different shape.")
add(4,"refuge","Warm beds for winter","house",11,
    "A line of hearths beneath the cliffs has gone dark. Families from the road need a season of care. The old glasshouses have been reopened.",
    {{"meals",35},{"heat",43}},{"wintergarden",84},"Prepare guest houses",{coat=66,smoked=188,glass=51},"Tend winter beds","roots",525,"feast",
    "When the last guest sets out, the path home is marked with a green ribbon at every turn.")
add(4,"press","Things worth keeping","folio",8,
    "A flood in the great library has made the low rooms smell of ink. Scholars are laying the town records over every warm hearth.",
    {{"study",-64},{"heat",49}},{"binder",94},"Raise the archives",{canvas=63,plank=135,ink=43},"Bind new copies","folio",84,"books",
    "The scribes return the books a leaf at a time. The stains by the binding make a map of the low country.")
add(4,"silverfish","Salt in the grass","salted",9,
    "A pale tide reaches the roots of the grass. Crops wither from below. The boat crews haul in more silver fish than their nets can hold.",
    {{"harvest",-57},{"rot",135}},{"fish",72},"Flush the soil",{barrel=71,gear=25,cart=18},"Cure the catch","salted",415,"pantry",
    "The first blade of grass to grow through the white crust is pressed between two pages of the almanac.")
return Y
