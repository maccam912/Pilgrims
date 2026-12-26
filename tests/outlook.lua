-- Compare the same opening with and without a player who checks red flags
-- every third day. No free stock, staffing or buildings in the sample runs.
local G=require("sim.game")
local W,E,C,O,P=G.world,G.work,G.core,G.outlook,require("tests.play")
local s=G.new()
local charge=O.life(s)
s.stock.tools=2
for i=1,12 do
    s.day=i
    local before=s.wear+charge/10
    if before>=charge then s.stock.tools=s.stock.tools-1;s.wear=before-charge else s.wear=before end
    s.stock.roots=s.stock.roots-3
    O.record(s,before)
end
local t=O.report(s,"tools")
assert(#s.outlook==13 and t.days==12 and t.gap==2)
assert(math.abs(O.tools(s)-8)<=1)
assert(O.low(s))
assert(O.report(s,"food").delta==-36)
s=G.restore(G.pack(s))
assert(O.report(s,"food").delta==-36)
assert(#t.series==37 and t.series[13]==s.stock.tools)
s.outlook=nil
s=G.restore(G.pack(s))
assert(O.report(s,"tools").unknown)
local b=O.nearest(s,"ore")
assert(not b or s.map.tiles[b].kind=="ore" and not W.protected(s,b))
for _,id in ipairs(O.keys) do
    local report=O.report(s,id)
    assert(report.demand>=0 and #report.series==25)
    local why,key,caption=O.advice(s,id)
    assert(why and key and caption)
end
print("Daily stores and wear, missing history on upgrade, charts and advice passed")
local n=tonumber(arg[1]) or 0
local function react(t,action)
    local topic=tonumber(action:match("^outlook:(%d+)"))
    if not topic then return end
    local _,cmd=O.advice(t,O.keys[topic])
    if cmd=="buy_ore" then
        local n=assert(O.quote(t))
        return G.story.trade(t,"ore",n,true)
    end
    local op,val=cmd:match("^([^:]+):(.+)$")
    if op=="plus" then return E.staff(t,t.map.build[tonumber(val)],1)
    elseif op=="browse" then return P.place(t,val)
    elseif op=="look" then
        local k=tonumber(val)
        if not t.map.build[k] and #t.orders==0 then return E.mark(t,k,true) end
    end
end
local function run(guided)
    local alive,intact,actions,firstwarn,alerts=0,0,0,0,0
    for i=1,n do
        local t=G.new(13471*i+91,(i-1)%4+1,2)
        local saw=false
        for day=1,288 do
            if t.over then break end
            P.run(t,1,P.basic)
            if guided and not t.over and day%3==0 then
                for _,alert in ipairs(G.warnings(t)) do
                    if alert.action=="outlook:3" and not saw then
                        saw=true;alerts=alerts+1;firstwarn=firstwarn+t.day
                        if i==1 and arg[2] then require("tests.export")(t,arg[2]) end
                    end
                    if react(t,alert.action) then actions=actions+1;break end
                end
            end
        end
        if not t.over then alive=alive+1 end
        if t.deaths==0 then intact=intact+1 end
    end
    print(guided and "Guided" or "Baseline",n,"runs",alive,"alive",intact,"intact",actions,"responses",alerts,"tool alerts",firstwarn/math.max(alerts,1),"avg day")
    return alive
end
if n>0 then
    local before=run(false)
    local after=run(true)
    assert(after>=before)
end
