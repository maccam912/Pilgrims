local G=require("sim.game")
local B=require("view.widgets")
local C,O=G.core,G.outlook
local M={}
local floor,min,max=math.floor,math.min,math.max
local rations={"Lean","Regular","Generous"}
function M.meal(a)
    local s,u=a.s,a.ui
    local r=O.meal(s)
    local x,y,w,h,cx=B.start(a,"Next meal",1114,662,"food",C.date({day=s.day+1}))
    local left=x+36
    local split=x+w*.52
    local lw=split-left-30
    local right=split+29
    local rw=x+w-right-33
    local mid=right+rw*.5
    u:rect(split,y+273,2,335,B.edge,.92)
    u:text("Meal policy",left,y+125,28,B.light,"serif","left")
    u:text("Until changed",left+lw,y+125,20,B.sub,"regular","right")
    local wide=lw/3
    for i,name in ipairs(rations) do
        local xx=left+(i-.5)*wide
        B.button(a,"policy_ration:"..i,xx,y+194,wide-6,64,name,nil,s.policy.ration==i and "green" or nil)
        u:text(string.format("%.2f food",math.ceil(r.needs[i]*100-1e-6)/100),xx,y+253,20,B.text,"bold")
    end
    local full=r.now==100
    local color=full and B.green or B.red
    u:text(string.format("%.2f in store",r.stock),left,y+307,23,B.text,"bold","left",lw*.55)
    u:text(r.now.."% covered",left+lw,y+307,22,color,"bold","right",lw*.45)
    B.progress(u,left+lw/2,y+340,lw,15,r.now*.01,color)
    u:wrap("Lean meals save 20% but cost 12 morale. Generous meals add 6 morale.",left,y+383,lw,21,B.sub,"regular","left",3,25)
    u:text("Caravan",right,y+125,28,B.light,"serif","left")
    u:text(floor(r.money).." silver free",right+rw,y+125,21,B.sub,"bold","right",rw*.55)
    u:icon(r.id or (full and "food" or "coin"),right+46,y+211,81)
    local label=r.id and C.amount(r.id,r.count).." for "..r.cost.." silver" or full and "Enough for tomorrow" or "No affordable offer"
    u:text(label,right+110,y+188,25,B.text,"bold","left",rw-110)
    local outcome=r.id and r.after.."% with this purchase" or full and "From current stores" or "Check trade and reserves"
    u:text(outcome,right+110,y+230,21,r.after==100 and B.green or B.red,"bold","left",rw-110)
    local note
    if r.after<100 and s.policy.ration~=1 then
        note="With Lean meals, the same supplies cover "..r.lean.."% tomorrow. Choose Lean to change the policy."
    elseif (r.extra or 0)>0 then
        note="Choose enough for tomorrow, or buy "..r.extra.." extra to last longer while workers bring in food."
    elseif C.summary(s).hungry>0 then
        note="Hunger can still cost health for several days. Keep serving full meals to help everyone recover."
    else note="This counts food in store. Deliveries may still arrive before dawn." end
    u:wrap(note,right,y+281,rw,21,B.sub,"regular","left",3,25)
    if (r.extra or 0)>0 then
        local count=r.count+r.extra
        B.button(a,"buy_meal",right+rw*.242,y+401,rw*.476,67,r.count.." for "..r.cost,r.id,"gold")
        B.button(a,"extra_meal",right+rw*.758,y+401,rw*.476,67,count.." for "..(count*r.price),r.id)
    else
        B.button(a,r.id and "buy_meal" or full and "care" or "trade",mid,y+401,rw,67,
            r.id and "Buy for "..r.cost.." silver" or full and "Village health" or "Open trade",
            r.id or full and "heart" or "tool_trade","gold")
    end
    B.line(u,cx,y+465,w-70)
    local reason,key,caption,icon,site=O.advice(s,"food",true)
    u:text("Food production",left,y+511,26,B.light,"serif","left")
    u:wrap(reason,left,y+550,lw+15,21,B.text,"regular","left",4,25)
    B.button(a,key,mid,y+525,rw,65,caption,icon,"green",site)
    local jobs=key~="work"
    local trade=key~="trade" and (r.id or full)
    B.button(a,jobs and "work" or "housing",right+rw*.24,y+606,rw*.47,61,jobs and "Jobs" or "Homes",jobs and "people" or "cabin")
    B.button(a,trade and "trade" or "stores",right+rw*.76,y+606,rw*.47,61,trade and "Trade" or "Stores",trade and "tool_trade" or "tool_stores")
    B.done(a)
