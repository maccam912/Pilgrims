local G=require("sim.game")
local A,C,D=G.almanac,G.core,G.data
local B=require("view.widgets")
local floor=math.floor
local M={}
local plain={rain=true,sun=true,wind=true,snow=true}
local function date(day)
    return D.seasons[floor(day/24)%4+1].." of year "..(floor(day/96)+1)
end
local function nav(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"Long seasons",1108,678,"book",s.name)
    B.tabs(a,{"Outlook","Customs","History"},"almanac",a.tab,cx+18,y+39,450,59)
    return x,y,w,h,cx
end
local function metric(u,left,y,width,label,value,color)
    u:text(label,left,y,22,B.sub,"regular","left",width-120)
    u:text(value,left+width,y,23,color or B.text,"bold","right",124)
end
local function change(a,isEvent)
    local u,s=a.ui,a.s
    local q=s.almanac.front
    local v=A.turns.byid[q.id]
    local x,y,w,h,cx
    if isEvent then
        x,y,w,h,cx=B.start(a,"A change in the wind",1108,678,v.icon,"LONG SEASON")
    else x,y,w,h,cx=nav(a) end
    local live=s.day>=q.start
    local wait=q.start-s.day
    local chosen=q.plan>0
    local choice=chosen and q.plan or a.preparation or 1
    local left=x+38
    local wide=(w-118)*.465
    local right=left+wide+49
    local rw=x+w-right-35
    local rc=right+rw/2
    local by=y+h-60
    u:rect(right-24,y+379,1.6,533,B.edge)
    u:icon(v.icon,left+51,y+162,98,plain[v.icon] and B.aqua or "FFFFFF")
    u:text(v.title,left+117,y+138,31,B.light,"serif","left",wide-109)
    local timing=live and C.units(q.finish-s.day,"day").." left" or "In "..C.units(wait,"day")
    u:text(timing.."   ·   "..C.units(v.seasons,"season"),left+117,y+184,21,B.aqua,"bold","left",wide-112)
    u:wrap(v.observed,left,y+246,wide,21,B.text,"regular","left",5,25)
    B.line(u,left+wide/2,y+361,wide)
    B.small(u,left,y+390,chosen and ((live and "UNTIL   ·   " or "STARTS   ·   ")..date(live and q.finish or q.start):upper()) or (live and "CURRENT CONDITIONS" or "FORECAST WITHOUT PREPARATION"))
    for i,row in ipairs(A.values(s,q.plan)) do
        metric(u,left,y+430+(i-1)*45,wide,A.label(row[1]),A.delta(row[1],row[2]),i==3 and B.green or B.red)
    end
    if not chosen then
        B.tabs(a,{"Protect","Commission"},"preparation",choice,rc,y+135,rw,66)
    else
        B.small(u,right,y+134,choice==1 and "PROTECTED" or "COMMISSION ACCEPTED",B.green)
    end
    local contract=choice==2
    u:text(contract and v.work or v.defence,right,y+214,30,B.light,"serif","left",rw)
    if contract then
        u:icon(v.good,right+24,y+274,48)
        u:text((chosen and q.packed.." / " or "")..q.amount.." "..D.item[v.good].name:lower(),right+63,y+274,22,B.text,"bold","left",rw-249)
        u:icon("coin",right+rw-152,y+274,38)
        u:text("+"..q.pay,right+rw-10,y+274,22,B.gold,"bold","right",118)
        if chosen then B.progress(u,rc,y+310,rw,12,q.packed/q.amount,B.green) end
        local gain=A.delta(v.gain[1],v.gain[2]*1.5)
        local offer=(chosen and "" or A.label(v.gain[1]).." "..gain..". ").."Pack new local goods automatically. Keep reserves and 18 days of food. Unfinished orders come back."
        u:wrap(offer,right,y+337,rw,20,B.sub,"regular","left",4,23)
    else
        if not chosen then B.cost(u,q.guard,right,y+274,rw,43,s) end
        local rows=A.values(s,1)
        local info=chosen and "The town has paid for protection. The opportunity stays at full strength." or
            "Cut both dangers by 75%. "..A.label(rows[1][1]).." "..A.delta(rows[1][1],rows[1][2])..". "..A.label(rows[2][1]).." "..A.delta(rows[2][1],rows[2][2])..". The opportunity stays."
        u:wrap(info,right,y+(chosen and 276 or 337),rw,22,B.sub,"regular","left",4,25)
    end
    B.line(u,rc,y+432,rw)
    B.small(u,right,y+464,"EARN   ·   "..A.custom(v)[2]:upper(),B.gold,rw-126)
    u:text(q.steady.." / "..A.need(v),right+rw,y+464,21,B.green,"bold","right")
    B.progress(u,rc,y+491,rw,11,q.steady/A.need(v),B.green)
    u:wrap((contract and "Fill the order. " or "").."For 85% of days, feed, warm and house everyone with morale at 50 or more.",right,y+521,rw,20,B.paper,"regular","left",3,23)
    B.button(a,isEvent and "choice:0" or "back",left+wide/2,by,wide,70,isEvent and "Decide later" or "Back","back")
    if chosen then
        B.button(a,"almanac:2",right+rw*.244,by,rw*.464,70,"Customs","book","green")
        B.button(a,"stock:"..v.good,right+rw*.747,by,rw*.464,70,"Stock",v.good)
    else
        local ok,why=A.can(s,choice)
        B.button(a,isEvent and "choice:"..choice or "prepare_turn:"..choice,rc,by,rw,71,ok and (contract and "Accept order" or "Pay for protection") or why,
            ok and (contract and "cart" or "check") or "lock",ok and "gold" or "muted")
    end
    B.done(a)
