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
function O.active(s,mode)
    local out={}
    for _,id in ipairs(D.stock_order) do
        local r=rule(s,id)
        if r and (not mode or r.mode==mode) then out[#out+1]=id end
    end
    return out
end
function O.surplus(s,id,keep)
    keep=keep or C.reserve(s,id)
    local amt=max(0,s.stock[id]-keep)
    local why=keep>0 and "Stock reserve" or "Not enough in store"
    local plan=s.map.workorder
    if plan and plan.hold[id] then amt=amt-plan.hold[id];why="Reserved for the guild" end
    local spare,label
    if D.item[id].rot~=nil then spare=C.food(s)-C.consumption(s)*14;label="Keeping 14 days of food"
    elseif id=="firewood" then spare=s.stock[id]-max(C.forecast(s,18),s.policy.reserve);label="Keeping fuel for homes"
    elseif id=="tools" then spare=s.stock[id]-max(3,math.ceil(#s.people/12));label="Keeping tools for work" end
    if spare and spare<amt then amt=spare;why=label end
    return max(0,floor(amt)),why
end
-- Quote a single standing order against the current caravan. The same
-- limits are used when reviewing an edit and settling the season.
function O.quote(s,S,id,r,carried)
    local buy=r.mode==2
    local qty=O.quantities[r.volume]
    local need=max(0,floor(buy and r.line-s.stock[id] or s.stock[id]-r.line))
    if qty>0 then need=min(need,qty) end
    if r.mode==1 or need==0 then return 0,0,0 end
    if not carried then return 0,0,need,"Not carried by this caravan" end
    local price,sell,left=S.market(s,id)
    if not buy then
        local free,why=O.surplus(s,id,r.keep)
        local purse=floor(s.purse/sell)
        local n=min(need,free,purse)
        return n,sell,need,n<need and (free<=purse and why or "Merchant short on silver") or nil
    end
    local food=D.item[id].rot~=nil
    local room=floor(food and C.foodcap(s)-C.food(s) or C.limit(s,id)-s.stock[id])
    local cash=floor(C.spare(s,"coin")/price)
    local n=max(0,min(need,left,cash,room))
    local why
    if n<need then
        if room<=n then why=food and "Food storage limit" or "Storage limit"
        elseif left==n then why="Merchant stock limit"
        elseif s.stock.coin>=price*(n+1) then why="Treasury reserve"
        else why="Town short on silver" end
    end
    return n,price,need,why
end
function O.receipt(s)
    local t=s.trades
    if t and floor(t.day/D.season_length)==floor(s.day/D.season_length) then return t end
end
function O.season(s,S)
    if not s.rules or not O.open(s) then s.trades=nil;return end
    local income=0
    local spent=0
    local list,missed={},{}
    local function short(id,mode,n,need,why)
        missed[#missed+1]={id=id,mode=mode,n=n,need=need,why=why}
    end
    local function record(id,n,coin,offer)
        list[#list+1]={id=id,n=n,coin=coin,offer=offer}
        income=income+max(coin,0);spent=spent+max(-coin,0)
    end
    for index,row in ipairs(s.offers) do
        local r=rule(s,row.id)
        if r and r.requests and not row.done then
            local free,why=O.surplus(s,row.id)
            if free<row.n then short(row.id,1,0,row.n,why)
            elseif S.fulfill(s,index,true) then record(row.id,-row.n,row.pay,true) end
        end
    end
    local goods={}
    for _,id in ipairs(S.wares(s)) do goods[id]=true end
    -- Sales fund purchases. Rotate each purse separately so unrelated
    -- instructions, such as a food reserve, cannot change trade priority.
    local season=floor(s.day/D.season_length)
    for mode=3,2,-1 do
        local buy=mode==2
        local active=O.active(s,mode)
        for i=1,#active do
            local id=active[(i-1+season)%#active+1]
            local n,price,need,why=O.quote(s,S,id,rule(s,id),goods[id])
            if n>0 then
                local ok,note=S.trade(s,id,n,buy,true)
                if ok then
                    local delta=buy and n or -n
                    record(id,delta,-delta*price,false)
                else n=0;why=note end
            end
            if n<need then short(id,mode,n,need,why) end
        end
    end
    s.trades={day=s.day,total=income-spent,list=list,missed=missed}
    if #list>0 then
        C.log(s,"Standing orders earned "..income.." and spent "..spent.." silver.","coin")
        s.reassign=true
    end
end
return O
