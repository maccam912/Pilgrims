local G=require("sim.game")
local W,C=G.world,G.core
local B=require("view.widgets")
local F=require("view.valley")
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
            id=b.type=="bridge" and "crossing" or b.type=="field" and "field" or b.type=="cabin" and "home" or b.type=="house" and "home" or "town"
        elseif s.roads[t.k] then id="road"
        elseif t.kind then id=t.kind=="sapling" and "tree" or t.kind
        elseif t.fert>100 then id="green" else id="empty" end
        pixels[#pixels+1]=colors[id]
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
    local x,y,w,h,cx=B.start(a,"Valley map",1082,678,"compass",s.name)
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
    for _,t in ipairs(s.map.tiles) do
        if t.kind=="ruin" then
            u:box("lozenge",left+half+t.x*d/W.N,top+half+t.y*d/W.N,11,11,B.light)
        end
    end
    local rx=left+d+40
    local rw=x+w-30-rx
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
    u:wrap("Tap the map to travel. A bridge opens the east bank. Search the pale ruins with Gather.",rx,y+436,rw,21,B.sub,"regular","left",4,26)
    B.button(a,"thinner",rx+rw*.5,y+h-132,rw,61,a.thin and "Show trees" or "Fade trees","leaf")
    B.button(a,"goto:"..W.center,rx+rw*.5,y+h-55,rw,60,"Centre on hall","home","green")
    B.done(a)
end
function M.jump(a,x,y)
    local m=a.mini
    local i=C.clamp(floor((x-m.x)*W.N/m.d)-W.R,-W.R+1,W.R-1)
    local j=C.clamp(floor((y-m.y)*W.N/m.d)-W.R,-W.R+1,W.R-1)
    a:clear()
    a.camera.x=(i-j)*72;a.camera.y=(i+j)*36
    a.camera.goal=nil
end
return M