end
local assumptions={
    "Current rations, no cooking.",
    "Home heating accounts for weather, coat wear and spare coats.",
    "Breakage at the recent pace of work. At zero, all jobs slow by 39%.",
    "Unclothed people and coats wearing out in the coming season."
}
local function plot(a,t,x,y,w)
    local u=a.ui
    local count=#t.series
    local step=w/count
    local now=t.days+1
    local chosen=C.clamp(a.focus or now,1,count)
    local px=x+(chosen-.5)*step
    local dy=chosen-now
    local label=dy==0 and "Today" or C.date({day=a.s.day+dy})
    local amount=math.floor(t.series[chosen])
    u:text(label,x+7,y+195,28,B.light,"serif","left",w-214)
    u:text(amount.." in store",x+w-5,y+195,24,B.text,"bold","right",192)
    u:rect(x+w/2,y+343,w+5,221,B.ink,.89,7)
    for i=1,3 do u:rect(x+w/2,y+444-51*i,w,1.5,B.brass,.41) end
    u:rect(px,y+343,step+4,217,"F8C657",.87,3)
    for i,value in ipairs(t.series) do
        local xx=x+(i-.5)*step
        local tall=max(5,value/t.high*197)
        local c=value<.01 and B.red or i==now and B.gold or i<now and B.aqua or "677D3B"
        u:rect(xx,y+444-tall*.5,step*.795,tall,c,1,3)
    end
    u:box("lozenge",px,y+232,13,13,B.red)
    u:hit("read_projection",x+w/2,y+343,w,232)
    a.projection={x=x,step=step,count=count}
    u:box("coinback",x+17,y+484,17,17,B.aqua)
    u:text("Past",x+37,y+484,20,B.sub,"bold","left")
    u:box("coinback",x+131,y+484,17,17,B.gold)
    u:text("Today",x+151,y+484,20,B.sub,"bold","left")
    u:box("coinback",x+256,y+484,17,17,"677D3B")
    u:text("If deliveries stop",x+275,y+484,20,B.sub,"bold","left",w-278)
    local note=assumptions[a.tab]
    if t.spoiled then
        note=O.loss_note(t).." "..note
        if t.short then
            local day=a.s.day+t.short
            note=note.." Meals run short on "..G.data.seasons[C.season({day=day})].." "..(day%24+1).."."
        end
    end
    u:wrap(note,x+5,y+536,w-10,21,B.sub,"regular","left",3,26)
    if t.days>0 then
        local diff=floor(t.delta+.5)
        u:text("Last "..C.units(t.days,"day").."     "..(diff>0 and "+" or "")..diff,x+6,y+616,21,diff>=0 and B.green or B.red,"bold","left")
    end
    u:text("Tap a day",x+w-8,y+616,19,B.dull,"regular","right")
end
function M.outlook(a)
    local s,u=a.s,a.ui
    local id=O.keys[a.tab]
    local x,y,w,h,cx=B.start(a,"Store forecast",1122,678,"tool_stores",C.date(s))
    B.tabs(a,O.names,"outlook",a.tab,cx,y+112,w-65,57)
    local left=x+41
    local split=x+w*.553
    u:rect(split,y+404,2,h-218,B.edge,.92)
    -- The menu pauses simulation. Invalidate only on reopening or making an
    -- edit, not on every idle render in a town with hundreds of households.
    if not a.provisions or a.provisions.id~=id then
        local note,key,label,icon,site=O.advice(s,id)
        a.provisions={id=id,t=O.report(s,id),text=note,key=key,label=label,icon=icon,site=site}
    end
    local r=a.provisions
    local t=r.t
    plot(a,t,left,y,split-left-32)
    local rx=split+31
    local width=x+w-35-rx
    local mid=rx+width*.5
    u:icon(id,rx+65,y+226,104)
    u:text(floor(t.stock).." on hand",rx+139,y+201,28,B.light,"serif","left",width-141)
    local empty=id=="tools" and t.stock<1
    local need=empty and "Work is 39% slower" or t.unknown and "Learning wear rate" or "24-day need   "..t.demand
    u:text(need,rx+139,y+246,21,B.sub,"bold","left",width-141)
    B.line(u,mid,y+298,width)
    local summary=t.unknown and "Check again after a day of work" or t.gap>0 and "Short by about "..t.gap.." without deliveries" or "Enough for the next 24 days"
    if id=="tools" and t.zero and t.stock>0 and not t.unknown then summary="Last tool breaks in about "..C.units(t.zero,"day") end
    if empty then
        local n=floor(s.map.cargo.tools or 0)
        summary=n>0 and C.units(n,"tool").." on the way" or "Out of tools"
    end
    u:text(summary,mid,y+339,22,(empty or t.gap>0) and B.red or t.unknown and B.sub or B.green,"bold",nil,width)
    u:wrap(r.text,rx+4,y+385,width-9,22,B.text,"regular","left",4,27)
    B.button(a,r.key,mid,y+525,width,69,r.label,r.icon,"gold",r.site)
    B.button(a,id=="food" and "food" or "stock:"..id,rx+width*.248,y+609,width*.468,63,id=="food" and "Meals" or "Target",id)
    B.button(a,"trade",rx+width*.752,y+609,width*.468,63,"Trade","tool_trade","green")
    B.done(a)
end
return M
