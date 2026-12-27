local G=require("sim.game")
local C,D,W,E,S=G.core,G.data,G.world,G.work,G.story
local B=require("view.widgets")
local Orders=require("view.orders")
local M={}
local min,max,floor,ceil=math.min,math.max,math.floor,math.ceil
local function amt(n)
    if n==0 or not n then return "0" end
    return n<10 and math.abs(n-floor(n))>.05 and string.format("%.1f",n) or tostring(floor(n))
end
local function row(a,key,x,y,w,id,num,caption,emphasis)
    local u=a.ui
    local d=D.item[id]
    local bg=B.down(a,key) and B.mid or B.base
    u:rect(x,y,w-7,76,bg,1,10)
    u:icon(id,x-w*.5+39,y,49)
    u:text(d.name,x-w*.5+74,y-15,20,B.sub,"regular","left",w-85)
    u:text(num,x-w*.5+74,y+13,24,emphasis or B.text,"bold","left",w*.44)
    if caption then u:text(caption,x+w*.5-14,y+15,18,B.dull,"regular","right",w*.31) end
    u:hit(key,x,y,w-4,80)
end
function M.stores(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"Stores",1138,674,"tool_stores")
    B.tabs(a,{"Village","Industry"},"tab",a.tab,cx-21,y+39,388,60)
    B.button(a,"accounts:coin",x+w-206,y+40,227,53,tostring(floor(s.stock.coin)),"coin","gold")
    local step=(w-34)/5
    for i=1,25 do
        local id=D.stock_order[(a.tab-1)*25+i]
        if not id then break end
        local xx=x+17+((i-1)%5+.5)*step
        local yy=y+131+floor((i-1)/5)*84
        local val=s.stock[id]
        local hi=(val==0 and B.dull or val>=C.target(s,id) and B.green)
        local delta=(s.made[id] or 0)-(s.used[id] or 0)
        row(a,"stock:"..id,xx,yy,step,id,amt(val),math.abs(delta)>=1 and (delta>0 and "+" or "")..floor(delta) or nil,hi)
    end
    B.line(u,cx,y+519,w-43)
    local q=s.workorder
    if q then
        local label="Guild    ·    "..D.item[q.id].name.."    "..q.done.." / "..q.amount.."    ·    "..C.units(q.finish-s.day,"day")
        B.button(a,"guild:"..q.id,cx,y+548,w*.79,56,label,q.id,"plain")
    else u:text("Tap a good to see its supply, uses and production target.",cx,y+549,20,B.sub) end
    B.button(a,"food",cx-w*.308,y+h-59,w*.286,65,"Food & heat","food","green")
    B.button(a,"ledger",cx,y+h-59,w*.286,65,"Ledger","book")
    B.button(a,"trade",cx+w*.308,y+h-59,w*.286,65,"Trade","coin")
    B.done(a)
