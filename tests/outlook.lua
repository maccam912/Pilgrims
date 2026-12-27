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
-- Controlled workshop checks complement the unmodified opening below.
local function build(id,x,y)
    local ok,why,site=E.place(s,id,W.key(x,y),true)
    assert(ok,why)
    return site
end
local function expect(id,action)
    local note,key,label=O.advice(s,id)
    assert(note and label and key==action,id.." expected "..action.." but got "..tostring(key))
end
s=G.new()
build("cutter",2,0)
local smith=build("smith",2,1)
local tailor=build("tailor",2,2)
E.assign(s)
s.limits.firewood=0
expect("firewood","stock:firewood")
s.limits.firewood=nil
s.rules={log={keep=s.stock.log},ore={keep=s.stock.ore},hide={keep=s.stock.hide}}
expect("firewood","instructions:log")
expect("coat","instructions:hide")
s.rules.log=nil
expect("tools","instructions:ore")
assert(C.reserve(s,"ore")==s.stock.ore and C.reserve(s,"hide")==s.stock.hide)
s.rules=nil
s.stock.log=0;s.stock.coal=2
expect("tools","supply:tools") -- Auto uses available charcoal
smith.recipe=2;s.stock.coal=0
expect("tools","supply:coal")
s.stock.log=12
expect("tools","supply:tools")
tailor.want=0
expect("coat","plus:"..tailor.k)
s.limits.tools=10;s.map.cargo.tools=2
expect("tools","stock:tools")
s.limits.tools=nil;s.map.cargo.tools=nil
-- A purchase has to leave enough ore above the reserve for one batch.
s=G.new(538931,4)
build("smith",1,0)
for _,tile in ipairs(s.map.tiles) do if tile.kind=="ore" then tile.far=true end end
s.stock.ore=1;s.stock.coin=120;s.rules={ore={keep=6}}
assert(not O.quote(s))
expect("tools","instructions:ore")
s.rules.ore.keep=5
assert(O.quote(s)==6)
expect("tools","buy_ore")
assert(G.story.trade(s,"ore",O.quote(s),true))
assert(C.spare(s,"ore")==2)
s=G.new()
local furnace=build("steelworks",1,0)
expect("tools","browse:smith")
s.stock.steel=2;s.stock.plank=1
local _,key,_,_,site=O.advice(s,"tools")
assert(key:match("^tool_sets:") and site==furnace.k and furnace.recipe==1)
s.rules={plank={keep=1}}
expect("tools","browse:smith")
s.rules=nil
assert(E.cycle(s,furnace))
expect("tools","supply:tools")
s.stock.steel=2;s.stock.plank=1;s.rules={plank={keep=1}}
expect("tools","instructions:plank")
-- A second empty post cannot help an understaffed crew. Check the
-- actual assignment after giving all available adults other work.
s=G.new()
local pier=build("fish",2,0)
local lodge=build("hunt",2,1)
for i=2,#s.people do s.people[i].away=true end
E.assign(s)
assert(pier.staff==0 and C.summary(s).idle==0)
expect("food","work")
for _,p in ipairs(s.people) do p.away=nil end
E.staff(s,pier,2);E.staff(s,lodge,1)
E.assign(s)
s.day=35;expect("food","farms")
s.day=36;expect("food","policy")
s.day=72;expect("food","policy")
s.policy.ration=1;expect("food","trade")
s.limits.meat=0;expect("food","stock:meat")
s.limits.fish=0;expect("food","stock:fish")
s.stock.roots=C.foodcap(s);expect("food","supply:plank")
print("Manual targets, ingredient reserves, ore quotes, recipes, vacant posts and sowing deadlines passed")
-- Follow a stopped smith's ore from a mark through assignment and delivery.
-- A starred workplace takes even the last adult ahead of a reserved crew.
do
    s=G.new(7355)
    build("smith",2,0)
    s.stock.ore=0
    local hut=s.map.bytype.gather[1]
    hut.priority=true
    for i=2,#s.people do s.people[i].away=true end
    local k=O.nearest(s,"ore")
    assert(E.mark(s,k,true));E.assign(s)
    local note,key,_,_,site=O.advice(s,"tools")
    assert(not s.map.queue[k].worker and key=="work" and site==hut.k and note:find("gold star"))
    s.limits.tools=0
    expect("tools","stock:tools")
    s.limits.tools=nil
    hut.priority=false;E.assign(s)
    assert(s.map.queue[k].worker)
    expect("tools","look:"..k)
    for _=1,100 do
        E.tick(s)
        if not s.map.queue[k] then break end
    end
    assert(s.stock.ore==0 and s.map.cargo.ore==5)
    expect("tools","stock:ore")
