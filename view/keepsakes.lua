-- Family chest and the two accounts of each object. The active account
-- becomes the inscription, with a list of keepers on the facing page.
local G=require("sim.game")
local K,C,H,D=G.keepsakes,G.core,G.homes,G.data
local B=require("view.widgets")
local M={}
local floor,min,max=math.floor,math.min,math.max
local function medallion(u,p,s,x,y,size,kind)
    u:stamp(kind or "seal_oak",x,y,size)
    u:icon(p and H.portrait(s,p) or "chest",x,y,size*.77)
end
local function range(path,n)
    if path==1 then return C.units(n,"resident").." within "..K.homeRadius.." tiles" end
    return C.units(n,"workplace").." within "..K.workRadius.." tiles"
end
function M.shelf(a,x,y,w,h,cx)
    local s,u=a.s,a.ui
    local width=(w-46)/4
    local height=(h-212)/2
    local q=s.promise
    local intro="Choose a maker and decide what to leave the next generation."
    if q then
        local p=C.getperson(s,q.maker)
        intro=K.books[q.skill].name.."   ·   "..(not p and "Choose a new maker" or
            p.away and p.name.." is on the trail" or q.ready and p.name.." is ready" or "In the hands of "..p.name)
    end
    u:text(intro,cx,y+168,22,B.sub,"regular",nil,w-70)
    for i=1,8 do
        local xx=x+23+width*((i-1)%4+.5)
        local yy=y+191+height*(floor((i-1)/4)+.5)
        local skill=K.order[i]
        local d=K.books[skill]
        local key=skill and "keepsake:"..skill or "book_help"
        local r=skill and K.get(s,skill)
        local making=q and q.skill==skill
        local locked=d and s.winters<d.winters
        local press=B.down(a,key)
        local mid=yy+(press and 3 or 0)
        local sw,sh=width-12,height-11
        if not d then
            u:box("panel_oak",xx,mid,sw,sh,nil,1,16)
            u:icon("chest",xx,mid-29,135)
            u:text("Family chest",xx,mid+47,26,B.cream,"serif")
            u:text(K.count(s).." / 7   ·   How it works",xx,mid+81,19,B.bronze,"bold","center",sw-22)
        else
            B.card(u,xx,mid,sw,sh,press and B.dark or B.ink)
            u:icon(d.icon,xx,mid-32,121,locked and "AE8E6D" or nil,locked and .73 or 1)
            if r or making then
                local p=C.getperson(s,r and (r.holder or r.heir) or making and q.maker)
                local status=p and p.name or (r and "Choose a keeper" or "Choose a maker")
                if making and p and not p.away and q.ready then status="Ready to finish" end
                if r and not r.holder and r.heir then status="Waiting for "..p.name end
                medallion(u,p,s,xx+sw*.31,mid+1,64,making and "seal_oak" or "seal_pine")
                u:text(status,xx,mid+79,20,r and B.green or B.gold,"bold",nil,sw-22)
            elseif locked then
                u:icon("lock",xx+sw*.343,mid-sh*.354,30,B.sub)
                u:text("After "..C.units(d.winters,"winter"),xx,mid+79,20,B.dull,"regular")
            else
                u:text(d.skill.."   ·   "..d.days.." days of work",xx,mid+79,20,B.green,"bold",nil,sw-23)
            end
            u:text(d.name,xx,mid+42,28,B.text,"serif","center",sw-24)
        end
        u:hit(key,xx,yy,sw,sh)
    end
end
function M.book_help(a)
    local u=a.ui
    local x,y,w,h,cx=B.start(a,"The family chest",968,609,"chest",a.s.name)
    local rows={
        {"letter","Two stories for each object","Pick the gift it will carry. The maker needs days working their trade, plus either a home kept a certain way at dawn or new goods made here."},
        {"handshake","One promise at a time","Open a job and supply the workshop. Walking takes time and full stores can stop production. Take as long as you like. Pay only when you finish."},
        {"cabin","Gifts stay close to home","Each keeper helps nearby households or workplaces. Move their family to shift the effect. It rests while they are away or without a bed."},
        {"familytree","Pass it on","Name a younger heir. After two years you can hand it over in person. If the keeper leaves or dies, the heir takes it at age 12. Without an heir, family comes first."}}
    for i,row in ipairs(rows) do
        local yy=y+142+(i-1)*124
        if i>1 then B.line(u,cx,yy-56,w-76) end
        u:icon(row[1],x+91,yy,88)
        u:text(row[2],x+168,yy-34,25,B.gold,"serif","left",w-226)
        u:wrap(row[3],x+168,yy+1,w-215,21,B.sub,"regular","left",3,25)
    end
    B.done(a)
