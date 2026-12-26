local G=require("sim.game")
local R,D,C,W=G.realm,G.data,G.core,G.world
local B=require("view.widgets")
local M={}
local floor,min,max=math.floor,math.min,math.max
local function route_map(a,left,top,d)
    local u,s=a.ui,a.s
    local function at(id)
        local land=R.lands[id]
        return left+land.x*d*.01,top+land.y*d*.01
    end
    B.card(u,left+d/2,top+d/2,d+10,d+10,B.dark,B.brass)
    u:box("atlas",left+d/2,top+d/2,d,d)
    u:rect(left+d/2,top+d/2,d,d,"0A201E",.19)
    for _,pair in ipairs(R.links) do
        local p,q=unpack(pair)
        local x0,y0=at(p);local x1,y1=at(q)
        local active=R.town(s,p) and R.town(s,q)
        local n=math.ceil(math.sqrt((x1-x0)^2+(y1-y0)^2)/13)
        for j=1,n-1 do
            local t=j/n
            local x,y=x0*(1-t)+x1*t,y0*(1-t)+y1*t
            u:box("coinback",x,y,8,8,"34291A",.71)
            u:box("coinback",x,y,active and 6 or 4,active and 6 or 4,active and "FFF4A1" or "FFE5B6")
        end
    end
    for i,land in ipairs(R.lands) do
        local x,y=at(i)
        local town,open=R.town(s,i),R.open(s,i)
        local active=i==a.placeId
        local color=town and (town.over and B.red or i==s.province and B.gold or B.green) or open and B.aqua or B.dull
        local r=active and 69 or town and 59 or 53
        u:box("coinback",x,y+4,r+4,r+4,B.dark,.68)
        u:box("coinback",x,y,r,r,active and B.light or color)
        u:box("coinback",x,y,r-6,r-6,i==s.province and "624027" or B.ink)
        u:icon(land.icon,x,y,r*.71,"FFFFFF",open and 1 or .61)
        if town or not open then
            u:box("coinback",x+r*.35,y+r*.33,26,26,B.dark)
            u:icon(town and (town.over and "alert" or i==s.province and "home" or "check") or "lock",
                   x+r*.35,y+r*.33,19,color)
        end
        u:hit("land:"..i,x,y,max(68,r),max(68,r))
    end
