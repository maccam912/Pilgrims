local G=require("sim.game")
local B=require("view.widgets")
local F,E,W,D,C=G.crops,G.work,G.world,G.data,G.core
local M={}
local min,max,floor,ceil=math.min,math.max,math.floor,math.ceil
local function status(s,b)
    local wait=E.block(s,b)
    if wait then return wait end
    if b.staff==0 then return "Needs workers" end
    if b.type=="orchard" then return s.day%96<48 and "Tending" or "Picking" end
    return b.sown<1 and "Sowing" or "Reaping"
end
local function meter(s,b)
    if b.type=="orchard" then return s.day%96<48 and b.care/9 or b.harvest end
    if F.sowing_days(s,b)==0 then return 0 end
    return b.sown<1 and b.sown or b.growth<1 and b.growth or b.harvest
end
local function sowing_note(s,b,left,risk)
    local time=C.units(left,"day").." to finish sowing"
    if not risk then return time.."   ·   By Summer 12" end
    if b.want==0 then return time..". Resume work." end
    if b.staff<b.want then return time..(b.priority and ". Free a worker." or ". Star this field.") end
    if b.want<D.building.field.jobs then return time..". Add a farmer." end
    return time..(s.stock.tools<1 and ". Supply tools." or "   ·   Full crew")
end
local function land(a,x,y,w,k)
    local s,u=a.s,a.ui
    local b=s.map.build[k]
    local id=F.id(b)
    local field=b.type=="field"
    local r=F.risk(s,b)
    local mid=x+w/2
    local state=status(s,b)
    local name=D.item[id].name
    u:figure(B.source(b.type,id),x+76,y+171,131)
    u:text(name,x+155,y+139,32,B.light,"serif","left",w-236)
    u:text(state,x+155,y+181,21,r and B.red or B.text,"bold","left",w-243)
    B.progress(u,x+155+(w-233)/2,y+217,w-233,13,meter(s,b),B.green)
    B.button(a,"look:"..k,x+w-39,y+171,72,76,"View","target","plain")
    B.line(u,mid,y+260,w)
    local sow=F.sowing_days(s,b)
    if not field and s.day%96<48 then
        local apples=F.estimate(s,b)
        if b.care<9 then
            B.choices(u,x+6,y+298,"Current care / full care",apples.." / "..F.estimate(s,b,true).." apples",w-12)
        else
            B.choices(u,x+6,y+298,"Autumn estimate",apples.." apples",w-12)
        end
    elseif sow==0 then
        B.choices(u,x+6,y+298,"This year","No crop",w-12)
    else
        B.choices(u,x+6,y+298,"Picked / estimate",F.picked(b).." / "..F.estimate(s,b),w-12)
    end
    local bonus=F.bonus(s,b)
    local q=floor((b.quality or 1)*100+.5).."%"
    if bonus>0 then q=q.."   ·   +"..bonus.."%" end
    B.choices(u,x+6,y+336,bonus>0 and "Fertility  ·  Rotation" or "Fertility",q,w-12)
    local last=b.past and C.amount(b.past_crop,b.past) or "No record"
    B.choices(u,x+6,y+374,"Last year",last,w-12)
    B.line(u,mid,y+411,w)
    local _,walk=W.depot(s,b.k)
    local note=string.format("%.1f days to storage",walk/12)
    local rem=72-s.day%96
    if sow and sow>0 then note=sowing_note(s,b,sow,r)
    elseif sow==0 then note="Next spring   ·   "..D.item[b.next_crop].name
    elseif r then note=C.units(rem,"day").." to frost. Check workers and storage."
    elseif b.type=="field" and b.growth>=1 and b.harvest<1 and rem>0 then note=C.units(rem,"day").." to frost   ·   "..note
    elseif b.type=="orchard" and b.care<9 and s.day%96<48 then note="Tend in summer for more apples in autumn."
    elseif field then note="Next sowing   ·   "..D.item[F.prepare(s,b)[1]].name end
    u:text(note,mid,y+452,21,r and B.red or B.sub,"bold",nil,w-10)
    u:text("Workers",x+10,y+523,23,B.text,"bold","left",w-341)
    B.button(a,"minus:"..k,x+w-287,y+523,71,61,false,"minus",b.want==0 and "muted" or nil)
    u:text(b.want.." / "..D.building[b.type].jobs,x+w-205,y+523,23,B.text,"bold")
    B.button(a,"plus:"..k,x+w-123,y+523,71,61,false,"plus",b.want==D.building[b.type].jobs and "muted" or nil)
    B.button(a,"star:"..k,x+w-39,y+523,71,61,false,"star",b.priority and "gold" or nil)
    B.button(a,"supply:"..id,x+w*.235,y+610,w*.458,69,"Supply",id,"green",k)
    if field then
        B.button(a,"schedule:"..k,x+w*.744,y+610,w*.493,69,"Planting plan","field","gold")
    else
        B.button(a,"browse:hives",x+w*.744,y+610,w*.493,69,"Bee yard","hives","gold")
    end
