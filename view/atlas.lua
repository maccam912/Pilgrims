local G=require("sim.game")
local R,D,C,W=G.realm,G.data,G.core,G.world
local B=require("view.widgets")
local M={}
local floor,min,max=math.floor,math.min,math.max
function M.draw(a,left,top,d,journey,preview)
    local u,s=a.ui,a.s
    local function at(id)
        local land=R.lands[id]
        return left+land.x*d*.01,top+land.y*d*.01
    end
    B.card(u,left+d/2,top+d/2,d+10,d+10,B.dark,B.brass)
    u:box("atlas",left+d/2,top+d/2,d,d)
    u:rect(left+d/2,top+d/2,d,d,"0A201E",.19)
    local edges={}
    local function stroke(path,col)
        if not path then return end
        for i=2,#path do
            local p,q=path[i-1],path[i]
            edges[p*16+q]=col;edges[q*16+p]=col
        end
    end
    if journey then
        for _,leg in ipairs(journey.legs) do stroke(leg.path,B.green) end
    end
    stroke(preview,journey and B.light or "FFE177")
    for _,pair in ipairs(R.links) do
        local p,q=unpack(pair)
        local x0,y0=at(p);local x1,y1=at(q)
        local active=R.town(s,p) and R.town(s,q)
        local lit=edges[p*16+q]
        local n=math.ceil(math.sqrt((x1-x0)^2+(y1-y0)^2)/13)
        for j=1,n-1 do
            local t=j/n
            local x,y=x0*(1-t)+x1*t,y0*(1-t)+y1*t
            local rim=lit and not journey and 14 or 8
            local size=lit and (journey and 8 or 10) or active and 6 or 4
            u:box("coinback",x,y,rim,rim,"34291A",.71)
            u:box("coinback",x,y,size,size,lit or (active and "FFF4A1" or "FFE5B6"),(journey or preview) and not lit and .37 or 1)
        end
    end
    for i,land in ipairs(R.lands) do
        local x,y=at(i)
        local town,open=R.town(s,i),R.open(s,i)
        local active=i==a.placeId
        local home=journey and i==journey.origin
        local here=journey and i==journey.at
        if journey then open=G.crossing.eligible(s,journey.trip,i) end
        local color=town and (town.over and B.red or i==s.province and B.gold or B.green) or open and B.aqua or B.dull
        if journey then
            color=here and B.light or journey.seen[i] and B.green or open and B.gold or B.dull
        end
        local r=active and 69 or town and 59 or 53
        u:box("coinback",x,y+4,r+4,r+4,B.dark,.68)
        u:box("coinback",x,y,r,r,active and B.light or color)
        u:box("coinback",x,y,r-6,r-6,(here or not journey and i==s.province) and "624027" or B.ink)
        u:icon(here and "lantern" or land.icon,x,y,r*.71,"FFFFFF",open and 1 or .48)
        if town or not open then
            u:box("coinback",x+r*.35,y+r*.33,26,26,B.dark)
            local badge=town and (town.over and "alert" or i==s.province and "home" or "check") or "lock"
            if journey then
                badge=home and "home" or here and "flag" or journey.seen[i] and "check" or open and "next" or "lock"
            elseif s.realm.returned and town and not town.over and i~=s.province then badge="star";color=B.gold end
            u:icon(badge,x+r*.35,y+r*.33,19,color)
        end
        if not journey or not journey.pending then u:hit((journey and "stop:" or "land:")..i,x,y,max(68,r),max(68,r)) end
    end
end
return M
