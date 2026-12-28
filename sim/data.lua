-- Quantities are actual stock units. A shift is measured in days of work at the site,
-- so walking each load home affects real throughput.
local D = {
    season_length = 24, year_length = 96, ticks = 12, day_seconds = 6.5,
    seasons = {"Spring", "Summer", "Autumn", "Winter"},
    climates = {
        {name="Alder Vale", note="A mild river valley with thick forests along the banks.", cold=0, wood=0, farm=1, start=1, phase=.13},
        {name="The High Pass", note="Iron-rich ridges. Long frosts reward hunting and wool coats.", cold=-5, wood=.04, farm=.8, start=.95, phase=1.6},
        {name="Sunreach", note="Fertile meadows, lean timber and a long dry summer.", cold=2, wood=-.14, farm=1.28, start=1, phase=3.2},
        {name="Mistwater", note="A broad river, rich fishing and biting winds. Ore lies across the water.", cold=-2, wood=-.04, farm=.94, start=.96, phase=4.7}
    },
    modes = {
        {name="Sheltered", note="Full carts, slower hunger and gentler winters.", stock=1.4, needs=.81, harsh=.68},
        {name="Settler", note="A fair start. Prepare food and firewood before the frost.", stock=1, needs=1, harsh=1},
        {name="Exile", note="Scarce stores, harsher weather and faster wear.", stock=.72, needs=1.12, harsh=1.22},
    },
    stock_order = {"log","stone","firewood","plank","ore","coal","tools","coat","herbs","hide","wool","flax","cloth","grain","flour","ale","berries","fish","meat","roots","apple","bread","smoked","honey","coin"},
    item = {}, building = {}, tech = {}, branches = {}, build_groups = {}, population_limit=360,
    food = {"fish","meat","berries","apple","roots","bread","smoked","honey"}
}
local function item(id,name,price,limit,desc,rot)
    D.item[id]={name=name,price=price,limit=limit,desc=desc,rot=rot}
