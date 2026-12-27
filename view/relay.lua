local G=require("sim.game")
local B=require("view.widgets")
local Atlas=require("view.atlas")
local R,D,C,H=G.realm,G.data,G.core,G.crossing
local min,max,floor=math.min,math.max,math.floor
local M={}
local art={"cart","folio","beacon","lantern"}
function M.court(a,x,y,w,h,cx)
    local s,u=a.s,a.ui
    local q=s.realm.journey
    local active=a.placeId or s.province
    local seats=H.invited(s,4)
    local mid=x+w*.491
    local left=x+32
    local width=mid-left-25
    u:text("Seats at the table",left,y+124,32,B.text,"serif","left",width-115)
    u:text(seats.." / 13",left+width,y+124,23,B.gold,"bold","right")
    for i,land in ipairs(R.lands) do
        local town=R.town(s,i)
        local stage=town and town.chapterwork.stage or 0
        local ix=(i-1)%5
        local row=floor((i-1)/5)
        local xx=left+width*(ix+.5+(row==2 and 1 or 0))/5
        local yy=y+215+row*105
        local lit=stage==6
        local first=active==i
        u:box("coinback",xx,yy,91,91,first and B.gold or lit and B.green or B.edge)
        u:box("coinback",xx,yy,first and 83 or 87,first and 83 or 87,first and "604729" or lit and B.leaf or B.ink)
        u:icon(D.monuments[i],xx,yy-2,73,town and "FFFFFF" or "839396")
        u:box("coinback",xx+29,yy+30,31,31,B.dark)
        if lit or not town then u:icon(lit and "star" or "lock",xx+29,yy+30,20,lit and B.gold or B.dull)
        else u:text(stage,xx+29,yy+30,19,B.text,"bold") end
        u:hit("seat:"..i,xx,yy,width*.195,99)
    end
    local town=R.town(s,active)
    local stage=town and town.chapterwork.stage
    u:text(R.name(s,active),left,y+506,29,B.light,"serif","left",width)
    local status=not town and "Awaiting settlers" or town.over and "Needs a relief party" or stage==6 and "High council seat" or "Civic chapters   "..stage.." / 6"
    u:text(status,left,y+548,21,B.paper,"bold","left",width)
    B.button(a,active==s.province and "projects" or "land:"..active,left+width*.5,y+h-62,width,65,active==s.province and "Civic chapters" or "Show on map",active==s.province and "scroll" or "compass","green")
    u:rect(mid,y+370,1.5,528,B.edge)
    local rx=mid+29
    local rw=x+w-rx-31
    u:text("Lantern relay",rx,y+124,32,B.text,"serif","left")
    for i,t in ipairs(H.trips) do
        local yy=y+211+(i-1)*106
        local ready=H.ready(s,i)
        local best=H.record(s,i)
        local k=q and q.trip==i and "resume_relay" or "journey:"..i
        local n=H.invited(s,i)
        local info=best and ("Best circuit    "..best.days.." days") or
            (n>=t.stops and (t.stops.." stops   ·   "..n.." eligible towns") or (n.." / "..t.stops.." towns at chapter "..t.rank))
        if q and q.trip==i then info="Resume  ·  "..#q.route.." / "..t.stops.." towns" end
        B.card(u,rx+rw/2,yy,rw,95,B.down(a,k) and B.mid or B.base,(q and q.trip==i or ready) and B.gold or B.edge)
        u:icon(art[i],rx+55,yy,62)
        u:text(t.name,rx+109,yy-17,24,B.light,"bold","left",rw-160)
        u:text(info,rx+109,yy+18,19,best and B.green or B.sub,"regular","left",rw-160)
        u:icon("next",rx+rw-32,yy,24,B.gold)
        u:hit(k,rx+rw/2,yy,rw,99)
    end
    if s.realm.returned then
        B.button(a,"homecoming",rx+rw/2,y+h-60,rw,59,"First homecoming","lantern","gold")
    else
        u:wrap("Each town earns its seat in chapter six. A shorter relay can start with three towns at chapter two.",rx,y+606,rw,19,B.sub,"regular","left",2,22)
    end
