-- The stock ledger records actual stores at dawn, including trade, wastage and
-- workshop consumption. Its projection asks how long current stores alone last.
local C=require("sim.core")
local D=require("sim.data")
local W=require("sim.world")
local S=require("sim.story")
local O={keys={"food","firewood","tools","coat"},names={"Food","Firewood","Tools","Coats"},span=12}
local floor,min,max,ceil=math.floor,math.min,math.max,math.ceil
function O.life(s)
    local life=12*42*(s.tech.tempering and 1.65 or 1)/D.modes[s.mode].needs/(s.map.era and s.map.era.wear or 1)
    if s.province==6 then life=life/1.45 end
    if s.map.count.greatanvil then life=life*2 end
    return life
end
local function snapshot(s,wear)
    return {day=s.day,food=C.food(s),firewood=s.stock.firewood,tools=s.stock.tools,coat=s.stock.coat,
        wear=wear,tail=s.wear,forged=s.totals.tools or 0}
end
function O.init(s)
    if not s.outlook then s.outlook={snapshot(s,0)} end
end
function O.record(s,before)
    O.init(s)
    local old=s.outlook[1]
    if old.day>=s.day then return end
    local wear=max(0,before-old.tail)
    table.insert(s.outlook,1,snapshot(s,wear))
    if #s.outlook>O.span+1 then table.remove(s.outlook) end
end
local function tool_rate(s)
    local rows=s.outlook or {}
    local span=#rows-1
    if span<=0 then return 0 end
    local work=0
    for i=1,span do work=work+rows[i].wear end
    return work/span
end
function O.tools(s)
    local wear=tool_rate(s)
    if s.stock.tools<1 then return 0 end
    if wear==0 then return end
    return max(0,ceil((O.life(s)*floor(s.stock.tools)-s.wear)/wear))
