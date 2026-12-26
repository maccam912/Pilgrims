-- The same surveyed route appears at ground level and on the valley chart.
local G=require("sim.game")
local B=require("view.widgets")
local W,C,D=G.world,G.core,G.data
local min,max=math.min,math.max
local M={}
local colors={reuse="76DEFB",yard="76DEFB",site="76DEFB",new="7BFFAB",steps="FFA497",stone="FFBC50",ore="FFBC50",tree="FFBC50"}
local function label(s,k)
    if not k then return "Tap the starting point" end
    local b,t=s.map.build[k],s.map.tiles[k]
    if b then return D.building[b.type].name end
    if t.site then return W.land.sites[t.site].name end
    return (s.roads[k] and "Path" or "Land").."  ("..t.x..", "..t.y..")"
end
local function pin(u,x,y,id,size)
    u:box("coinback",x,y,size+4,size+4,B.light)
    u:box("coinback",x,y,size,size,B.dark)
    u:text(id,x,y,size*.65,B.light,"bold")
end
function M.overlay(a,view)
    local u,z=a.ui,a.camera.z
    local p=a.survey
    if p then
        for _,k in ipairs(p.steps) do
            local x,y=view(a,W.xy(k))
            if x>=-72*z and x<=u.w+72*z and y>=-36*z and y<=u.h+36*z then
                u:box("lozenge",x,y,138*z,69*z,"102523",.69)
                u:box("lozenge",x,y,120*z,60*z,colors[p.marks[k]],.84)
            end
        end
        local x,y=view(a,W.xy(p.to))
        pin(u,x,y,"B",45)
    end
    if a.origin then
        local x,y=view(a,W.xy(a.origin))
        pin(u,x,y,"A",45)
    end
end
local function prompt(a)
    if not a.origin then return "Tap a starting point","Or start again at the hall" end
    local p=a.survey
    if not p then return "From "..label(a.s,a.origin),"Tap a destination or open Map" end
    local info=C.units(p.tree,"tree").."  ·  "..C.units(p.stone+p.ore,"rock").."  ·  "..
        (p.stairs>0 and C.units(p.stairs,"tool") or C.units(p.yards,"yard"))
    if p.stairs>0 and not a.s.tech.roads then info="Learn Cobbled paths for steps" end
    return p.add==0 and "Already connected" or C.units(p.add,"new path tile"),info
end
function M.bar(a,x,y,w)
    local u,p=a.ui,a.survey
    local title,line=prompt(a)
    u:text(title,x+100,y-18,28,B.light,"serif","left",w-650)
    u:text(line,x+100,y+20,21,B.sub,"regular","left",w-650)
    B.button(a,a.origin and "survey_start" or "survey_home",x+w-441,y,174,69,a.origin and "New start" or "From hall")
    B.button(a,"survey_map",x+w-273,y,136,76,false,"tool_map","plain")
    B.button(a,"survey_lay",x+w-104,y,177,69,"Lay path","check",G.paths.ready(a.s,p) and "gold" or "muted")
end
function M.chart(a)
    local u,s,p=a.ui,a.s,a.survey
    local x,y,w,h,cx=B.start(a,"Survey a path",1082,678,"tool_road",s.name)
    local d=min(w*.52,h-133)
    local left,top=x+30,y+101
    local mx,my=left+d/2,top+d/2
    B.card(u,mx,my,d+10,d+10,B.dark,B.brass)
    u:box("minimap",mx,my,d,d)
    u:hit("jump",mx,my,d,d)
    a.mini={x=left,y=top+u.dy,d=d}
    local function pos(k)
        local i,j=W.xy(k)
        return mx+i*d/W.N,my+j*d/W.N
    end
    if p then
        for _,k in ipairs(p.steps) do
            local px,py=pos(k)
            u:rect(px,py,11,11,"0B2729",.85)
        end
        for _,k in ipairs(p.steps) do
            local px,py=pos(k)
            u:rect(px,py,6.5,6.5,colors[p.marks[k]])
        end
    end
    if a.origin then local xx,yy=pos(a.origin);pin(u,xx,yy,"A",30) end
    if p then local xx,yy=pos(p.to);pin(u,xx,yy,"B",30) end
    local rx=left+d+40
    local rw=x+w-rx-30
    local mid=rx+rw*.5
    local title=prompt(a)
    u:text(title,rx,y+119,30,B.gold,"serif","left",rw)
    local function endpoint(letter,k,at,text)
        pin(u,rx+16,y+at,letter,28)
        u:text(k and label(s,k) or text,rx+50,y+at,22,k and B.text or B.sub,"bold","left",rw-53)
    end
    endpoint("A",a.origin,179,"Tap the map to set a start")
    endpoint("B",p and p.to,228,"Tap the map to finish")
    B.line(u,mid,y+268,rw)
    if p then
        local rows={{"Lay on clear ground",p.new,"new"},{"Clear trees",p.tree,"tree"},{"Gather outcrops",p.ore+p.stone,"ore"},
            {"Cross existing yards",p.yards,"yard"}}
        if p.stairs>0 then rows[4]={"Steps through rock",C.units(p.stairs,"tool"),"steps"} end
        for i,row in ipairs(rows) do
            u:rect(rx+10,y+268+i*40,19,19,colors[row[3]],1,3)
            B.choices(u,rx+36,y+268+i*40,row[1],row[2],rw-36)
        end
        local ok,note=G.paths.ready(a.s,p)
        u:text(ok and "Blue links reuse paths, crossings and yards." or note,rx,y+474,19,ok and B.sub or B.gold,"regular","left",rw)
    else
        u:wrap("Green tiles can be laid at once. Gold tiles need a worker to gather wood or rock. Blue links reuse paths, crossings and yards.",rx,y+317,rw,22,B.text,"regular","left",5,28)
        u:wrap("Zoom in to set either pin more precisely.",rx,y+462,rw,21,B.sub,"regular","left",2,25)
    end
    B.button(a,a.origin and "survey_start" or "survey_home",mid-rw*.255,y+h-141,rw*.47,62,a.origin and "New start" or "From hall")
    B.button(a,"survey_zoom",mid+rw*.255,y+h-141,rw*.47,62,"Zoom in","target")
    B.button(a,"survey_lay",mid,y+h-61,rw,67,"Lay path","check",G.paths.ready(a.s,p) and "gold" or "muted")
    B.done(a)
end
return M
