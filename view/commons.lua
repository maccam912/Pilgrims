local G=require("sim.game")
local Q,D,C=G.commons,G.data,G.core
local B=require("view.widgets")
local floor,min=math.floor,math.min
local M={}
local function status(s,i)
    local r=Q.read(s,i)
    local run=r.running
    if run then
        if run.mode==3 then return "Outside crew hired",B.green end
        if run.done>=run.goal then return "Rounds complete",B.green end
        return run.staff.." / "..run.crew.." on duty",run.staff>0 and B.aqua or B.gold
    end
    if r.reason then return r.reason,B.red end
    return "No service this season",B.sub
end
local function side(a,x,y,w)
    local u,s=a.ui,a.s
    for i,office in ipairs(Q.offices) do
        local active=i==a.tab
        local yy=y+54+(i-1)*119
        local enabled=Q.available(s,i)
        local id="office:"..i
        B.card(u,x+w/2,yy,w,108,active and B.mid or B.base,active and B.gold or B.edge)
        u:icon(office.icon,x+52,yy-4,72,enabled and "FFFFFF" or B.dull)
        u:text(office.name,x+104,yy-22,23,active and B.light or B.text,"bold","left",w-141)
        if not enabled then
            local text=s.chapterwork.stage<1 and "First civic chapter" or office.years.." prosperous years"
            u:text(text,x+104,yy+17,20,B.sub,"regular","left",w-146)
            u:icon("lock",x+w-30,yy+14,23,B.dull)
        else
            local note,col=status(s,i)
            u:text(note,x+104,yy+11,19,col,"regular","left",w-124)
            B.progress(u,x+w*.5+36,yy+35,w-138,9,Q.pct(s,i),B.green)
        end
        u:hit(id,x+w/2,yy,w+3,115)
    end
end
function M.commons(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"The commons",1110,678,"hall",floor(s.stock.coin).." SILVER")
    local i=a.tab or 1
    local r=Q.read(s,i)
    local office=Q.offices[i]
    local selected=a.funding or r.mode
    local nextplan=a.service or r.plan
    local benefit=office.choices[nextplan]
    local cw=w*.358
    side(a,x+28,y+105,cw)
    local left=x+cw+56
    local width=x+w-left-33
    local mx=left+.5*width
    local last=r.last and office.choices[r.last]
    local description={pace={16,"travel"},raise={45,"building"},meal={-12,"food use"},feast={8,"morale"},
        learn={85,"learning"},credit={24,"rewards"},hearth={-22,"fuel use"},care={100,"recovery"}}
    local credit="None yet"
    if last and r.credit>0 then
        local d=description[last.id]
        local n=floor(d[1]*r.credit+.5)
        credit=last.name.."   "..(n>=0 and "+" or "")..n..(last.id=="feast" and " " or "% ")..d[2]
    end
    B.small(u,left,y+116,"IN EFFECT")
    u:text(credit,left+width,y+116,22,r.credit>0 and B.green or B.sub,"bold","right",width-143)
    B.line(u,mx,y+147,width)
    local season=C.season(s)%4+1
    local nextseason=D.seasons[season]
    local remaining=24-s.day%24
    u:text(nextseason.." budget",left,y+182,29,B.light,"serif","left",width*.59)
    u:text("In "..C.units(remaining,"day"),left+width,y+183,19,B.gold,"bold","right")
    local active=Q.available(s,i)
    B.tabs(a,{office.choices[1].name,office.choices[2].name},"service",nextplan,mx,y+238,width,63)
    u:icon(benefit.icon,left+30,y+312,53)
    u:wrap(benefit.text,left+73,y+299,width-79,21,B.paper,"regular","left",3,24)
    B.tabs(a,Q.modes,"funding",selected,mx,y+385,width,62)
    local cost,crew=Q.quote(s,i,selected,season)
    local ok,why=Q.check(s,i,selected,season)
    if selected==1 then
        u:wrap("Closed services cost nothing. As a town grows, residents expect regular service. Unmet needs lower morale.",left,y+457,width,21,B.sub,"regular","left",4,25)
    else
        u:text("Estimate",left,y+449,20,B.gold,"bold","left")
        B.cost(u,cost,mx+69,y+449,width-149,37,s,true)
        local info=selected==2 and "Up to "..crew.." spare workers visit sites. Your next benefit depends on how many rounds they finish." or "An outside team brings its own supplies. You receive the full benefit the following season."
        u:wrap(info,left,y+497,width,21,B.sub,"regular","left",3,25)
    end
    if active and not ok then u:text(why,left,y+565,19,B.red,"bold","left",width) end
    local by=y+h-56
    local dirty=(nextplan~=r.plan or selected~=r.mode)
    B.button(a,"budget",x+28+cw*.5,by,cw,62,"Season accounts","book")
    local label=dirty and "Set recurring budget" or (r.mode==1 and "No funding planned" or "Budget saved")
    if not active then label="View civic chapters" end
    B.button(a,active and "save_budget" or "projects",mx,by,width,62,label,active and "check" or "scroll",active and dirty and "gold" or "green")
    B.done(a)
end
function M.budget(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"Season accounts",1016,655,"coin",C.date(s))
    local now,nextsum=0,0
    local nextseason=C.season(s)%4+1
    for i,col in ipairs({"Service","Paid","Rounds","Next plan","Estimate"}) do
        local xx=x+w*({.049,.343,.485,.691,.89})[i]
        u:text(col,xx,y+122,20,B.gold,"bold",i==1 and "left" or "center")
    end
    for i,v in ipairs(Q.offices) do
        local r=Q.read(s,i)
        local done=r.running and r.running.cost.coin or 0
        local due=Q.quote(s,i,r.mode,nextseason).coin or 0
        local yy=y+189+(i-1)*70
        u:rect(cx,yy,w-53,62,B.base,1,10)
        u:icon(v.icon,x+66,yy,43)
        u:text(v.name,x+98,yy,21,B.text,"bold","left",w*.19)
        u:text(done,x+w*.343,yy,22,B.paper,"bold")
        u:text(floor(Q.pct(s,i)*100).."%",x+w*.485,yy,22,B.paper,"bold")
        u:text(Q.available(s,i) and Q.modes[r.mode] or "Locked",x+w*.691,yy,22,B.sub,"bold")
        u:text(due,x+w*.89,yy,22,B.paper,"bold")
        now=now+done;nextsum=nextsum+due
    end
    local bonus=Q.morale(s)
    u:text("Spent "..now.." silver    ·    Next season about "..nextsum.." silver    ·    Morale "..(bonus>0 and "+" or "")..bonus,cx,y+474,22,B.gold,"bold","center",w-98)
    u:wrap("Bills grow with the town. Crews draw on stores and silver above your reserves before merchants arrive. A missed payment skips one season.",cx,y+520,w-123,20,B.sub,"regular","center",3,23)
    B.button(a,"instructions:coin",cx,y+h-46,361,60,"Reserve silver","coin","green")
    B.done(a)
end
return M
