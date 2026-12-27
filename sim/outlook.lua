-- The stock ledger records actual stores at dawn, including trade, wastage and
-- workshop consumption. Its projection asks how long current stores alone last.
local C=require("sim.core")
local D=require("sim.data")
local W=require("sim.world")
local S=require("sim.story")
local E=require("sim.work")
local Q=require("sim.supply")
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
function O.loss_note(t)
    if t.spoiled<.5 then return "Little or no spoilage expected." end
    return "About "..floor(t.spoiled+.5).." lost to spoilage in 24 days."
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
    local pantry
    if id=="food" then
        pantry={}
        for _,k in ipairs(D.food) do pantry[k]=s.stock[k] end
        t.spoiled=0
    end
    local wear=tool_rate(s)
    local life=O.life(s)
    local used=0
    local heat={}
    if id=="firewood" then C.forecast(s,24,heat) end
    for i=1,24 do
        if id=="food" then
            local day=s.day+i
            local need=C.consumption(s,day)
            local fed=C.eat(s,need,nil,pantry)
            if not t.short and fed<need-1e-6 then t.short=i end
            local lost=C.preserve(s,day,pantry)
            t.spoiled=t.spoiled+lost
            used=used+need+lost
        elseif id=="firewood" then used=heat[i]
        elseif id=="coat" then
            used=0
            for _,p in ipairs(s.people) do
                local wear=p.away and s.trip and s.day+i-s.trip.due or i
                if C.at_home(s,p,s.day+i) and p.coat<=wear then used=used+1 end
            end
        else used=floor((s.wear+wear*i)/life) end
        if now-used<.001 and not t.zero then t.zero=i end
        t.series[#t.series+1]=max(0,now-used)
    end
    -- A workshop still needs a tool in hand after the last break.
    if id=="tools" and wear>0 then used=used+1 end
    t.demand=ceil(used)
    t.gap=max(0,ceil(used-now-1e-6))
    t.unknown=id=="tools" and wear<.01
    return t
end
-- Suggest a specific outcrop, but let the player inspect it and decide. Never
-- offer the last stone or iron keeping a quarry or mine in operation.
function O.nearest(s,kind)
    local best,k=1e9
    local last=(kind=="ore" or kind=="stone") and W.pinned_outcrop(s)
    local fallback
    for _,t in ipairs(s.map.tiles) do
        if t.kind==kind and not s.map.queue[t.k] and not s.map.build[t.k] and (not t.far or s.map.far) then
            local dist=W.distance(t.k,W.center)
            if dist<best and not W.protected(s,t.k) then
                if t.k==last then fallback=t.k
                else best=dist;k=t.k end
            end
        end
    end
    return k or fallback
end
local function find(s,id)
    local raw=id=="log" and "tree" or id
    local k=O.nearest(s,raw)
    if k then return "look:"..k,"Find "..(id=="log" and "trees" or D.item[id].name:lower()),id end
    return "trade","Trade","tool_trade"
end
-- Assignment gives starred jobs first pick, then reserves hands for building
-- and gathering. Raising the crew setting cannot pull someone off a star.
function O.crew_advice(s,task,order)
    local m=C.summary(s)
    local star,regular
    for _,b in ipairs(s.buildings) do
        if b.done and b.staff>0 then
            if b.priority then
                if not star or b.staff>star.staff then star=b end
            elseif not regular or b.staff>regular.staff then regular=b end
        end
    end
    local note="No worker to "..task..". "
    if star and m.builders<s.policy.builders then
        return note.."Tap a gold star to give crews priority over that job.",
            "work","Review jobs","people",star.k
    end
    if regular and m.builders>=s.policy.builders and m.builders<3 then
        return note.."Crews are busy. Set Work crews to "..(m.builders+1).." to move a worker from regular jobs.",
            "policy","Work crews","hall"
    end
    if regular or star then
        return note.."Crews are busy with earlier work. Wait or close a post to free a worker.",
            "work","Review jobs","people",(regular or star).k
    end
    return note.."Construction and earlier gathering orders come first.","look:"..order.k,"View order","axe"
end
local function gather(s,id,missing,note)
    local cargo=s.map.cargo[id] or 0
    if cargo>=missing then
        return "Workers are bringing "..C.amount(id,cargo)..". Wait for delivery before marking more.",
            "stock:"..id,"Check delivery",id
    end
    local kind=id=="log" and "tree" or id
    for _,o in ipairs(s.orders) do
        if o.kind==kind then
            local name=D.item[id].name:lower()
            if not o.worker then return O.crew_advice(s,"gather "..name,o) end
            return "A worker is assigned to gather "..name..". Allow time for the trip back.",
                "look:"..o.k,"View order","axe"
        end
    end
    if note then return note,find(s,id) end
end
local function propose(s,id,note)
    local d=D.building[id]
    for _,b in ipairs(s.buildings) do
        if b.type==id and not b.done then return d.name.." under construction. Prioritise it to finish sooner.","look:"..b.k,"Find site","site" end
    end
    local ok,item,n=C.can(s,d.cost)
    if not ok then
        local missing="A "..d.name:lower().." needs "..C.amount(item,n,true).."."
        if item=="stone" or item=="log" or item=="ore" then return gather(s,item,n,missing) end
        return missing,"supply:"..item,"Supply",item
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
-- A post cannot raise production above a player's limit. Include deliveries
-- on the way, just as the workers do before starting the next batch.
local function at_target(s,id)
    return s.stock[id]+(s.map.cargo[id] or 0)>=C.target(s,id)-.01
end
local function capped(s,id)
    return s.limits[id] and s.limits[id]<C.limit(s,id) and at_target(s,id)
end
local function target(s,id)
    local name,n=D.item[id].name:lower(),C.target(s,id)
    local note=n==0 and "Your "..name.." target is zero. Raise it or choose Auto to restart production."
        or "Stock and incoming deliveries meet your "..name.." target of "..n..". Review it before adding workers."
    return note,"stock:"..id,"Review target",id
end
local function vacancy(s,b)
    return b.staff<b.want and not E.block(s,b) and C.summary(s).idle==0
end
local function staffing(b)
    local reason=b.priority and "Already a priority. Free a worker at another site."
        or "Tap the star to give it priority, or free a worker at another site."
    return D.building[b.type].name.." has "..b.staff.." of "..b.want.." workers. "..reason,
        "work","Review jobs","people",b.k
end
local function hire(s,b,reason)
    local d=D.building[b.type]
    if vacancy(s,b) then return staffing(b) end
    local id=Q.first(s,b)
    if at_target(s,id) then return target(s,id) end
    local recipe=Q.recipe(s,b)
    if not C.can(s,recipe.need,true) or (b.want>0 and E.block(s,b,id)) then
        return "Check the "..d.name:lower().." and its supplies before opening another post.","supply:"..id,"Check supply",id
    end
    if b.want>=d.jobs then return reason,"look:"..b.k,"Find "..d.name:lower(),"target" end
    if C.summary(s).idle==0 then
        return "No adults are idle. Open a post, then free a worker at another site if it stays empty.",
            "plus:"..b.k,"Open "..d.role:lower().." post","plus"
    end
    return reason,"plus:"..b.k,"Add "..d.role:lower(),"plus"
end
local function protected_input(s,recipe)
    if not recipe or not s.rules then return end
    for _,id in ipairs(D.stock_order) do
        local need=recipe.need[id]
        local keep=C.reserve(s,id)
        if need and keep>0 and C.spare(s,id)<need and (s.stock[id]>=need or keep+need>C.target(s,id)) then
            return id,need,keep
        end
    end
end
function O.quote(s)
    local price,_,left=S.market(s,"ore")
    local n=min(6,left,floor(C.spare(s,"coin")/price))
    if n+s.stock.ore-C.reserve(s,"ore")>=2 and n>0 then return n,price*n end
end
-- One dawn at a time. Compare actual caravan offers, including the
-- merchant's remaining stock and silver protected by standing orders.
function O.meal(s)
    local m={needs={},stock=C.food(s),money=C.spare(s,"coin")}
    for ration=1,3 do m.needs[ration]=C.consumption(s,s.day+1,ration) end
    m.need=m.needs[s.policy.ration]
    local gap=max(0,ceil(m.need-m.stock-1e-6))
    if gap>0 then
        for _,id in ipairs(S.wares(s)) do
            local rot=D.item[id].rot
            if rot then
                local price,_,left=S.market(s,id)
                local available=min(left,floor(m.money/price))
                local n=min(gap,available)
                if n>0 and (not m.id or n>m.count or n==m.count and
                        (price<m.price or price==m.price and rot<D.item[m.id].rot)) then
                    m.id=id;m.price=price;m.count=n;m.cost=price*n
                    m.extra=min(3,available-n)
                end
            end
        end
    end
    local function coverage(n,need)
        if n>=need-1e-6 then return 100 end
        return min(99,floor(100*n/need+.5))
    end
    m.now=coverage(m.stock,m.need)
    m.after=coverage(m.stock+(m.count or 0),m.need)
    m.lean=coverage(m.stock+(m.count or 0),m.needs[1])
    return m
end
local wild={"fish","hunt","gather","hives"}
-- Compare the output of a worker at each site under today's conditions.
-- Travel and the eventual worker's traits can change actual deliveries.
local function food_job(s)
    local best,rate=nil,0
    for _,kind in ipairs(wild) do
        for _,b in ipairs(s.map.bytype[kind] or {}) do
            if b.want>0 and b.want<D.building[kind].jobs then
                local id=Q.first(s,b)
                if not at_target(s,id) and not E.block(s,b,id) then
                    local recipe=Q.recipe(s,b)
                    local output=E.rate(s,b)*recipe.out[id]/recipe.days
                    if output>rate then best,rate=b,output end
                end
            end
        end
    end
    return best
end
function O.advice(s,id,production)
    if id=="food" then
        if not production then
            local hungry=C.summary(s).hungry
            if hungry>0 or s.fed<.99 or C.food(s)<C.consumption(s,s.day+1)-1e-6 then
                local reason=hungry>0 and s.fed>=.99 and "A full meal helps, but hunger can harm health for several more days."
                    or "Compare tomorrow’s rations, see what you can buy and put more hands to work."
                return reason,"meal","Plan next meal","food"
            end
        end
        if C.food(s)>=C.foodcap(s) then return propose(s,"barn","Your food stores are full. A granary adds room and slows spoilage.") end
        if not production then
            if capped(s,"fish") then return target(s,"fish") end
            if capped(s,"meat") then return target(s,"meat") end
        end
        -- A second pier or lodge only competes for the same hands. Find
        -- a stranded post even when another site has fewer jobs open.
        -- Year-round sources come first, even if a summer job is empty.
        for _,kind in ipairs(wild) do
            local open
            for _,site in ipairs(s.map.bytype[kind] or {}) do
                if (not open or site.staff<open.staff) and vacancy(s,site) and not at_target(s,Q.first(s,site)) then open=site end
            end
            if open then return staffing(open) end
        end
        if production then
            local b=food_job(s)
            if b then
                local note=b.type=="hunt" and C.season(s)==4 and "Hunting is faster in winter. Ice slows fishing."
                    or "Open a post to bring in more food."
                return hire(s,b,D.building[b.type].name.." has "..C.units(b.staff,"worker")..". "..note)
            end
            if capped(s,"fish") then return target(s,"fish") end
            if capped(s,"meat") then return target(s,"meat") end
        end
        if s.stock.tools<1 then return "Without tools every worker is 39% slower. Restore your smiths first.","outlook:3","Check tools","tools" end
        local f=source(s,"fish")
        local h=source(s,"hunt")
        if not f then return propose(s,"fish","A fishing pier feeds people through the winter. Assign two fishers.") end
        if f.want<2 and not (h and C.season(s)==4) then return hire(s,f,"An extra fisher can bring in fresh meals even when the berries stop.") end
        if not h then return propose(s,"hunt","Hunters bring back meat and hides in every season.") end
        if h.want<2 then return hire(s,h,"Hunting near a wood is especially productive in winter.") end
        if f.want<3 then return hire(s,f,"An extra fisher can bring in fresh meals through the winter.") end
        if s.day%D.year_length>=36 then
            if s.policy.ration>1 then return "Sowing is over until spring. Choose Lean meals to stretch supplies or trade for roots and fish.","policy","Meal policy","food" end
            return "Sowing is over until spring. Keep hunters near woodland and check the caravan for food.","trade","Check caravan","tool_trade"
        end
        if C.season(s)==2 then
            return "Finish sowing by Summer 12. Add a second farmer to a late field. Grain takes the longest to ripen.","farms","Farm book","field"
        end
        return "Fields supply a larger harvest. Smoke fish and meat for long storage.","farms","Farm book","field"
    end
    if capped(s,id) then return target(s,id) end
    -- Use the same active method as Supply, including automatic smiths and
    -- blast furnaces. A furnace set to smelt steel cannot forge tools.
    local route,b=Q.select(s,id)
    if b and not Q.matches(b,route) then b=nil end
    local recipe=b and Q.recipe(s,b)
    -- Finished steel can get a town working again even after its last
    -- iron deposit is gone. Offer a preview, never change a recipe here.
    if id=="tools" and (not b or b.type=="smith" and C.spare(s,"ore")<2) then
        for _,r in ipairs(Q.sources.tools) do
            if r.kind=="steelworks" then
                local _,f=Q.select(s,id,r.index)
                if f and not Q.matches(f,r) and C.can(s,Q.recipe(s,f,r.number).need,true) then
                    return "Switch a blast furnace to Tool sets. Two steel and a plank make seven tools without using more ore.",
                        "tool_sets:"..r.index,"Compare tool sets","steelworks",f.k
                end
            end
        end
    end
    local input,need,keep=protected_input(s,recipe)
    if input then
        return "You reserved "..C.amount(input,keep)..". Each batch needs "..need.." free. Lower the reserve or bring in more.",
            "instructions:"..input,"Review reserve",input
    end
    if b and vacancy(s,b) then return staffing(b) end
    if id=="firewood" then
        if not b then return propose(s,"cutter","Split two logs into ten firewood before the first frost.") end
        if C.spare(s,"log")<2 then
            return gather(s,"log",2+C.reserve(s,"log")-s.stock.log,"Your woodcutters need two available logs per batch.")
        end
        if b.want<2 then return hire(s,b,"Add a woodcutter before a cold spell. Leave logs available.") end
        return "Coats, stone homes and tile stoves reduce the need for fuel.","supply:firewood","Supply","firewood"
    end
    if id=="tools" then
        if not b then
            return propose(s,"smith","Forge iron tools with ore and logs. The smithy can use charcoal to get twice as many tools from the same iron.")
        end
        if b.type=="steelworks" then
            if b.want==0 then return hire(s,b,"The furnace needs a worker to forge tool sets.") end
            return "The furnace uses two steel and one plank to forge seven tools.","supply:tools","Supply","tools"
        end
        if C.spare(s,"ore")<2 then
            local _,mine=Q.select(s,"ore")
            if mine and W.survey(s,mine.k,"mine")>0 then
                if capped(s,"ore") then return target(s,"ore") end
                if mine.want==0 then return hire(s,mine,"Your mine is paused. A smith needs two iron ore per batch.") end
                return "Smiths need two free iron ore per batch. Check the mine and its deliveries.","supply:ore","Iron supply","ore"
            end
            local text,key,label,icon,site=gather(s,"ore",2+C.reserve(s,"ore")-s.stock.ore)
            if key then return text,key,label,icon,site end
            local ore=O.nearest(s,"ore")
            if mine and ore then
                return "Your mines have run out of iron. Keep an outcrop beside a new mine for a steady supply.",
                    "find_rock:mine","Find mine site","mine"
            end
            if ore then return "Smiths use two iron ore per batch. Leave a deposit for a future mine.","look:"..ore,"Find iron ore","ore" end
            local n,price=O.quote(s)
            local message=W.deposit(s,"mine")=="exhausted" and "No iron remains in the ground. Trade for ore to keep your smiths working."
                or "No free iron deposit is reachable. Trade for ore or extend a bridge for access."
            if n then return message,"buy_ore","Buy "..n.." ore for "..price.." silver","ore" end
            if C.reserve(s,"ore")>0 then
                return "A smith needs two ore above your reserve. Check the reserve before buying more.","instructions:ore","Review reserve","ore"
            end
            return message,"trade","Trade","tool_trade"
        end
        if recipe.need.log and C.spare(s,"log")<1 then
            return gather(s,"log",1+C.reserve(s,"log")-s.stock.log,"Iron tools need logs. Choose steel tools to use charcoal instead.")
        end
        if recipe.need.coal and C.spare(s,"coal")<2 then
            if C.spare(s,"log")>=1 then return "Steel tools need two charcoal. Switch to Iron tools to use a log instead.","supply:tools","Compare recipes","tools" end
            return "Steel tools need two charcoal per batch. Check the kiln and its deliveries.","supply:coal","Charcoal supply","coal"
        end
        if b.want==0 then return hire(s,b,"Your smithy needs someone to forge replacement tools.") end
        return "Check the smithy’s supply and priority. Steel tools double the return on iron.","supply:tools","Supply","tools"
    end
    if not b then return propose(s,"tailor","Coats last three years and cut fuel use. A tailor can sew hides or woven cloth.") end
    if b.recipe==1 and C.spare(s,"hide")<2 and W.count(s,"hunt")==0 then return propose(s,"hunt","Hunting supplies both meat and hides for warm clothes.") end
    if b.want==0 then return hire(s,b,"Put a tailor to work before the next freeze.") end
    return "Check for spare hides or cloth. Woven coats come in pairs.","supply:coat","Supply","coat"
end
return O
