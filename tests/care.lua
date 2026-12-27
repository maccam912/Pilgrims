-- Two patients, one herb. Let a real opening run out of medicine.
local G,P=require("sim.game"),require("tests.play")
local E,C,L,S=G.work,G.core,G.life,G.story
assert(C.amount("herbs",1)=="1 herb" and C.amount("lens",1)=="1 lens")
assert(C.amount("berries",1,true)=="1 more berry" and C.amount("canvas",1)=="1 canvas")
assert(C.amount("glass",1)=="1 glass" and C.amount("tools",2)=="2 tools")
local s=G.new(14,2,2)
assert(S.trade(s,"herbs",s.stock.herbs,false))
P.run(s,103,P.basic)
local sel,bea=C.getperson(s,12),C.getperson(s,1)
assert(sel.sick==1 and bea.sick==5 and not sel.treated and not bea.treated)
local t=L.care(s)
assert(t.sick==2 and t.short==1 and t.herbs==1 and t.treated==0)
local n,cost=S.herb_offer(s,t.short)
assert(n==1 and cost==S.market(s,"herbs"))
s.rules={coin={keep=s.stock.coin}}
assert(not S.herb_offer(s,t.short))
s.rules=nil
assert(S.trade(s,"herbs",1,true))
assert(L.care(s).short==0)
P.run(s,1,P.basic)
assert(sel.sick==0 and not sel.treated and bea.sick==3 and bea.treated)
assert(s.stock.herbs==0 and s.chapterwork.healed==1)
s=G.restore(G.pack(s))
assert(L.care(s).treated==1 and L.care(s).short==0)
P.run(s,3,P.basic)
assert(s.chapterwork.healed==1 and bea.sick==0 and not bea.treated)
-- A last-day tonic still restores lost health, but can be saved if the
-- resident is already at full strength.
for _,hp in ipairs({80,100}) do
    local v=G.new(2,1,1)
    local p=v.people[1]
    p.health=hp;p.sick=1
    v.stock.tonic=1
    local herbs=v.stock.herbs
    assert(L.care(v).tonics==(hp==80 and 1 or 0))
    P.run(v,1)
    assert(p.health>=92 and p.sick==0 and not p.treated)
    assert(v.stock.herbs==herbs and v.stock.tonic==(hp==100 and 1 or 0))
end
-- Civics count each treatment once. Infirmaries can finish the recovery
-- during a work shift and release the alert immediately.
local v=G.new(2,1,1)
P.run(v,17,P.basic)
local p=v.people[3]
assert(p.sick==3 and p.treated and v.chapterwork.healed==1)
v.tech.medicine=true
assert(E.place(v,"clinic",P.site(v,"clinic"),true));E.assign(v)
for _=1,36 do
    if p.sick==0 then break end
    assert(G.step(v))
end
assert(v.day<20 and v.tick>0 and p.sick==0 and not p.treated)
assert(L.care(v).sick==0 and v.chapterwork.healed==1)
print("Last-day recovery, medicine purchases, tonics, treatment credit and infirmary shifts passed")
