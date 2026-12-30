local B=require("view.widgets")
local G=require("sim.game")
local M={}
local topics={
    {"First spring","hall","Your first settlement",{
        "Twelve people start with eight beds. Tap the mallet and saw, choose a cabin and build on clear land.",
        "Put a pier on the bank. Tap it and use + for a second fisher. Add a hunting lodge near trees before winter.",
        "Keep a worker free to build. A forester supplies logs for a woodcutter to split into firewood.",
        "When tools run low, tap the warning and choose Review. A smithy makes tools from ore and logs."}},
    {"Controls","compass","Move and inspect",{
        "Hold a tool until its name appears. Slide to read the others and release safely. Drag land to pan. Pinch to zoom. The eye reveals footprints. The house finds the hall.",
        "Tap a building for staffing and recipes. Select the star for priority. Use the axe to tap or brush trees, rocks and ruins. Tap again to unmark.",
        "The clock pauses inside menus. Use the top right controls to pause or cycle 1×, 3× and 8×. Swipe across long lists for the next page."}},
    {"Workers","people","Hands and hauling",{
        "Available adults build and gather. Priority jobs fill first, then reserved work crews, then regular jobs. A spare worker can help at a site.",
        "Workers carry loads to a store. Busy routes wear into paths, especially after learning Cobbled paths. Add a storehouse, market or granary near distant producers.",
        "Jobs release workers while inputs are missing, the season is wrong or stocks are full. Tap a good in Stores to change its target."}},
    {"Winter","cutter","Before the first frost",{
        "The food basket shows days of meals and a heat forecast. Households eat fresh fish, meat and fruit first. Smoke the surplus. Cold reduces spoilage.",
        "Woodcutters split two logs into ten firewood. Stone houses, tile stoves and coats cut demand. Keep a fuel reserve in Council policies.",
        "Tap Health under Residents to find sick neighbours. They use tonics or herbs at dawn. Hunger and cold can keep harming health during recovery."}},
    {"Farming","field","Planting and harvest",{
        "Sow roots, grain or flax by midsummer. Tap a field or open Food & heat to find the Farm book. Choose Planting plan for one crop, or a three-year cycle with Crop rotation.",
        "Farmers take other work during growth. Keep a hand free as ripening nears. Winter kills standing crops. Hives, fertile ground and crop rotation improve yields.",
        "Grain goes to a windmill, then flour and firewood go to a bakery. A granary protects a large harvest. Sheep yield wool and meat but eat grain in winter."}},
    {"Production","smith","Interlocking workshops",{
        "Gold diamonds mark sites where neighbours help. A windmill works 6% faster with a field or bakery within three tiles on the same bank, 12% with both. See Build for other pairings.",
        "Leave one grey outcrop near a quarry and an iron outcrop near a mine. Smiths turn ore and logs into tools. Steel uses charcoal and gives twice the tools.",
        "Hunters bring hides for coats. You can also weave wool or flax into cloth. Switch a tailor to woven coats to use cloth.",
        "Use the exchange if a resource runs out. Caravan stocks and requests refresh each season. A trading post improves prices and opens more goods."}},
    {"Growth","school","A place to call home",{
        "Group cabins, stone houses or brick terraces on one bank. Each other home within three tiles saves 5% of the fuel for heating, up to 10%.",
        "Choose Knowledge in Council. Each town studies one discovery at a time. Watch the bar in the village. Earn knowledge from seasons, teachers, requests, ruins and charter goals.",
        "Visitors need spare beds. Healthy households can raise children when morale and supplies allow. At twelve, children can join the workforce.",
        "Tap the heart to see what affects morale. Despair drives people away. Adjust meals, warmth and shifts or invest in baths, markets and a tavern."}},
    {"Beyond","camp","Beyond the river",{
        "Make planks at a sawmill. Choose a bridge and tap the river to see both landings. One order spans the channel. Open landings make crossings quicker.",
        "A trail camp sends two healthy adults out of the valley. Take care not to send the last farmers at harvest. Returning parties bring silver, goods and discoveries.",
        "Follow the charter to raise a beacon on the far bank. The valley continues after the beacon is lit. Keep a balance of homes, food and newcomers."}},
    {"Deposits","crystal","Find the right ground",{
        "Open Map and choose Sites. Tap a deposit type, then one of its locations. Each site has one use. Clear the way with a bridge if you are on the wrong bank.",
        "Clay becomes bricks or jars. Brine makes salt. Copper and steel become gears. Clear quartz, fuel and a glassworks supply windows, instruments and lanterns.",
        "Hire carriers by staffing the workplace. A storehouse beside a distant pit saves a long trek with every load. Road links help workers reach it."}},
    {"Districts","grange","Shape a neighbourhood",{
        "District halls are on the second shelf in Build. Start among existing customers. Each hall needs nearby workplaces or homes and ten tiles of space from another hall.",
        "Keep a worker on duty and supply the goods. A successful shift runs a service for 24 days. Choose a different programme on the hall to change the next shift.",
        "After 9 and 48 shifts, pay for improvements to extend the service area and strengthen its effect. Open Map and choose Districts to find a quiet hall."}},
    {"Merchants","cart","Orders and reserves",{
        "Open Stores, choose a good and tap Orders. Workshops leave a reserve untouched. Households can eat reserved food in an emergency. Manual spending can use it too.",
        "Complete civic chapter one to buy up to a level or sell above one each season. Enable automatic requests per item. Reserve silver to keep purchases within budget.",
        "Traders have limited stock and silver. Visit Trade to see orders and the last receipt. Raise a production target to make enough for the next grant."}},
    {"Roads","chart","Establish another valley",{
        "Complete the home charter, learn Cartography and build a freight yard. Open Lantern Roads in Council. Select a nearby valley and check the party supplies.",
        "Ten volunteers leave your town, taking their names, skills and supplies. A new town inherits some discoveries and begins its own story. Complete its first chapter to seal its charter.",
        "Visit a town to run its local calendar. Everyone else waits safely. Cargo keeps moving as long as any town runs. Send a relief party to reopen a lost town."}},
    {"Chapters","scroll","Earn a seat",{
        "Every land has six local chapters. Tap each goal for details. Deliver goods, raise children, extend services and grow local industries. Imports never count as locally made.",
        "Prosperous years add up in each town. For 75 days out of 96, shelter and feed at least 28 residents, keep them warm and hold morale at 60 or more.",
        "Tap Landmark after chapter three to build a unique local project. Complete chapter six for a seat at the high council. Your villages continue to grow."}},
    {"Services","station","The commons",{
        "After civic chapter one, choose Commons in Council. Local crews spend wages and materials to make rounds. Hire an outside team for a higher price if few adults are available.",
        "Changes start next season. Each funded crew works for one season. You get the benefit in the season after that, in proportion to rounds completed.",
        "Services repeat until closed. Check Season accounts and reserve silver before the next season. As people come to expect services, unfilled roles lower morale."}},
    {"Cargo","boat","Send a caravan",{
        "Select another town on Lantern Roads, then Send cargo. A town’s specialities can keep its neighbours supplied. Gifts of silver help a new community start trading.",
        "A shipment of goods worth 80 silver or more at base prices counts toward opening further passes. It counts on delivery. Visit the recipient to collect after the due date.",
        "Freight yards and harbours open more space. Keep them supplied for faster crossings. A staffed quay office can send boats to accompany wagons."}},
    {"Lanterns","lantern","Plan a winter circuit",{
        "On Lantern Roads, tap High council. Start with three towns that have completed two civic chapters each. Every route begins and ends in the town you are playing.",
        "Tap a destination, compare weather and pace, then travel. Choose one gift per stop. If you run low, spend journey days on fresh supplies. You can leave the map and resume later.",
        "Short circuits give permanent bonuses. The Long Return requires all thirteen seats. Reserve enough food, heat and days for the final stretch home."}},
    {"Training","school","Teaching a trade",{
        "Choose Training in People. Tap a trade and then a candidate. Give a worker a free job preference, or pay for lessons until they reach 67 practice.",
        "A school has two seats. A college has four. Staff a school or supply a college with folios. Scouts keep their seats. See when they return under In class.",
        "A master of the same trade helps students learn faster. People remember each trade they have practised and can carry it to a new town."}},
    {"Families","home","Under one roof",{
        "Tap a house to see who lives there. Choose a portrait, then Family. The family record follows a parent, children and close relatives across the passes.",
        "Children gain practice in a family trade when they live with a healthy parent. Lessons happen at the turn of each season, up to 48 practice.",
        "New warm homes take families from colder quarters. Choose a home to move a household and keep it there. Allow upgrades to let the family move again."}},
    {"Long seasons","wind","A change in the wind",{
        "Tap the date and then Long seasons. The almanac gives 48 days of warning. Conditions can change for up to three years. You may decide later from the map.",
        "Pay once to reduce two dangers by 75%, or take the commission to boost one line of work further. A commission closes to new signups after the first season.",
        "To earn a town custom, meet your commitment and keep everyone warm, housed and fed with morale of 50 on 85% of days. Keep one custom, then two after five successes and three after twelve."}},
    {"Commissions","cart","Filling an order",{
        "Your commitment starts when the long season begins. Workers put newly delivered local goods aside until the order is packed. Imports and old stock cannot fill it.",
        "An automatic production target rises for an order. Manual limits and stored reserves still apply. Keep inputs flowing. Make room in a full storehouse by trading or sending cargo.",
        "The town keeps 18 days of food and a small supply of firewood, tools, coats and herbs. When the season ends you get paid for a full order. Incomplete orders return their stock."}},
    {"Paths","path","Across the valley",{
        "People take the quickest route. They can squeeze past fields and buildings to reach a surrounded plot. Diagonal steps need space on both sides of the corner.",
        "Each crossing makes the next a little quicker. A busy dirt path is up to 45% faster than grass. Cobbled paths form sooner and reach 60%.",
        "Open the Path book to see footprints and new paths. Tap a trail to check its speed. Quiet routes fade back to grass."}},
    {"Supply","tool_stores","Read a production chain",{
        "Choose a good in Stores, then Supply. Each row shows how much is free for work and how much the next batch needs. Tap a material to trace it back to its source.",
        "Compare recipes with the arrows above the diagram. Tap a workshop’s green switch to change what it makes. A field already sown waits until the next sowing.",
        "Reserve protects stock from workshops and merchants. Target stops production above a chosen level. Villagers can still eat and warm their homes from reserves."}},
    {"Guild orders","cart","Work toward a delivery",{
        "Learn Trade guilds. Choose a good in Supply and set the quantity in Guild order. Pay silver to prioritise one chain for up to a year. Tap the order in Stores to check progress.",
        "Only local deliveries count. The goods stay available for normal use. Up to a third of free hands take posts along the chain after starred jobs and builders.",
        "Competing workshops wait for the next batch of materials. Your stars, reserves, chosen recipes and limits still apply. When the order ends normal work resumes."}},
    {"Farm book","field","Plan the next spring",{
        "A harvest notice lists the plots it covers. Tap one to check staff, fertility, yield and time to storage. Before frost, a red alert marks crops that may be lost.",
        "Set a planting plan before sowing or for next spring. Changing crops adds ten points to the yield bonus. Growing all three in three years adds five more.",
        "Stagger all fields repeats the plan across the village. Each plot starts one year later in the cycle than the previous one. Keep a mix of food and weaving crops every year."}},
    {"Hamlets","hamlet","Make a second home",{
        "Learn Heavy haulage. Open Map and choose Hamlets. Each kind of site attracts two patrons. Tap the arrows to compare locations. Build a bridge to develop the far bank.",
        "Choose a site at least 32 tiles from town and place a hall within four tiles of it. Leave more than 14 tiles between halls. A finished hall takes deliveries like a depot.",
        "The local hall button appears when you visit. Open the hamlet book to add homes and build the two workshops your patron wants."}},
    {"Neighbours","rowhouse","Settle the outlying land",{
        "Tap the beds in a hamlet book. Build homes on the same bank within seven tiles of the hall. Four residents can keep a trade agreement going.",
        "Only households with no pinned address are invited. Tap Move here to keep a family together and pin their new home. You can also visit a resident’s record to choose a home yourself.",
        "Crews prefer local work. Households still share the valley’s stores. A well, market or district hall can help a hamlet grow."}},
    {"Patrons","scroll","A promise each year",{
        "Compare the two patrons in a hamlet book. Each needs output from the named deposit and a nearby workshop. Tap each supplier to build it or see why it has stopped.",
        "An agreement takes new local goods above stock targets. Workers still respect reserves and keep twelve days of food. Only what stays in town can count for a guild order.",
        "Pay attention to the weather. A sun pan needs warmth and dry skies. Use the second recipe to make salt with firewood through winter."}},
    {"Carts","cart","Bring the load home",{
        "Carts find their own way to town. They slow down as they pass between buildings. Repeated journeys on open ground wear in faster paths.",
        "A loaded wagon covers four tiles of open ground a day. Follow cart keeps it in sight. Drag away to leave.",
        "Payment arrives when the cart reaches town. The next order opens a year after departure. End an agreement between trips to reclaim any goods already packed."}},
    {"Lessons","gearworks","Trade secrets",{
        "After three loads for one patron, workshops in this valley receive extra goods every fourth batch. Twelve loads improve that to every second batch. See the bonus on the Supply page.",
        "Switching patrons keeps the record of deliveries but only your current patron teaches. Keep the road open and the hamlet settled. If two halls teach the same lesson, only the stronger one applies.",
        "After three deliveries your loading bay gets a roof. After twelve, look for the bell tower."}},
    {"Accounts","book","Follow a good",{
        "Choose a good in Stores and tap History. The bars show the closing stock for up to sixteen seasons. Tap a bar or use the arrows to turn back a season.",
        "Past year adds up the last four finished seasons. Look for a workshop using scarce fuel or merchants buying the last of your tools. Tap an entry to go there.",
        "Tap a production goal in Civic chapters to estimate its finish at last year’s pace. Use a guild order to raise automatic targets. Only goods made here count."}},
    {"Treasury","coin","Follow the silver",{
        "Tap the silver in the top corner of Stores. Compare bills with receipts. Only the orders you set to run every season and the hamlets count toward the service budget estimate.",
        "Silver reserves keep money aside for manual purchases and grants. Services are paid from the rest before traders arrive each season.",
        "Select a service in the book to change its crew. Select an automatic trade to set a new reserve or change the order."}},
    {"Service year","hall","Choose crews by season",{
        "In the Commons, open Plan service year. Choose a cell, then choose a local crew, hire a crew or close the office for that season. Set each office separately.",
        "The figures use current stores, population and building count. Test different plans before saving. Local crews use your materials and spare hands. Hired crews bring their own.",
        "Changes begin next season. The plan repeats every year. Service benefits arrive one season after the work, so seal roofs in autumn to save fuel in winter."}}
}
local tools={"tool_build","i_axe","tool_road","i_people","tool_stores","tool_council","tool_trade","tool_map"}
local first={"cabin","fish","hunt","cutter","forester","smith"}
local function opening(s,id)
    if not s then return end
    local building
    if id=="cabin" and G.core.beds(s)<#s.people then
        building=G.story.charter.housing(s)
    else
        for i=#s.buildings,1,-1 do
            local b=s.buildings[i]
            if b.type==id then
                building=b
                if b.done or id=="cabin" then break end
            end
        end
    end
    if not building then return "browse:"..id,"Plan" end
    return "look:"..building.k,building.done and "Visit" or "Worksite",building.done
