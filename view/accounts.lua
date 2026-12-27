local G=require("sim.game")
local B=require("view.widgets")
local Q,A,D,C=G.commons,G.accounts,G.data,G.core
local M={}
local min,max,floor,abs=math.min,math.max,math.floor,math.abs
local seasons={"leaf","sun","autumn","snow"}
local function amount(n)
    n=abs(n)
    if n<.000001 then return "0" end
    if n<.05 then return "<0.1" end
    if n<10000 and abs(n-floor(n+.5))>=.05 then return string.format("%.1f",n) end
    return tostring(floor(n+.5))
end
local function signed(n)
    return (abs(n)<.000001 and "" or n>0 and "+" or "-")..amount(n)
end
local names={
    heat={"Home fires","heat","food"},meals={"Meals","food","food"},clothing={"Coats issued","coat","outlook:4"},
    wear={"Tool wear","tools","outlook:3"},treatment={"Treatment","herbs","care"},spoiled={"Spoilage","barn","food"},
    found={"Settlers","people","roads"},export={"Sent by freight","cart","roads"},import={"Freight received","cart","roads"},
    relay={"Lantern relay","lantern","roads"},salvage={"Salvage & returns","build"},build={"Building","tool_build","build"},
    guard={"Preparations","sun","almanac:1"},commission={"Commission","scroll","almanac:1"},
    projects={"Civic grant","scroll","projects"},districts={"Districts","hearthcourt","districts"},
    trails={"Expeditions","compass","trails"},visitors={"Visitors","people","journal"},
    research={"Discoveries","book","knowledge"},training={"Apprentices","school","class_list"},
    charter={"Charter","scroll","charter"},paths={"Carved steps","path"},fire={"Lost to fire","heat","journal"},
    patron={"Hamlet trade","hamlet","hamlet_map"},refund={"Returned cargo","cart","hamlet_map"},
    keepsake={"Family keepsakes","chest","keepsakes"},
    guild={"Guild fees","gearworks","stores"},prior={"Earlier records","book"},other={"Other","book"}
}
local function describe(s,id,line)
    local key,k=line.source,line.detail
    if key=="production" then return "Made here",id,"supply:"..id end
    if key=="office" then
        local q=Q.offices[tonumber(k)]
        return q.name,q.icon,"office:"..k
    end
    if key=="works" then
        local d,sites=D.building[k],s.map.bytype[k] or {}
        -- Accounts group costs by building type. Prefer a live recipe that
        -- uses this ingredient, including seasonal feed and automatic methods.
        if d.ward and sites[1] then
            return d.name,k,#sites==1 and "ward:"..sites[1].k or "districts"
        end
        for _,b in ipairs(sites) do
            local r=G.work.recipe(s,b)
            if r and r.need[id] then
                return d.name,k,"supply:"..G.work.product(s,b),b.k
            end
        end
        -- Services, changed recipes and replacements under construction
        -- belong on Worksites. Offer to rebuild only after the last site goes.
        if sites[1] then return d.name,k,"work",sites[1].k end
        for _,b in ipairs(s.buildings) do
            if b.type==k then return d.name,k,"work",b.k end
        end
        return d.name,k,"browse:"..k
    end
    if key=="auto" or key=="standing" or key=="request" or key=="market" then
        local titles={auto="Standing order",standing="Auto request",request="Request",market="Market"}
        local label=titles[key]
        if id=="coin" then label=label.."  ·  "..D.item[k].name end
        if key=="request" then return label,k,"requests" end
        return label,k,(key=="auto" or key=="standing") and "instructions:"..k or "trade"
    end
    return unpack(names[key] or names.other)
