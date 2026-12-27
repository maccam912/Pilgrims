local G=require("sim.game")
local B=require("view.widgets")
local C,O=G.core,G.outlook
local M={}
local floor,min,max=math.floor,math.min,math.max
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
    local need=t.unknown and "Learning wear rate" or "24-day need   "..t.demand
    u:text(need,rx+139,y+246,21,B.sub,"bold","left",width-141)
    B.line(u,mid,y+298,width)
    local summary=t.unknown and "Check again after a day of work" or t.gap>0 and "Short by about "..t.gap.." without deliveries" or "Enough for the next 24 days"
    if id=="tools" and t.zero and t.stock>0 and not t.unknown then summary="Last tool breaks in about "..C.units(t.zero,"day") end
    u:text(summary,mid,y+339,22,t.gap>0 and B.red or B.green,"bold",nil,width)
    u:wrap(r.text,rx+4,y+385,width-9,22,B.text,"regular","left",4,27)
    B.button(a,r.key,mid,y+525,width,69,r.label,r.icon,"gold",r.site)
    B.button(a,id=="food" and "food" or "stock:"..id,rx+width*.248,y+609,width*.468,63,id=="food" and "Meals" or "Target",id)
    B.button(a,"trade",rx+width*.752,y+609,width*.468,63,"Trade","tool_trade","green")
    B.done(a)
end
return M
