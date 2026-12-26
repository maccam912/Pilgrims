local G=require("sim.game")
local B=require("view.widgets")
local H,W,E,D,C=G.hamlets,G.world,G.work,G.data,G.core
local L=H.land
local M={}
local floor,min,max=math.floor,math.min,math.max
local function selected(a)
    local s=a.s
    local k=a.outsite
    local t=s.map.tiles[k]
    local kind=t and t.site or W.land.types[1]
    local list=L.sites(s,W,kind)
    for i,key in ipairs(list) do if k==key then return k,kind,i,list end end
    a.outsite=list[1]
    return list[1],kind,1,list
end
function M.pins(a,xx,yy,d)
    local u,s=a.ui,a.s
    local k,kind=selected(a)
    local function xy(key)
        local x,y=W.xy(key)
        return xx+x*d/W.N,yy+y*d/W.N
    end
    for _,hall in ipairs(s.map.hamlets) do
        local path=s.map.roadsHome[hall.k]
        if path then
            local col=hall.source==k and "FFE37B" or "FFEAC5"
            for i=1,#path,max(2,math.ceil(#path/50)) do
                local x,y=xy(path[i])
                u:box("coinback",x,y,6,6,col,.96)
            end
        end
    end
    local function pin(key)
        local t=s.map.tiles[key]
        local x,y=xy(key)
        local hall=s.map.claimed[key]
        local size=key==k and 54 or hall and 43 or t.site==kind and 37 or 25
        local color=key==k and "FFDE73" or hall and "9ED99B" or B.cream
        u:box("coinback",x,y,size+4,size+4,"351B0B")
        u:box("coinback",x,y,size,size,color)
        u:icon(hall and "hamlet" or W.land.sites[t.site].icon,x,y,size*.851)
        if key==k then u:icon("down",x,y-size*.5-13,30,B.cream) end
        u:hit("pin_outpost:"..key,x,y,max(43,size),max(43,size))
    end
    for _,key in ipairs(s.map.sites) do
        if key~=k and L.distant(key,W) then pin(key) end
    end
    pin(k)
    local hall=s.map.claimed[k]
    if hall and hall.journey then
        local _,_,_,_,tile=H.track(s,hall)
        if tile then
            local x,y=xy(tile)
            u:box("coinback",x,y,41,41,B.cream)
            u:icon("cart",x,y,37)
        end
    end
