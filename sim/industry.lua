-- The higher crafts progress through proven work in the valley. Every recipe
-- here is handled by the ordinary work, delivery and stock-target systems.
return function(D,def,recipe,group,branch,item)
local function good(id,name,price,target,source,desc,rot)
    item(id,name,price,target,desc,rot)
    D.item[id].maker=source
    D.item[id].craft=true
    D.stock_order[#D.stock_order+1]=id
    if rot then D.food[#D.food+1]=id end
end
good("clay","Clay",4,80,"claypit","Dig river clay on a potter’s bank. The kiln fires it into bricks, the pottery shapes it into jars.")
good("brick","Bricks",8,110,"brickworks","Fire clay with charcoal or firewood. Bricks insulate row houses and line furnaces.")
good("jar","Jars",9,46,"pottery","Shape clay in the pottery. Pickles, ink and other goods need a clean vessel.")
good("pickles","Pickles",5,130,"preserve","Pack roots with salt in a glazed jar. The preserving house turns a harvest into food that lasts through the thaw.",.00018)
good("salt","Salt",8,60,"saltpan","Evaporate a salt seep in summer or boil brine over a fire. Salt preserves vegetables and fish.")
good("salted","Salt fish",6,128,"preserve","A preserving house cures the catch with salt and packs it in barrels. Useful on longer journeys.",.00016)
good("barrel","Barrels",14,36,"cooper","Coopers fit iron bands to planks to hold salt fish and trade cargo.")
good("paper","Paper",7,76,"papermill","A mill pounds flax or timber into paper. Binders and surveyors use it to record what the valley knows.")
good("steel","Steel",16,65,"steelworks","Refine ore with charcoal in a blast furnace. Steel edges last in carts, clockwork and fine tools.")
good("copper","Copper",12,58,"copperpit","Work the greenstone veins shown on the map. The softer metal shapes the fine parts of gears, lamps and clocks.")
good("gear","Gears",28,32,"gearworks","Machinists cut steel and copper into gear sets. Needed by clockmakers, pumping engines and great works.")
good("cart","Carts",46,16,"cartwright","Build timber carts with steel axles. A freight yard sends them out on local deliveries. Founding parties also need transport.")
good("quartz","Quartz",9,68,"crystalpit","Cut pale crystals on a crystal ridge, then send them to the glass furnace.")
good("glass","Glass",19,60,"glassworks","Melt quartz with charcoal for window panes, lenses and lamp glass.")
good("lens","Lenses",44,24,"optic","Grind glass with fine tools. Lenses aid surveyors, watchmakers and astronomers.")
good("clock","Clocks",95,12,"clockmaker","Combine gears, glass and copper for a timepiece. Clock towers coordinate workshop shifts and earn prestige on the road.")
good("ink","Ink",15,42,"inkshop","Mix soot with honey in a glazed jar. Scribes and mapmakers use it.")
good("folio","Books",36,45,"binder","Bind pages with hide and ink. A college needs a supply of books to educate the next generation.")
good("chart","Charts",47,22,"surveyor","Surveyors record safe routes through the high country. Charts guide new settlements and merchant trains.")
good("canvas","Canvas",17,48,"sailmaker","Sailmakers stitch heavy cloth for shipping, tents and cargo wagons.")
good("tonic","Tonics",36,20,"apothecary","A glass vial of saffron, honey and herbs shortens serious illness and restores health. Used before ordinary herbs.")
good("saffron","Saffron",23,32,"garden","Harvest on an upland crocus terrace from summer to autumn. A small amount goes a long way in medicine.")
good("lantern","Lanterns",39,28,"lanternwright","Fit copper frames around panes of glass. Lamplighters keep nearby streets bright and workshops open in the dark.")
good("boat","Boats",120,8,"boatyard","Fit canvas and a steel keel to a wooden hull. River ports use boats to improve fishing and carry heavy cargo.")
local function build(id,name,cost,labor,jobs,role,skill,tech,desc,extra)
    extra=extra or {};extra.tech=tech;extra.craft=true
    def(id,name,0,0,0,labor,jobs,role,desc,extra)
    D.building[id].cost=cost
    if skill then D.roles[id]=skill end
end
local r=recipe
D.building.smith.recipes[3]=r("Auto tools",{ore=2,log=1},{tools=2},1.68)
D.building.smith.desc="Auto uses charcoal for four tools, or a log for two. Six ore are set aside for active smiths when tools run low."
group("Kilns",{"claypit","brickworks","pottery","saltpan","cooper","preserve"})
build("claypit","Clay pit",{log=16,stone=6,plank=4},9,2,"Clay digger","Stone","earth","Work a potter’s bank. A nearby storehouse keeps heavy deliveries short.",
    {site="claybank",recipes={r("Dig clay",{},{clay=6},1.94)}})
build("brickworks","Brickworks",{stone=21,plank=9,tools=3},13,2,"Brickmaker","Craft","earth","Fire clay into bricks. Switch fuels when you need to save charcoal for the forge.",
    {recipes={r("Charcoal",{clay=5,coal=2},{brick=7},2.03),r("Firewood",{clay=5,firewood=5},{brick=6},2.24)}})
build("pottery","Pottery",{brick=13,plank=8},11,2,"Potter","Craft","glaze","Form clay into glazed jars. Jar makers compete with the brickworks for clay.",
    {recipes={r("Glazed jars",{clay=3,firewood=2},{jar=5},1.96)}})
build("saltpan","Salt pans",{plank=12,stone=11,tools=3},11,2,"Salt worker","Food","brining","Work a salt seep. Sun pans run in fair weather above 7°C. Boil brine to work all year.",
    {site="brine",recipes={r("Sun pans",{},{salt=4},1.96),r("Boil brine",{firewood=3},{salt=5},1.85)}})
build("cooper","Cooperage",{plank=13,brick=8},9,2,"Cooper","Wood","brining","Turn sawn planks and iron into barrels. Supply the preserving house and freight routes.",
    {recipes={r("Oak barrels",{plank=4,ore=1},{barrel=3},1.93)}})
build("preserve","Preserving house",{brick=21,plank=13,jar=5},15,2,"Preserver","Food","brining","Preserve roots and fish with salt. These stores keep well through several winters.",
    {recipes={r("Pickles",{roots=8,salt=1,jar=1},{pickles=13},1.87),r("Salt fish",{fish=8,salt=2,barrel=1},{salted=16},1.98)}})
group("Iron",{"copperpit","steelworks","gearworks","cartwright","station","rowhouse"})
build("copperpit","Copper mine",{plank=18,brick=13,tools=5},16,3,"Copper miner","Stone","metal","Open a greenstone vein. Send copper to gear cutters and lantern makers.",
    {site="coppervein",recipes={r("Extract copper",{},{copper=4},2.11)}})
build("steelworks","Blast furnace",{brick=31,stone=18,tools=6},19,3,"Smelter","Stone","metal","Smelt charcoal and iron ore. Can switch to forging tools from finished steel.",
    {recipes={r("Smelt steel",{ore=4,coal=4},{steel=5},2.06),r("Tool sets",{steel=2,plank=1},{tools=7},1.98)}})
build("gearworks","Machine shop",{brick=28,steel=9,copper=8},22,2,"Machinist","Craft","mechanics","Cut teeth in steel wheels and fit copper bushings. Fine work is restrained by the supply of both metals.",
    {recipes={r("Mill gears",{steel=3,copper=2},{gear=3},2.82)}})
build("cartwright","Cartwright",{log=18,brick=12,steel=5},14,2,"Cartwright","Wood","freight","Build carts for heavy haulage or supply a new expedition over the pass.",
    {recipes={r("Build carts",{plank=6,steel=2},{cart=2},3.71)}})
build("station","Freight yard",{plank=23,brick=18,cart=3},17,1,"Drover","Wood","freight","A depot. One cart covers 48 days of faster load deliveries within 10 tiles. Roads multiply the benefit.",
    {store=true,radius=10,service="freight"})
build("rowhouse","Brick terrace",{brick=28,plank=13,stone=8},17,0,"",nil,"masonry","Eight beds in shared warm rooms. Thick fired walls and a central flue use 62% less fuel than cabins.",
    {beds=8})
group("Press",{"papermill","inkshop","binder","sailmaker","surveyor","boatyard"})
build("papermill","Paper mill",{brick=17,plank=22,steel=7},19,2,"Papermaker","Wood","pulp","On the bank, a wheel beats timber or flax into pulp. Choose what your valley can spare.",
    {terrain="bank",recipes={r("Rag paper",{flax=4},{paper=9},2.07),r("Wood pulp",{log=5},{paper=6},2.36)}})
build("inkshop","Ink house",{brick=14,plank=12,jar=6},12,2,"Ink maker","Craft","pulp","Mix lampblack and honey. Each batch fills three ink pots for the presses.",
    {recipes={r("Make ink",{coal=2,honey=1,jar=1},{ink=3},2.2)}})
build("binder","Bookbinder",{brick=26,steel=4,plank=15},16,2,"Bookbinder","Care","writing","Set pages in type and bind the sheets with soft hide for the college.",
    {recipes={r("Bind books",{paper=6,ink=2,hide=1},{folio=3},2.67)}})
build("sailmaker","Sail loft",{plank=23,brick=11,cloth=6},12,2,"Sailmaker","Craft","weft","Make heavy canvas for riverboats or the covers of mountain caravans.",
    {recipes={r("Canvas",{cloth=4,flax=2},{canvas=5},2.05),r("Wool felt",{cloth=4,wool=2},{canvas=4},2.41)}})
build("surveyor","Survey office",{brick=24,copper=7,paper=10},21,2,"Surveyor","Care","survey","Prepare charts for founding parties. Later, fit a survey lens for a larger print run.",
    {recipes={r("Trail charts",{paper=5,ink=2,tools=1},{chart=2},3.91),r("Optical survey",{paper=8,ink=3,lens=1},{chart=6},3.45)}})
build("boatyard","Boatyard",{plank=42,steel=16,canvas=8},31,3,"Shipwright","Wood","shipping","Launch freight boats on the riverbank. Keep a port supplied through the open-water months.",
    {terrain="bank",recipes={r("River craft",{plank=12,canvas=3,steel=3},{boat=1},5.87)}})
group("Glass",{"crystalpit","glassworks","optic","clockmaker","lanternwright","lamp"})
build("crystalpit","Quartz quarry",{plank=24,steel=7,tools=6},22,3,"Crystal cutter","Stone","vitreous","Cut a crystal ridge to obtain clear quartz for glassmaking.",
    {site="crystal",recipes={r("Cut quartz",{},{quartz=5},2.24)}})
build("glassworks","Glass furnace",{brick=42,steel=12,plank=16},24,3,"Glassblower","Craft","vitreous","Melt quartz with charcoal. Glass is the first step toward precision instruments and winter gardens.",
    {recipes={r("Window glass",{quartz=4,coal=5},{glass=5},2.47)}})
build("optic","Lens grinder",{brick=24,glass=13,gear=6},28,2,"Optician","Craft","optics","Grind and polish glass into lenses for the cartographers and astronomers.",
    {recipes={r("Grind lenses",{glass=4,tools=1},{lens=2},3.29)}})
build("clockmaker","Clockmaker",{brick=35,gear=14,lens=5},35,2,"Watchmaker","Craft","precision","Fit gears to copper faces under glass. Timepieces are the heart of civic clocks.",
    {recipes={r("Timepieces",{gear=3,copper=2,glass=2},{clock=1},4.48)}})
build("lanternwright","Lamp shop",{brick=21,glass=6,copper=12},19,2,"Tinker","Craft","lighting","Fashion copper lanterns to light the streets and keep late shifts safe.",
    {recipes={r("Lanterns",{copper=3,glass=2},{lantern=3},2.45)}})
build("lamp","Lamplighters’ hall",{brick=25,steel=8,lantern=6},24,1,"Lamplighter","Care","lighting","One lantern lights workshops within 7 tiles for 24 days. Work 18% faster in winter and 8% faster otherwise.",
    {radius=7,service="light"})
group("Civic",{"garden","wintergarden","apothecary","college","clocktower","port"})
build("garden","Saffron garden",{plank=12,brick=12,tools=4},17,2,"Gardener","Soil","remedies","Tend a wild crocus terrace. During summer and autumn, gather valuable spice for medicine.",
    {site="crocus",recipes={r("Gather saffron",{},{saffron=3},2.31)}})
build("wintergarden","Winter garden",{glass=42,gear=11,brick=32},38,3,"Horticulturist","Soil","optics","Capture spring heat under glass. Grow fresh food or herbs on a thermal spring even in a blizzard.",
    {site="hotspring",recipes={r("Winter greens",{},{roots=9},1.84),r("Orchard fruit",{},{apple=8},1.79),r("Medicinal beds",{},{herbs=5},1.98)}})
build("apothecary","Apothecary",{brick=20,glass=15,jar=6},19,2,"Apothecary","Care","remedies","Brew a stronger remedy with saffron. The sick recover sooner and regain health on the first day.",
    {recipes={r("Health tonic",{saffron=1,glass=1,herbs=4,honey=1},{tonic=4},2.22)}})
build("college","College",{brick=46,glass=15,folio=22},39,2,"Tutor","Care","scholars","Spend a book per seminar. Gain knowledge and give learners across the valley a head start in their trade.",
    {service="teach",unique=true})
build("clocktower","Clock tower",{brick=58,steel=18,clock=8},51,0,"",nil,"precision","A chime marks the change of shifts. Coordinates every workshop in the valley for 11% faster work.",
    {unique=true})
build("port","River port",{brick=39,plank=30,boat=3},36,1,"Harbourmaster","Wild","shipping","A depot. Supply a boat every 96 days. Fishing improves 30% and trading caravans bring more silver.",
    {store=true,terrain="bank",unique=true,service="shipping"})

-- A discovery needs the idea, the practical experience and a grant. The card
-- lists unmet conditions in the order they become relevant.
local function advanced(name,rows)
    branch(name,rows)
    for _,row in ipairs(rows) do
        local t=D.tech[row[1]]
        t.winters=row[7];t.stock=row[8];t.grant=row[9];t.charter=row[10]
    end
end
advanced("Industry",{
    {"earth","Fired earth",7,"smelting","Dig clay and fire bricks.","brickworks",1,{firewood=120},48},
    {"glaze","Glazing",9,"earth","Make jars in a pottery.","pottery",2,{clay=42},62},
    {"brining","Salt curing",12,"glaze","Work salt pans, make barrels and preserve fresh food.","preserve",2,{jar=15},93},
    {"masonry","Brick arches",12,"earth","Build insulated eight-bed terraces.","rowhouse",3,{brick=85},140},
    {"metal","Metallurgy",17,"masonry","Open copper mines and make steel in blast furnaces.","steelworks",4,{plank=140,tools=95},190},
    {"freight","Heavy haulage",21,"metal","Build carts and freight yards for long deliveries.","cartwright",5,{steel=36},235}
})
advanced("Letters",{
    {"weft","Heavy weaves",13,"looms","Make canvas in a sail loft.","sailmaker",3,{cloth=38},115},
    {"pulp","Water presses",17,"metal","Make ink and press paper on the bank.","papermill",4,{steel=16,jar=14},161},
    {"writing","Movable type",20,"pulp","Print and bind books.","binder",5,{paper=40,ink=12},221},
    {"survey","Cartography",23,"writing","Prepare trail charts for founding parties.","surveyor",6,{folio=12,copper=12},253},
    {"shipping","Shipbuilding",35,"survey","Launch freight boats and operate a river port.","boatyard",11,{canvas=30,chart=12},471,true},
    {"scholars","Scholarships",55,"writing","Build a college and hold seminars.","college",19,{folio=80,glass=60},970,true}
})
advanced("Invention",{
    {"mechanics","Mechanics",26,"freight","Cut precision gears in machine shops.","gearworks",7,{cart=10,copper=40},310},
    {"vitreous","Glassmaking",29,"metal","Cut quartz and melt it into glass.","glassworks",9,{brick=190,steel=75},430,true},
    {"lighting","Street lights",32,"vitreous","Make lamps and light workshop districts.","lamp",13,{glass=42,copper=63},610,true},
    {"remedies","Botany",39,"vitreous","Grow saffron and distil health tonics.","apothecary",16,{herbs=145,honey=85},830,true},
    {"optics","Optics",53,"mechanics","Grind lenses. Build winter gardens over springs.","optic",22,{gear=36,glass=119},1150,true},
    {"precision","Clockwork",76,"optics","Make clocks and raise a clock tower.","clocktower",32,{lens=38,gear=91},1540,true}
})
end