end
local function person(a,p,x,y,w,label)
    local s,u=a.s,a.ui
    local key="person:"..p.id
    u:rect(x,y,w,85,B.down(a,key) and B.mid or B.base,1,9)
    u:icon(H.portrait(s,p),x-w/2+48,y,77)
    u:text(p.name,x-w/2+101,y-15,24,B.text,"bold","left",w-158)
    u:text(label or C.age(s,p).." yr   ·   "..(p.calling or p.skill),x-w/2+101,y+18,20,B.sub,"regular","left",w-150)
    u:icon("next",x+w/2-22,y,22,B.gold)
    u:hit(key,x,y,w,87)
end
local function scope(a,p,skill,path,x,y,w)
    local n=p and not p.away and K.coverage(a.s,skill,path,p.home) or 0
    local note=range(path,n)
    if p and p.away then note="Away on the trail"
    elseif p and p.home==0 then note="Needs a bed" end
    a.ui:text(note,x,y,21,n>0 and B.green or B.red,"bold",nil,w)
end
local function progress(a,x,y,w,label,amt,goal,icon,action)
    local u=a.ui
    local done=amt>=goal
    u:rect(x,y,w,85,B.down(a,action) and B.mid or B.base,1,9)
    if action=="show_work" then u:figure(icon,x-w/2+48,y,68) else u:icon(icon,x-w/2+48,y,64) end
    u:text(label,x-w/2+95,y-15,22,B.text,"bold","left",w-254)
    u:text(min(floor(amt),goal).." / "..goal,x+w/2-51,y-15,22,done and B.green or B.gold,"bold","right",104)
    B.progress(u,x+22,y+16,w-145,13,amt/goal,done and B.green or B.gold)
    u:icon("next",x+w/2-23,y,22,B.gold)
    u:hit(action,x,y,w,87)
end
local function panel(a,d,v,x,y,w,h)
    local s,u=a.s,a.ui
    local r=K.get(s,d.skill)
    local busy=s.promise and s.promise.skill==d.skill
    local p=C.getperson(s,a.person)
    local path=a.tab
    local mid=x+w/2
    if not busy and not r then B.tabs(a,{"At home","At work"},"hearth",path,mid,y+117,w,60)
    else
        u:text(path==1 and "At home" or "At work",mid,y+113,24,B.gold,"bold")
        B.line(u,mid,y+143,w-39)
    end
    u:icon(d.icon,mid,y+235,171)
    u:text(v.title,mid,y+344,31,B.gold,"serif",nil,w-14)
    u:wrap("“"..(r and v.line or v.letter).."”",mid,y+390,w-14,23,B.text,"regular","center",5,28)
    B.line(u,mid,y+h-135,w-39)
    u:text(v.effect,mid,y+h-94,24,B.green,"bold",nil,w-12)
    if p then scope(a,p,d.skill,path,mid,y+h-52,w-15)
    else
        u:text((path==1 and "Homes within 3 tiles" or "Workplaces within 5 tiles").." of the keeper",mid,y+h-52,21,B.sub,"regular",nil,w-15)
    end