end
function M.places(a,x,y,w,h)
    local s,u=a.s,a.ui
    local k,kind,n,list=selected(a)
    local b=s.map.claimed[k]
    local t=s.map.tiles[k]
    local mid=x+w*.5
    for i,id in ipairs(W.land.types) do
        local left=x+((i-1)%3+.5)*w/3
        local yy=y+142+floor((i-1)/3)*85
        local spec=W.land.sites[id]
        local key="hamlet_type:"..i
        B.card(u,left,yy,w/3-8,79,kind==id and B.mid or B.base,kind==id and B.gold or B.edge)
        u:icon(spec.icon,left,yy-12,46)
        u:text(spec.short,left,yy+22,19,B.text,"bold",nil,w/3-20)
        u:hit(key,left,yy,w/3-4,83)
        for _,site in ipairs(s.map.lodes[id]) do
            if s.map.claimed[site] then u:icon("check",left+w/6-24,yy-18,22,B.green);break end
        end
    end
    B.button(a,"pin_outpost:"..list[(n-2)%#list+1],x+28,y+325,58,62,false,"back","plain")
    B.button(a,"pin_outpost:"..list[n%#list+1],x+w-28,y+325,58,62,false,"next","plain")
    u:text(L.name(s,k,W),mid,y+311,31,B.light,"serif",nil,w-122)
    u:text(t.x..", "..t.y.."    ·    "..n.." / "..#list,mid,y+350,19,B.sub,"bold")
    B.line(u,mid,y+387,w-21)
    if b then
        local state,ok=H.status(s,b)
        u:figure(H.figure(b),x+72,y+466,128)
        u:text(state,x+151,y+438,23,ok and B.green or B.red,"bold","left",w-163)
        u:text(C.units(H.houses(s,b),"resident"),x+151,y+476,20,B.text,"regular","left")
        u:text(C.units(b.sales[1]+b.sales[2],"delivery","deliveries"),x+151,y+512,20,B.text,"regular","left")
    else
        local offers=H.patrons[kind]
        u:text("Prospective patrons",mid,y+421,24,B.light,"serif")
        for i,q in ipairs(offers) do
            u:icon(q.needs[2].id,x+32,y+433+41*i,39)
            u:text(q.title,x+66,y+433+41*i,21,B.text,"bold","left",w-73)
        end
    end
    B.button(a,"look:"..(b and b.k or k),x+42,y+h-72,76,69,"View","target")
    B.button(a,"hamlet:"..k,x+(w+93)*.5,y+h-72,w-100,69,b and "Manage" or "Plan a hamlet","hamlet",b and "green" or "gold")
end
local function proposal(a,k,l,y,width)
    local s,u=a.s,a.ui
    local t=s.map.tiles[k]
    local spec=W.land.sites[t.site]
    local mid=l+width/2
    local hall=D.building.hamlet
    u:figure(t.site,mid-97,y+204,157)
    u:figure("hamlet",mid+88,y+190,188)
    u:text(spec.name,mid,y+306,29,B.gold,"serif",nil,width)
    u:text(t.x..", "..t.y.."    ·    "..W.distance(k,W.center).." tiles to town",mid,y+349,20,B.sub,"bold")
    B.line(u,mid,y+389,width)
    u:wrap("Set a hall near this site. Link a path to town and house four people within seven tiles. The hall stores goods and takes orders once it opens.",mid,y+427,width-8,21,B.text,"regular","center",4,26)
    B.cost(u,hall.cost,mid,y+546,width-12,39,s,true)
    local ok,why=E.available(s,"hamlet")
    local key,title,icon="stake:"..k,"Choose site","tool_build"
    if not s.tech.freight then key,title,icon="examine:freight","Heavy haulage","book"
    elseif t.far and not s.map.far then key,title,icon="browse:bridge","Build a bridge","bridge"
    elseif not ok then title=why end
    B.button(a,"look:"..k,l+38,y+612,73,69,"View","target")
    B.button(a,key,mid+43,y+612,width-92,69,title,icon,ok and "gold" or "green")
end
local function localwork(a,b,q,l,y,w)
    local s,u=a.s,a.ui
    local mid=l+w/2
    local status,ok=H.status(s,b)
    local filled,cap=H.houses(s,b)
    local road=s.map.roadsHome[b.k]
    u:figure(H.figure(b),l+64,y+163,118)
    u:text(status,l+139,y+127,24,ok and B.green or B.gold,"bold","left",w-155)
    if not b.done then
        B.progress(u,l+141+(w-155)/2,y+171,w-155,15,1-b.remaining/b.work,B.green)
    elseif b.journey and road then
        B.progress(u,l+141+(w-155)/2,y+171,w-155,15,b.journey,B.green)
    else
        u:text(b.patron and H.offer(s,b).title or "Local depot",l+139,y+164,21,B.sub,"regular","left",w-145)
    end
    u:text(C.units(b.sales[1]+b.sales[2],"delivery","deliveries"),l+139,y+199,19,B.sub,"regular","left",w-148)
    B.line(u,mid,y+234,w)
    local rows={
        {icon="rowhouse",key="settlers:"..b.source,label=filled.." / "..cap.." beds",note=filled<4 and "Settle four people" or "Households",ok=filled>=4},
        {icon="tool_road",key=road and (b.journey and "cart_view" or "look:"..b.k) or "local_road",label=road and C.units(#road-1,"tile") or "Survey path",note=road and (b.journey and "Find cart" or "Connected") or "To the town hall",ok=road~=nil}
    }
    for i,need in ipairs(q.needs) do
        local maker=H.maker(s,b,need)
        local id=need.maker or W.land.sites[s.map.tiles[b.source].site].works
        local note,ready
        if not maker then note="Build nearby"
        elseif not maker.done then note="Building"
        elseif not E.recipe(s,maker).out[need.id] then note="Change recipe"
        elseif maker.want==0 then note="Paused"
        elseif b.patron==a.tab and not b.journey and H.delay(s,b)==0 and (b.bundles[need.id] or 0)>=need.n then note="Packed";ready=true
        elseif b.patron==a.tab and not b.journey and H.delay(s,b)==0 and D.item[need.id].rot and C.days(s)<H.minimum then note="Keep 12 days of food"
        else
            local reason=E.block(s,maker)
            ready=not reason or reason=="Stock target met" or reason=="Food storage full"
            note=reason or (maker.staff>0 and C.units(maker.staff,"worker") or "Needs workers")
        end
        rows[#rows+1]={icon=id,key="local_make:"..i,label=D.building[id].name,note=note,ok=ready}
    end
    for i,row in ipairs(rows) do
        local yy=y+280+(i-1)*78
        B.card(u,mid,yy,w,73,B.down(a,row.key) and B.mid or B.base,B.edge)
        u:icon(row.icon,l+41,yy,59)
        u:text(row.label,l+87,yy,21,B.text,"bold","left",w*.397)
        u:text(row.note,l+w-40,yy,19,row.ok and B.green or B.gold,"bold","right",w*.385)
        u:icon("next",l+w-19,yy,22,B.sub)
        u:hit(row.key,mid,yy,w,76,nil,nil,row.label)
    end
    B.button(a,"look:"..b.k,l+w*.229,y+612,w*.444,67,"Hall","target")
    B.button(a,"hamlet_map",l+w*.736,y+612,w*.51,67,"Hamlets","tool_map","green")
end
local function delivery(a,b,q,l,y,w)
    local s,u=a.s,a.ui
    local mid=l+w*.5
    local active=b and b.patron==a.tab
    for i,need in ipairs(q.needs) do
        local xx=mid+(i-1.5)*w*.5
        local n=active and (b.bundles[need.id] or 0)
        u:icon(need.id,xx-61,y+293,53)
        u:text(n and n.." / "..need.n or need.n,xx+22,y+279,24,B.text,"bold",nil,w*.5-102)
        u:text(D.item[need.id].name,xx+21,y+311,19,B.sub,"regular",nil,w*.5-101)
        u:hit("supply:"..need.id,xx,y+293,w*.5-2,74,nil,nil,"Supply")
    end
    u:icon("down",mid,y+332,30,B.gold)
    B.card(u,mid,y+378,w-15,63,B.base,B.edge)
    B.cost(u,q.gift,mid,y+378,w-54,42,nil,true)
end
function M.hamlet(a)
    local s,u=a.s,a.ui
    local k=a.focus
    local t=s.map.tiles[k]
    local b=s.map.claimed[k]
    local x,y,w,h,cx=B.start(a,L.name(s,k,W),1134,678,"hamlet",W.land.sites[t.site].name)
    local width=w/2-57
    u:rect(cx,y+369,2,536,B.edge,.81)
    if b then localwork(a,b,H.offer(s,b,a.tab),x+31,y,width) else proposal(a,k,x+31,y,width) end
    local l=cx+23
    local mid=l+width*.5
    local q=H.patrons[t.site][a.tab]
    local n=b and b.sales[a.tab] or 0
    local level=H.level(n)
    B.button(a,"pick_patron:"..(3-a.tab),l+28,y+132,57,62,false,"back","plain")
    B.button(a,"pick_patron:"..(3-a.tab),l+width-28,y+132,57,62,false,"next","plain")
    u:text(q.title,mid,y+126,30,B.light,"serif",nil,width-124)
    u:text("Patron "..a.tab.." / 2    ·    "..C.units(n,"order"),mid,y+160,18,B.sub,"bold")
    u:wrap(q.text,mid,y+194,width-14,20,B.text,"regular","center",3,24)
    delivery(a,b,q,l,y,width)
    u:icon(q.bonus,l+37,y+459,54)
    u:text(q.lesson,l+83,y+440,24,B.gold,"serif","left",width-101)
    local good=D.item[q.bonus].name:lower()
    if q.extra==1 then good=({tools="tool",chart="chart",coat="coat"})[q.bonus] or good end
    u:text("+"..q.extra.." "..good.." every "..(level==2 and "2nd" or "4th").." batch",l+83,y+475,20,B.text,"bold","left",width-90)
    local note=level==2 and "Mastered" or level==1 and "12 orders for mastery" or "3 orders to learn   ·   12 for mastery"
    u:text(note,mid,y+519,19,B.sub,"regular",nil,width-12)
    B.progress(u,mid,y+548,width-17,13,n/(level==0 and 3 or 12),B.green)
    if not b or not b.done then
        u:text("Open the hall to sign an annual order.",mid,y+611,20,B.sub,"bold",nil,width-6)
    elseif b.journey then
        local linked=s.map.roadsHome[b.k]
        B.button(a,"cart_view",mid,y+611,width-22,67,linked and "Follow cart" or "Repair road",linked and "cart" or "tool_road","green")
    elseif b.patron==a.tab then
        B.button(a,"patron:0",mid,y+611,width-22,67,"End agreement","x","red")
    else
        B.button(a,"patron:"..a.tab,mid,y+611,width-22,67,b.patron and "Switch patron" or "Annual order","scroll","gold")
    end
    B.done(a)
end
function M.settlers(a)
    local u,s=a.ui,a.s
    local b=s.map.claimed[a.focus]
    local homes={}
    local filled,cap=H.houses(s,b,homes)
    local x,y,w,h,cx=B.start(a,H.name(s,b),1114,674,"rowhouse",filled.." / "..cap.." BEDS")
    local width=w/2-57
    local l=x+31
    local mid=l+width/2
    u:rect(cx,y+374,2,519,B.edge)
    u:text("Local homes",mid,y+126,30,B.light,"serif")
    B.line(u,mid,y+163,width)
    local first,last=B.pages(a,#homes,4,mid,y+606,280)
    if #homes==0 then
        u:figure("rowhouse",mid,y+320,187)
        u:wrap("Add a home within seven tiles of the hall on this bank. Four people must live here to take an order.",mid,y+478,width-41,22,B.sub,"regular","center",4,28)
    end
    for i=first,last do
        local v=homes[i]
        local yy=y+219+(i-first)*95
        B.card(u,mid,yy,width,89,B.base,B.edge)
        local d=D.building[v.type]
        u:figure(v.type,l+46,yy,72)
        u:text(d.name,l+93,yy-18,22,B.text,"bold","left",width-225)
        u:text(v.residents.." / "..d.beds,l+width-51,yy-16,20,B.sub,"bold","right")
        local idx=0
        for _,p in ipairs(s.people) do
            if p.home==v.k then
                u:icon(G.homes.portrait(s,p),l+113+idx*37,yy+19,41)
                idx=idx+1
            end
        end
        u:icon("next",l+width-22,yy,24,B.gold)
        u:hit("members:"..v.k,mid,yy,width,91)
    end
    l=cx+22;mid=l+width/2
    u:text("Invite a household",mid,y+126,30,B.light,"serif")
    B.line(u,mid,y+163,width)
    local pick,name=H.invite(s,b)
    if pick then
        u:icon(G.homes.portrait(s,pick.person),l+77,y+256,115)
        u:text(pick.person.name,l+154,y+227,27,B.light,"serif","left",width-159)
        u:text(C.units(pick.size,"settler").."    ·    "..D.building[s.map.build[pick.home].type].name,l+154,y+269,20,B.sub,"regular","left",width-159)
        B.button(a,"move_family",mid,y+363,width-29,67,"Move here","house","green")
    else
        u:figure("house",mid,y+245,137)
        u:text(name,mid,y+357,23,B.sub,"bold",nil,width-22)
    end
    u:wrap("Local work goes to neighbours first. A move keeps children with their parent and pins their new address.",mid,y+427,width-15,21,B.sub,"regular","center",4,26)
    local step=width/3
    for i,id in ipairs({"cabin","house","rowhouse"}) do
        local left=l+(i-.5)*step
        local key="local_home:"..i
        local d=D.building[id]
        B.card(u,left,y+579,step-8,122,B.down(a,key) and B.mid or B.base,B.brass)
        u:figure(id,left,y+563,76)
        u:text(C.units(d.beds,"bed"),left,y+612,20,B.text,"bold")
        u:hit(key,left,y+579,step-5,128,nil,nil,"Build "..d.name:lower())
    end
    B.done(a)
end
return M