end
function M.journey(a)
    local u,s=a.ui,a.s
    local i=a.circuit
    local t=H.trips[i]
    local x,y,w,h,cx=B.start(a,t.name,1027,640,"lantern","LANTERN RELAY")
    local left=x+42
    local wide=w*.429
    local right=left+wide+45
    local rw=x+w-right-44
    local m=left+wide/2
    u:icon(art[i],m,y+197,184)
    u:wrap(t.story,left,y+340,wide,24,B.text,"regular","left",5,28)
    u:wrap(t.merit,left,y+480,wide,22,B.gold,"bold","left",3,26)
    u:rect(right-24,y+315,1.5,419,B.edge)
    B.small(u,right,y+123,"FROM "..s.name:upper())
    u:text(t.stops.." towns in "..t.limit.." days",right,y+171,30,B.light,"serif","left",rw)
    u:wrap("Visit "..t.stops.." different towns at civic chapter "..t.rank.." or later, including this one. Return to your starting point before time runs out.",right,y+223,rw,21,B.paper,"regular","left",4,24)
    u:wrap("Change pace at each stop. Dash saves days, Forage saves food and Shelter saves fuel. Towns stay paused on the road.",right,y+342,rw,21,B.sub,"regular","left",4,24)
    B.small(u,right,y+448,"SUPPLIES TO TAKE")
    B.cost(u,t.cost,right,y+495,rw,31,s)
    local ok,why=H.ready(s,i)
    B.button(a,s.realm.journey and "resume_relay" or "relay_help",m,y+h-59,wide,65,s.realm.journey and "Resume relay" or "Road rules","scroll")
    B.button(a,"launch",right+rw/2,y+h-59,rw,65,ok and "Set out" or why,ok and "cart" or "lock",ok and "gold" or "muted")
    B.done(a)