end
local function town_card(a,x,y,w,h)
    local u,s,id=a.ui,a.s,a.placeId
    local land=R.lands[id]
    local town=R.town(s,id)
    local cx=x+w/2
    local ring=R.gates[land.ring]
    local here=id==s.province
    local title=town and (here and "YOU ARE HERE" or town.over and "HEARTH GONE DARK" or "SETTLED") or ring.title:upper()
    u:text(title,x,y+12,18,town and town.over and B.red or B.gold,"bold","left")
    u:text(R.name(s,id),x,y+56,40,B.light,"serif","left",w-100)
    u:icon(land.icon,x+w-44,y+43,84)
    u:text(land.motto,x,y+99,23,land.color,"bold","left",w-7)
    B.line(u,cx,y+125,w)
    if town then
        u:text(C.date(town).."   ·   "..D.climates[town.region].name,x,y+157,22,B.text,"bold","left",w)
        for i,box in ipairs({{"people",#town.people},{"food",floor(C.food(town))},{"firewood",floor(town.stock.firewood)},{"heart",floor(town.mood).."%"} }) do
            local xx=x+(i-1)*w*.25
            u:icon(box[1],xx+18,y+211,35)
            u:text(box[2],xx+41,y+211,23,B.text,"bold","left",w*.25-43)
        end
        u:wrap(land.purpose,x,y+270,w,22,B.sub,"regular","left",3,27)
        if town.over then
            u:wrap("Bring in fresh settlers to reopen these buildings. Existing supplies and discoveries stay here.",x,y+365,w,21,B.red,"regular","left",3,25)
        elseif not here then
            local days=R.route(s,id)
            u:text((days and days.." travel days" or "Pass closed").."   ·   Calendar paused",x,y+365,21,B.aqua,"bold","left",w)
            local pending=0
            for _,f in ipairs(s.realm.freight) do if f.to==id then pending=pending+1 end end
            u:text(pending>0 and C.units(pending,"shipment").." bound for this town" or "Visit to resume the local calendar.",x,y+409,20,B.sub,"regular","left",w)
        else
            u:text(C.units(town.chapterwork.years,"prosperous year").."   ·   "..C.units(town.chapterwork.loads,"cargo","cargoes").." received",x,y+365,21,B.green,"bold","left",w)
            u:text("Choose a destination on the painted map.",x,y+409,20,B.sub,"regular","left",w)
        end
    else
        u:wrap(land.text,x,y+156,w,21,B.text,"regular","left",3,25)
        u:wrap(land.purpose,x,y+244,w,20,B.aqua,"bold","left",3,23)
        local req=R.requirements(s,id)
        for i,r in ipairs(req) do
            local yy=y+315+(i-1)*30
            local col=r.ok and B.green or B.sub
            u:icon(r.ok and "check" or "lock",x+12,yy,21,col)
            u:text(r.label,x+36,yy,20,col,"regular","left",w-153)
            u:text(r.have.." / "..r.need,x+w-5,yy,20,col,"bold","right",110)
        end
    end
    if here then
        B.button(a,"roadguide",x+w*.246,y+h-37,w*.474,72,"Road guide","scroll","green")
        B.button(a,"projects",x+w*.756,y+h-37,w*.468,72,"Chapters",D.monuments[s.province],"gold")
    elseif town and not town.over then
        if s.over then B.button(a,"visit",cx,y+h-37,w,72,"Visit town","home","gold")
        else
            B.button(a,"wagon",x+w*.244,y+h-37,w*.476,72,"Send cargo","cart","green")
            B.button(a,"visit",x+w*.752,y+h-37,w*.476,72,"Visit","home","gold")
        end
    else
        local open=R.open(s,id) and not s.over
        B.button(a,"party",cx,y+h-37,w,72,town and "Plan relief" or open and "Plan expedition" or "Check requirements","chart",open and "gold" or nil)
    end
end
local function traffic(a,x,y,w,h,cx,history)
    local s,u=a.s,a.ui
    local list=history and s.realm.history or s.realm.freight
    local from,to=B.pages(a,#list,6,cx,y+h-45,258)
    if #list==0 then
        u:icon(history and "folio" or "cart",cx,y+227,145)
        u:text(history and "The first page is blank" or "The passes are quiet",cx,y+361,35,B.gold,"serif")
        local line=history and "New settlements, deliveries and shared works are recorded here." or
            "Select another settled town on the map to send goods. Carts travel while any town is running."
        u:wrap(line,cx,y+419,w-228,22,B.sub,nil,"center",3,28)
        B.button(a,"tab:1",cx,y+h-88,318,73,"Choose a land","compass","green")
    else
        for i=from,to do
            local row=list[i]
            local yy=y+132+(i-from)*85
            local key="logland:"..(row.to or row.from or s.province)
            u:rect(cx,yy,w-54,77,B.down(a,key) and B.mid or B.base,1,10)
            u:icon(row.icon or row.key,x+74,yy,52)
            if history then
                u:text("Road year "..(1+floor(row.day/96)),x+126,yy-17,18,B.gold,"bold","left")
                u:text(row.note,x+126,yy+13,21,B.text,"regular","left",w-224)
            else
                u:text(R.name(s,row.from).."  to  "..R.name(s,row.to),x+120,yy-15,21,B.text,"bold","left",w-411)
                u:text(row.n.." "..D.item[row.key].name:lower(),x+120,yy+16,20,B.sub,"regular","left",w-426)
                local dt=row.due-s.realm.day
                u:text(dt>0 and C.units(dt,"day").." left" or "Arrived · Visit to collect",x+w-84,yy,21,dt>0 and B.gold or B.green,"bold","right",264)
            end
            u:icon("next",x+w-54,yy,25,B.gold)
            u:hit(key,cx,yy,w-50,80)
        end
    end
end
function M.roads(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Lantern Roads",1120,678,"compass",s.realm.founded.." / "..#R.lands.." TOWNS")
    B.tabs(a,{"Lands","Cargo","History"},"tab",a.tab,cx+45,y+39,w*.38,57)
    a.placeId=a.placeId or s.province
    if a.tab==1 then
        local d=min(w*.5,h-134)
        route_map(a,x+30,y+106,d)
        town_card(a,x+d+64,y+104,w-d-97,h-130)
    else traffic(a,x,y,w,h,cx,a.tab==3) end
    B.done(a)
end
function M.roadguide(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"The road ahead",1048,671,"scroll",#R.lands.." VALLEYS")
    local rows={
        {"beacon","Seal a charter","The first charter calls for a beacon, eight winters and 55 sheltered people. Study Cartography and build a freight yard."},
        {"chart","Open a pass","Choose a connected land. Ten healthy adult volunteers travel with real supplies from this town. A torch in a dark town can be lit again with a relief party."},
        {"people","Count good years","Keep at least 28 residents sheltered, fed and warm with morale at 60 or more for 75 days in a year. Every town adds to the total."},
        {"cart","Send a caravan","Cargo travels while any town runs. Visit its destination to collect. A delivery worth 80 silver at base prices counts toward opening passes. Silver itself is a gift."},
        {"clock","Keep each hearth","Only the town you visit uses food, ages or faces threats. Switch freely. On arrival, press play to resume its calendar."}}
    for i,line in ipairs(rows) do
        local yy=y+135+(i-1)*113
        u:icon(line[1],x+78,yy+6,77)
        u:text(line[2],x+146,yy-28,25,B.gold,"serif","left")
        u:wrap(line[3],x+146,yy+5,w-187,21,B.sub,"regular","left",3,24)
        if i<#rows then B.line(u,cx,yy+62,w-86) end
    end
    B.done(a)
end
function M.party(a)
    local s,u,id=a.s,a.ui,a.placeId
    local pack=a.pack or 1
    local rescue=s.archives[id]
    local x,y,w,h,cx=B.start(a,(rescue and "Relief for " or "Settle ")..R.name(s,id),1112,676,"chart",s.name)
    local kit=R.packs[pack]
    local open,why=R.open(s,id)
    local ok,note,party=R.can_found(s,id,pack)
    local left=x+31
    local lw=w*.426
    local rx=x+lw+67;local rw=x+w-29-rx
    if not open or s.over then
        local gate=R.gates[R.lands[id].ring]
        u:icon(R.lands[id].icon,x+164,y+234,154)
        u:text(gate and gate.title or "Relief",x+164,y+375,30,B.gold,"serif")
        for i,r in ipairs(R.requirements(s,id)) do
            local yy=y+146+(i-1)*68
            local col=r.ok and B.green or B.sub
            u:icon(r.ok and "check" or "lock",x+350,yy,30,col)
            u:text(r.label,x+388,yy,23,col,"regular","left",w-602)
            u:text(r.have.." / "..r.need,x+w-72,yy,24,col,"bold","right")
            B.line(u,x+322+(w-390)*.5,yy+33,w-390)
        end
        u:text(s.over and "Visit a living town to send a relief party." or "Choose an open valley or meet these conditions on the road.",cx,y+508,23,B.text,nil,nil,w-60)
        B.button(a,"roadguide",cx,y+h-76,394,68,"Road guide","scroll","gold")
        B.done(a)
        return
    end
    party=party or R.volunteers(s,pack)
    B.tabs(a,{"Homestead","Masons","Wintering"},"kit",pack,cx,y+121,w-63,63)
    u:text(kit.text,cx,y+183,22,B.light,"bold",nil,w-55)
    B.line(u,cx,y+213,w-58)
    u:text("Volunteers   "..#party.." / "..R.party_size,left,y+249,24,B.gold,"serif","left",lw)
    for i,p in ipairs(party) do
        local xx=left+floor((i-1)/5)*lw*.5
        local yy=y+299+(i-1)%5*48
        u:icon("walker"..p.outfit.."02",xx+15,yy,43)
        u:text(p.name,xx+36,yy-9,19,B.text,"bold","left",lw*.5-41)
        u:text(p.skill.."  ·  "..C.age(s,p).." yr",xx+36,yy+11,16,B.sub,nil,"left",lw*.5-44)
    end
    if #party<10 then
        u:wrap("Ages 18–50. Free of illness, deliveries and young dependants.",left,y+535,lw,18,B.sub,"regular","left",2,21)
    end
    u:rect(rx-19,y+396,1.5,333,B.edge)
    u:text("Cargo and travel costs",rx,y+249,24,B.gold,"serif","left")
    local costs=R.fare(s,id,pack)
    local j=0
    for _,key in ipairs(D.stock_order) do
        local n=costs[key]
        if n then
            local xx=rx+(j%5+.5)*rw/5
            local yy=y+299+floor(j/5)*70
            local can=s.stock[key]>=n
            local link="stock:"..key
            u:rect(xx,yy,rw*.2-6,64,can and B.base or "54332B",1,8)
            u:icon(key,xx,yy-11,36)
            u:text(n,xx,yy+18,19,can and B.text or B.red,"bold")
            u:hit(link,xx,yy,rw*.2-4,66)
            j=j+1
        end
    end
    B.line(u,cx,y+h-107,w-60)
    u:text(ok and (#s.people-10).." residents will stay in "..s.name or note,left,y+h-69,23,ok and B.green or B.red,"bold","left",w*.56)
    u:text("Tap cargo for stock and sources.",left,y+h-35,18,B.sub,nil,"left",w*.56)
    B.button(a,"depart",x+w*.791,y+h-55,w*.36,70,rescue and "Relief party" or "Send settlers","chart",ok and "gold" or "muted")
    B.done(a)
end
function M.wagon(a)
    local s,u,id=a.s,a.ui,a.placeId
    local target=R.town(s,id)
    local x,y,w,h,cx=B.start(a,"Send cargo",1112,676,"cart",R.name(s,id))
    B.tabs(a,{"Village","Industry"},"tab",a.tab,cx+28,y+39,342,60)
    local grid=w*.518
    local each=grid/5
    local item=a.cargo
    local qty=a.freightQty or 20
    for i=1,25 do
        local key=D.stock_order[(a.tab-1)*25+i]
        if not key then break end
        local xx=x+24+((i-1)%5+.5)*each
        local yy=y+148+floor((i-1)/5)*104
        local selected=key==item
        local button="cargo:"..key
        if selected then u:rect(xx,yy,each-5,98,B.gold,1,10) end
        u:rect(xx,yy,each-9,94,selected and B.mid or B.base,1,10)
        u:icon(key,xx,yy-14,49)
        u:text(floor(s.stock[key]),xx,yy+25,22,s.stock[key]>0 and B.text or B.dull,"bold")
        u:hit(button,xx,yy,each-4,101)
    end
    local rx=x+grid+59
    local rw=x+w-30-rx
    local mx=rx+rw/2
    local ok,note,price,days,cap=R.freight(s,id,item,qty)
    u:icon(item,rx+42,y+143,81)
    u:text(D.item[item].name,rx+103,y+127,32,B.light,"serif","left",rw-105)
    u:text(s.name.." to "..target.name,rx+102,y+164,19,B.gold,"bold","left",rw-105)
    B.line(u,mx,y+203,rw)
    B.choices(u,rx,y+235,"Our stores",floor(s.stock[item]),rw)
    B.choices(u,rx,y+278,"Their stores",floor(target.stock[item]),rw)
    B.choices(u,rx,y+321,"Caravan fee",price and (price.." silver") or "—",rw)
    B.choices(u,rx,y+364,"Time on road",days and (days.." days") or "—",rw)
    B.line(u,mx,y+392,rw)
    local quantities={1,5,20,50,100}
    if cap and cap>100 then quantities[6]=cap end
    local step=rw/#quantities
    for i,q in ipairs(quantities) do
        local xx=rx+step*(i-.5)
        B.button(a,"load:"..q,xx,y+441,step-6,63,q,nil,q==qty and "select" or nil)
    end
    local value=qty*D.item[item].price
    u:text(ok and "Cargo value   "..value.." silver" or note,mx,y+509,23,ok and B.green or B.red,"bold",nil,rw)
    u:text(item~="coin" and value>=80 and "Counts toward opening passes" or "Gift only  ·  Counts from 80 silver",mx,y+545,18,B.sub,nil,nil,rw)
    B.button(a,"dispatch",mx,y+h-66,rw,72,"Send "..qty.." "..D.item[item].name:lower(),"cart",ok and "gold" or "muted")
    B.done(a)
end
return M