end
function M.farms(a)
    local u,s=a.ui,a.s
    local entry=a.topic and s.journal[a.topic]
    local rows=F.plots(s,a.topic)
    local x,y,w,h,cx=B.start(a,"Farm book",1130,678,"field",entry and C.date(entry) or C.date(s))
    local width=w/2-57
    local l=x+33
    local mid=l+width/2
    if #rows==0 then
        u:figure("field",cx-100,y+249,201)
        u:figure("orchard",cx+106,y+249,201)
        u:wrap("Plant in spring. Finish sowing roots, grain or flax by Summer 12. Tend fruit trees in summer and bring the apples home before frost.",cx,y+401,w-339,25,B.sub,"regular","center",3,32)
        B.button(a,"browse:field",cx-169,y+580,313,71,"Plant a field","field","gold")
        B.button(a,"browse:orchard",cx+169,y+580,313,71,"Orchard","orchard","green")
        B.done(a);return
    end
    u:rect(cx,y+366,2,h-142,B.edge,.86)
    if entry then
        u:wrap(entry.text,mid,y+117,width-5,22,B.light,"bold","center",2,26)
    else
        u:text(C.units(W.count(s,"field"),"field").."   ·   "..C.units(W.count(s,"orchard"),"orchard"),mid,y+116,25,B.light,"serif")
        local remaining=72-s.day%96
        u:text(remaining>0 and C.units(remaining,"day").." until frost" or C.units(remaining+24,"day").." until spring",mid,y+152,20,B.sub)
    end
    local first,last=B.pages(a,#rows,5,mid,y+610,entry and 217 or 320)
    if #rows<=5 and not entry then
        u:text("Select a plot to manage it",mid,y+610,21,B.sub)
    end
    if entry then
        B.button(a,"all_plots",l+45,y+611,83,66,false,"field","green")
    end
    local current=first
    for i=first,last do if rows[i].k==a.focus then current=i end end
    a.focus=rows[current].k
    for i=first,last do
        local row=rows[i]
        local b,k=row.site,row.k
        local id=b and F.id(b) or entry.crop
        local yy=y+219+(i-first)*80
        local key="plot:"..k
        local xx,zy=W.xy(k)
        local risk=b and F.risk(s,b)
        local col=i==current or B.down(a,key)
        B.card(u,mid,yy,width,75,col and B.mid or B.base,col and B.gold or B.edge)
        u:icon(id,l+42,yy,59)
        u:text(D.item[id].name,l+85,yy-15,23,B.text,"bold","left",width-249)
        local label=b and status(s,b) or "Plot removed"
        u:text(label,l+85,yy+16,20,risk and B.red or B.sub,"regular","left",width-215)
        u:text(xx..", "..zy,l+width-25,yy-16,18,B.dull,"regular","right")
        if risk then u:icon("alert",l+width-140,yy-10,34,B.red) end
        if b then B.progress(u,l+width-70,yy+17,92,12,meter(s,b),B.green) end
        u:hit(key,mid,yy,width,77)
    end
    local selected=rows[current]
    if selected.site then land(a,cx+25,y,width,selected.k)
    else
        u:text("This plot has been cleared.",cx+width/2+22,y+274,23,B.sub)
        B.button(a,"goto:"..selected.k,cx+width/2+22,y+386,261,69,"Map","tool_map")
    end
    B.done(a)
end
function M.schedule(a)
    local u,s=a.ui,a.s
    local b=s.map.build[a.focus]
    local plan=a.topic
    local unlocked=s.tech.rotation
    local x,y,w,h,cx=B.start(a,"Planting plan",1030,661,"field",s.name)
    local step=(w-83)/3
    local now=F.open(s,b)
    local start=C.year(s)+(now and 0 or 1)
    local tip=now and "Choose this year’s crop. Finish sowing by Summer 12."
        or F.sowing_days(s,b)==0 and "Sowing is closed. Plan next spring’s crop."
        or "Your changes take effect next spring."
    u:text(tip,cx,y+125,24,B.text,"bold")
    for i,id in ipairs(plan) do
        local xx=cx+(i-2)*step
        local key="cycle_crop:"..i
        local enabled=unlocked or i==1
        B.card(u,xx,y+302,step-24,267,B.down(a,key) and B.mid or B.base,enabled and B.gold or B.edge)
        local season=now and i==1 and D.seasons[C.season(s)] or "Spring"
        u:text(season.."  ·  "..(start+i-1),xx,y+204,22,B.sub,"bold",nil,step-56)
        u:figure(B.source("field",id),xx,y+289,155)
        u:icon(id,xx+58,y+323,59)
        u:text(D.item[id].name,xx-(enabled and 15 or 0),y+390,26,B.light,"serif",nil,step-141)
        if enabled then
            u:icon("loop",xx+step*.31,y+389,32,B.gold)
            u:hit(key,xx,y+302,step-18,269,nil,nil,"Change crop")
        end
    end
    local text=unlocked and "Tap a plot to change its crop. The sequence repeats. Alternating crops raises the bonus from 25% to 35%, or 40% for three different crops."
        or "Tap the first plot to change every year. Learn Crop rotation for a repeating mix of crops and more food from each field."
    u:wrap(text,cx,y+479,w-128,21,B.sub,"regular","center",3,26)
    local mass=W.count(s,"field")>1
    if not unlocked then B.button(a,"examine:rotation",cx-w*.227,y+h-64,w*.421,70,"Crop rotation","book")
    elseif mass then B.button(a,"stagger",cx-w*.227,y+h-64,w*.421,70,"Stagger all fields","loop","green") end
    B.button(a,"plant",cx+(unlocked and not mass and 0 or w*.227),y+h-64,w*.421,70,"Set this field","check","gold")
    B.done(a)
end
return M