end
function M.stock(a)
    local s,u=a.s,a.ui
    local id=a.item
    local d=D.item[id]
    local x,y,w,h,cx=B.start(a,d.name,834,615,id)
    B.button(a,"accounts:"..id,x+w-200,y+40,211,54,id=="coin" and "Treasury" or "History","book","gold")
    u:icon(id,x+129,y+184,146)
    u:text(amt(s.stock[id]).." in store",x+244,y+123,31,B.light,"serif","left")
    u:wrap(d.desc,x+244,y+173,w-280,22,B.sub,"regular","left",4,26)
    B.line(u,cx,y+285,w-58)
    local info={{"In this season",amt(s.made[id])},{"Used or lost",amt(s.used[id])},{"In transit",amt(s.map.cargo[id])}}
    for i,r in ipairs(info) do
        local xx=x+(i-.5)*w/3
        u:text(r[1],xx,y+318,20,B.sub)
        u:text(r[2],xx,y+355,27,B.text,"bold")
    end
    if id~="coin" then
        u:rect(cx,y+445,w-54,109,B.ink,1,13)
        u:text("Production target",x+49,y+424,23,B.text,"bold","left")
        local q=s.almanac.front
        local order=q and q.plan==2 and q.good==id and q.packed<q.amount and s.day>=q.start
        local plan=s.map.workorder
        u:text(s.limits[id] and "Manual limit" or plan and plan.targets[id] and "Includes guild order" or order and "Includes commission" or "Grows with population",x+49,y+460,20,B.sub,"regular","left",265)
        B.button(a,"cap:less",x+w-379,y+445,63,63,false,"minus")
        u:text(C.target(s,id),x+w-296,y+445,28,B.light,"bold")
        B.button(a,"cap:more",x+w-213,y+445,63,63,false,"plus")
        B.button(a,"cap:auto",x+w-106,y+445,115,63,"Auto",nil,not s.limits[id] and "select" or nil)
    else
        u:text(floor(C.spare(s,"coin")).." available for standing orders & public services",cx,y+421,22,B.sub,"bold",nil,w-78)
        u:text(floor(C.reserve(s,"coin")).." silver reserved",cx,y+465,21,B.sub)
    end
    if id=="coin" then B.button(a,"browse:trade",x+w*.224,y+h-59,w*.38,66,"Trading post","trade","green")
    else B.button(a,"supply:"..id,x+w*.224,y+h-59,w*.38,66,"Supply","cart","green") end
    B.button(a,"instructions:"..id,x+w*.562,y+h-59,w*.266,66,"Orders","scroll",s.rules and s.rules[id] and "select" or nil)
    B.button(a,"trade",x+w*.837,y+h-59,w*.25,66,"Trade","coin")
    B.done(a)
