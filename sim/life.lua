local D=require("sim.data")
local C=require("sim.core")
local W=require("sim.world")
local E=require("sim.work")
local V=require("sim.wards")
local Q=require("sim.commons")
local L={}
local H=require("sim.households")
local Almanac=require("sim.almanac")
local Training=require("sim.training")
local Outlook=require("sim.outlook")
local floor,min,max=math.floor,math.min,math.max
local function supply(s)
    local need,heat,variety=0,0,C.variety(s)
    for _,p in ipairs(s.people) do
        if not p.away then
            local coat,took=C.dress(p.coat,s.stock.coat)
            p.coat=coat
            if took then C.adjust(s,"coat",-1,"clothing") end
            need=need+C.needs(s,p)
            heat=heat+C.heat(s,p)
        end
    end
    local fed=need>0 and min(1,C.eat(s,need)/need) or 1
    local warm=heat>0 and min(1,s.stock.firewood/heat) or 1
    C.adjust(s,"firewood",-warm*heat,"heat")
    s.fed=fed; s.warm=warm; s.variety=variety; s.fuel=heat
    if fed<.99 and (not s.last_famine or s.day-s.last_famine>=6) then
        C.log(s,"The pantry ran short. Fish, hunt or buy food at the pass.","food")
        s.last_famine=s.day
    end
    if warm<.99 and (not s.last_frost or s.day-s.last_frost>=6) then
        C.log(s,"Hearths have gone cold. Send logs to a woodcutter.","cold")
        s.last_frost=s.day
    end
    C.preserve(s)
    local before=s.wear
    local life=Outlook.life(s)
    while s.wear>=life and s.stock.tools>=1 do
        C.adjust(s,"tools",-1,"wear")
        s.wear=s.wear-life
        if s.stock.tools<1 then C.log(s,"The last tool broke. Staff a smithy or buy tools.","tools") end
    end
    if s.stock.tools<1 then s.wear=0 end
    Outlook.record(s,before)
end
function L.illness(s,p)
    local protected=p.home>0 and W.service(s,p.home,"well")
    local chance=.00179*(s.map.era and s.map.era.sick or 1)*(protected and .51 or 1.21)*(p.trait==5 and .41 or 1)
        *(s.buff.bath>0 and .55 or 1)*(s.buff.clinic>0 and .71 or 1)
        *(p.hunger>.3 and 2.4 or 1)*(s.variety>=3 and .74 or 1)*D.modes[s.mode].harsh
        *(W.neighbour(s,p,"Care") and .67 or 1)
    if s.weather==1 then chance=chance*1.36 end
    if s.province==10 then chance=chance*1.82 end
    return chance*(1-V.power(s,p.home,"hearthcourt",2))
end
-- An untreated patient recovers on the last morning without herbs. A
-- tonic still helps if there is lost health to restore.
local function remedy(p,tonics)
    if p.treated or p.sick<=0 or p.away then return end
    if tonics>=1 and (p.sick>1 or p.health<100) then return "tonic" end
    if p.sick>1 then return "herbs" end