end
local function timeline(a,data,x,y,w)
    local u,s=a.ui,a.s
    local series,high=data.series,data.high
    local focus=a.focus
    local annual=focus<0
    local marker=series[annual and 2 or focus+1]
    local cursor=annual and (data.report.count==4 and "Last four seasons" or "Closed seasons") or
        (D.seasons[marker.season].."  ·  Year "..marker.year)
    local cx=x+w*.5
    u:text(cursor,cx,y+135,29,B.light,"serif",nil,w-142)
    if #series>1 then
        B.button(a,"earlier",x+32,y+134,62,60,false,"back",focus==#series-1 and "muted" or "plain")
        B.button(a,"later",x+w-32,y+134,62,60,false,"next",focus<=0 and "muted" or "plain")
    end
    u:rect(cx,y+306,w,238,B.ink,1,9)
    for i=1,3 do u:rect(cx,y+375-43*i,w-18,1.5,B.brass,.36) end
    local step=(w-22)/max(7,#series)
    local right=x+w-11
    for i,row in ipairs(series) do
        local xx=right-step*(i-.5)
        local chosen=i-1==focus or annual and i>=2 and i<=5
        local tall=max(4,161*row.closing/high)
        if chosen then u:rect(xx,y+304,step,225,"F2BB61",.88,4) end
        if row.season==1 and i~=#series then u:rect(xx-step/2,y+306,1.4,216,B.brass,.4) end
        u:rect(xx,y+375-tall*.5,step*.685,tall,chosen and B.rust or i==1 and B.green or "647046",1,4)
        u:icon(seasons[row.season],xx,y+399,min(step-2,30),chosen and B.red or B.sub)
    end
    if #series==1 then
        u:wrap("The first entry closes at the end of this season.",x+26,y+279,w-step-48,22,B.sub,"regular","left",3,26)
    end
    a.graph={right=right,step=step}
    u:hit("point",right-step*#series/2,y+305,step*#series,237)
    local opening=series[annual and data.report.count+1 or focus+1].opening
    u:text(amount(opening).." to "..amount(marker.closing),x+5,y+465,25,B.text,"bold","left",w*.61)
    u:text(signed(data.report.net),x+w-5,y+465,27,data.report.net<0 and B.red or B.green,"bold","right",w*.37)
    B.line(u,cx,y+500,w)
    local summary=data.report.prior>.000001 and "Earlier entries have totals only." or a.item=="coin"
        and signed(data.report.trade).." from standing orders & hamlets"
        or amount(data.report.made).." made here"
    u:text(summary,cx,y+541,21,B.sub,"bold",nil,w)
end
local function records(a,q,x,y,w)
    local u=a.ui
    local cx=x+w/2
    for j,num in ipairs({q.gain,q.spent}) do
        local xx=x+w*(j==1 and .247 or .753)
        u:text(j==1 and "Received" or a.item=="coin" and "Spent" or "Used or lost",xx,y+122,20,B.sub)
        u:text(signed(j==1 and num or -num),xx,y+163,30,j==1 and B.green or B.red,"bold",nil,w*.455)
    end
    B.line(u,cx,y+196,w)
    local first,last=B.pages(a,#q.rows,5,cx,y+559,280)
    for i=first,last do
        local line=q.rows[i]
        local title,icon,action,arg=describe(a.s,a.item,line)
        local yy=y+235+64*(i-first)
        local key="source_line:"..i
        u:rect(cx,yy,w,58,B.down(a,key) and B.mid or B.base,.84,7)
        u:icon(icon,x+33,yy,48)
        u:text(title,x+70,yy,21,B.text,"bold","left",w-208)
        u:text((line.credit and "+" or "-")..amount(line.n),x+w-36,yy,23,line.credit and B.green or B.red,"bold","right",105)
        if action then
            u:icon("next",x+w-17,yy,16,B.dull)
            u:hit(key,cx,yy,w,64,action,arg)
        end
    end
    if #q.rows==0 then
        u:icon(a.item,cx,y+328,121)
        u:text("No entries yet",cx,y+433,27,B.gold,"serif")
    end
end
function M.accounts(a)
    local s,u,id=a.s,a.ui,a.item
    local coin=id=="coin"
    local x,y,w,h,cx=B.start(a,coin and "Treasury" or D.item[id].name,1130,678,id)
    local split=x+w*.487
    if not a.book or a.book.id~=id or a.book.offset~=a.focus then
        local series,high=A.series(s,id)
        a.book={id=id,offset=a.focus,series=series,high=high,report=A.read(s,id,a.focus)}
    end
    B.tabs(a,{"This season","Past year"},"period",a.focus==0 and 1 or a.focus<0 and 2 or 0,x+w-306,y+39,414,57)
    u:rect(split,y+342,1.5,469,B.edge,.79)
    timeline(a,a.book,x+34,y,split-x-62)
    records(a,a.book.report,split+28,y,x+w-split-61)
    local step=(w-48)/3
    local by=y+h-54
    B.button(a,coin and "trade" or "stock:"..id,cx-step,by,step-15,66,coin and "Trade" or "In store",coin and "tool_trade" or "tool_stores")
    B.button(a,"instructions:"..id,cx,by,step-15,66,coin and "Reserve silver" or "Orders","scroll")
    B.button(a,coin and "budget" or "supply:"..id,cx+step,by,step-15,66,coin and "Services" or "Supply",coin and "hall" or "cart","green")
    B.done(a)
end
return M