end
local function maker(a,d,v,x,y,w,h)
    local s,u=a.s,a.ui
    local skill=d.skill
    local q=s.promise and s.promise.skill==skill and s.promise
    local p=C.getperson(s,a.person)
    local days,done,ready=0,0,false
    if q then days,done,ready=K.progress(s) end
    local ok,note=K.available(s,skill)
    local cx=x+w/2
    local yy=y+144
    if p then
        local status
        if q then
            local b=p.job and s.map.build[p.job]
            status=p.away and "Away on the trail" or days>=d.days and "Trade work complete" or
                b and b.done and D.roles[b.type]==skill and D.building[b.type].role or "Needs "..skill.." work"
        end
        person(a,p,cx-41,yy,w-82,status)
        B.button(a,q and "watch:"..p.id or "nominees",x+w-34,yy,69,71,false,
            q and (p.away and "compass" or "target") or "loop","plain")
    else
        u:icon("letter",x+49,yy,82)
        u:text(q and "Unfinished work" or d.skill.." trade",x+112,yy-18,26,B.gold,"serif","left",w-128)
        local title=q and "A new maker can finish "..q.name.."’s work." or d.help
        u:text(title,x+112,yy+18,21,B.sub,"regular","left",w-130)
    end
    progress(a,cx,y+248,w,skill.." workdays",days,d.days,d.site,"show_work")
    local text=v.condition or "Make "..D.item[v.good].name:lower().." here"
    local target=v.good and "supply:"..v.good or p and "move_home" or "book_help"
    progress(a,cx,y+351,w,text,done,v.need,v.good or "cabin",target)
    local tip,col
    if v.good then
        tip="Only new goods made here count."
    elseif p then
        local match=K.condition(s,p,skill)
        tip=match and "Home qualifies today. Checked at dawn." or "This home does not qualify today."
        col=match and B.green or B.gold
    else tip="Counted each dawn. Gaps are fine." end
    u:text(tip,cx,y+421,21,col or B.sub,"regular","center",w)
    B.line(u,cx,y+452,w-6)
    u:text("To finish",x+5,y+503,23,B.sub,"bold","left",114)
    local width=(w-124)*.5
    local j=0
    for _,id in ipairs(D.stock_order) do if v.cost[id] then
        local count=v.cost[id]
        local xx=x+124+(j+.5)*width
        local key="supply:"..id
        u:rect(xx,y+503,width-10,62,B.down(a,key) and B.mid or B.base,1,9)
        u:icon(id,xx-width/2+42,y+503,48)
        u:text(floor(s.stock[id]).." / "..count,xx+26,y+503,22,s.stock[id]>=count and B.green or B.red,"bold","center",width-88)
        u:hit(key,xx,y+503,width-8,63,nil,nil,D.item[id].name)
        j=j+1
    end end
    local action,label,icon="nominees",q and "Choose new maker" or "Choose maker","people"
    local tone="green"
    local size=w
    if q then
        B.button(a,"release_maker",x+34,y+h-61,69,70,false,"x","plain")
        size=w-77
        if p then
            if p.away and s.trip then
                action,label,icon="trails","Home in "..C.units(s.trip.due-s.day,"day"),"compass"
            elseif ready then
                local enough,id=C.can(s,v.cost)
                label=enough and "Finish "..d.name:lower() or "Find "..D.item[id].name:lower()
                action,icon,tone="seal",enough and d.icon or id,enough and "green" or "gold"
            elseif v.good and done<v.need then
                action,label,icon="guild:"..v.good,"Guild order",s.workorder and s.workorder.id or v.good
            elseif days<d.days then
                action,label,icon="show_work",d.skill.." workplaces",d.site
            else action,label,icon="move_home","Choose home","home" end
        end
    elseif not ok then
        if s.promise then
            action,icon="keepsake:"..s.promise.skill,K.books[s.promise.skill].icon
        else action,icon="calendar","lock" end
        tone,label="muted",note
    elseif p and p.away and s.trip then
        action,label,icon="trails","Home in "..C.units(s.trip.due-s.day,"day"),"compass"
    elseif p then
        action,label,icon="promise","Make a promise","handshake"
    end
    B.button(a,action,x+w-size/2,y+h-61,size,74,label,icon,tone)
end
local function kept(a,d,r,x,y,w,h)
    local s,u=a.s,a.ui
    local cx=x+w/2
    local p=C.getperson(s,r.holder)
    local heir=C.getperson(s,r.heir)
    local yy=y+174
    B.small(u,x,y+111,"KEEPER")
    if p then
        person(a,p,cx-42,yy,w-84)
        B.button(a,"watch:"..p.id,x+w-34,yy,68,68,false,p.away and "compass" or "target","plain")
        B.button(a,"move_home",cx,y+269,w,67,"Choose home","home")
    else
        u:icon("chest",cx,y+188,119)
        local waiting=heir and (heir.away and "Safe until the heir returns" or "Safe until the heir turns 12")
        u:text(waiting or "This keepsake rests in the chest",cx,y+273,25,B.sub,"serif","center",w)
    end
    B.line(u,cx,y+331,w)
    B.small(u,x,y+369,"NEXT IN LINE")
    if heir then
        local ok,note,route=K.ready(s,d.skill)
        person(a,heir,cx-42,y+434,w-84)
        B.button(a,"withdraw_heir",x+w-34,y+435,68,68,false,"x","plain")
        B.button(a,route or "pass_on",cx,y+521,w,62,note,route and "compass" or "handshake",(ok or route) and "green" or "muted")
    else
        u:text(p and "Choose a younger relative or apprentice." or "Give it to an adult in this village.",cx,y+422,22,B.sub,"regular",nil,w)
        B.button(a,"nominees",cx,y+506,w,73,p and "Name an heir" or "Choose a keeper","locket","green")
    end
    B.button(a,"inscription",cx,y+h-58,w,65,C.units(r.count,"keeper").." in the book","familytree","gold")
end
function M.keepsake(a)
    local s,u=a.s,a.ui
    local d=K.books[a.focus]
    local v=K.story(s,d.skill,a.tab)
    local r=K.get(s,d.skill)
    local x,y,w,h,cx=B.start(a,d.name,1094,668,d.icon,s.name)
    local left=w*.446
    local split=x+left+42
    u:rect(split,y+h*.552,1.7,h-129,B.edge)
    panel(a,d,v,x+25,y,left,h)
    if r then kept(a,d,r,split+26,y,x+w-split-58,h)
    else maker(a,d,v,split+26,y,x+w-split-58,h) end
    B.done(a)