end
function M.relay_help(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Road rules",962,621,"scroll")
    local rows={
        {"lantern","Light a circuit","Start from any eligible town. Tap gold destinations. The cart follows open passes and only stamps a stop where it rests."},
        {"compass","Track the light","Your lantern marks the party. Green means visited. The little house marks home. Return there for the final leg."},
        {"food","Read the weather","Dash saves time. Forage saves food. Shelter saves fuel. Each cost turns green at its lowest and red if you fall short."},
        {"ale","Seek your hosts","Each stop offers supplies or a shortcut. A shortcut can trim days from the journey. You can resupply twice for 16 days each."},
        {"home","Come home safe","Leave the map and resume anytime. If you turn back, the party gets home safely. The supplies you spent are gone."}
    }
    for i,row in ipairs(rows) do
        local yy=y+131+(i-1)*104
        u:icon(row[1],x+80,yy+3,64)
        u:text(row[2],x+142,yy-27,23,B.gold,"bold","left")
        u:wrap(row[3],x+142,yy+6,w-196,21,B.text,"regular","left",3,24)
    end
    B.done(a)
end
local function cargo(u,q,x,y,w)
    local left=H.trips[q.trip].limit-q.days
    for i,p in ipairs({{"food",q.meals,"rations"},{"firewood",q.fuel,"fuel"},{"clock",left,"days left"}}) do
        local xx=x+(i-1)*w/3
        u:rect(xx+w/6,y,w/3-5,65,B.ink,1,10)
        u:icon(p[1],xx+30,y,40)
        u:text(p[2],xx+59,y-10,23,p[2]<12 and B.red or B.text,"bold","left")
        u:text(p[3],xx+59,y+15,17,B.sub,"regular","left")
    end
end
local function reception(a,q,x,y,w)
    local u=a.ui
    local story=H.hosts[q.at]
    u:text(R.name(a.s,q.at),x,y+14,32,B.light,"serif","left",w)
    u:wrap(story[1],x,y+68,w,22,B.text,"regular","left",4,26)
    B.small(u,x,y+191,"CHOOSE A GIFT")
    for n=1,2 do
        local g=story[1+n]
        local yy=y+256+(n-1)*99
        local key="gift:"..n
        B.card(u,x+w*.5,yy,w,87,B.down(a,key) and B.mid or B.base,B.brass)
        u:icon(g.time>0 and "chart" or g.meals>=g.fuel and "bread" or "heat",x+49,yy,54)
        u:text(g.name,x+100,yy-17,23,B.text,"bold","left",w-135)
        local items={}
        if g.meals>0 then items[#items+1]="+"..g.meals.." rations" end
        if g.fuel>0 then items[#items+1]="+"..g.fuel.." fuel" end
        if g.time>0 then items[#items+1]="Save "..g.time.." days" end
        u:text(table.concat(items,"  ·  "),x+100,yy+18,20,B.green,"regular","left",w-132)
        u:hit(key,x+w*.5,yy,w,93)
    end
end
-- With no resupply left, a blocked return can still be saved by changing
-- pace. Quote the same weather and costs the party will actually face.
local function advice(s,q,ok)
    if not H.home(q) then return "Compare paces and leave supplies for the way home.",B.sub end
    if ok then return "This pace will get the party home in time.",B.green end
    local fastest
    for i,pace in ipairs(H.paces) do
        local possible,_,leg=H.leg(s,q.origin,i)
        if possible then return pace.name.." gets you home in "..C.units(leg.days,"day")..".",B.green end
        if leg then fastest=min(fastest or leg.days,leg.days) end
    end
    if not fastest then return "The pass home is closed.",B.red end
    local left=H.trips[q.trip].limit-q.days
    if fastest>left then
        return "Fastest way home   "..C.units(fastest,"day").."   ·   "..C.units(left,"day").." left",B.red
    end
    return "No pace gets you home with these supplies.",B.red
end
-- Switching pace shouldn't require remembering three prices from the
-- last tab. Use the exact same route quote as departure for every card.
local function options(a,q,id,x,y,w,selected)
    local s,u=a.s,a.ui
    local offers={}
    local fields={"meals","fuel","days"}
    local icons={"food","firewood","clock"}
    local have={q.meals,q.fuel,H.trips[q.trip].limit-q.days}
    local low={}
    for i=1,#H.paces do
        local leg=selected
        if i~=a.pace then leg=select(3,H.leg(s,id,i)) end
        offers[i]=leg
        for j,f in ipairs(fields) do
            low[j]=min(low[j] or leg[f],leg[f])
        end
    end
    local width=w/2-5
    for i,p in ipairs(H.paces) do
        local key="pace:"..i
        local offer=offers[i]
        local chosen=a.pace==i
        local xx=x+((i-1)%2)*(width+10)
        local yy=y+floor((i-1)/2)*88
        local edge=chosen and B.gold or B.edge
        local base=(B.down(a,key) or chosen) and B.mid or B.base
        B.card(u,xx+width/2,yy,width,81,base,edge)
        u:text(p.name,xx+15,yy-17,21,B.text,"bold","left",width-65)
        if chosen then u:icon("check",xx+width-24,yy-17,27,B.gold) end
        for j,f in ipairs(fields) do
            local n=offer[f]
            local tint=n>have[j] and B.red or n==low[j] and B.green or B.sub
            local px=xx+width/3*(j-.5)
            u:icon(icons[j],px-17,yy+16,28)
            u:text("−"..n,px+13,yy+16,19,tint,"bold",nil,width/3-31)
        end
        u:hit(key,xx+width/2,yy,width,84)
    end
end
local function choice(a,q,x,y,w,ok,why,leg)
    local u,s=a.ui,a.s
    local id=a.stopId
    local cx=x+w*.5
    local label=R.name(s,q.at).."  to  "..R.name(s,id)
    u:text(label,x,y+8,27,B.light,"serif","left",w-66)
    B.button(a,"relay_help",x+w-27,y+8,51,53,false,"help","plain")
    if leg then
        local count=#leg.path-2
        local road=count==0 and "Direct road" or "Via "..R.name(s,leg.path[2])..(count>1 and "  +"..(count-1) or "")
        u:text(leg.sky.."   ·   "..road,x,y+52,20,B.aqua,"bold","left",w)
    else
        u:text(why,x,y+52,21,B.red,"bold","left",w)
    end
    if leg then
        options(a,q,id,x,y+114,w,leg)
    else
        u:text(H.home(q) and "Head for the little house" or "Tap a gold destination",cx,y+176,22,B.sub)
    end
    B.button(a,"advance_relay",cx,y+289,w,65,ok and (H.home(q) and "Bring the light home" or "Travel to "..R.name(s,id)) or (leg and why or "Choose a destination"),"cart",ok and "gold" or "muted")
    local can,reason=H.can_rest(s)
    if can then
        B.button(a,"rest_relay",cx-w*.224,y+365,w*.536,60,"Resupply · 16 days","food")
        u:text("Resupply adds 13 rations and 13 fuel.  "..(2-q.waits).." left.",cx,y+422,19,B.sub,"regular",nil,w)
    else
        u:icon("clock",x+26,y+365,37)
        u:text(reason,x+56,y+365,21,B.dull,"bold","left",w*.54-62)
        local note,ink=advice(s,q,ok)
        u:text(note,cx,y+422,19,ink,"regular",nil,w)
    end
    B.button(a,"retire_relay",cx+w*.276,y+365,w*.418,60,"Turn back","back")
end
function M.relay(a)
    local u,s=a.ui,a.s
    local q=s.realm.journey
    local t=H.trips[q.trip]
    local x,y,w,h,cx=B.start(a,t.name,1119,678,"lantern",#q.route.." / "..t.stops.." STOPS")
    local d=min(w*.499,h-134)
    local rx=x+d+64
    local rw=x+w-rx-30
    local ok,why,leg=H.leg(s,a.stopId,a.pace)
    local prev=a.placeId
    a.placeId=q.pending and q.at or a.stopId
    Atlas.draw(a,x+30,y+106,d,q,leg and leg.path)
    a.placeId=prev
    cargo(u,q,rx,y+136,rw)
    if q.pending then reception(a,q,rx,y+214,rw)
    else choice(a,q,rx,y+213,rw,ok,why,leg) end
    B.done(a)
end
function M.relay_result(a)
    local s,u=a.s,a.ui
    local q=s.realm.lastcrossing
    local t=H.trips[q.trip]
    local x,y,w,h,cx=B.start(a,t.name,868,605,"lantern","HOME AGAIN")
    u:icon(art[q.trip],cx,y+208,187)
    u:text("A light in every window",cx,y+340,36,B.light,"serif","center",w-94)
    u:text(#q.legs.." towns   ·   "..q.days.." days   ·   "..q.meals.." rations left   ·   "..q.fuel.." fuel left",cx,y+403,22,B.text,"bold",nil,w-100)
    u:wrap(t.merit,cx,y+458,w-133,22,B.green,"regular","center",2,26)
    B.button(a,"high",cx,y+h-58,407,69,"High council","scroll","gold")
    B.done(a)
end
function M.homecoming(a)
    local u,record=a.ui,a.topic
    local w,h=u.w,u.h
    local z=max(w*.5,h)
    u:box("homecoming",w*.5,h*.5,z*2,z)
    u:box("shade",w*.304,h*.5,w*.757,h,"23110B",.71)
    u:hit("panel",w*.5,h*.5,w,h,"noop")
    local cx=max(w*.244,u.pad+258)
    local y=h*.5
    u:box("crest",cx,y-263,189,65,B.bronze)
    u:text("The Long Return",cx,y-178,59,B.cream,"serif","center",503)
    u:box("ornament",cx,y-122,390,29,B.bronze)
    u:wrap("On the night they came over the ridge, a child held a candle to the glass. In every valley a window answered.",cx,y-56,469,26,B.cream,"serif","center",5,34)
    u:text("THIRTEEN TOWNS   ·   "..record.people.." PEOPLE",cx,y+105,20,B.bronze,"bold","center",465)
    u:text(record.age.." winters together   ·   "..record.days.." days on the road",cx,y+147,22,B.cream,"regular",nil,485)
    B.button(a,"leave_relay",cx,y+244,404,72,"Keep playing","play","gold")
end
return M