end
function M.forecast(a) change(a,true) end
local function customs(a,x,y,w,h,cx)
    local u,s=a.ui,a.s
    local m=s.almanac
    local wide=(w-66)/2
    u:text("Customs in use   "..A.used(s).." / "..A.slots(s),x+38,y+120,24,B.light,"bold","left")
    u:text(C.units(m.won,"success","successes").."   ·   Slots open at 1, 5 and 12",x+w-40,y+120,21,B.sub,"regular","right",w*.57)
    for i,t in ipairs(A.customs) do
        local left=x+33+(i-1)%2*wide
        local cy=y+219+floor((i-1)/2)*117
        local id="custom:"..i
        local active=m.kept[t[1]]
        local known=m.known[t[1]]
        B.card(u,left+wide/2,cy,wide-13,105,active and B.leaf or B.base,active and B.green or B.edge)
        u:icon(t[3],left+59,cy,73,known and "FFFFFF" or "A7ADA9")
        u:text(t[2],left+111,cy-21,23,known and B.light or B.sub,"bold","left",wide-195)
        u:wrap(t[4],left+111,cy+12,wide-183,19,B.sub,"regular","left",2,20)
        u:icon(active and "check" or known and "plus" or "lock",left+wide-46,cy,32,active and B.green or known and B.gold or B.dull)
        u:hit(id,left+wide/2,cy,wide-13,106)
    end
    u:text("Earn customs by protecting the town or fulfilling a commission. Tap a known custom to switch it on or off.",cx,y+h-48,21,B.sub,nil,nil,w-63)
end
local function history(a,x,y,w,h,cx)
    local u,s=a.ui,a.s
    local list=s.almanac.history
    local first,last=B.pages(a,#list,3,cx,y+h-47,247)
    for i=first,last do
        local r=list[i]
        local v=A.turns.byid[r.id]
        local yy=y+187+(i-first)*166
        u:rect(cx,yy,w-66,152,B.base,1,11)
        u:icon(v.icon,x+104,yy,99,plain[v.icon] and B.aqua or "FFFFFF")
        local left=x+183
        u:text(v.title,left,yy-48,26,B.light,"serif","left",w*.5)
        u:text(date(r.day),x+w-61,yy-49,20,B.dull,"bold","right",w*.33)
        local text=r.plan==1 and v.defence or r.plan==2 and (r.paid and v.work.."   +"..r.pay.." silver" or "Order returned") or "No preparations"
        if r.win then text=text.."   ·   "..A.custom(v)[2] end
        u:text(text.."   ·   "..r.steady.." good days",left,yy-10,20,r.win and B.green or B.gold,"bold","left",w-235)
        u:wrap(v.closing,left,yy+25,w-240,20,B.sub,"regular","left",2,23)
    end
    if #list==0 then u:text("The first account will appear when a long season ends.",cx,y+366,25,B.sub,"regular","center",w-80) end
end
function M.almanac(a)
    local u,s=a.ui,a.s
    local m=s.almanac
    if a.tab==1 and m.front then change(a,false);return end
    local x,y,w,h,cx=nav(a)
    if a.tab==2 then customs(a,x,y,w,h,cx)
    elseif a.tab==3 then history(a,x,y,w,h,cx)
    else
        u:icon("sun",cx,y+210,126,B.gold)
        u:text("Quiet skies",cx,y+318,38,B.light,"serif")
        u:text("Next reading   ·   "..date(m.next),cx,y+385,23,B.aqua,"bold")
        u:wrap("A long season can change the valley for years. When a warning comes, you have 48 days to prepare. Keep people safe through the change and your town can earn a lasting custom.",cx,y+448,w*.67,23,B.paper,"regular","center",4,27)
        B.button(a,"almanac:2",cx,y+h-68,332,71,"Town customs","book","green")
    end
    B.done(a)
end
return M
