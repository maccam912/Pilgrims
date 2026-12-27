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
s=assert(M.load(1))
assert(s.stock.coin==200 and s.archives[1].stock.coin==107)
s.stock.coin=202;save()
s.stock.coin=203;save()
-- The active file should have alternated back to the first bank.
corrupt("valley1_1.sav")
s=assert(M.load(1))
assert(s.stock.coin==202 and s.realm.founded==13)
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
os.time=clock
for f in pairs(created) do os.remove(f);os.remove(f..".tmp") end
os.remove(prefix)
print("13 towns · two independent copies · unchanged archives skipped · 4 interrupted or damaged writes recovered")
print("Resume follows the last write across three journals and a clock change")
