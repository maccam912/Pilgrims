-- Choice records are plain data. A save with the council open preserves its prices,
-- named visitors and outcome instead of re-rolling on load.
local D=require("sim.data")
local W=require("sim.world")
local C=require("sim.core")
local S={}
local Almanac=require("sim.almanac")
local Orderbook=require("sim.orderbook")
local Commons=require("sim.commons")
local Keepsakes=require("sim.keepsakes")
local Training=require("sim.training")
local min,max,floor,ceil=math.min,math.max,math.floor,math.ceil
S.charter=require("sim.charter")
S.chapters=S.charter.chapters
function S.chapter(s)
    return S.chapters[s.chapter]
end
function S.advance(s)
    local c=S.chapter(s)
    while c and c.pass(s) do
        C.log(s,c.name.." complete. +"..c.ideas.." knowledge, +"..c.silver.." silver.","book")
        C.knowledge(s,c.ideas); C.adjust(s,"coin",c.silver,"charter")
        s.chapter=s.chapter+1
        C.announce(s,c.name.."  ·  Complete","scroll",true)
        c=S.chapter(s)
        if not c then s.chartered=true end
    end
end
local basic={"log","stone","firewood","fish","roots","grain","ore","hide","tools","coat","herbs","smoked"}
local wares={"log","stone","firewood","plank","ore","coal","tools","coat","herbs","hide","wool","flax","cloth","grain","flour","ale","roots","bread","smoked","honey","meat","apple","fish"}
function S.wares(s)
    if W.count(s,"trade")==0 then return basic end
    if s.winters==0 and not s.joined then return wares end
    local ids={}
    for _,id in ipairs(wares) do ids[#ids+1]=id end
    for _,id in ipairs(D.stock_order) do
        local item=D.item[id]
        if item.craft and (s.tech[D.building[item.maker].tech] or s.stock[id]>=1) then ids[#ids+1]=id end
    end
    return ids
end
function S.market(s,id)
    local season=floor(s.day/24)
    local index=0
    for i,k in ipairs(D.stock_order) do if k==id then index=i; break end end
    local post=W.count(s,"trade")>0
    local rate=.83+W.noise(s.seed,season,index,87)*.46
    local land=s.map.land
    if land.ring>0 then
        if id==land.goods then rate=rate*.78 elseif id==land.trade then rate=rate*1.45 end
        if s.province==5 and id=="ale" then rate=rate*1.63 end
    end
    if C.season(s)==4 and (id=="firewood" or id=="coat" or D.item[id].rot) then rate=rate*1.27 end
    local value=rate*D.item[id].price
    local price=max(2,ceil(value*(post and 1.19 or 1.47)))
    local sell=min(price-1,max(1,floor(value*(post and .78 or .55)*(s.tech.guilds and 1.17 or 1))))
    local amount=max(3,floor((post and 122 or 58)/D.item[id].price))
    return price,sell,max(0,amount-(s.bought[id] or 0))
end
function S.herb_offer(s,short)
    local price,_,available=S.market(s,"herbs")
    local n=min(short,available,floor(C.spare(s,"coin")/price))
    if n>0 then return n,n*price end
end
function S.trade(s,id,n,buy,automatic)
    if type(n)~="number" or n<=0 or n~=floor(n) then return false,"Choose a quantity" end
    local allowed=false
    for _,k in ipairs(S.wares(s)) do if k==id then allowed=true; break end end
    if not allowed then return false,"Build a trading post" end
    local reason=(automatic and "auto:" or "market:")..id
    local price,sell,left=S.market(s,id)
    if buy then
        if left<n then return false,"Caravan has "..left.." left" end
        if s.stock.coin<price*n then return false,"Need "..price*n.." silver" end
        C.adjust(s,"coin",-price*n,reason); C.adjust(s,id,n,reason)
        s.bought[id]=(s.bought[id] or 0)+n
    else
        if s.stock[id]<n then return false,"Not enough "..D.item[id].name:lower() end
        if sell*n>s.purse then return false,"Caravan is short on silver" end
        C.adjust(s,id,-n,reason); C.adjust(s,"coin",sell*n,reason); s.purse=s.purse-sell*n
    end
    s.reassign=true
    return true,(buy and "Bought " or "Sold ")..C.amount(id,n)
end
function S.offers(s)
    s.purse=W.count(s,"trade")>0 and (s.chapterwork and s.chapterwork.stage>=5 and 680 or 330) or 110; s.bought={}; s.offers={}
    if W.active(s,nil,"port") then s.purse=s.purse+420 end
    if s.map.era and s.map.era.purse then s.purse=floor(s.purse*s.map.era.purse) end
    local prior={}
    local n=W.count(s,"trade")>0 and 4 or 2
    for i=1,n do
        local ids=(i>2 or (i==2 and C.year(s)>1)) and Orderbook.later or Orderbook.basic
        local id
        repeat id=ids[W.rand(s,#ids)] until not prior[id]
        prior[id]=true
        local amount=max(2,floor((19+min(34,C.year(s)*4)+W.rand(s,12))/D.item[id].price))
        s.offers[i]={id=id,n=amount,pay=ceil(amount*D.item[id].price*1.32*(1+.24*(s.benefits and s.benefits.credit or 0))),ideas=i>2 and 2 or 1}
    end
end
function S.fulfill(s,index,automatic)
    local r=s.offers[index]
    if not r or r.done then return false,"Already delivered" end
    if s.stock[r.id]<r.n then return false,"Need "..C.amount(r.id,r.n) end
    local reason=(automatic and "standing:" or "request:")..r.id
    C.adjust(s,r.id,-r.n,reason); C.adjust(s,"coin",r.pay,reason); C.knowledge(s,r.ideas)
    r.done=true; s.requests=s.requests+1
    C.log(s,"Supplied "..C.amount(r.id,r.n).." to the pass. +"..r.pay.." silver.","coin")
    return true,"Earned "..r.pay.." silver and "..r.ideas.." knowledge"
end

S.routes={
    {name="The weirs",days=13,icon="fish",need={smoked=14,tools=2},boon="stream",gift={fish=32,coin=41},relic="Bronze fishhook",
        desc="Trace the riverside causeway. The old net makers’ knots improve fishing by 22%."},
    {name="Salt road",days=19,icon="trade",need={bread=20,coat=2},boon="salt",gift={grain=58,herbs=21,coin=72},relic="Salt glass",
        desc="Follow abandoned waystones into the dry hills. Salt curbs food spoilage by a quarter."},
    {name="Black hollow",days=24,icon="mine",need={smoked=24,plank=12,tools=4},boon="anvil",gift={ore=38,tools=9,coin=36},relic="Star iron",
        desc="Shore up a ruined forge. Its secrets increase smith and miner speed by 25%."},
    {name="White lake",days=31,icon="chapel",need={coat=6,ale=12,honey=16},boon="haven",gift={wool=22,cloth=15,coin=88},relic="Pilgrim bell",
        desc="Climb the old pilgrimage steps. Bring back songs that lift morale by five."},
    {name="The narrows",days=37,icon="bridge",need={smoked=30,coal=14,plank=20},boon="cedar",gift={log=80,plank=30,stone=30},relic="Cedar oar",
        desc="Raft supplies from the gorge. Learn to plant trees that mature a week faster."},
    {name="Starfall",days=42,icon="watch",need={bread=36,coat=7,cloth=14,herbs=18},boon="stars",gift={coin=140,ale=20,tools=15},relic="Glass astrolabe",
        desc="Cross the icefield to a ruined observatory. Two extra knowledge every season."}
}
-- Keep the same idle-first ordering for the preview and for departure.
local function ahead(p,other)
    if not other then return true end
    if (not p.job)~=(not other.job) then return not p.job end
    return p.id>other.id
end
function S.can_travel(s,i)
    local r=S.routes[i]
    if not r then return false,"Unknown trail" end
    if W.count(s,"camp")==0 then return false,"Build a trail camp" end
    if s.trip then return false,"A party is already away" end
    local healthy,first,second=0
    for _,p in ipairs(s.people) do
        if not p.away and C.adult(s,p) and p.health>60 and p.sick==0 then
            healthy=healthy+1
            -- A courier still counts toward the town's three remaining
            -- adults, even if the workshop removed them from its shift.
            if not p.drop and not p.load then
                if ahead(p,first) then first,second=p,first
                elseif ahead(p,second) then second=p end
            end
        end
    end
    if healthy<5 then return false,"Need five healthy adults in town" end
    if not second then return false,"Wait for deliveries to finish" end
    local ok,key,missing=C.can(s,r.need)
    if not ok then return false,"Need "..C.amount(key,missing,true) end
    return true,"Ready to set out",first,second
end
function S.travel(s,i)
    local ok,why,first,second=S.can_travel(s,i)
    if not ok then return false,why end
    local r=S.routes[i]
    C.pay(s,r.need,"trails")
    for _,p in ipairs({first,second}) do
        p.away=true; p.job=nil; p.progress=0
    end
    s.trip={id=i,due=s.day+r.days,first=first.id,second=second.id}
    C.log(s,first.name.." and "..second.name.." set off for "..r.name..".","compass").trail=i
    s.reassign=true
    return true,"Scouts return in "..r.days.." days"
end
function S.home(s)
    local t=s.trip
    local r=S.routes[t.id]
    for _,p in ipairs(s.people) do
        if p.away then
            p.away=nil; p.practice=min(100,p.practice+8)
            Training.graduate(s,p)
        end
    end
    -- Dawn succession ran while the party was still away. Hand over
    -- keepsakes before the returning scouts start work or the town saves.
    if s.keepsakes then Keepsakes.reconcile(s) end
    s.reassign=true
    local first=not s.boons[r.boon]
    if first then s.relics=s.relics+1 end
    C.give(s,r.gift,"trails"); C.knowledge(s,first and 5 or 2)
    s.boons[r.boon]=true; s.trip=nil; s.cheer=min(22,s.cheer+7)
    local text=r.name.." party returned. "..(first and r.relic.." recovered. " or "")..C.items(r.gift).."."
    C.log(s,text,"compass").trail=t.id
    C.announce(s,first and r.relic.." recovered" or "Scouts returned from "..r.name,"compass",true)
end

local function option(label,cost,reward,cheer,ideas,extra)
    local r=extra or {}
    r.label=label; r.cost=cost or {}; r.reward=reward or {}; r.cheer=cheer or 0; r.ideas=ideas or 0
    return r
end
local function event(name,text,icon,choices)
    return {name=name,text=text,icon=icon,choices=choices}
end
local function offer(label,pay,get,cheer,ideas) return option(label,pay,get,cheer,ideas) end
local tales={
    event("A broken wheel","A carter offers the catch from a mountain lake if your carpenters can put her axle right.","trade",{
        offer("Mend the axle",{log=6},{fish=19},3),offer("Give her a tool",{tools=1},{coin=17},0,1),offer("Show the ford",nil,nil,1)}),
    event("A travelling shearer","A shepherd has come down from the summer pasture. She has wool for barter and time for a lesson.","fold",{
        offer("Trade hides",{hide=5},{wool=12}),offer("Learn her trade",{coin=13},nil,1,3),offer("Offer directions",nil,{wool=1})}),
    event("Bitter roots","A violet stalk grows among the roots. The herbalist says it will ease a cough. The cook wants the whole patch.","healer",{
        offer("Pick remedies",nil,{herbs=10}),offer("Cook a stew",nil,{roots=20},4),offer("Study the plant",nil,nil,0,2)}),
    event("The old kiln","Smoke seeps from an abandoned kiln. The embers still glow under a layer of black earth.","kiln",{
        offer("Rake out coals",{tools=1},{coal=18}),offer("Carry embers",nil,{firewood=15}),offer("Draw the flue",nil,nil,0,2)}),
    event("Letters from home","A messenger knows the road south. A handful of silver will carry the village letters before the next thaw.","school",{
        offer("Send letters",{coin=12},nil,14,1),offer("Hire a scribe",{coin=28},nil,5,4),offer("Tell stories",nil,nil,3)}),
    event("Stone in the road","A rockslide split open a seam of iron and buried the trail to the ridge.","quarry",{
        offer("Take stone",nil,{stone=11}),offer("Dig iron",{tools=2},{ore=17},0,1),offer("Clear the trail",{log=6},{coin=18},6)}),
    event("The long table","The young folk want a feast. The oldest remember a winter when the stores were empty by the first snow.","tavern",{
        offer("Share a feast",{bread=15,ale=4},nil,21,3),offer("A small supper",{roots=7},nil,9),offer("Keep the pantry",nil,nil,-2)}),
    event("Fox in the henhouse","The fox found a way in. By morning a trail of feathers led to a den above the village.","hunt",{
        offer("Set traps",{log=3},{hide=4,meat=12}),offer("Fence the yard",{plank=2},{meat=7},5),offer("Leave the cubs",nil,nil,3)}),
    event("Washed ashore","A sealed chest of foreign goods sits in the reeds. The boatman upstream is searching the riverbank.","fish",{
        offer("Return the chest",nil,{coin=10},7,1),offer("Barter for it",{coin=16},{cloth=6,herbs=6}),offer("Take the goods",nil,{ore=6,coin=21},-11)}),
    event("A master mason","A mason will stay a week and let apprentices copy her arches. She asks only for lodging and a new chisel.","house",{
        offer("Give her tools",{tools=2},nil,0,4),offer("Buy cut stone",{coin=15},{stone=14}),offer("Sketch the arch",nil,nil,0,1)}),
    event("Sparks on the wind","A chimney caught fire. The neighbours have saved the building, but it will take supplies to keep the family warm.","watch",{
        offer("Rebuild the flue",{stone=6},nil,5,1),offer("Share firewood",{firewood=14},nil,6),offer("Double up",nil,nil,-6)}),
    event("A beekeeper’s veil","A swarm has settled in an old oak. The keeper offers the village a choice of payment for a scrap of cloth.","hives",{
        offer("Help move it",{cloth=1},{honey=11},5),offer("Trade for wax",{coin=6},{honey=5},0,1),offer("Watch and learn",nil,nil,0,1)}),
    event("A cart of books","A trunk of rain-stained books has been put up for sale. A page of tiny diagrams shows a waterwheel.","school",{
        offer("Buy the trunk",{coin=42},nil,2,7),offer("Copy diagrams",{coin=8},nil,0,2),offer("Keep the wood",nil,{log=4})}),
    event("The old orchard","Someone planted apple trees here long before you came. Half the boughs are down and the fruit is ripe.","orchard",{
        offer("Gather apples",nil,{apple=18}),offer("Graft branches",{tools=1},{apple=8},1,3),offer("Buck the limbs",nil,{log=12})}),
    event("Night of lanterns","Tiny lights flicker along the river. Children are folding bark boats for the shortest day of the year.","chapel",{
        offer("Light the quay",{firewood=9},nil,12,1),offer("Bake for them",{bread=7},nil,14),offer("Walk together",nil,nil,5)}),
    event("Bootprints","A hunter comes in from the ridge with a frostbitten foot. His satchel carries a rolled survey of the valley.","camp",{
        offer("Treat him",{herbs=3},{hide=2},5,3),offer("Buy the map",{coin=16},nil,0,3),offer("Share a fire",nil,nil,2)}),
    event("Ash under snow","A heavy wet snow has snapped the ash trunks along the bank. The tinkers are looking for handles.","cutter",{
        offer("Split firewood",nil,{firewood=21}),offer("Sell the trunks",nil,{coin=16}),offer("Carve handles",{ore=2},{tools=4})}),
    event("The last sleigh","The pass is closing. A driver will leave her spare cargo if she can feed the team for the climb.","trade",{
        offer("Give grain",{grain=7},{coat=2,tools=1}),offer("Buy her load",{coin=26},{firewood=24,smoked=15}),offer("Wish her well",nil,nil,2)}),
}
local summer_visit,autumn_visit=28,61
function S.next_visit(s)
    local d=s.day%D.year_length
    local next_day=d<summer_visit and summer_visit or d<autumn_visit and autumn_visit or D.year_length+summer_visit
    return s.day-d+next_day
end
local function visitors(s)
    local n=min(5,2+floor(C.year(s)/3))
    if s.mood<38 then n=1 end
    return event("Footsteps at the gate","A group waiting by the hall hopes to winter here. "..n.." adults could join your workforce today. Spare beds "..max(0,C.beds(s)-#s.people)..".","hall",{
        option("Welcome "..n,nil,nil,4,0,{guests=n}),option("Take in one",nil,nil,1,0,{guests=1}),offer("Send directions",nil,nil,0,1)})
end
-- Draw each encounter once per valley. A council with no empty beds has no
-- immigration decision to make. Seasonal work and contracts still move ahead.
local function next_tale(s,low,high)
    s.visited=s.visited or {}
    local pool={}
    for i=low,high do if not s.visited[i] then pool[#pool+1]=i end end
    if #pool==0 then return end
    local pick=pool[W.rand(s,#pool)]
    s.visited[pick]=true
    return tales[pick]
end
function S.permitted(s,r)
    if r.guests and #s.people+r.guests>D.population_limit then return false,"Village limit of "..D.population_limit end
    if r.guests and C.beds(s)<#s.people+r.guests then return false,"Needs "..r.guests.." free beds" end
    local ok,missing,n=C.can(s,r.cost)
    if not ok then return false,"Short "..C.amount(missing,n) end
    return true
end
local function add_guest(s,pick,faces)
    if not pick or pick==1 then
        local p=C.add_person(s,17+W.rand(s,18))
        -- Prefer different portraits within a party. All four variants
        -- use the same outfit and this consumes no random draws.
        local face=p.face
        for i=1,4 do
            if not faces[face] then p.face=face;break end
            face=face%2==1 and face+1 or (face+11)%24
        end
        faces[p.face]=true
        return p
    end
    -- Reproduce the selected member of the party without booking the
    -- others as residents, even briefly, or counting them toward the peak.
    local party=setmetatable({people={}},{__index=s})
    for i,p in ipairs(s.people) do party.people[i]=p end
    local p
    for i=1,pick do p=add_guest(party,nil,faces) end
    p.id=s.next_person
    s.rng=party.rng
    s.next_person=p.id+1
    s.people[#s.people+1]=p
    s.high=max(s.high,#s.people)
    return p
end
local function with_guests(s,count,pick)
    -- Predict the same guests and beds as a manual welcome. Only the preview
    -- advances its random stream, assigns addresses and counts residents.
    local map=setmetatable({build={},bytype={}},{__index=s.map})
    local town=setmetatable({map=map,people={}},{__index=s})
    for i,p in ipairs(s.people) do town.people[i]=setmetatable({},{__index=p}) end
    for _,id in ipairs(D.homes) do
        local homes={}
        for i,b in ipairs(s.map.bytype[id] or {}) do
            homes[i]=setmetatable({},{__index=b})
            map.build[b.k]=homes[i]
        end
        map.bytype[id]=homes
    end
    local guests,faces={},{}
    for i=1,count do guests[i]=add_guest(town,count==1 and pick or nil,faces) end
    if count>0 then C.house(town) end
    return town,guests
end
function S.gate(s,count,pick)
    local town,guests=with_guests(s,count,pick)
    return {people=guests,beds=C.beds(town)-#town.people,food=C.days(town),fuel=C.forecast(town,16)}
end
local function welcome_blocker(s,choice)
    local ok,why=S.permitted(s,choice)
    if not ok then return why end
    local town=with_guests(s,choice.guests)
    if C.days(town)<21 then return "Need 21 days of food" end
    if s.stock.firewood<C.forecast(town,16) then return "Need 16 days of firewood" end
    -- The manual preview quotes today's rate. Auto also needs 21 full meals
    -- from this pantry, including scouts from the dawn after they return.
    local pantry,spoiled={},0
    for _,id in ipairs(D.food) do pantry[id]=s.stock[id] end
    for day=s.day+1,s.day+21 do
        local need=C.consumption(town,day)
        local eaten=C.eat(town,need,nil,pantry)
        if eaten<need-1e-6 then
            if eaten+spoiled>=need-1e-6 then return "Food for day "..(day-s.day).." would spoil" end
            return "Food runs short on day "..(day-s.day)
        end
        spoiled=spoiled+C.preserve(town,day,pantry)
    end
end
local function auto_visit(s)
    local why
    if s.mood<57 then why="Need 57 morale"
    elseif s.warm<.99 then why="Homes too cold"
    elseif C.days(s)<=21 then why="Need 21 days of food"
    else
        -- Try a single guest before reporting why nobody could stay.
        for i=1,2 do
            why=welcome_blocker(s,s.event.choices[i])
            if not why then
                S.choose(s,i)
                C.announce(s,"Visitors welcomed","people",true)
                return
            end
        end
    end
    s.event=nil
    local text="Auto declined visitors · "..why
    C.log(s,text,"people")
    C.announce(s,text,"people")
end
-- Morale moves toward a target. A choice changes the temporary events
-- part of that target, which is capped and rounded to whole points.
function S.effects(s,r)
    local items=C.items(r.reward)
    local out=items~="" and {items} or {}
    if r.guests then out[#out+1]="+"..C.units(r.guests,"adult") end
    if r.ideas>0 then out[#out+1]="+"..r.ideas.." knowledge" end
    local impact=math.ceil(C.clamp(s.cheer+r.cheer,-26,26))-math.ceil(s.cheer)
    if impact~=0 then out[#out+1]=string.format("%+d morale",impact) end
    return table.concat(out," · "),impact
end
function S.choose(s,i)
    if not s.event then return false end
    if s.event.almanac then return Almanac.choose(s,i) end
    local r=i==0 and option("Let it pass") or s.event.choices[i]
    if not r then return false end
    local pick=i==2 and s.event.pick or nil
    if pick and (r.guests~=1 or pick~=floor(pick) or pick<1 or pick>s.event.choices[1].guests) then return false,"Choose a visitor" end
    local ok,msg=S.permitted(s,r)
    if not ok then return false,msg end
    local effect=S.effects(s,r)
    C.pay(s,r.cost,"visitors"); C.give(s,r.reward,"visitors"); C.knowledge(s,r.ideas)
    s.cheer=C.clamp(s.cheer+r.cheer,-26,26)
    if r.guests then
        local faces={}
        for _=1,r.guests do
            local p=add_guest(s,pick,faces)
            C.log(s,p.name.." has settled here.","people",W.center).person=p.id
        end
        C.house(s)
    end
    local result=effect~="" and " · "..effect or "."
    C.log(s,s.event.name.." · "..r.label..result,s.event.icon or "scroll")
    s.event=nil; s.reassign=true
    return true,effect~="" and effect or r.label
end
local function threat(s)
    local risk={}
    for _,b in ipairs(s.buildings) do
        if b.done and b.type~="hall" and b.type~="bridge" and b.type~="beacon" and not W.service(s,b.k,"watch") and not W.service(s,b.k,"well") then
            risk[#risk+1]=b
        end
    end
    if #risk>0 and W.rand(s)<.52 then
        local b=risk[W.rand(s,#risk)]
        C.log(s,"A shed fire near the "..D.building[b.type].name:lower().." cost logs and food. Extend well or watch coverage.","cold",b.k)
        C.adjust(s,"log",-min(12,s.stock.log*.165),"fire")
        C.eat(s,min(24,C.food(s)*.091),"fire"); s.cheer=s.cheer-5
    end
end
function S.open_season(s)
    Commons.season(s)
    S.offers(s)
    Orderbook.season(s,S)
    if s.boons.stars then C.knowledge(s,2) end
end
function S.day(s)
    local d=s.day%D.year_length
    if s.day%24==0 then S.open_season(s) end
    if s.trip and s.day>=s.trip.due then S.home(s) end
    if d==42 and s.day>96 then threat(s) end
    if s.day==12 then
        s.event=next_tale(s,1,1)
        if s.event and s.map.far then
            -- Each tale template is shared across valleys.
            s.event=event(tales[1].name,tales[1].text,tales[1].icon,{
                tales[1].choices[1],tales[1].choices[2],offer("Show the bridge",nil,nil,1)})
        end
    elseif d==summer_visit or d==autumn_visit then
        if s.policy.arrivals and #s.people<min(D.population_limit,C.beds(s)) then
            s.event=visitors(s)
            if s.policy.arrivals=="safe" then auto_visit(s) end
        end
    elseif d==13 and s.day>96 or d==49 or d==81 then
        local low,high=2,14
        if d==81 then low=15; high=#tales end
        if not s.policy.quiet then s.event=next_tale(s,low,high) end
    end
    if s.event and s.policy.quiet and not s.event.choices[1].guests then S.choose(s,0) end
    S.advance(s)
end
return S
