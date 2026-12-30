local D=require("sim.data")
local W=require("sim.world")
local Regions=require("sim.regions")
local V=require("sim.wards")
local Neighbourhoods=require("sim.neighbourhoods")
local C={}
local Accounts=require("sim.accounts")
local Homes=require("sim.households")
local min,max,floor=math.min,math.max,math.floor
function C.clamp(n,a,b) return min(b,max(a,n)) end
function C.units(n,word,plural)
    return n.." "..(n==1 and word or plural or word.."s")
end
function C.year(s) return floor(s.day/D.year_length)+1 end
function C.season(s) return floor(s.day/D.season_length)%4+1 end
function C.date(s) return D.seasons[C.season(s)].." "..(s.day%24+1)..", Year "..C.year(s) end
function C.log(s,text,kind,k)
    table.insert(s.journal,1,{day=s.day,text=text,kind=kind,k=k})
    if #s.journal>64 then table.remove(s.journal) end
    s.notice=s.notice+1
    return s.journal[1]
end
-- Short-lived banners share the map's lifetime. The journal is the
-- permanent record, including for towns running without a display.
function C.announce(s,text,icon,chime)
    local queue=s.map.news
    if not queue then queue={};s.map.news=queue end
    if #queue==6 then table.remove(queue,1) end
    queue[#queue+1]={text=text,icon=icon,chime=chime}
end
function C.fx(s,k,id,n)
    local a=s.map.effects
    if #a<12 then a[#a+1]={k=k,id=id,n=n} end
end
function C.food(s,stock)
    local n=0
    stock=stock or s.stock
    for _,id in ipairs(D.food) do n=n+stock[id] end
    return n
end
function C.variety(s)
    local n=0
    for _,id in ipairs(D.food) do if s.stock[id]>=1 then n=n+1 end end
    return n
end
function C.age(s,p) return floor((s.day-p.born)/96) end
function C.comes_of_age(p) return p.born+12*D.year_length end
function C.adult(s,p) return s.day>=C.comes_of_age(p) end
local function modifier(s,key,day)
    if not day then return s.map.era and s.map.era[key] or 1 end
    local q=s.almanac and s.almanac.front
    local base=s.map.baseline and s.map.baseline[key] or 1
    return base*(q and day>=q.start and day<q.finish and q[key] or 1)
end
-- Scouts eat and dress at home from the dawn after their return.
function C.at_home(s,p,day)
    return not p.away or day and s.trip and day>s.trip.due
end
function C.needs(s,p,day,ration)
    local a=(day or s.day)>=C.comes_of_age(p) and .693 or (s.tech.midwives and .326 or .407)
    ration=ration or s.policy.ration
    return a*modifier(s,"meals",day)*(p.trait==4 and .85 or 1)*(ration==1 and .8 or ration==3 and 1.19 or 1)*D.modes[s.mode].needs
        *(1-.12*(s.benefits and s.benefits.meal or 0))
        *(W.neighbour(s,p,"Soil") and .87 or 1)
end
function C.consumption(s,day,ration)
    local n=0
    for _,p in ipairs(s.people) do if C.at_home(s,p,day) then n=n+C.needs(s,p,day,ration) end end
    return n
end
function C.days(s) return C.food(s)/max(.1,C.consumption(s)) end
function C.beds(s)
    local n=0
    for _,id in ipairs(D.homes) do n=n+W.count(s,id)*D.building[id].beds end
    return n
end
function C.granary(s)
    return s.tech.icehouse and 650 or 450
end
function C.building_description(s,id)
    local desc=D.building[id].desc
    if id=="barn" then return "Stores "..C.granary(s).." more food. "..desc end
    return desc
end
function C.foodcap(s)
    return 245+W.count(s,"barn")*C.granary(s)+W.count(s,"market")*90+W.count(s,"shed")*65
end
function C.limit(s,id)
    if id=="coin" then return 1e8 end
    if D.item[id].rot then return C.foodcap(s) end
    return (id=="firewood" and 170 or 120)+W.count(s,"shed")*110+W.count(s,"market")*40
end
function C.target(s,id)
    local n=s.limits[id]
    if n then return min(C.limit(s,id),n) end
    n=D.item[id].limit*max(1,math.ceil(#s.people/18))
    local q=s.almanac and s.almanac.front
    if q and q.plan==2 and q.good==id and s.day>=q.start and q.packed<q.amount then
        n=max(n,C.reserve(s,id),math.floor(s.stock[id]))+min(12,q.amount-q.packed)
    end
    local plan=s.map and s.map.workorder
    if plan and plan.targets[id] then n=max(n,plan.targets[id]) end
    return min(C.limit(s,id),n)
end
function C.adjust(s,id,n,flow)
    local old=s.stock[id]
    s.stock[id]=max(0,old+n)
    local inc=s.stock[id]-old
    if inc~=0 then
        Accounts.post(s,id,inc,flow)
        local book=inc>0 and s.made or s.used
        book[id]=(book[id] or 0)+math.abs(inc)
        if flow=="production" and inc>0 then s.totals[id]=(s.totals[id] or 0)+inc end
    end
    return inc
end
function C.give(s,items,flow)
    for id,n in pairs(items) do C.adjust(s,id,n,flow) end
end
-- A stock floor limits automatic workshop inputs. Hand-authorised grants, household
-- survival and explicit spending always have access to the entire physical stock.
function C.reserve(s,id)
    local rule=s.rules and s.rules[id]
    return rule and rule.keep or 0
end
function C.spare(s,id)
    return max(0,s.stock[id]-C.reserve(s,id))
end
function C.home_reserve(s)
    return s.temp<9 and s.policy.reserve or 0
end
function C.fuel_reserved(s,n)
    local reserve=C.home_reserve(s)
    return reserve>0 and s.stock.firewood-n<reserve
end
function C.work_reserve(s,id)
    return max(C.reserve(s,id),id=="firewood" and C.home_reserve(s) or 0)
end
function C.can(s,cost,respect)
    if respect==true and (s.rules or cost.firewood) then
        for id,n in pairs(cost) do
            local room=max(0,s.stock[id]-C.work_reserve(s,id))
            if n>room+1e-6 then return false,id,math.ceil(n-room-1e-6) end
        end
        return true
    end
    for _,id in ipairs(D.stock_order) do
        if cost[id] and s.stock[id]+1e-6<cost[id] then return false,id,math.ceil(cost[id]-s.stock[id]-1e-6) end
    end
    return true
end
function C.pay(s,cost,flow)
    if not C.can(s,cost) then return false end
    for id,n in pairs(cost) do C.adjust(s,id,-n,flow) end
    return true
end
local singular={berries="berry",lens="lens",canvas="canvas",glass="glass"}
function C.amount(id,n,more)
    local name=D.item[id].name:lower()
    if n==1 then name=singular[id] or name:gsub("s$","") end
    return string.format("%g",n)..(more and " more " or " ")..name
end
function C.items(items,separator)
    local a={}
    for _,id in ipairs(D.stock_order) do
        if items[id] and items[id]>0 then a[#a+1]=C.amount(id,items[id]) end
    end
    return table.concat(a,separator or ", ")
end
-- Forecasts pass a private pantry. Only actual meals and losses post to the ledger.
local function take(s,id,n,flow,pantry)
    if pantry then pantry[id]=max(0,pantry[id]-n)
    else C.adjust(s,id,-n,flow) end
end
function C.eat(s,need,flow,pantry)
    -- Use perishables first. Empty reserved supplies before anyone goes hungry.
    local fed,stock=0,pantry or s.stock
    for pass=1,s.rules and 2 or 1 do
        for _,id in ipairs(D.food) do
            local amount=stock[id]
            if pass==1 and s.rules then amount=max(0,amount-C.reserve(s,id)) end
            local amt=min(amount,need-fed)
            if amt>0 then take(s,id,amt,flow or "meals",pantry); fed=fed+amt end
            if fed>=need-.00001 then return fed end
        end
    end
    return fed
end
local names={
    {"Cas","Lio","Bo","Marek","Flint","Jori","Kit","Asa","Otto","Roe","Leif","Orrin","Eider","Adrien","Eben","Bram","Rain","Rafe","Sabin","Tam","Fen","Moss","Ari","Milo","Tarn","Jan","Basil","Ivan","Sten","Perrin","Mikal","Silas","Erik","Hans","Heath","Nils","Pip","Ioan","Marten","Hugh"},
    {"Alda","Pella","Tove","Zia","Aster","Runa","Nell","Kitt","Dara","Nika","Sella","Alba","Irma","Pearl","Lark","Nora","Olive","Edda","Cora","Luz","Sage","Bryn","Una","Kaya","Leonie","Ina","Hana","Bea","Eli","Tilda","Anja","Ivy","Mara","Marta","Faye","Lotte","Eira","Yara","Mira","Mabel"}
}
local function identity(s,p)
    local set=names[1+p.outfit%2]
    local first=(p.id*13+s.seed)%#set
    local taken,pictures={},{}
    for _,q in ipairs(s.people) do
        taken[q.name]=true
        if q.face then pictures[q.face]=(pictures[q.face] or 0)+1 end
    end
    for i=0,#set-1 do
        local name=set[(first+i)%#set+1].." "..p.kin
        if not taken[name] then p.name=name;break end
    end
    p.name=p.name or (set[first+1].." "..p.kin.." "..p.id)
    local f=Homes.face(s,p)
    local start=f>12 and 2+(f-1)%2 or (f-1)%2
    for i=0,3 do
        local variant=(start+i)%4
        local id=1+p.outfit*2+variant%2+12*math.floor(variant/2)
        if (pictures[id] or 0)<(pictures[f] or 0) then f=id end
    end
    p.face=f
end
local families={"Reed","Grove","Stone","Pike","Barrow","Bell","West","Cairn","Frost","Baker","Pond","Cartwright","Finch","Thorn","Wells","Ash","Hawke","Larch","Page","Fox","Wood","Dale","Hill","Ford","Birch","Wick","Grey","Heath"}
function C.add_person(s,age,kin)
    local id=s.next_person; s.next_person=id+1
    local surname=kin or families[W.rand(s,#families)]
    local p={id=id,born=s.day-age*96-(age==0 and 0 or W.rand(s,94)),kin=surname,
        k=W.center,trait=W.rand(s,#D.traits),outfit=W.rand(s,6)-1,skill=D.skills[W.rand(s,#D.skills)],
        practice=age>=12 and 24+W.rand(s,26) or 0,health=100,hunger=0,cold=0,sick=0,coat=0,progress=0,
        lifespan=(58+W.rand(s,18))*96,home=0}
    identity(s,p)
    s.people[#s.people+1]=p
    s.high=max(s.high,#s.people)
    return p
end
function C.getperson(s,id)
    for _,p in ipairs(s.people) do if p.id==id then return p end end
end
C.house=Homes.arrange
function C.lowest(s,key)
    local n=100
    for _,p in ipairs(s.people) do n=min(n,p[key]) end
    return n
end
function C.summary(s)
    local m={adults=0,idle=0,young=0,sick=0,away=0,workers=0,builders=0,freezing=0,chilled=0,hungry=0,clothed=0,hp=0}
    for _,p in ipairs(s.people) do
        if p.away then m.away=m.away+1
        elseif not C.adult(s,p) then m.young=m.young+1
        else
            m.adults=m.adults+1
            if p.duty then m.workers=m.workers+1
            elseif not p.job then m.idle=m.idle+1
            elseif p.job<0 or s.map.build[p.job] and not s.map.build[p.job].done then m.builders=m.builders+1
            else m.workers=m.workers+1 end
        end
        -- A scout's last meal and exposure are frozen until the party returns.
        if not p.away then
            if p.cold>.16 then m.freezing=m.freezing+1 end
            if p.cold>0 then m.chilled=m.chilled+1 end
            if p.hunger>.16 then m.hungry=m.hungry+1 end
            if p.sick>0 then m.sick=m.sick+1 end
        end
        if p.coat>0 then m.clothed=m.clothed+1 end
        m.hp=m.hp+p.health
    end
    m.hp=m.hp/max(1,#s.people)
    return m
end
local weather={"Soft rain","Clear","Fair","Breezy","Misty","Dry spell","Gale","Snow","Blizzard","Hard frost","Falling ash"}
function C.weather(s,day)
    day=day or s.day
    local season=floor(day/24)%4+1
    local d=day%96
    local w=W.noise(s.seed,floor(day/4),39,11)
    local year=floor(day/96)
    local base=7.9+14.45*math.sin((d-10)*math.pi/48)+D.climates[s.region].cold+(Regions.spec(s).cold or 0)
    local temp=base+(w-.51)*7.6+(W.noise(s.seed,year,91,22)-.5)*3.2
    if day<6 then temp=max(temp,5.4) end
    local ix=w<.19 and 1 or w<.43 and 5 or w<.59 and 4 or w<.76 and 3 or 2
    if season==4 or temp<0 then
        ix=w<.17 and 9 or w<.59 and 8 or temp<0 and 10 or 3
        if ix==9 then temp=temp-5 end
    elseif season==2 and w>.78 then ix=6; temp=temp+4
    elseif w<.079 then ix=7 end
    if (s.province or 1)>1 then temp,ix=Regions.weather(s,d,temp,ix,year) end
    local q=s.almanac and s.almanac.front
    if q and day>=q.start and day<q.finish then
        temp=temp+(q.climate or 0)
        if temp<0 and ix<8 then ix=ix==1 and 8 or 10 end
    end
    return floor(temp+.5),weather[ix],ix
end
function C.snowcover(s)
    local pack=s.snowpack
    if pack==nil then pack=(s.day%96>=72 or s.day>=96 and s.day%96<3) and .62 or 0 end
    local snowfall=s.weather==9 and .55 or s.weather==8 and .22 or s.temp<0 and .064 or 0
    return C.clamp(pack+snowfall-max(0,s.temp)*.042,0,1)
end
function C.sheltered(s,temp,day)
    local q=s.almanac and s.almanac.front
    if q and q.plan==1 and day>=q.start and day<q.finish then return temp+q.temp-q.climate end
    return temp
end
function C.preserve(s,day,pantry)
    local stock=pantry or s.stock
    local temp=C.sheltered(s,day and C.weather(s,day) or s.temp,day or s.day)
    local keep=1
    local barn=W.count(s,"barn")
    if barn>0 then keep=1-.66*min(1,450*barn/max(1,C.food(s,stock))) end
    if s.tech.icehouse then keep=keep*.5 end
    local rot=keep*modifier(s,"rot",day)*(s.boons.salt and .75 or 1)*(temp>23 and 1.51 or temp<2 and .26 or 1)
    if s.map.count.waxhall then rot=rot*.5
    elseif s.province==5 and floor((day or s.day)/D.season_length)%4==1 then rot=rot*2 end
    local total=0
    for _,id in ipairs(D.food) do
        local lost=stock[id]*D.item[id].rot*rot
        take(s,id,lost,"spoiled",pantry)
        if not pantry then s.spoiled=s.spoiled+lost end
        total=total+lost
    end
    return total
end
function C.dress(coat,spares)
    if coat>0 then coat=coat-1 end
    if coat==0 and spares>=1 then return 288,true end
    return coat,false
end
function C.heat(s,p,temp,day,coat)
    temp=temp or s.temp
    if p.home~=0 then temp=C.sheltered(s,temp,day or s.day) end
    local cold=C.clamp((9-temp)/17,0,1.75)
    local h=s.map.build[p.home]
    local home=not h and 1.67 or h.type=="rowhouse" and .38 or h.type=="house" and .54 or h.type=="hall" and 1.12 or 1
    if h and h.done and Neighbourhoods.homes[h.type] then home=home*(1-Neighbourhoods.bonus(s,h.type,h.k)*.01) end
    local m=s.map.count
    local district=m.boiler and .68 or m.windwall and .82 or m.sundial and .6 or s.province==11 and 1.3 or 1
    local fuel=modifier(s,"heat",day)
    return fuel*.611*cold*home*((coat or p.coat)>0 and .71 or 1)*(p.trait==2 and .75 or 1)*(1-V.power(s,p.home,"hearthcourt",1))
        *(s.tech.stoves and .8 or 1)*(s.policy.heat==1 and .8 or s.policy.heat==3 and 1.16 or 1)
        *D.modes[s.mode].needs*district*(1-.22*(s.benefits and s.benefits.hearth or 0))
        *(W.neighbour(s,p,"Wood") and .75 or 1)
end
function C.forecast(s,days,series)
    local f,coats,spares=0,{},s.stock.coat
    -- Today's fuel was charged at dawn. Count the next N dawns.
    for i=1,days do
        local day=s.day+i
        local temp=C.weather(s,day)
        for j,p in ipairs(s.people) do
            if C.at_home(s,p,day) then
                local coat,took=C.dress(coats[j] or p.coat,spares)
                coats[j]=coat
                if took then spares=spares-1 end
                f=f+C.heat(s,p,temp,day,coat)
            end
        end
        if series then series[i]=f end
    end
    return f
end
function C.knowledge(s,n)
    s.study=s.study+n
    local whole=floor(s.study)
    s.study=s.study-whole
    s.ideas=s.ideas+whole
end
function C.requirements(s,t)
    local list={}
    local function add(filled,text,key)
        list[#list+1]={ok=filled,text=text,icon=key}
    end
    if t.need then add(s.tech[t.need],"Learn "..D.tech[t.need].name,D.tech[t.need].icon) end
    if t.charter then add(s.chartered or s.joined,"Seal the valley charter","scroll") end
    if t.winters then
        local n=s.winters+(s.heritage or 0)
        add(n>=t.winters,math.min(t.winters,n).." / "..t.winters..(t.winters==1 and " winter" or " winters").." of experience","snow")
    end
    if t.stock then
        for _,key in ipairs(D.stock_order) do
            local needed=t.stock[key]
            if needed then
                local n=floor(s.totals[key] or 0)
                add(n>=needed,math.min(n,needed).." / "..needed.." "..D.item[key].name:lower().." made here",key)
            end
        end
    end
    if t.grant then add(s.stock.coin>=t.grant,t.grant.." silver grant","coin") end
    add(s.ideas>=t.cost,t.cost.." knowledge","book")
    return list
end
function C.study(s,id)
    local t=D.tech[id]
    if not t or s.tech[id] then return false,"Already learned" end
    if s.research and s.research.id==id then return false,"Study in progress" end
    if t.need and not s.tech[t.need] then return false,"Learn "..D.tech[t.need].name.." first" end
    if t.winters and s.winters+(s.heritage or 0)<t.winters then return false,"Requires "..t.winters.." winters of experience" end
    if t.charter and not (s.chartered or s.joined) then return false,"Seal the valley charter" end
    if t.stock then
        for _,key in ipairs(D.stock_order) do
            if t.stock[key] and (s.totals[key] or 0)<t.stock[key] then
                return false,"Produce "..t.stock[key].." "..D.item[key].name:lower().." here"
            end
        end
    end
    if t.grant and s.stock.coin<t.grant then return false,"Need "..t.grant.." silver for the grant" end
    if s.ideas<t.cost then return false,"Need "..(t.cost-s.ideas).." more knowledge" end
    if s.research then return false,"Council busy" end
    return true
end
function C.learn(s,id)
    local ok,why=C.study(s,id)
    if not ok then return false,why end
    local t=D.tech[id]
    if t.grant then C.adjust(s,"coin",-t.grant,"research") end
    s.ideas=s.ideas-t.cost
    s.research={id=id,start=s.tick_count,due=s.tick_count+t.days*D.ticks}
    return true,"Studying "..t.name.."  ·  "..C.units(t.days,"day")
end
function C.research_progress(s,part)
    local r=s.research
    if not r then return 0,0 end
    local left=r.due-s.tick_count
    return 1-(left-(part or 0))/(r.due-r.start),left
end
function C.finish_research(s)
    local r=s.research
    if not r or s.tick_count<r.due then return end
    local id=r.id
    local t=D.tech[id]
    s.research=nil
    s.tech[id]=true
    if id=="roads" then W.index(s) end
    C.log(s,"Learned "..t.name..". "..t.desc,"book")
end
function C.techs(s)
    local n=0
    for _ in pairs(s.tech) do n=n+1 end
    return n
end
return C