end
-- With a regular job and one crew already on another order, increasing the
-- crew setting actually assigns a second worker. At the limit, free a post.
for _,hands in ipairs({1,3}) do
    s=G.new(7355)
    build("cutter",2,0)
    s.stock.log=0;s.policy.builders=hands
    for i=hands+2,#s.people do s.people[i].away=true end
    for _=1,hands do assert(E.mark(s,O.nearest(s,"stone"),true)) end
    local k=O.nearest(s,"tree")
    E.assign(s)
    expect("firewood","look:"..k) -- A stone queue cannot supply logs.
    assert(E.mark(s,k,true));E.assign(s)
    assert(not s.map.queue[k].worker)
    local note,key,_,_,site=O.advice(s,"firewood")
    if hands==1 then
        assert(key=="policy" and note:find("Work crews to 2"))
        s.policy.builders=2
    else
        assert(key=="work" and site==s.map.bytype.gather[1].k)
        assert(E.staff(s,s.map.build[site],-1))
    end
    E.assign(s)
    assert(s.map.queue[k].worker)
    expect("firewood","look:"..k)
end
print("Gathering advice follows starred jobs, reserved crews, active marks and deliveries")
local n=tonumber(arg[1]) or 0
local controls=arg[2]=="controls"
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
    elseif op=="stock" and t.limits[val] then
        t.limits[val]=nil;t.reassign=true -- tap Auto
        return true
    elseif op=="instructions" and C.reserve(t,val)>0 then
        local rule=G.orders.read(t,val)
        rule.keep=0
        return G.orders.set(t,val,rule)
    elseif op=="look" then
        local k=tonumber(val)
        if not t.map.build[k] and #t.orders==0 then return E.mark(t,k,true) end
    end
end
local function run(guided,setting)
    local alive,intact,actions,firstwarn,alerts=0,0,0,0,0
    for i=1,n do
        local t=G.new(13471*i+91,(i-1)%4+1,2)
        if setting=="log" then
            local rule=G.orders.read(t,"log");rule.keep=150
            assert(G.orders.set(t,"log",rule))
        elseif setting then
            t.limits[setting]=0
        end
        local saw=false
        for day=1,288 do
            if t.over then break end
            P.run(t,1,P.basic)
            if guided and not t.over and day%3==0 then
                for _,alert in ipairs(G.warnings(t)) do
                    if alert.action=="outlook:3" and not saw then
                        saw=true;alerts=alerts+1;firstwarn=firstwarn+t.day
                        if i==1 and arg[2] and not controls then require("tests.export")(t,arg[2]) end
                    end
                    if react(t,alert.action) then actions=actions+1;break end
                end
            end
        end
        if not t.over then alive=alive+1 end
        if t.deaths==0 then intact=intact+1 end
    end
    print(setting or (guided and "Guided" or "Baseline"),n,"runs",alive,"alive",intact,"intact",actions,"responses",alerts,"tool alerts",firstwarn/math.max(alerts,1),"avg day")
    return alive
end
if controls then
    -- Each cohort begins with one restrictive setting. Change it only if
    -- the forecast actually takes us to the corresponding control.
    for _,id in ipairs({"fish","firewood","tools","log"}) do run(true,id) end
elseif n>0 then
    local before=run(false)
    local after=run(true)
    assert(after>=before)
end
