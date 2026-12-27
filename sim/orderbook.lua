-- Persistent local reserve and caravan instructions. No global exchange or
-- off-screen time. All trades pass through the same limits as a manual tap.
local C=require("sim.core")
local D=require("sim.data")
local W=require("sim.world")
local O={quantities={5,20,50,0},modes={"Off","Buy to","Sell above"}}
local min,max,floor=math.min,math.max,math.floor
O.basic={"log","fish","meat","stone","firewood","hide","herbs","smoked","berries","tools"}
O.later={"ale","plank","wool","grain","cloth","coat","coal","apple","flax","bread","honey","flour"}
O.requestable={}
for _,list in ipairs({O.basic,O.later}) do for _,id in ipairs(list) do O.requestable[id]=true end end
local function rule(s,k)
    return s.rules and s.rules[k] or nil
end
function O.open(s)
    return s.chapterwork.stage>=1
end
function O.read(s,k)
    local r=rule(s,k)
    if r then return {keep=r.keep,mode=r.mode,line=r.line,volume=r.volume,requests=r.requests} end
    return {keep=0,mode=1,line=math.ceil(C.target(s,k)*.5),volume=2,requests=false}
end
function O.valid(s,k,r)
    if not D.item[k] then return false,"Unknown item" end
    if not r or not O.modes[r.mode] or not O.quantities[r.volume] then return false,"Check the order" end
    for _,n in ipairs({r.keep,r.line}) do
        if type(n)~="number" or n~=floor(n) or n<0 or n>1e7 then return false,"Use a whole amount" end
    end
    if r.mode~=1 or r.requests then
        if k=="coin" then return false,"Silver is the price of trade" end
        if not O.open(s) then return false,"Complete civic chapter one" end
    end
    if r.requests and not O.requestable[k] then return false,"No requests for this good" end
    if r.mode==2 and r.line==0 then return false,"Choose a restock level" end
    if r.mode==3 and r.line<r.keep then return false,"Sell above the reserve" end
    return true
end
function O.set(s,k,r)
    local ok,why=O.valid(s,k,r)
    if not ok then return false,why end
    s.rules=s.rules or {}
    if r.mode==1 and not r.requests and r.keep==0 then
        s.rules[k]=nil
        if not next(s.rules) then s.rules=nil end
    else
        s.rules[k]={keep=r.keep,mode=r.mode,line=r.line,volume=r.volume,requests=r.requests==true}
    end
    s.reassign=true
    return true,"Saved instructions for "..D.item[k].name:lower()
end
function O.active(s)
    local out={}
    for _,id in ipairs(D.stock_order) do
        if rule(s,id) then out[#out+1]=id end
    end
    return out
end
function O.surplus(s,id)
    local amt=C.spare(s,id)
    local plan=s.map.workorder
    if plan and plan.hold[id] then amt=amt-plan.hold[id] end
    if D.item[id].rot~=nil then amt=min(amt,C.food(s)-C.consumption(s)*14) end
    if id=="firewood" then amt=min(amt,s.stock[id]-max(C.forecast(s,18),s.policy.reserve)) end
    if id=="tools" then amt=min(amt,s.stock[id]-max(3,math.ceil(#s.people/12))) end
    return max(0,floor(amt))
end
function O.season(s,S)
    if not s.rules or not O.open(s) then return end
    local income=0
    local spent=0
    local list={}
    local function record(id,n,coin,offer)
        list[#list+1]={id=id,n=n,coin=coin,offer=offer}
        income=income+max(coin,0);spent=spent+max(-coin,0)
    end
    for index,row in ipairs(s.offers) do
        local r=rule(s,row.id)
        if r and r.requests and not row.done and O.surplus(s,row.id)>=row.n and S.fulfill(s,index,true) then
            record(row.id,-row.n,row.pay,true)
        end
    end
    local goods={}
    local active=O.active(s)
    for _,id in ipairs(S.wares(s)) do goods[id]=true end
    -- Rotate within a season to share the finite merchant purse across items.
    for pass=1,2 do
        for ii=1,#active do
            local id=active[(ii-1+floor(s.day/24))%#active+1]
            local r=rule(s,id)
            if goods[id] and ((pass==1 and r.mode==3) or (pass==2 and r.mode==2)) then
                local price,sell,left=S.market(s,id)
                local qty=O.quantities[r.volume]
                if qty==0 then qty=1e8 end
                if pass==1 then
                    local n=min(qty,floor(s.stock[id]-r.line),O.surplus(s,id),floor(s.purse/sell))
                    if n>0 and S.trade(s,id,n,false,true) then record(id,-n,n*sell,false) end
                else
                    local room=C.limit(s,id)-s.stock[id]
                    if D.item[id].rot~=nil then room=C.foodcap(s)-C.food(s) end
                    local n=min(qty,left,floor(r.line-s.stock[id]),floor(C.spare(s,"coin")/price),floor(room))
                    if n>0 and S.trade(s,id,n,true,true) then record(id,n,-n*price,false) end
                end
            end
        end
    end
    s.trades={day=s.day,total=income-spent,list=list}
    if #list>0 then
        C.log(s,"Standing orders earned "..income.." and spent "..spent.." silver.","coin")
        s.reassign=true
    end
end
return O
