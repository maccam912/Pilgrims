local G=require("sim.game")
local A,C,Q,D,S,O=G.accounts,G.core,G.commons,G.data,G.story,G.orders
local function close(a,b)
    assert(math.abs(a-b)<1e-5,tostring(a).." vs "..tostring(b))
end
local function check(s,id,offset)
    local r=A.read(s,id,offset)
    local tally=0
    for _,row in ipairs(r.rows) do
        assert(row.source~="other",id.." unlabelled")
        tally=tally+(row.credit and row.n or -row.n)
    end
    close(r.net,tally)
    close(r.prior,0)
    return r
end
-- Four closed seasons, then a clipped debit and a large current delivery.
local s=G.new(5513)
local opening=s.stock.bread
for i=1,4 do
    C.adjust(s,"bread",i*13,"production")
    C.adjust(s,"bread",45,"import")
    C.adjust(s,"bread",-17.5,"meals")
    s.day=s.day+24
    G.life.summary(s)
end
C.adjust(s,"bread",121,"production")
local made,days=A.pace(s,"bread",195)
assert(made==130 and days==144)
local annual=check(s,"bread",-1)
assert(annual.gain==310 and annual.spent==70 and annual.count==4)
local bars=A.series(s,"bread")
close(bars[1].closing,s.stock.bread)
close(bars[2].closing,s.stock.bread-121)
close(bars[5].opening,opening)
assert(bars[1].season==1 and bars[2].season==4 and bars[2].year==1 and bars[1].year==2)
local total=s.stock.bread
C.adjust(s,"bread",-1e5,"fire")
close(check(s,"bread",0).spent,total)
local legacy=s.history[2]
legacy.entries=nil
s=G.restore(G.pack(s))
local part=A.read(s,"bread",2)
close(part.prior,legacy.made.bread+legacy.used.bread)
assert(not A.pace(s,"bread",1))
close(A.series(s,"bread")[5].opening,opening)
-- Automatic trade forecasts exclude manual sales, expedition income and grants.
s.chapterwork.stage=2;s.chapterwork.years=15
local price,sell=S.market(s,"log")
assert(S.trade(s,"log",1,false))
assert(S.trade(s,"log",1,true))
local r=O.read(s,"log")
r.mode=3;r.keep=20;r.line=50;r.volume=1
assert(O.set(s,"log",r))
O.season(s,S)
local cash=s.trades.total
assert(cash>0)
C.adjust(s,"coin",23,"trails")
C.adjust(s,"coin",93,"patron")
C.adjust(s,"coin",-50,"research")
local coin=check(s,"coin",0)
close(coin.net,sell-price+cash+23+93-50)
close(coin.trade,cash+93)
-- Validate all entries before accepting changes. Existing shifts run to completion.
Q.init(s)
local draft=Q.schedule(s)
draft[1][2]=2;draft[3][4]=3
assert(not Q.adopt(s,draft) and Q.mode(s,1,2)==1)
s.chapterwork.stage=6;s.chapterwork.years=99
for k in pairs(s.stock) do s.stock[k]=5000 end
for i=1,4 do
    assert(Q.set(s,i,3,1))
    draft[i]={2,3,1,2}
end
Q.season(s)
local cost=s.commons.paid
local running=s.commons[2].running
assert(Q.adopt(s,draft))
draft[2][1]=1
assert(Q.mode(s,2,1)==2 and running==s.commons[2].running and running.mode==3)
assert(Q.set(s,2,3,2,4) and Q.mode(s,2,1)==2 and Q.mode(s,2,4)==3)
s=G.restore(G.pack(s))
assert(Q.mode(s,2,4)==3 and s.commons[2].running.mode==3)
local quoted=Q.estimate(s)
local balance=s.stock.coin
for i=1,4 do
    s.day=s.day+24
    local season=C.season(s)
    Q.season(s)
    close(quoted.totals[season],s.commons.bill)
    for j=1,4 do
        local crew=s.commons[j].running
        local mode=quoted.rows[j][season].mode
        assert((crew and crew.mode or 1)==mode)
    end
end
close(s.commons.paid-cost,quoted.annual)
close(balance-s.stock.coin,quoted.annual)
local first=quoted.rows[1][2].price
s.stock.coin=first+103
local keep=O.read(s,"coin")
keep.keep=100;assert(O.set(s,"coin",keep))
quoted=Q.estimate(s)
assert(quoted.next==2 and quoted.rows[1][2].ok and not quoted.rows[2][2].ok)
close(Q.shortfall(s),quoted.totals[2]-first-3)
assert(s.stock.coin==first+103)
local warned=false
for _,w in ipairs(G.warnings(s)) do if w.action=="service_year" then warned=true end end
assert(warned)
s.day=s.day+24
Q.season(s)
assert(s.stock.coin==103 and s.commons[1].running and s.commons[2].reason)
print("Season balances, local production, imports, partial history, reserves and seasonal funding passed")
-- The same ledger runs continuously, with bounded history and no cumulative drift.
local tested=0
for i=1,8 do
    local t=G.new(4309*i,(i-1)%4+1)
    for j=1,20 do
        require("tests.play").run(t,24,require("tests.play").basic)
        for _,id in ipairs(D.stock_order) do
            local series=A.series(t,id)
            for n=1,math.min(3,#series) do
                local x=check(t,id,n-1)
                close(x.net,series[n].closing-series[n].opening)
                tested=tested+1
            end
        end
        if t.over then break end
        if j%4==0 then t=G.restore(G.pack(t)) end
        assert(#t.history<=16)
    end
end
print(tested.." seasonal stock balances reconciled")