end
function L.care(s)
    local t={patients={},sick=0,treated=0,hungry=0,cold=0,herbs=0,tonics=0}
    -- Keep the order of treatment at dawn separate from display order.
    for i=#s.people,1,-1 do
        local p=s.people[i]
        if not p.away and (p.sick>0 or p.hunger>0 or p.cold>0 or p.health<100) then
            if p.sick>0 then
                t.sick=t.sick+1
                if p.treated then t.treated=t.treated+1 end
                local id=remedy(p,s.stock.tonic-t.tonics)
                if id=="tonic" then t.tonics=t.tonics+1
                elseif id=="herbs" then t.herbs=t.herbs+1 end
            end
            if p.hunger>0 then t.hungry=t.hungry+1 end
            if p.cold>0 then t.cold=t.cold+1 end
            t.patients[#t.patients+1]=p
        end
    end
    table.sort(t.patients,function(a,b)
        if (a.sick>0)~=(b.sick>0) then return a.sick>0 end
        if a.health~=b.health then return a.health<b.health end
        return a.id<b.id
    end)
    t.short=max(0,t.herbs-floor(s.stock.herbs))
    return t
end
local function ailment(s,p)
    if p.sick<=0 and W.rand(s)<L.illness(s,p) then p.sick=7+W.rand(s,5) end
    if p.sick>0 then
        local id=remedy(p,s.stock.tonic)
        if id and s.stock[id]>=1 then
            C.adjust(s,id,-1,"treatment")
            p.sick=min(id=="tonic" and 2 or 4,p.sick)
            if id=="tonic" then p.health=min(100,p.health+12) end
            p.treated=true
            s.chapterwork.healed=(s.chapterwork.healed or 0)+1
        end
        p.sick=max(0,p.sick-1)
        if p.sick==0 then p.treated=nil end
    end
end
-- A sheltered resident normally sheds a quarter of their exposure each
-- dawn. An extra fire can make up those days, but cannot restore health.
local thaw=.25
function L.hearth(s)
    if s.warm<.99 then return end
    local person
    for _,p in ipairs(s.people) do
        if p.cold>thaw and p.home>0 and not p.away and (not person or p.health<person.health) then person=p end
    end
    if not person then return end
    local cost=math.ceil(person.cold/thaw)
    local short=math.ceil(cost+C.forecast(s,1)-s.stock.firewood)
    return person,cost,max(0,short)
end
function L.warm(s,id)
    local p,cost,short=L.hearth(s)
    if not p or p.id~=id then return false,"Review the household first" end
    if short>0 then return false,"Keep firewood for tomorrow" end
    C.adjust(s,"firewood",-cost,"heat")
    p.cold=0
    C.log(s,p.name.." warmed up at home. Used "..cost.." firewood.","heat",p.home).person=p.id
    return true,p.name.." warmed up"
end
local function person(s,p)
    if p.away then return end
    local hard=D.modes[s.mode].harsh
    local exposure=p.home==0 and C.clamp((8-s.temp)*.038,0,.86) or 0
    local cold=(1-s.warm)*C.clamp((9-s.temp)/13,.07,1.5)+exposure
    if p.coat>0 then cold=cold*.64 end
    if p.trait==2 then cold=cold*.7 end
    local lack=1-s.fed
    p.cold=C.clamp(p.cold+cold*.344-(cold<.05 and thaw or 0),0,1.25)
    p.hunger=C.clamp(p.hunger+lack*.337-(lack<.01 and .318 or 0),0,1.25)
    ailment(s,p)
    local care=s.benefits and s.benefits.care or 0
    local harm=p.hunger*5.4+p.cold*4.2+(p.sick>0 and (p.treated and 1.2 or 2.3)*(1-.38*care) or 0)
    if p.sick>0 and p.cold>.25 then harm=harm+1.78 end
    local heal=harm<.15 and (1.63+min(4,s.variety)*.27+(s.buff.clinic>0 and .97 or 0)) or 0
    heal=heal*(1+care)
    if s.policy.shift==3 then heal=heal*.7 end
    p.health=min(100,p.health+heal-harm*hard)
    if p.health<=0 then
        if p.hunger>=p.cold and p.hunger>0 then return "hunger" end
        if p.cold>0 then return "exposure" end
        return "illness"
    end
    if s.day-p.born>=p.lifespan then return "old age" end
    if s.day-p.born==1152 then
        s.chapterwork.grown=(s.chapterwork.grown or 0)+1
        C.log(s,p.name.." came of age and can take a job.","people",p.home>0 and p.home or W.center)
        s.reassign=true
    end
end
local function access_points(people,n)
    return floor(6*people/n)
end
-- Compare this particular market or well with all other open services.
-- Count the people at home addresses, as in the daily morale calculation.
function L.coverage(s,id,k)
    local reach={homes={},residents=0,added=0}
    local radius=D.building[id].radius
    local served=0
    for _,home in ipairs(s.buildings) do
        local n=home.residents or 0
        if home.done and n>0 then
            local other=false
            for _,b in ipairs(s.map.bytype[id] or {}) do
                if b.k~=k and W.within(home.k,b.k,radius) then other=true;break end
            end
            if other then served=served+n end
            if W.within(home.k,k,radius) then
                reach.homes[#reach.homes+1]={k=home.k,n=n,other=other}
                reach.residents=reach.residents+n
                if not other then reach.added=reach.added+n end
            end
        end
    end
    local n=max(1,#s.people)
    reach.points=access_points(served+reach.added,n)-access_points(served,n)
    return reach
end
local function morale(s,preview)
    local protected,localtrade=0,0
    for _,b in ipairs(s.buildings) do
        if b.done and b.residents and b.residents>0 then
            if W.service(s,b.k,"well") then protected=protected+b.residents end
            if W.service(s,b.k,"market") then localtrade=localtrade+b.residents end
        end
    end
    local m=C.summary(s)
    local n=max(1,#s.people)
    local parts={
        {"Secure homes",floor(15*min(1,C.beds(s)/n))},
        {"Well water",access_points(protected,n)},
        {"Market access",access_points(localtrade,n)},
        {"Varied meals",min(12,3*s.variety)},
        {"Hunger", -floor(29*(1-s.fed))-floor(12*m.hungry/n)},
        {"Cold", -floor(22*(1-s.warm))-floor(14*m.freezing/n)},
        {"Homeless", -floor(30*max(0,n-C.beds(s))/n)},
        {"Health", -floor((100-m.hp)*.23+m.sick*12/n)},
        {"Coats",floor(5*m.clothed/n)},
        {"Work hours",s.policy.shift==1 and 7 or s.policy.shift==3 and -14 or 0},
        {"Meal size",s.policy.ration==1 and -12 or s.policy.ration==3 and 6 or 0},
        {"Hearths",s.temp<9 and (s.policy.heat==1 and -8 or s.policy.heat==3 and 5 or 0) or 0},
        {"Ale & song",s.buff.tavern>0 and 8 or 0},
        {"Hot baths",s.buff.bath>0 and 5 or 0},
        {"Chapel",W.count(s,"chapel")>0 and 6 or 0},
        {"Recent events",math.ceil(s.cheer)},
        {"Mourning",-math.ceil(s.grief)},
        {"Legacy",s.boons.haven and 5 or 0},
        {"Public services",Q.morale(s)},
        {"Long seasons and customs",s.map.era and s.map.era.mood or 0},
        {"Feast days",floor(8*(s.benefits and s.benefits.feast or 0)+.5)}
    }
    local target=38
    for _,v in ipairs(parts) do target=target+v[2] end
    s.map.morale=parts; s.map.moodtarget=C.clamp(target,0,100)
    if preview then return end
    s.mood=s.mood+(s.map.moodtarget-s.mood)*.18
    s.grief=max(0,s.grief-(W.count(s,"chapel")>0 and .89 or .43))
    if s.cheer>0 then s.cheer=max(0,s.cheer-.37) else s.cheer=min(0,s.cheer+.37) end
end
local function grow(s)
    local count=#s.people
    if count>=C.beds(s) or count>=D.population_limit or s.fed<.99 or s.warm<.99 or s.mood<53 or C.days(s)<12 then return end
    if s.policy.family==false then return end
    local parents={}
    for _,p in ipairs(s.people) do
        local a=C.age(s,p)
        if a>=17 and a<=43 and p.health>63 and p.home>0 and not p.away and (not p.parented or s.day-p.parented>160) then
            parents[#parents+1]=p
        end
    end
    local chance=(s.tech.midwives and .104 or .065)*#parents
    if #parents>=2 and W.rand(s)<chance then
        local parent=parents[W.rand(s,#parents)]
        local child=C.add_person(s,0,parent.kin)
        H.child(s,child,parent)
        s.births=s.births+1; s.cheer=min(19,s.cheer+4); C.house(s)
        -- Settling a newborn can move the family or leave them in separate homes.
        C.log(s,"A cradle for "..child.name..". The village welcomes a child.","people",child.home).person=child.id
    end
end
function L.summary(s)
    local f=C.food(s)
    local data={food=f,fuel=s.stock.firewood,people=#s.people,mood=s.mood,day=s.day,
        made=s.made,used=s.used,entries=s.entries,spoiled=s.spoiled,health=C.summary(s).hp}
    table.insert(s.history,1,data)
    if #s.history>16 then table.remove(s.history) end
    s.made={}; s.used={};s.entries=nil; s.spoiled=0
end
-- A failed town still used supplies on its final day. Close that season
-- before a relief party can put its own stock into the next ledger.
function L.close_season(s)
    if s.day==0 or s.day%24~=0 then return end
    if not s.history[1] or s.history[1].day~=s.day then L.summary(s) end
    s.winters=max(s.winters,floor(s.day/96))
end
function L.advance(s)
    s.day=s.day+1
    local path=W.paths_at_dawn(s)
    if path and not s.pathNotice then
        s.pathNotice=true
        C.log(s,"Foot traffic has worn a faster path. See new paths in the Path book.","path",path)
        if not s.policy.quiet then C.announce(s,"Footsteps have made a new path","path") end
    end
    Almanac.dawn(s)
    s.temp,s.sky,s.weather=C.weather(s)
    s.snowpack=C.snowcover(s)
    for k,v in pairs(s.buff) do s.buff[k]=max(0,v-1) end
    for k,day in pairs(s.changes) do
        if day>0 and day<=s.day then W.change(s,k,-1) end
    end
    E.fields(s)
    supply(s)
    local adults=0
    for i=#s.people,1,-1 do
        local p=s.people[i]
        local cause=person(s,p)
        if cause then
            table.remove(s.people,i); s.deaths=s.deaths+1
            s.grief=min(31,s.grief+8)
            C.log(s,p.name.." died of "..cause..", aged "..C.age(s,p)..".","heart",p.home>0 and p.home or W.center)
            table.insert(s.memorial,1,H.remember(s,p,cause))
            if #s.memorial>40 then table.remove(s.memorial) end
            s.last_death=cause; C.house(s)
        elseif C.adult(s,p) then adults=adults+1 end
    end
    morale(s)
    if s.mood<18 then s.despair=s.despair+1 else s.despair=0 end
    if s.despair>=12 then
        if #s.people>2 then
            for i,p in ipairs(s.people) do
                if not p.away and C.adult(s,p) then
                    C.log(s,p.name.." left the valley after twelve bleak days.","heart")
                    table.remove(s.people,i); adults=adults-1; C.house(s); break
                end
            end
        end
        s.despair=0
    end
    if adults==0 then
        s.over="No adults remain to tend the hearths."
        L.close_season(s)
        return
    end
    if s.day%24==0 then
        Training.family(s)
        C.knowledge(s,1); L.close_season(s)
        if s.map.count.scriptorium then C.knowledge(s,5) end
        if C.season(s)==1 then
            C.log(s,"Thaw. "..#s.people.." greet Year "..C.year(s)..".","people")
        end
        W.reset_paths(s)
    end
    if s.day%24==5 or #s.people>=162 and s.day%24==17 then grow(s) end
    s.reassign=true
end
L.morale=morale
return L
