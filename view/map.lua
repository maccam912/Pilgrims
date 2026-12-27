local G=require("sim.game")
local W,C=G.world,G.core
local B=require("view.widgets")
local F=require("view.valley")
local Districts=require("view.wards")
local Hamlets=require("view.hamlets")
local Survey=require("view.survey")
local M={}
local floor,max,min=math.floor,math.max,math.min
local palette={
    border="263E40",water="3B96B1",tree="25594D",stone="D2CAC0",ore="C2734C",ridge="657073",
    ruin="FFF1AD",green="7A9E64",field="E6B863",empty="8AA569",road="D3AF76",home="FFF7E5",town="C57548",crossing="FECD79"
}
local colors={}
for k,c in pairs(palette) do colors[k]=string.char(tonumber(c:sub(1,2),16),tonumber(c:sub(3,4),16),tonumber(c:sub(5,6),16),255) end
local function paint(a)
    local s=a.s
    if a.miniVersion==s.map.revision then return end
    local pixels={}
    for _,t in ipairs(s.map.tiles) do
        local b=s.map.build[t.k]
        local id
        if b then
            id=b.type=="bridge" and "crossing" or b.type=="field" and "field" or G.data.building[b.type].beds and "home" or "town"
        elseif s.roads[t.k] then id="road"
        elseif t.kind then id=t.kind=="sapling" and "tree" or t.kind
        elseif t.fert>100 then id="green" else id="empty" end
        -- Defold uploads dynamic textures with their bottom row first.
        -- Keep the marker and hit-test axes in top-to-bottom map coordinates.
        pixels[W.key(t.x,-t.y)]=colors[id]
    end
    local data=table.concat(pixels)
    if not a.mapCreated then
        local ok,why=gui.new_texture("minimap",W.N,W.N,"rgba",data,true)
        assert(ok,tostring(why))
    else gui.set_texture_data("minimap",W.N,W.N,"rgba",data,true) end
    a.mapCreated=true; a.miniVersion=s.map.revision
end
function M.map(a)
    paint(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Valley map",1082,678,"tool_map")
    B.tabs(a,{"Terrain","Sites","Districts","Hamlets"},"tab",a.tab,cx+94,y+39,w-423,57)
    local d=min(w*.52,h-133)
    local left=x+30; local top=y+101
    local half=d*.5
    B.card(u,left+half,top+half,d+10,d+10,B.dark,B.brass)
    u:box("minimap",left+half,top+half,d,d)
    u:hit("jump",left+half,top+half,d,d)
    a.mini={x=left,y=top+u.dy,d=d}
    local x0,y0=W.xy(F.tile(a,u.w/2,u.h/2))
    local fx,fy=left+half+x0*d/W.N,top+half+y0*d/W.N
    u:box("coinback",left+half,top+half,12,12,B.dark)
    u:box("coinback",left+half,top+half,8,8,B.gold)
    u:icon("target",fx,fy,44,"FFFFFF")
    if a.tab==1 then
        for _,k in ipairs(s.map.ruins) do
            local t=s.map.tiles[k]
            if t.kind=="ruin" then
            u:box("lozenge",left+half+t.x*d/W.N,top+half+t.y*d/W.N,11,11,B.light)
            end
        end
    elseif a.tab==3 then
        Districts.markers(a,left+half,top+half,d)
    elseif a.tab==4 then
        Hamlets.pins(a,left+half,top+half,d)
    else
        for _,k in ipairs(s.map.sites) do
            local t=s.map.tiles[k]
            local spec=W.land.sites[t.site]
            local xx,yy=left+half+t.x*d/W.N,top+half+t.y*d/W.N
            local selected=W.land.types[a.siteType or 1]==t.site
            if selected then
                u:box("coinback",xx,yy,44,44,B.gold)
                u:box("coinback",xx,yy,39,39,B.dark)
                u:icon(spec.icon,xx,yy,33)
                if s.map.build[k] then u:icon("check",xx+18,yy-14,18,B.green) end
                u:hit("look:"..k,xx,yy,50,50)
            else
                u:box("coinback",xx,yy,14,14,B.ink)
                u:box("coinback",xx,yy,10,10,spec.col)
            end
        end
    end
    local rx=left+d+40
    local rw=x+w-30-rx
    if a.tab==4 then
        Hamlets.places(a,rx,y,rw,h)
        B.done(a)
        return
    elseif a.tab==3 then
        Districts.list(a,rx,y,rw,h)
        B.done(a)
        return
    end
    if a.tab==2 then
        local selected=a.siteType or 1
        for i,kind in ipairs(W.land.types) do
            local spec=W.land.sites[kind]
            local xx=rx+((i-1)%2+.5)*rw*.5
            local yy=y+140+floor((i-1)/2)*86
            B.button(a,"site:"..i,xx,yy,rw*.5-8,72,spec.short,spec.icon,i==selected and "select" or nil)
        end
        local kind=W.land.types[selected]
        local spec=W.land.sites[kind]
        u:text(spec.name,rx+5,y+393,30,B.gold,"serif","left",rw-8)
        u:wrap(spec.text,rx+6,y+439,rw-13,21,B.sub,"regular","left",4,25)
        local closest=W.land.closest(s,W,kind,W.center,true)
        local text=closest and ("Nearest site  ·  "..W.distance(closest,W.center).." tiles") or "View workshop"
        B.button(a,closest and "look:"..closest or "browse:"..spec.works,rx+rw/2,y+h-78,rw-9,73,text,closest and "compass" or spec.works,"gold")
        B.done(a)
        return
    end
    u:text(G.data.climates[s.region].name,rx,y+127,29,B.gold,"serif","left")
    u:text((W.N-2).." × "..(W.N-2).." ground tiles  ·  Map "..s.seed,rx,y+170,19,B.sub,"regular","left",rw)
    local legend={{"tree","Woods"},{"water","River"},{"stone","Stone"},{"ore","Iron"},{"ridge","Ridge"},{"ruin","Ruins"},{"home","Homes"},{"town","Worksites"}}
    for i,r in ipairs(legend) do
        local xx=rx+((i-1)%2)*rw*.51
        local yy=y+222+floor((i-1)/2)*42
        u:rect(xx+12,yy,23,23,palette[r[1]],1,4)
        u:text(r[2],xx+38,yy,21,B.text,"regular","left")
    end
    B.line(u,rx+rw/2,y+394,rw)
    u:wrap("Tap to travel. Search pale ruins with Gather. Choose Sites to locate deposits and springs.",rx,y+436,rw,21,B.sub,"regular","left",4,26)
    B.button(a,"thinner",rx+rw*.5,y+h-132,rw,61,a.thin and "Show trees" or "Fade trees","leaf")
    B.button(a,"goto:"..W.center,rx+rw*.5,y+h-55,rw,60,"Centre on hall","home","green")
    B.done(a)
end
function M.pathbook(a)
    require("view.pathbook").draw(a)
end
function M.survey_map(a)
    paint(a)
    Survey.chart(a)
end
function M.jump(a,x,y)
    local m=a.mini
    local i=C.clamp(floor((x-m.x)*W.N/m.d)-W.R,-W.R+1,W.R-1)
    local j=C.clamp(floor((y-m.y)*W.N/m.d)-W.R,-W.R+1,W.R-1)
    if a.page=="survey_map" then
        a:plan_path(W.key(i,j))
        return
    end
    a:clear()
    a.camera.x=(i-j)*72;a.camera.y=(i+j)*36
    a.camera.goal=nil
end
return M