end
local function first_spring(a,x,y,width)
    local u=a.ui
    local step=(width+10)/3
    for i,id in ipairs(first) do
        local key,label,done=opening(a.s,id)
        local xx=x+((i-1)%3)*step
        local yy=y+math.floor((i-1)/3)*92
        local w=step-10
        local name=G.data.building[id].name
        B.card(u,xx+w*.5,yy,w,83,key and B.down(a,key) and B.mid or done and B.leaf or B.base,done and B.green or B.edge)
        u:figure(id,xx+40,yy,65)
        u:text(name,xx+80,yy-(key and 13 or 0),21,B.text,"bold","left",w-91)
        if key then
            u:text(label,xx+80,yy+15,19,done and B.green or B.gold,"bold","left",w-123)
            u:icon(done and "target" or "next",xx+w-23,yy+14,27,done and B.green or B.gold)
            u:hit(key,xx+w*.5,yy,w,83,nil,nil,label.."  ·  "..name)
        end
    end
end
function M.guide(a)
    local u=a.ui
    local x,y,w,h,cx=B.start(a,"Field guide",1090,675,"tool_help")
    local start=math.floor((a.tab-1)/8)*8
    B.tabs(a,{"Settlers","Towns","People","Trade"},"volume_guide",1+start/8,cx+99,y+39,w-426,58)
    for i=start+1,math.min(#topics,start+8) do
        local v=topics[i]
        local yy=y+119+(i-start-1)*71.8
        B.button(a,"topic:"..i,x+166,yy,275,63,v[1],v[2],i==a.tab and "select" or "plain")
    end
    u:rect(x+329,y+h*.56,1.42,h-125,B.edge)
    local t=topics[a.tab]
    local tx=x+374; local width=w-424
    u:text(t[3],tx,y+131,32,B.light,"serif","left",width)
    local startHere=a.tab==1
    local yy=y+(startHere and 186 or 204)
    for i,paragraph in ipairs(t[4]) do
        u:box("lozenge",tx-14,yy,10,10,B.gold)
        yy=u:wrap(paragraph,tx+7,yy,width,startHere and 21 or 22,B.text,"regular","left",5,startHere and 25 or 27)+(startHere and 14 or 28)
    end
    if startHere then
        first_spring(a,tx,y+h-172,width)
    elseif a.tab==2 then
        local list=tools
        local step=width/#list
        u:box("panel_oak",tx+width*.5,y+583,width+16,106,nil,1,19)
        for i,id in ipairs(list) do u:figure(id,tx+step*(i-.5),y+583,math.min(step-4,83)) end
    end
    B.done(a)
end
return M