end
item("log","Logs",3,110,"Fell trees or staff a forester. Used to build, saw planks and split firewood.")
item("stone","Stone",4,80,"Mark boulders or work a quarry near exposed rock. Needed for foundations.")
item("firewood","Firewood",1,150,"Split logs at a woodcutter. Homes, ovens and smokehouses burn it.")
item("plank","Planks",6,64,"Saw logs by the river. Planks support workshops, bridges and sturdy homes.")
item("ore","Iron ore",6,55,"Mark rusty rocks or build a mine near them. Smiths use ore to forge tools.")
item("coal","Charcoal",4,44,"Burn logs in a kiln. Fuel for the efficient steel recipe at the smithy.")
item("tools","Tools",15,28,"Smiths work ore into tools. Running short slows workers and builders.")
item("coat","Coats",17,25,"Tailors sew hides or cloth. A coat stays with its owner for three years.")
item("herbs","Herbs",5,46,"Herbalists gather woodland remedies. Healers use these when someone falls ill.")
item("hide","Hides",6,40,"Hunters bring back pelts with meat. Two hides make a warm coat.")
item("wool","Wool",5,48,"Sheep provide wool and meat. Weave wool into cloth.")
item("flax","Flax",3,64,"Sow flax in a field. Weavers turn bundles into cloth.")
item("cloth","Cloth",10,40,"Weave wool or flax. A tailor turns cloth into coats.")
item("grain","Grain",2,180,"Harvest wheat or trade for grain. Mill for flour, or brew for ale.")
item("flour","Flour",3,84,"Grind grain at a windmill. Bakers need flour and firewood.")
item("ale","Ale",7,48,"Brew grain or honey. Taverns share it for lasting cheer.")
item("berries","Berries",2,95,"Gather in forests from spring to autumn. Spoils quickly.",.009)
item("fish","Fish",2,94,"Fish along the river. Smoking the catch makes longer-lasting rations.",.014)
item("meat","Meat",2,98,"Hunt in deep woods or tend sheep. Smoke meat to preserve it.",.012)
item("roots","Roots",2,210,"Grow vegetables in a field. Good keepers, especially in a barn.",.0025)
item("apple","Apples",2,140,"Harvest orchards each autumn. Nearby hives improve the yield.",.004)
item("bread","Bread",3,180,"Bake flour with firewood. A good use for a heavy wheat harvest.",.003)
item("smoked","Smoked food",4,180,"Smoke meat or fish with firewood. Packs well for journeys.",.00065)
item("honey","Honey",5,57,"Beekeepers tend hives near flowers and orchards. Keeps all year.",0)
item("coin","Silver",1,9999,"Earn silver through requests, expeditions and sales to passing merchants.")
local function group(name,ids)
    D.build_groups[#D.build_groups+1]={name=name,ids=ids}
end
group("Hearth",{"cabin","cutter","well","shed","barn","house"})
group("Wilds",{"gather","fish","hunt","forester","quarry","mine"})
group("Farms",{"field","orchard","fold","hives","mill","bakery"})
group("Craft",{"sawyer","smith","kiln","smoke","weave","tailor"})
group("Village",{"healer","school","market","brewery","tavern","clinic","bath","chapel"})
group("Frontier",{"bridge","watch","trade","camp","beacon","hamlet"})
local function def(id,name,log,stone,plank,labor,jobs,role,desc,opt)
    local b=opt or {}
    b.key=id; b.name=name; b.cost={}
    if log>0 then b.cost.log=log end
    if stone>0 then b.cost.stone=stone end
    if plank>0 then b.cost.plank=plank end
    b.labor=labor; b.jobs=jobs; b.role=role; b.desc=desc
    D.building[id]=b
end
local function recipe(label,need,out,days)
    return {label=label,need=need,out=out,days=days or 1.5}
end
def("hall","Settlers’ hall",0,0,0,0,0,"","Village centre, supply depot and four beds. Open the council to set policy.",{beds=4,store=true})
def("cabin","Log cabin",12,3,0,5,0,"","Four beds. A roof keeps out the wind, but families still need firewood.",{beds=4})
def("house","Stone house",6,17,7,10,0,"","Six beds. Thick walls nearly halve the fuel needed by the people inside.",{beds=6,tech="stonework"})
def("cutter","Woodcutter",8,2,0,4,2,"Woodcutter","Split logs for winter. Set a firewood target in Stores to leave logs for building.",{recipes={recipe("Split logs",{log=2},{firewood=10},1.96)}})
def("well","Well",4,8,0,4,0,"","Protects nearby homes from sickness and helps put out fires within five tiles.",{radius=5})
def("shed","Storehouse",9,2,0,4,0,"","Workers deliver loads here. Shorter walks speed production. Adds room for materials.",{store=true})
def("barn","Granary",14,5,2,7,0,"","Reduces spoilage. Workers deliver here too.",{store=true})
def("gather","Gatherers’ hut",9,2,0,4,3,"Gatherer","Pick berries in nearby woods. Richer among trees, dormant in winter.",{radius=4,terrain="wood",recipes={recipe("Forage",{},{berries=6},1.66)}})
def("fish","Fishing pier",12,2,0,5,3,"Fisher","Needs a riverbank. Fish all year. Leave room between piers to avoid overfishing.",{radius=4,terrain="bank",recipes={recipe("Cast nets",{},{fish=6},1.66)}})
def("hunt","Hunting lodge",11,3,0,5,2,"Hunter","Nearby woodland yields meat and hides, even in winter. Space lodges apart.",{radius=5,terrain="wood",recipes={recipe("Track deer",{},{meat=5,hide=1},1.69)}})
def("forester","Forester",10,3,0,5,3,"Forester","Harvest and replant trees. Switch to planting only to restore a cleared wood.",{radius=4,terrain="wood",recipes={recipe("Thin & plant",{},{log=6},1.61),recipe("Plant only",{},{},1.47),recipe("Clear-cut",{},{log=8},1.38)}})
def("quarry","Quarry",16,0,0,7,3,"Mason","Site beside grey boulders or a ridge. Quarry stone without removing the outcrop.",{radius=2,terrain="stone",recipes={recipe("Cut blocks",{},{stone=5},1.95)}})
def("mine","Iron mine",16,8,4,9,3,"Miner","Needs rusty iron rock nearby. Leave the outcrop intact to mark the vein.",{radius=2,terrain="ore",recipes={recipe("Dig ore",{},{ore=4},1.9)}})
def("field","Field",5,0,0,3,2,"Farmer","Choose roots, wheat or flax. Sow in spring or early summer and harvest before frost.",{radius=3,crops={"roots","grain","flax"}})
def("orchard","Orchard",7,2,0,4,2,"Orchardist","Tend in summer, harvest in autumn. Two years to full yield. Hives help.",{radius=4,tech="horticulture"})
def("fold","Sheepfold",13,4,2,7,2,"Shepherd","A starter flock yields wool and meat. In winter feed grain for a steady supply.",{tech="herding",recipes={recipe("Tend sheep",{},{meat=3,wool=2},1.94)}})
def("hives","Bee yard",7,2,2,4,1,"Beekeeper","Lasting honey in warm weather. Increases yields on nearby fields and orchards.",{tech="horticulture",radius=4,recipes={recipe("Keep bees",{},{honey=4},1.72)}})
def("mill","Windmill",14,8,5,8,2,"Miller","Grind grain into flour for the bakery.",{tech="milling",recipes={recipe("Grind grain",{grain=4},{flour=6},1.36)}})
def("bakery","Bakery",8,9,3,7,2,"Baker","Stretch a grain harvest into bread. Reserve enough fuel to heat homes.",{tech="milling",recipes={recipe("Bake loaves",{flour=4,firewood=1},{bread=13},1.46)}})
def("sawyer","Sawmill",14,4,0,6,2,"Sawyer","A waterwheel drives the saw. Build on a riverbank to turn logs into planks.",{terrain="bank",recipes={recipe("Saw logs",{log=3},{plank=5},1.46)}})
def("smith","Smithy",11,9,0,7,2,"Smith","Forge iron tools. The steel recipe uses charcoal for a better return on ore.",{recipes={recipe("Iron tools",{ore=2,log=1},{tools=2},1.68),recipe("Steel tools",{ore=2,coal=2},{tools=4},1.77)}})
def("kiln","Charcoal kiln",5,12,2,6,2,"Collier","Turn logs into charcoal. Lets smiths run the steel recipe.",{tech="smelting",recipes={recipe("Char logs",{log=3},{coal=6},1.73)}})
def("smoke","Smokehouse",10,5,0,6,2,"Smoker","Preserve fish or meat with firewood. Automatic mode uses the larger stock.",{recipes={recipe("Fish or meat",{fish=4,firewood=1},{smoked=7},1.37),recipe("Fish",{fish=4,firewood=1},{smoked=7},1.37),recipe("Meat",{meat=4,firewood=1},{smoked=7},1.37)}})
def("weave","Weaver",9,4,5,6,2,"Weaver","Spin wool or flax into cloth. Coat makers and merchants value it.",{tech="spinning",recipes={recipe("Wool",{wool=3},{cloth=3},1.55),recipe("Flax",{flax=4},{cloth=3},1.58)}})
def("tailor","Tailor",10,4,0,5,2,"Tailor","Cut coats from hides or cloth. Settlers take one as soon as they need it.",{recipes={recipe("Hide coats",{hide=2},{coat=1},1.62),recipe("Woven coats",{cloth=3},{coat=2},1.7)}})
def("healer","Herbalist",9,3,0,5,2,"Herbalist","Collect herbs in nearby woods outside winter. Households use them for sickness.",{terrain="wood",radius=4,recipes={recipe("Pick herbs",{},{herbs=4},1.85)}})
def("school","School",12,10,5,9,2,"Teacher","Teachers earn knowledge and give children a head start in their trade.",{service="study"})
def("market","Market",10,3,4,5,0,"","A busy local depot. Nearby homes gain cheer and walkers have shorter trips.",{store=true,radius=5})
def("brewery","Brewery",12,7,5,7,2,"Brewer","Brew ale from grain or honey. Supply taverns or sell it on the road.",{tech="feasts",recipes={recipe("Beer",{grain=4},{ale=5},1.54),recipe("Mead",{honey=3},{ale=6},1.66)}})
def("tavern","Tavern",14,6,5,8,1,"Innkeeper","Serve two ale per round to improve village spirits for several days.",{tech="feasts",service="ale"})
def("clinic","Infirmary",16,12,6,9,2,"Physician","Physicians use herbs to treat the sick and reduce disease across the village.",{tech="medicine",service="heal"})
def("bath","Bathhouse",11,8,5,7,1,"Attendant","Burn two firewood per shift to keep the baths hot, improving health and cheer.",{tech="medicine",service="bath"})
def("chapel","Chapel",10,26,8,13,0,"","A quiet place to grieve. Softens losses and lifts the mood of the village.",{tech="stonework",unique=true})
def("bridge","Timber bridge",13,5,5,7,0,"","Tap a river tile to span the whole channel and open the far bank.")
def("watch","Watchtower",10,6,5,7,0,"","Spot fires early and protect buildings within eight tiles. Warn of severe storms.",{radius=8})
def("trade","Trading post",15,8,5,9,0,"","Better prices, all goods and larger caravans. Opens foreign commissions.",{unique=true})
def("camp","Trail camp",9,3,4,6,0,"","Send two settlers over the passes to seek rare skills and relics.",{unique=true,tech="trails"})
def("beacon","Great beacon",40,95,55,38,0,"","Raise a beacon on the far bank with three relics. Complete your charter and continue.",{tech="beacons",unique=true,terrain="far"})
def("hamlet","Hamlet hall",0,0,0,19,0,"","Start a depot beside a distant site. House four people nearby to trade with a patron. Carts find their own way to town.",{tech="freight",store=true,radius=7})
D.building.hamlet.cost={plank=25,brick=24,cart=2,coin=135}
D.roles={cutter="Wood",gather="Wild",forester="Wood",quarry="Stone",mine="Stone",fish="Wild",hunt="Wild",field="Soil",fold="Soil",orchard="Soil",hives="Soil",healer="Care",tailor="Craft",weave="Craft",smith="Craft",kiln="Craft",sawyer="Wood",mill="Food",brewery="Food",smoke="Food",bakery="Food",clinic="Care",bath="Care",school="Care",tavern="Food"}
D.skills={"Wood","Soil","Stone","Care","Craft","Wild","Food"}
D.traits={
    {name="Sure-footed",desc="Walks 20% faster."},{name="Stalwart",desc="Needs less heat in winter."},
    {name="Patient",desc="Gains skill faster on the job."},{name="Frugal",desc="Eats 15% less every day."},
    {name="Hardy",desc="Resists infection."},{name="Industrious",desc="Finishes work 12% faster."}
}
local function branch(label,rows)
    local ids={}
    for _,r in ipairs(rows) do
        ids[#ids+1]=r[1]
        -- Keep even expensive discoveries short, with another day for each
        -- step up a chain (including steps that cost the same knowledge).
        local days=math.ceil(math.sqrt(r[3]))
        if r[4] then days=math.max(days,D.tech[r[4]].days+1) end
        D.tech[r[1]]={id=r[1],name=r[2],cost=r[3],need=r[4],desc=r[5],icon=r[6],days=days}
    end
    D.branches[#D.branches+1]={name=label,ids=ids}
end
branch("Land",{
    {"milling","Millstones",3,nil,"Build windmills and bakeries.","mill"},
    {"horticulture","Grafting",4,nil,"Plant orchards and keep beehives.","orchard"},
    {"herding","Herding",4,nil,"Raise sheep for wool and meat.","fold"},
    {"feasts","Fermentation",6,"milling","Build breweries and taverns.","brewery"},
    {"rotation","Crop rotation",9,"horticulture","Plan three springs. Fields yield 25% more, up to 40% with varied crops. Less loss from drought.","field"},
    {"icehouse","Ice cellars",10,"feasts","Halve food spoilage and increase granary capacity.","barn"}
})
branch("Craft",{
    {"stonework","Stonework",4,nil,"Build stone houses and a chapel.","house"},
    {"spinning","Spinning",4,nil,"Weave wool and flax into cloth.","weave"},
    {"smelting","Smelting",5,nil,"Build kilns for efficient steel tools.","kiln"},
    {"stoves","Tile stoves",8,"stonework","Every household burns 20% less fuel.","cutter"},
    {"looms","Treadle looms",9,"spinning","Weavers and tailors work 45% faster.","tailor"},
    {"tempering","Tempering",11,"smelting","All tools last 65% longer.","smith"}
})
branch("Society",{
    {"trails","Trail maps",4,nil,"Build a trail camp for expeditions.","camp"},
    {"medicine","Medicine",5,nil,"Staff infirmaries and bathhouses.","clinic"},
    {"roads","Cobbled paths",6,"trails","Work trips wear paths sooner. Busy trails are up to 60% faster than grass.","bridge"},
    {"midwives","Midwives",7,"medicine","More frequent births. Children need less food.","healer"},
    {"guilds","Trade guilds",10,"roads","Workers learn twice as fast. Improve export prices and commission a production chain.","trade"},
    {"beacons","Signal fires",14,"guilds","Raise a great beacon across the river.","beacon"}
})
require("sim.industry")(D,def,recipe,group,branch,item)
require("sim.wards").register(D,def,group)
require("sim.landmarks")(D,def)
D.homes={"rowhouse","house","cabin","hall"}
return D
