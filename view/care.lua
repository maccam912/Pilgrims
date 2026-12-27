local G=require("sim.game")
local B=require("view.widgets")
local C,S=G.core,G.story
local floor=math.floor
local Care={}
function Care.percent(p)
    return p.health<1 and "<1%" or floor(p.health).."%"
end
function Care.condition(p,full)
    if p.sick>0 then
        local state=p.treated and "Treated" or p.sick==1 and "Recovering" or "Untreated"
        local text=state.." · "..C.units(p.sick,"day").." left"
        if full and p.hunger>0 then text=text.." · Hungry" end
        if full and p.cold>0 then text=text.." · Cold" end
        return text
    end
    if p.hunger>0 then return p.cold>0 and "Hungry and cold" or "Hungry" end
    if p.cold>0 then return "Cold" end
    if p.away then return "Away" end
    return p.health<100 and "Recovering" or "Well"
end
local function advice(s,t)
    if t.cold>0 and C.beds(s)<#s.people then
        local b=S.charter.housing(s)
        if not b then
            return "People sleeping outside can freeze even with full hearths. Build enough beds to shelter everyone.","browse:cabin","Plan cabin","cabin"
        end
        local note=b.staff>0 and "A home is under construction. People outside can lose health until the roof is finished."
            or b.priority and "The urgent home has no crew. Check starred jobs and other urgent sites."
            or "No builders are working on this home. Make it urgent to move it ahead of ordinary construction."
        return note,"look:"..b.k,"View home site",b.type
    end
    local p,cost,short=G.life.hearth(s)
    if p and short==0 then
        return p.name.." is still cold at "..Care.percent(p).." health. Exposure can still cost health indoors. An extra fire ends it now.",
            "warm:"..p.id,"Use "..cost.." firewood","firewood"
    end
    if t.short>0 then
        local n,cost=S.herb_offer(s,t.short)
        local need="Short by "..C.units(t.short,"herb").." for tomorrow’s treatments. "
        if n then
            return need.."The caravan can sell you "..n.." for "..cost.." silver.","buy_herbs","Buy "..C.units(n,"herb"),"herbs"
        end
        local price,_,left=S.market(s,"herbs")
        local cause=left==0 and "The caravan is out of herbs." or "Each costs "..price.." silver. Check your purse and reserves."
        return need..cause,"supply:herbs","Herb supply","herbs"
    end
    if t.hungry>0 then
        return "It can take several full meals to recover. Hunger can still cost health after food arrives.","outlook:1","Check meals","food"
    end
    if t.cold>0 then
        if p then
            return "Bring in "..short.." more firewood to warm "..p.name.." without using tomorrow’s supply. Cold can still cost health indoors.",
                "outlook:2","Check heating","firewood"
        end
        return "Full hearths ease exposure over several days. Warm coats help prevent it.","outlook:2","Check heating","firewood"
    end
    local note
    if t.herbs+t.tonics>0 then
        local stock={}
        if t.tonics>0 then stock[1]=C.units(t.tonics,"tonic") end
        if t.herbs>0 then stock[#stock+1]=C.units(t.herbs,"herb") end
        note="At dawn, today’s patients need "..table.concat(stock," and ")..". There’s enough in store."
    elseif t.sick>0 then
        note="No further doses needed. An infirmary can shorten recovery."
    else
        note="Wells protect nearby homes. Serve at least three kinds of food to reduce illness."
    end
    if t.sick>0 and s.map.bytype.clinic and s.map.bytype.clinic[1] then
        return note,"look:"..s.map.bytype.clinic[1].k,"View infirmary","clinic"
    end
    return note,"supply:herbs","Herb supply","herbs"
end
function Care.draw(a)
    local s,u=a.s,a.ui
    local t=G.life.care(s)
    local x,y,w,h,cx=B.start(a,"Village health",1104,652,"heart",C.date(s))
    local left=x+30
    local split=x+w*.536
    local lw=split-left-24
    local mid=left+lw/2
    u:text(s.trip and "At home" or "Residents",left,y+124,28,B.light,"serif","left",lw*.47)
    local summary=t.sick.." sick   ·   "..t.treated.." treated"
    if t.sick==0 then summary=t.hungry.." hungry   ·   "..t.cold.." cold" end
    u:text(summary,left+lw,y+124,21,B.sub,"bold","right",lw*.54)
    local first,last=B.pages(a,#t.patients,4,mid,y+h-55,293)
    for i=first,last do
        local p=t.patients[i]
        local yy=y+211+(i-first)*101
        local color=p.health<30 and B.red or B.text
        u:rect(mid,yy,lw,94,i%2==1 and B.base or B.ink,1,9)
        u:icon(G.homes.portrait(s,p),left+48,yy,78)
        u:text(p.name,left+100,yy-19,23,B.text,"bold","left",lw-232)
        u:text(Care.condition(p,true),left+100,yy+16,20,p.sick>1 and not p.treated and B.red or B.sub,"regular","left",lw-144)
        u:text(Care.percent(p),left+lw-52,yy-19,21,color,"bold","right",80)
        u:icon("next",left+lw-25,yy,22,B.gold)
        u:hit("person:"..p.id,mid,yy,lw,94)
    end
    if #t.patients==0 then
        u:icon("well",mid,y+310,112)
        u:text(s.trip and "Everyone at home is well." or "Everyone is well.",mid,y+410,26,B.green,"serif")
    end
    u:rect(split,y+h*.553,2,h-151,B.edge,.92)
    local rx=split+27
    local width=x+w-31-rx
    local center=rx+width/2
    u:text("Care at dawn",rx,y+124,28,B.light,"serif","left")
    for i,id in ipairs({"herbs","tonic"}) do
        local xx=rx+width*(i-1)*.51
        u:icon(id,xx+30,y+198,59)
        u:text(C.units(floor(s.stock[id]),i==1 and "herb" or "tonic"),xx+70,y+198,22,B.text,"bold","left",width*.48-69)
    end
    u:wrap("Sick residents take a tonic or herbs from stores automatically. A tonic also restores health.",rx,y+261,width,21,B.text,"regular","left",3,26)
    B.line(u,center,y+342,width)
    local note,key,label,icon=advice(s,t)
    u:wrap(note,rx,y+382,width,22,B.text,"regular","left",4,27)
    B.button(a,key,center,y+h-146,width,68,label,icon,"gold")
    local link,caption,mark="supply:herbs","Supply","herbs"
    if t.short>0 and key~="buy_herbs" and key~="supply:herbs" then
        local n=S.herb_offer(s,t.short)
        if n then link,caption="buy_herbs","Buy herbs" end
    elseif t.hungry>0 and key~="outlook:1" then link,caption,mark="outlook:1","Meals","food"
    elseif t.cold>0 and key~="outlook:2" then link,caption,mark="outlook:2","Heating","firewood"
    elseif key=="supply:herbs" then link,caption="stock:herbs","Stores" end
    B.button(a,link,rx+width*.244,y+h-60,width*.475,62,caption,mark)
    B.button(a,"trade",rx+width*.758,y+h-60,width*.475,62,"Trade","tool_trade","green")
    B.done(a)
end
return Care