end
function M.food(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"Food & heat",1044,652,"food")
    B.button(a,"outlook:1",x+w-247,y+40,286,57,"Store forecast","tool_stores","green")
    local half=w*.485
    local food=C.food(s);local heat=s.stock.firewood
    -- The calendar is paused. Recalculate on entry and when an action
    -- changes the settlement, including a policy change one page deeper.
    if not a.pantry then
        local fuel={}
        C.forecast(s,48,fuel)
        a.pantry={fuel=fuel,meals=G.outlook.report(s,"food"),use=C.consumption(s),summary=C.summary(s)}
    end
    local use,fuel=a.pantry.use,a.pantry.fuel
    local forecast=fuel[24]
    local r=a.pantry.meals
    local lasts=r.short==1 and "Short at the next meal"
        or r.short and C.units(r.short-1,"full day").." of meals"
        or "At least 24 days of meals"
    local warmth=forecast>0 and "Next 24 days need about "..ceil(forecast) or "No heat needed for 24 days"
    local left=x+31;local right=cx+26
    local width=half-46
    u:rect(cx,y+342,1.6,463,B.edge)
    for i,entry in ipairs({{"food",floor(food).." food",lasts,food/C.foodcap(s)},
        {"firewood",floor(heat).." firewood",warmth,forecast==0 and 1 or heat/forecast}}) do
        local xx=i==1 and left or right
        u:icon(entry[1],xx+46,y+157,80)
        u:text(entry[2],xx+109,y+135,30,B.text,"serif","left",width-106)
        u:text(entry[3],xx+109,y+178,20,B.gold,"bold","left",width-106)
        B.progress(u,xx+width/2,y+223,width,15,entry[4],i==1 and B.green or "E0A463")
    end
    local m=a.pantry.summary
    for i,r in ipairs({{"Daily meals",string.format("%.1f",use)},{"Food storage",floor(food).." / "..C.foodcap(s)},{"Foods on hand",C.variety(s)},{"Spoiled this season",amt(s.spoiled)},{"Going hungry",m.hungry}}) do
        B.choices(u,left,y+264+42*(i-1),r[1],r[2],width)
    end
    for i,r in ipairs({{"Daily household fuel",string.format("%.1f",s.fuel)},{"Next 48 days",ceil(fuel[48])},{"Spare coats",floor(s.stock.coat)},{"Wearing coats",m.clothed.." / "..#s.people},{"Cold settlers",m.freezing}}) do
        B.choices(u,right,y+264+42*(i-1),r[1],r[2],width)
    end
    u:wrap(G.outlook.loss_note(r).." Assumes current rations, no cooking and no new deliveries.",left,y+478,width,20,B.sub,"regular","left",3,23)
    u:wrap("Home heating includes coat wear and replacements from stores. Workshops use extra fuel.",right,y+478,width,20,B.sub,"regular","left",3,23)
    local step=(w-44)/4
    B.button(a,"stores",cx-1.5*step,y+h-54,step-10,64,"Stores","tool_stores")
    B.button(a,"farms",cx-.5*step,y+h-54,step-10,64,"Farm book","field","green")
    B.button(a,"policy",cx+.5*step,y+h-54,step-10,64,"Policies","scroll")
    B.button(a,"calendar",cx+1.5*step,y+h-54,step-10,64,"Weather","sun")
    B.done(a)
end
function M.calendar(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"The almanac",966,628,({"leaf","sun","autumn","snow"})[C.season(s)],s.name)
    u:text(C.date(s),cx,y+121,32,B.light,"serif")
    u:text(s.sky.."   ·   "..s.temp.."°C   ·   "..C.units(24-s.day%24,"day").." to "..D.seasons[C.season(s)%4+1],cx,y+167,23,B.sub)
    local width=(w-67)/4
    for i=1,4 do
        local px=x+33.5+width*(i-.5)
        B.card(u,px,y+303,width-13,194,B.base,i==1 and B.gold or B.edge)
        local ahead=(i-1)*4
        local temp,sky,ix=C.weather(s,s.day+ahead)
        local icon=ix==1 and "rain" or ix==7 and "wind" or ix>=8 and "snow" or "sun"
        u:icon(icon,px,y+252,50,B.gold)
        u:text(i==1 and "Today" or "In "..ahead.." days",px,y+303,21,B.sub,"regular")
        local reliable=i<3 or W.count(s,"watch")>0
        u:text(reliable and sky or "Uncertain",px,y+337,23,B.text,"bold",nil,width-15)
        u:text(reliable and temp.."°C" or "Watchtower",px,y+373,19,B.aqua,"bold")
    end
    local notes={"Sow crops, mark stone and put new homes near wells. The first visitors come in summer.",
        "Dry spells hurt crops and fresh food spoils faster. Lay in winter fuel and watch for ripening fields.",
        "Keep enough hands free for the harvest. Crops still in the ground on winter’s first day are lost.",
        "Gathering rests and fish are scarce. Hunt, forge tools and sew coats. Each spring begins a new year."}
    u:wrap(notes[C.season(s)],cx,y+449,w-115,22,B.sub,"regular","center",3,28)
    B.button(a,"food",cx-1.5*width,y+h-57,width-10,64,"Food & heat","firewood","green")
    B.button(a,"almanac:1",cx-.5*width,y+h-57,width-10,64,"Long seasons","sun",s.almanac.front and "gold" or "green")
    B.button(a,"prosperity",cx+.5*width,y+h-57,width-10,64,"Good days","heart","green")
    B.button(a,"ledger",cx+1.5*width,y+h-57,width-10,64,"Ledger","book")
    B.done(a)
end
function M.trade(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"Trade at the pass",1100,680,"tool_trade",floor(s.stock.coin).." SILVER")
    B.tabs(a,{"Exchange","Requests","Orders"},"tab",a.tab,x+332,y+111,623,58)
    local post=W.count(s,"trade")>0
    u:text("New caravan in "..C.units(24-s.day%24,"day"),x+w-32,y+111,21,B.sub,"regular","right")
    if a.tab==3 then Orders.contracts(a,x,y,w,h,cx)
    elseif a.tab==1 then
        local ids=S.wares(s)
        local qty=a.qty or 1
        local start,last=B.pages(a,#ids,5,cx,y+h-45,285)
        local r=x+w
        u:text("Traveller’s purse   "..s.purse,x+32,y+178,21,B.gold,"bold","left")
        u:text("In store",r-588,y+178,19,B.sub,"bold")
        u:text("For sale",r-464,y+178,19,B.sub,"bold")
        B.tabs(a,{"×1","×5","×10"},"quantity",qty==1 and 1 or qty==5 and 2 or 3,r-229,y+176,342,56)
        for j=start,last do
            local i=j-start
            local id=ids[j]
            local price,pay,left=S.market(s,id)
            local yy=y+249+i*78
            u:rect(cx,yy,w-43,73,B.base,1,10)
            u:icon(id,x+63,yy,53)
            u:text(D.item[id].name,x+116,yy,23,B.text,"bold","left",w-798)
            u:text(amt(s.stock[id]),r-588,yy,23,B.text,"bold")
            u:text(left,r-464,yy,23,B.sub,"bold")
            u:hit("stock:"..id,x+178,yy,310,70)
            B.button(a,"buy:"..id,r-302,yy,167,58,"Buy "..price*qty,"coin",left>=qty and s.stock.coin>=price*qty and "green" or "muted")
            B.button(a,"sell:"..id,r-118,yy,167,58,"Sell "..pay*qty,"coin",s.stock[id]>=qty and s.purse>=pay*qty and "regular" or "muted")
        end
        u:text(post and "Trading post active" or "Post expands goods",x+29,y+h-45,19,B.dull,"regular","left")
    else
        for j,r in ipairs(s.offers) do
            local yy=y+214+(j-1)*105
            B.card(u,cx,yy,w-53,93,B.base,B.edge)
            u:icon(r.id,x+82,yy,61)
            u:text(r.n.." "..D.item[r.id].name,x+144,yy-17,24,B.text,"bold","left",w-690)
            u:text(amt(s.stock[r.id]).." in store",x+144,yy+16,20,B.sub,"regular","left")
            u:text("+"..r.pay.." silver  ·  +"..r.ideas.." knowledge",x+w-410,yy,20,B.gold,"bold",nil,302)
            B.button(a,"fulfill:"..j,x+w-146,yy,190,61,r.done and "Delivered" or "Accept",nil,r.done and "muted" or s.stock[r.id]>=r.n and "green" or "muted")
        end
        if not post then u:wrap("A trading post brings more requests next season and improves prices immediately.",cx,y+431,w*.625,23,B.sub,"regular","center",3,30) end
        u:text("Completed requests   "..s.requests,cx,y+h-51,21,B.gold,"bold")
    end
    B.done(a)
end
function M.ledger(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Season ledger",1010,652,"book",C.date(s))
    B.tabs(a,{"Population","Food","Firewood","Morale","Health"},"tab",a.tab,cx,y+113,w-44,61)
    local stat=({"people","food","fuel","mood","health"})[a.tab]
    local now={people=#s.people,food=C.food(s),fuel=s.stock.firewood,mood=s.mood,health=C.summary(s).hp}
    local history={now}
    local high=max(1,now[stat])
    for i=1,min(11,#s.history) do history[i+1]=s.history[i];high=max(high,history[i+1][stat]) end
    u:rect(cx,y+327,w-52,300,B.ink,1,13)
    for j=1,3 do B.line(u,cx,y+407-j*60,w-85,B.brass) end
    local slot=(w-90)/12
    for j,v in ipairs(history) do
        local xx=x+w-45-slot*(j-.5)
        local tall=max(3,v[stat]/high*204)
        u:rect(xx,y+412-tall*.5,slot*.66,tall,j==1 and B.rust or "687749",1,4)
        u:text(amt(v[stat]),xx,y+394-tall,18,B.text,"bold",nil,slot-6)
        local d=(v.day or s.day)-1
        u:text(j==1 and "Now" or D.seasons[floor(d/24)%4+1]:sub(1,3).." "..(floor(d/96)+1),xx,y+445,16,B.sub,"regular",nil,slot-4)
    end
    if #history==1 then u:wrap("A new entry is recorded at the close of every season.",cx-45,y+306,w*.56,23,B.sub,"regular","center",2) end
    u:text("Born here  "..s.births.."       Lost  "..s.deaths.."       Peak  "..s.high.."       Winters  "..s.winters,cx,y+527,23,B.text,"bold")
    B.button(a,"stores",cx-w*.308,y+h-58,w*.286,63,"Stores","tool_stores")
    B.button(a,"accounts:coin",cx,y+h-58,w*.286,63,"Treasury","coin","green")
    B.button(a,"journal",cx+w*.308,y+h-58,w*.286,63,"Journal","scroll")
    B.done(a)
end
return M