end
function O.low(s)
    local rows=s.outlook
    if not rows or #rows<7 then return end
    local first=rows[#rows]
    local n=#rows-1
    local days=O.tools(s)
    local low=days and days<=21 and (s.totals.tools or 0)==first.forged and not (s.map.cargo.tools and s.map.cargo.tools>=1)
    local food=C.food(s)
    local change=(food-first.food)/n
    local daily=C.consumption(s)
    local declining=change< -daily*.25 and food<daily*22 and food< -change*42
    return low and days or nil,declining
end
function O.report(s,id)
    local rows=s.outlook or {}
    local span=max(0,#rows-1)
    local now=id=="food" and C.food(s) or s.stock[id]
    local t={stock=now,days=span,series={},high=max(1,now)}
    for i=#rows,2,-1 do
        local n=rows[i][id]
        t.high=max(t.high,n)
        t.series[#t.series+1]=n
    end
    t.series[#t.series+1]=now
    t.delta=now-t.series[1]
    local daily=C.consumption(s)
    local wear=tool_rate(s)
    local life=O.life(s)
    local used=0
    for i=1,24 do
        if id=="food" then used=daily*i
        elseif id=="firewood" then
            local day=s.day+i
            local temp=C.weather(s,day)
            for _,p in ipairs(s.people) do if not p.away then used=used+C.heat(s,p,temp,day) end end
        elseif id=="coat" then
            used=0
            for _,p in ipairs(s.people) do if not p.away and p.coat<=i then used=used+1 end end
        else used=floor((s.wear+wear*i)/life) end
        if now-used<.001 and not t.zero then t.zero=i end
        t.series[#t.series+1]=max(0,now-used)
    end
    -- A workshop still needs a tool in hand after the last break.
    t.demand=ceil(used)+(id=="tools" and wear>0 and 1 or 0)
    t.gap=max(0,ceil(t.demand-now))
    t.unknown=id=="tools" and wear<.01
    return t
end
-- Suggest a specific outcrop, but let the player inspect it and decide. Never
-- offer the last stone or iron keeping a quarry or mine in operation.
function O.nearest(s,kind)
    local best,k=1e9
    for _,t in ipairs(s.map.tiles) do
        if t.kind==kind and not s.map.queue[t.k] and not s.map.build[t.k] and (not t.far or s.map.far) then
            local dist=W.distance(t.k,W.center)
            if dist<best and not W.protected(s,t.k) then best=dist;k=t.k end
        end
    end
    return k
end
local function find(s,id)
    local raw=id=="log" and "tree" or id
    local k=O.nearest(s,raw)
    if k then return "look:"..k,"Find "..(id=="log" and "trees" or D.item[id].name:lower()),id end
    return "trade","Trade","tool_trade"
end
local function propose(s,id,note)
    local d=D.building[id]
    for _,b in ipairs(s.buildings) do
        if b.type==id and not b.done then return d.name.." under construction. Prioritise it to finish sooner.","look:"..b.k,"Find site","site" end
    end
    local ok,item,n=C.can(s,d.cost)
    if not ok and (item=="stone" or item=="log" or item=="ore") then
        return "A "..d.name:lower().." needs "..n.." more "..D.item[item].name:lower()..".",find(s,item)
    end
    return note,"browse:"..id,"Build "..d.name:lower(),"tool_build"
end
local function source(s,kind)
    local b
    for _,site in ipairs(s.map.bytype[kind] or {}) do
        if not b or site.want<b.want then b=site end
    end
    return b
end
local function hire(b,reason)
    local d=D.building[b.type]
    if b.want<d.jobs then return reason,"plus:"..b.k,"Add "..d.role:lower(),"plus" end
    return reason,"look:"..b.k,"Find "..d.name:lower(),"target"
end
function O.quote(s)
    local price,_,left=S.market(s,"ore")
    local n=min(6,left,floor(C.spare(s,"coin")/price))
    if n+s.stock.ore>=2 and n>0 then return n,price*n end
end
function O.advice(s,id)
    if id=="food" then
        if s.stock.tools<1 then return "Without tools every worker is 39% slower. Restore your smiths first.","outlook:3","Check tools","tools" end
        local f=source(s,"fish")
        local h=source(s,"hunt")
        if not f then return propose(s,"fish","A fishing pier feeds people through the winter. Assign two fishers.") end
        if f.want<2 and not (h and C.season(s)==4) then return hire(f,"An extra fisher can bring in fresh meals even when the berries stop.") end
        if not h then return propose(s,"hunt","Hunters bring back meat and hides in every season.") end
        if h.want<2 then return hire(h,"Hunting near a wood is especially productive in winter.") end
        if f.want<3 then return hire(f,"An extra fisher can bring in fresh meals through the winter.") end
        return "Fields supply a larger harvest. Smoke fish and meat for long storage.","farms","Farm book","field"
    end
    if id=="firewood" then
        local b=source(s,"cutter")
        if not b then return propose(s,"cutter","Split two logs into ten firewood before the first frost.") end
        if C.spare(s,"log")<2 then return "Your woodcutters need two available logs per batch.",find(s,"log") end
        if b.want<2 then return hire(b,"Add a woodcutter before a cold spell. Leave logs available.") end
        return "Coats, stone homes and tile stoves reduce the need for fuel.","supply:firewood","Supply","firewood"
    end
    if id=="tools" then
        local b=source(s,"smith")
        if not b then
            for _,v in ipairs(s.map.bytype.steelworks or {}) do
                if v.recipe==2 then return "The furnace uses steel and planks for tool sets.","supply:tools","Supply","tools" end
            end
            return propose(s,"smith","Forge iron tools with ore and logs. The smithy can use charcoal to get twice as many tools from the same iron.")
        end
        if b.want==0 then return hire(b,"Your smithy needs someone to forge replacement tools.") end
        if s.stock.ore<2 and W.count(s,"mine")==0 then
            local ore=O.nearest(s,"ore")
            if ore then return "Smiths use two iron ore per batch. Leave a deposit for a future mine.","look:"..ore,"Find iron ore","ore" end
            local n,price=O.quote(s)
            local message="No free iron deposit is reachable. Trade for ore or extend a bridge for access."
            if n then return message,"buy_ore","Buy "..n.." ore for "..price.." silver","ore" end
            return message,"trade","Trade","tool_trade"
        end
        if s.stock.log<1 and b.recipe~=2 then return "Iron tools need logs. Choose steel tools to use charcoal instead.",find(s,"log") end
        return "Check the smithy’s supply and priority. Steel tools double the return on iron.","supply:tools","Supply","tools"
    end
    local b=source(s,"tailor")
    if not b then return propose(s,"tailor","Coats last three years and cut fuel use. A tailor can sew hides or woven cloth.") end
    if b.want==0 then return hire(b,"Put a tailor to work before the next freeze.") end
    if b.recipe==1 and W.count(s,"hunt")==0 then return propose(s,"hunt","Hunting supplies both meat and hides for warm clothes.") end
    return "Check for spare hides or cloth. Woven coats come in pairs.","supply:coat","Supply","coat"
end
return O
