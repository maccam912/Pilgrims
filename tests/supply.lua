-- Live recipe and guild choice coverage on all four seasonal calendars.
local G=require("sim.game")
local E,Q,W,C,D,O=G.work,G.supply,G.world,G.core,G.data,G.workorders
local s=G.new(7346)
local function build(id,x,y)
    local ok,why,b=E.place(s,id,W.key(x,y),true)
    assert(ok,why);return b
end
local count,routes=0,0
for i=1,4 do
    s.day=(i-1)*24
    for _,id in ipairs(D.stock_order) do
        if id~="coin" then
            count=count+1
            assert(Q.sources[id],id)
            for j,route in ipairs(Q.sources[id]) do
                routes=routes+1
                local f=Q.details(s,id,j)
                assert(f.route==route and (route.harvest or f.output>0))
                assert(#f.inputs<=4)
                for _,m in ipairs(f.inputs) do assert(m.need>0 and Q.sources[m.id]) end
            end
            local p=O.plan(s,id,93)
            local used={}
            for j,row in ipairs(p.rows) do
                assert(not used[row.id] and row.need>0)
                used[row.id]=true
                if row.recipe then
                    for key in pairs(row.recipe.need) do assert(not used[key],"Cycle at "..id) end
                end
            end
            assert(p.rows[1].id==id and p.rows[1].short==93)
        end
    end
end
assert(count==48*4)
print(count/4,"goods",routes/4,"methods per season")
local fold=build("fold",2,0)
assert(Q.consumers(s,"grain")[1].site==fold)
assert(Q.details(s,"wool").inputs[1].id=="grain")
s.day=0
assert(#Q.consumers(s,"grain")==0)
assert(#Q.details(s,"wool").inputs==0)
local field=build("field",2,1)
E.assign(s)
assert(Q.use(s,field.k,"grain",1));assert(field.crop=="grain")
field.sown=.6
assert(Q.use(s,field.k,"flax",1));assert(field.next_crop=="flax" and field.crop=="grain")
local smith=build("smith",2,2)
local smoke=build("smoke",2,3)
local forge=build("steelworks",2,4)
s.stock.meat=5;s.stock.fish=2;s.stock.coal=2
assert(Q.select(s,"tools").number==3)
assert(Q.details(s,"tools").recipe.need.coal and Q.details(s,"smoked").recipe.need.meat)
s.rules={meat={keep=5},coal={keep=2}}
assert(Q.details(s,"tools").recipe.need.log and Q.details(s,"smoked").recipe.need.fish)
assert(Q.use(s,forge.k,"tools",4) and forge.recipe==2)
assert(not Q.use(s,smith.k,"tools",4))
assert(Q.select(s,"tools",nil,forge.k).index==4)
s=G.new(1)
for k in pairs(s.stock) do s.stock[k]=0 end
-- Two boats use 24 planks and six steel. Five saw loads use 15 logs.
-- Two furnace loads draw eight charcoal, demanding two more kiln loads.
local a=O.plan(s,"boat",2)
assert(a.book.log.need==21 and a.book.log.short==21 and #a.rows==10)
s.stock.log=17;s.rules={log={keep=6}}
s.map.cargo.log=3
local trace=O.plan(s,"boat",2)
assert(trace.book.log.short==7)
s=G.new(18)
local bakery=build("bakery",1,0)
local mill=build("mill",2,0)
local brewer=build("brewery",2,1)
s.stock.coin=300;s.stock.grain=8;s.stock.flour=0;s.stock.firewood=45
s.stock.bread=0
s.temp=4
assert(not O.start(s,"bread",13))
s.tech.guilds=true
for _,invalid in ipairs({-4,0,2.5,1000}) do assert(not O.start(s,"bread",invalid)) end
assert(not O.start(s,"coin",10))
local fee=O.price("bread",26)
assert(O.start(s,"bread",26));assert(s.stock.coin==300-fee and not O.start(s,"bread",1))
s.stock.grain=4
E.assign(s)
assert(E.block(s,brewer)=="Grain for guild")
assert(mill.staff==1 and bakery.staff==0)
brewer.priority=true
assert(not E.block(s,brewer))
brewer.priority=false
s.limits.flour=0
E.assign(s)
assert(C.target(s,"flour")==0 and E.block(s,mill)=="Stock target met")
s.limits.flour=nil
s.rules={grain={keep=4}}
E.assign(s)
assert(mill.wait=="Grain reserved" and C.spare(s,"grain")==0)
s.stock.grain=8;s.rules=nil
s.limits.ale=0
s.stock.firewood=30;s.stock.flour=4
E.assign(s)
assert(bakery.wait=="Home fuel reserved")
s.stock.flour=0;s.stock.firewood=45
s=G.restore(G.pack(s))
assert(s.workorder.amount==26 and s.map.workorder.hold.grain==4)
C.adjust(s,"bread",1)
assert(s.workorder.done==0 and not s.totals.bread)
local tick=0
repeat
    E.tick(s);tick=tick+1
    if tick%12==0 then E.assign(s) end
until not s.workorder or tick>460
assert(s.lastorder and s.lastorder.result=="filled" and s.lastorder.done==26)
assert(s.totals.bread==26 and s.stock.bread==27 and s.totals.flour==12)
assert(not s.map.workorder and not s.workorder and not O.cancel(s))
assert(O.start(s,"bread",1));local coin=s.stock.coin
assert(O.cancel(s) and s.stock.coin==coin and s.lastorder.result=="cancelled" and not s.map.workorder)
assert(O.start(s,"bread",800));E.assign(s)
assert(C.target(s,"bread")==C.limit(s,"bread"))
s.day=s.workorder.finish;E.assign(s)
assert(not s.workorder and not s.map.workorder and s.lastorder.result=="expired")
assert(C.target(s,"bread")==180)
print("Two batches of bread from grain in",tick,"ticks. Assignment, floors, stars, automatic targets, imports, reload, expiry and cancellation passed.")
if arg[1] then
    s=require("tests.import")(arg[1])
    local P=require("tests.play")
    assert(s.province==4)
    local r=Q.details(s,"ink")
    assert(r.inputs[2].id=="honey" and r.inputs[2].missing==1 and r.inputs[2].keep==21)
    assert(Q.status(s,"ink",E)=="Honey reserved" and Q.status(s,"honey",E)=="Bees are resting")
    assert(s.totals.chart==198)
    assert(Q.use(s,s.map.bytype.surveyor[1].k,"chart",2))
    local plan=O.plan(s,"chart",46)
    assert(plan.book.honey.short==8 and plan.book.lens.short==0)
    local day=s.day
    assert(O.start(s,"chart",46))
    E.assign(s)
    if arg[2] then require("tests.export")(s,arg[2]) end
    for _=1,96 do
        P.run(s,1)
        if not s.workorder then break end
    end
    assert(s.totals.chart>=244 and s.lastorder.result=="filled" and C.reserve(s,"honey")==21)
    print("Nine Reeds",s.totals.chart,s.day-day,"days",s.lastorder.result,C.reserve(s,"honey"),"honey reserved")
end
