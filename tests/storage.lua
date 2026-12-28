-- Real filesystem, and a stand-in for Defold's binary table codec so that
-- torn writes can be injected at each rename. Native codec is tested on Android.
local prefix=os.tmpname()
local data,created={},{}
local function snapshot(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do out[k]=snapshot(v) end
    return out
end
local function file(_,name)
    local f=prefix.."-"..name
    created[f]=true
    return f
end
sys={
    get_save_file=file,
    serialize=function(t)
        data[#data+1]=snapshot(t)
        return string.format("%08d",#data)
    end,
    deserialize=function(s) return snapshot(assert(data[tonumber(s)])) end
}
local G,M=require("sim.game"),require("main.storage")
local R=G.realm
local cam={x=0,y=-10,z=1}
local s=G.new(9001)
for id=2,13 do
    local child=G.new(123*id,R.lands[id].region,2,id)
    s.archives[id]=G.localstate(child)
end
s.realm.founded=13
local function save()
    return assert(M.save(1,s,cam))
end
local function corrupt(f)
    local h=assert(io.open(file(nil,f),"wb"))
    h:write("PG01")
    h:close()
end
for i=1,7 do
    local n=#data
    s.stock.coin=100+i
    save()
    assert(#data-n==(i<=2 and 13 or 1),"Unexpected cold archive rewrite")
end
assert(R.visit(s,2))
s.stock.coin=999
local old=os.rename
local failure="sav"
os.rename=function(tmp,target)
    if target:sub(-#failure)==failure then return nil,"Injected interruption" end
    return old(tmp,target)
end
assert(not M.save(1,s,cam))
failure="town"
assert(not M.save(1,s,cam))
os.rename=old
local t=M.load(1)
assert(t and t.stock.coin==107 and t.province==1)
s=t;assert(R.visit(s,2));s.stock.coin=199;save()
s.stock.coin=200;save()
s.stock.coin=201;save()
-- Repeated autosaves keep two separate copies of an inactive town.
local row=data[#data]
local arc=row.links[1]
corrupt("road1_1_"..arc.bank..".town")
local notice
local function recover()
    local loaded,_,_,message=M.load(1)
    assert(loaded and message and message:find("matching backup"))
    assert(loaded.stock.coin==201 and loaded.archives[1].stock.coin==107)
    return loaded
end
s=recover()
-- Power loss while repairing the broken bank must leave both the
-- original manifest and the independent backup available.
os.rename=function(tmp,target)
    if target:sub(-3)=="sav" then return nil,"Interrupted repair" end
    return old(tmp,target)
end
assert(not M.save(1,s,cam))
os.rename=old
s=recover()
s.stock.coin=202;save()
local repaired,_,_,message=M.load(1)
assert(repaired.stock.coin==202 and not message)
s=repaired
s.stock.coin=203;save()
-- The active file should have alternated back to the first bank.
corrupt("valley1_1.sav")
s,_,_,notice=M.load(1)
assert(s.stock.coin==202 and s.realm.founded==13 and notice)
for id=1,13 do
    if id~=s.province then assert(R.visit(s,id)) end
    assert(s.province==id)
end
save()
assert(M.list()[1].towns==13)
-- The play seal resumes the last saved journal even after rapid slot
-- changes, a cold launch and a phone clock adjustment.
local clock=os.time
local now=clock()+1000
os.time=function() return now end
local first,second=G.new(9001),G.new(1094)
local a=assert(M.save(2,first,cam))
local b=assert(M.save(3,second,cam))
local _,latest=M.list()
assert(latest.slot==3 and latest.name==second.name and b.stamp>a.stamp,"Resume chose an older journal")
now=now-3600
local cold=dofile("main/storage.lua")
local c=assert(cold.save(2,first,cam,a.stamp))
local slots,current=cold.list()
assert(current.slot==2 and c.stamp>b.stamp and slots[3].name==second.name)
assert(cold.load(3).seed==second.seed)
-- Two different visits can have the same seed, name, day and tick. A
-- damaged newer save must never combine them, even under a frozen clock.
local function pair(coins)
    local town=G.new(7346)
    town.stock.coin=coins
    town.archives[2]=G.localstate(G.new(6001,2,2,2))
    town.archives[2].stock.coin=coins+50
    town.realm.founded=2
    return town
end
local prior=assert(cold.save(2,pair(800),cam))
local priorLink=data[#data].links[2]
local newer=assert(cold.save(2,pair(900),cam))
local newLink=data[#data].links[2]
assert(newer.stamp>prior.stamp and newLink.snapshot~=priorLink.snapshot)
corrupt("road2_2_"..newLink.bank..".town")
local older,_,_,warning=cold.load(2)
assert(warning:find("earlier save") and older.stock.coin==800 and older.archives[2].stock.coin==850)

-- Old saves had no identity shared by the two mirrors. Load them intact,
-- fall back conservatively if damaged, then upgrade both on normal saves.
local legacyStart=#data+1
local legacy=pair(710)
assert(cold.save(2,legacy,cam))
legacy.stock.coin=711
assert(cold.save(2,legacy,cam))
for i=legacyStart,#data do
    local record=data[i]
    if record.links then record.links[2].snapshot=nil else record.snapshot=nil end
end
local loaded,_,_,legacyNotice=cold.load(2)
assert(loaded.stock.coin==711 and not legacyNotice)
corrupt("road2_2_"..data[#data].links[2].bank..".town")
loaded,_,_,legacyNotice=cold.load(2)
assert(loaded.stock.coin==710 and legacyNotice:find("earlier save"))
assert(cold.save(2,loaded,cam))
local link=data[#data].links[2]
assert(cold.save(2,loaded,cam))
local other=data[#data].links[2]
assert(link.snapshot and link.snapshot==other.snapshot and link.bank~=other.bank)
os.time=clock

-- Use real Visit, Save and Load handlers. Menus can open part-way through
-- a simulation tick, so each town needs its own study-bar fraction.
package.loaded["view.valley"]={origin=function() return {x=0,y=0,z=1} end}
package.loaded["view.draw"]={}
local Routes=require("main.routes")
local app=setmetatable({slots=M.list()},require("main.app"))
local world=pair(150)
world.ideas=24;assert(G.core.learn(world,"milling"))
for i=1,6 do assert(G.step(world)) end
app:start(world,3,cam)
app.part=.375
local progress=G.core.research_progress(world,app.part)
app.placeId=2;Routes.press(app,"visit")
assert(app.part==0 and world.archives[1].tick_part==.375)
app.part=.8125
app.placeId=1;Routes.press(app,"visit")
assert(app.part==.375 and world.archives[2].tick_part==.8125)
app:load(3)
assert(G.core.research_progress(app.s,app.part)==progress and app.flash==0)
for i=1,3 do app.s.stock.coin=150+i;assert(app:save(false)) end
local missing=data[#data].links[2]
assert(os.remove(file(nil,"road3_2_"..missing.bank..".town")))
app:load(3)
assert(app.s.stock.coin==153 and app.s.archives[2].tick_part==.8125)
assert(app.flash>0 and app.message:find("matching backup"))
assert(G.core.research_progress(app.s,app.part)==progress)

-- A smith has spent the last ore but the shift hasn't ended. An early
-- reassignment here used to change the town's first winter after a reload.
do
    local function run(t,n)
        for i=1,n do
            if t.event then assert(G.story.choose(t,0)) end
            assert(G.step(t))
        end
    end
    local function same(a,b)
        if type(a)~="table" then assert(a==b);return end
        for k,v in pairs(a) do same(v,b[k]) end
        for k in pairs(b) do assert(a[k]~=nil) end
    end
    local town=G.new(25,1,2)
    for _,order in ipairs({{"cabin",1,0},{"fish",6,0},{"smith",0,1}}) do
        assert(G.work.place(town,order[1],G.world.key(order[2],order[3])))
        G.work.assign(town)
    end
    -- The longer walk delays both the first fish and the last ore.
    run(town,60)
    assert(G.work.staff(town,town.map.bytype.fish[1],1))
    run(town,40)
    local smith=town.map.bytype.smith[1]
    assert(not town.reassign and smith.staff==1 and G.work.block(town,smith))
    town.archives[2]=G.localstate(G.new(6001,2,2,2))
    town.realm.founded=2
    assert(M.save(2,town,cam))
    local loaded=assert(M.load(2))
    local visited=assert(M.load(2))
    assert(R.visit(visited,2));assert(R.visit(visited,1))
    for _,v in ipairs({loaded,visited}) do same(G.localstate(town),G.localstate(v)) end
    run(town,824)
    assert(#town.people==12 and town.deaths==0)
    for _,v in ipairs({loaded,visited}) do
        run(v,824)
        same(G.localstate(town),G.localstate(v))
    end
end
for f in pairs(created) do os.remove(f);os.remove(f..".tmp") end
os.remove(prefix)
print("13 towns · mirror repair, interrupted writes, legacy recovery and separate study clocks passed")
print("Resume follows the last write across three journals and a clock change")
print("Day 77 matches after saving and returning mid-shift")