end
function M.nominees(a)
    local s,u=a.s,a.ui
    local list,d=a.topic,K.books[a.focus]
    local r=K.get(s,d.skill)
    local title=r and (r.holder and "Choose an heir" or "Choose a keeper") or "Choose a maker"
    local x,y,w,h,cx=B.start(a,title,1072,657,d.icon,d.name)
    local tip=r and (r.holder and "A younger heir can take over at 12. Family comes first in this list." or "Each keeper can hold this just once.")
        or a.tab==1 and "A check marks homes that qualify today. Tap a portrait to learn more." or "Living near workplaces helps. Tap a portrait to learn more."
    u:text(tip,cx,y+117,22,B.sub,"regular","center",w-74)
    local first,last=B.pages(a,#list,5,cx,y+h-49,256)
    for i=first,last do
        local row=list[i]
        local p=row.p
        local yy=y+197+(i-first)*86
        local key="nominate:"..p.id
        local info="person:"..p.id
        u:rect(cx,yy,w-54,79,(B.down(a,key) or B.down(a,info)) and B.mid or B.base,1,10)
        u:icon(H.portrait(s,p),x+78,yy,74)
        u:text(p.name,x+134,yy-14,23,B.text,"bold","left",226)
        local note=row.link or (p.calling or p.skill)
        u:text(C.age(s,p).." yr   ·   "..note,x+134,yy+16,20,row.link and B.gold or B.sub,"regular","left",218)
        u:hit(info,x+198,yy,348,80)
        u:text(d.skill.."   "..floor(row.level).." / 100",x+381,yy-14,21,B.light,"bold","left",w-845)
        u:text(row.work and D.building[row.work].role or (p.home>0 and D.building[s.map.build[p.home].type].name or "No bed"),x+381,yy+16,20,B.sub,"regular","left",w-845)
        local n=row.reach
        u:icon(a.tab==1 and "people" or d.site,x+w-414,yy,56)
        u:text(C.units(n,a.tab==1 and "resident" or "workplace"),x+w-368,yy,22,n>0 and B.green or B.red,"bold","left",167)
        if row.match then u:icon("check",x+w-179,yy,34,B.green) end
        B.button(a,key,x+w-96,yy,101,62,false,r and "locket" or "handshake","green")
        u:hit(key,x+(w+329)/2,yy,w-390,80,nil,nil,"Choose "..p.name)
    end
    if #list==0 then
        u:icon("locket",cx,y+263,115)
        u:wrap("No eligible settler is free. Each person can be a maker, keeper or heir to one object at a time.",cx,y+375,w*.66,24,B.sub,"regular","center",4,31)
    end
    B.done(a)
end
function M.inscription(a)
    local s,u=a.s,a.ui
    local r=K.get(s,a.focus)
    local d=K.books[r.skill]
    local x,y,w,h,cx=B.start(a,d.name,1019,646,"familytree",C.units(r.count,"keeper"))
    local caption="Made in "..s.name.."   ·   "..C.date({day=r.pages[1].day})
    if r.count>12 then caption=caption.."   ·   Maker and 11 recent keepers" end
    u:text(caption,cx,y+119,23,B.gold,"serif","center",w-62)
    local first,last=B.pages(a,#r.pages,4,cx,y+h-47,249)
    for i=first,last do
        local row=r.pages[#r.pages+1-i]
        local yy=y+205+(i-first)*103
        local p
        for _,q in ipairs(s.people) do if H.id(s,q)==row.lineage then p=q;break end end
        local key=p and "person:"..p.id
        u:rect(cx,yy,w-55,95,key and B.down(a,key) and B.mid or B.base,1,10)
        u:icon(H.portrait(s,row),x+90,yy,88)
        u:text(row.name,x+156,yy-17,25,B.text,"bold","left",258)
        u:text("Age "..row.age.."   ·   "..row.reason,x+156,yy+17,21,B.gold,"regular","left",320)
        local line=row.link and row.link.." of "..row.after or row.after and "After "..row.after or "Original maker"
        u:text(line,x+w-103,yy-17,23,B.text,"bold","right",w-610)
        local period=C.date({day=row.day}).."   ·   "..(row.closed and C.units(row.closed-row.day,"day") or "Present")
        u:text(period,x+w-103,yy+17,20,B.sub,"regular","right",w-610)
        if key then
            u:icon("next",x+w-65,yy,26,B.gold)
            u:hit(key,cx,yy,w-55,96)
        end
    end
    B.done(a)
end
return M
