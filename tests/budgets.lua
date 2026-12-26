-- Replay an established town from tests/progress.lua. Supply its exports and
-- service plans before expecting the same numbers as in the test notes.
local G=require("sim.game")
local P,Q,A=require("tests.play"),G.commons,G.accounts
local input=assert(arg[1],"Supply a developed town from tests/progress.lua")
local years=tonumber(arg[2]) or 14
local function decline(_,choice) if choice then return 0 end end
local s=require("tests.import")(input)
assert(Q.available(s,4),"All four offices must be open")
local function matches()
    local totals=A.read(s,"coin",0)
    assert(totals.prior<1e-5)
    for _,id in ipairs(G.data.stock_order) do
        assert(A.read(s,id,-1).prior<1e-5,id.." has old entries")
    end
end
-- Close enough seasons to be able to assess automatic income separately
-- from any extraordinary grants the test player used before the handover.
P.run(s,5*96,decline)
matches()
print(s.name,s.stock.coin,A.read(s,"coin",-1).trade)
local filename=arg[3] or os.tmpname()
require("tests.export")(s,filename)
for _,pattern in ipairs({"3333333333333333","2222222222222222","2222222222223333",
    "2222222222222223","2222222222222212","2122222222222122","3333222233331111","2111221222212222"}) do
    s=require("tests.import")(filename)
    local draft=Q.schedule(s)
    for i=1,4 do
        for j=1,4 do
            local ix=(i-1)*4+j
            draft[i][j]=tonumber(pattern:sub(ix,ix))
        end
    end
    local opening=s.stock.coin
    assert(Q.adopt(s,draft))
    local quote=Q.estimate(s)
    local missed,paid,income,total=0,0,0,0
    local low=s.mood
    for i=1,years*4 do
        local before=s.stock.coin
        local previous=A.read(s,"coin",0)
        P.run(s,24,decline)
        assert(not s.over,s.over)
        local delta=A.read(s,"coin",0).net+A.read(s,"coin",1).net-previous.net
        assert(math.abs(s.stock.coin-before-delta)<.001)
        paid=paid+s.commons.bill;income=income+(s.trades and s.trades.total or 0)
        for k=1,4 do
            local rec=s.commons[k]
            if rec.reason then missed=missed+1 end
            if rec.running then total=total+1 end
        end
        low=math.min(low,s.mood)
        if i%4==0 then matches() end
    end
    print(pattern,opening,math.floor(s.stock.coin),quote.annual,income,paid,total,missed,math.floor(low),#s.people,math.floor(s.mood))
end
if not arg[3] then os.remove(filename) end
