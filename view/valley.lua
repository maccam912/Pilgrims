-- Terrain, ornaments and settlement all use a 2:1 orthographic ground grid.
local Draw=require("view.draw")
local Widgets=require("view.widgets")
local sprites=Draw.sprites
local masks=require("view.shapes")
local V=require("sim.wards")
local Survey=require("view.survey")
local Bridge=require("view.bridge")
local River=require("view.riverfront")
local ridge=require("view.ridges")
local Wildlife=require("view.wildlife")
local Light=require("view.light")
local Air=require("view.air")
local G=require("sim.game")
local C,W,E,D=G.core,G.world,G.work,G.data
local F={}
local ceil,sin,cos,floor,pi,min,max,abs=math.ceil,math.sin,math.cos,math.floor,math.pi,math.min,math.max,math.abs
local function blend(a,b,f) return a+(b-a)*f end
local tree={"fir1","fir2","fir3","oak","birch"}
function F.origin()
    return {x=2,y=-25,z=1.11,dx=0,dy=0}
end
function F.view(a,x,y)
    local c=a.camera
    return a.ui.w*.5+((x-y)*72-c.x)*c.z,a.ui.h*.5+((x+y)*36-c.y)*c.z
end
-- A drag or pinch while comparing sites may have left the preview
-- outside the playable area. Keep the selection and offer to return.
function F.site_visible(a)
    local u=a.ui
    local function visible(k)
        local x,y=F.view(a,W.xy(k))
        return x>=u.pad+24 and x<=u.w-u.pad-24 and y>=u.top+94 and y<=u.h-u.bottom-106
    end
    if a.tool=="bridge" then
        local span=W.span(a.s,a.sel)
        if span then return visible(span.near) and visible(span.far) end
    end
    return visible(a.sel)
end
function F.tile(a,x,y)
    local c=a.camera
    local u,v=((x-a.ui.w*.5)/c.z+c.x)/144,((y-a.ui.h*.5)/c.z+c.y)/72
    return W.key(floor(u+v+.5),floor(v-u+.5))
end
function F.clamp(c)
    local u,v=c.x/144,c.y/72
    local x,y=C.clamp(u+v,1-W.R,W.R-1),C.clamp(v-u,1-W.R,W.R-1)
    c.x=(x-y)*72;c.y=(x+y)*36
end
function F.zoom(a,nextz,x,y)
    local c=a.camera
    nextz=C.clamp(nextz,.56,2.38)
    x=x or a.ui.w*.5; y=y or a.ui.h*.5
    c.x=c.x+(x-a.ui.w*.5)*(1/c.z-1/nextz)
    c.y=c.y+(y-a.ui.h*.5)*(1/c.z-1/nextz)
    c.z=nextz;c.goal=nil;F.clamp(c)
end
function F.center(a,k,offset)
    local x,y=W.xy(k)
    local c=a.camera
    c.dx=0;c.dy=0
    c.goal={(x-y)*72+(offset or 0)/c.z,(x+y)*36-27}
end
local Stride=require("view.stride")
local steps=Stride.view
function F.update(a,dt)
    Light.advance(a,dt)
    Air.advance(a,dt)
    local c=a.camera
    local focus=not a.tool and not a.cutaway and a.sel
    if focus and (not a.peek or a.peek.k~=focus) then a.peek={k=focus,f=0} end
    if a.peek then
        local step=a.settings.still and 1 or dt*6
        a.peek.f=min(1,a.peek.f+(focus and step or -step))
        if not focus and a.peek.f<=0 then a.peek=nil end
    end
    if a.follow and not a.page then
        local p=C.getperson(a.s,a.follow)
        if p and not p.away then
            local x,y=steps(a,a.s,p)
            c.goal={(x-y)*72,(x+y)*36-19}
        else a.follow=nil;c.goal=nil end
    elseif a.tracking and not a.page then
        local b=a.s.map.build[a.tracking]
        if b and b.journey then
            local x,y=G.hamlets.track(a.s,b,a.part)
            if x then c.goal={(x-y)*72,(x+y)*36-21} else a.tracking=nil end
        else a.tracking=nil end
    end
    if c.goal then
        local k=1-math.exp(-12.5*dt)
        local kx,ky=k,k
        if a.follow and not a.page then
            -- Tighten only once the traveller is in view. At high speed
            -- there is less room to trail vertically between the two bars.
            local distance=max(abs(c.x-c.goal[1]),abs(c.y-c.goal[2]))*c.z
            local rate=a.speed*c.z*min(1,max(0,(800-distance)/400))
            kx=1-math.exp(-12.5*max(1,.11*rate)*dt)
            ky=1-math.exp(-12.5*max(1,.26*rate)*dt)
        end
        c.x=blend(c.x,c.goal[1],kx);c.y=blend(c.y,c.goal[2],ky)
        local dz=0
        if c.goal[3] then
            c.z=blend(c.z,c.goal[3],k)
            dz=abs(c.z-c.goal[3])*500
        end
        if abs(c.x-c.goal[1])+abs(c.y-c.goal[2])+dz<.4 then c.goal=nil end
    elseif not a.touch then
        c.x=c.x+c.dx*dt;c.y=c.y+c.dy*dt
        c.dx=c.dx*math.exp(-8.4*dt);c.dy=c.dy*math.exp(-8.4*dt)
        if abs(c.dx)<1 then c.dx=0 end
        if abs(c.dy)<1 then c.dy=0 end
    end
    F.clamp(c)
end
local function image(u,id,x,y,z,flip,col,alpha)
    local meta=sprites[id]
    local h=flip and -z or z
    u:box(id,x+meta[3]*h,y+meta[4]*z,meta[1]*h,meta[2]*z,col,alpha)
end
local function shadow(u,x,y,w,z,alpha)
    u:box("shadow",x+w*z*.067,y+2*z,w*z,w*z*.462,"182321",alpha or .4)
end
local function land(a,s,u,c)
    local n=u:box("terrain",u.w*.5,u.h*.5,u.w,u.h)
    gui.set(n,"camera",vmath.vector4(c.x,c.y,u.w/c.z,u.h/c.z))
    gui.set(n,"climate",vmath.vector4(s.phase,s.width,s.day%96,a.settings.still and 0 or a.ambient%2048))
    gui.set(n,"valley",vmath.vector4(s.map.sweep,s.map.bend,s.map.shade,s.snowpack or 0))
    local l=Light.sky(a)
    gui.set(n,"province",vmath.vector4(s.province or 1,l.r,l.g,l.b))
    gui.set(n,"sky",vmath.vector4(a.air and a.air.rain or 0,l.shade,l.amber,0))
    u.daylight=l
end
local function visual(s,b,anim)
    if not b.done then return "site" end
    if b.type=="hamlet" then return G.hamlets.figure(b) end
    if b.type=="field" then
        if (b.sown or 0)<1 or b.harvest>=1 then return "furrows" end
        if b.growth<.71 then return "greenplot" end
        return Widgets.source(b.type,b.crop)
    end
    if b.type=="mill" or b.type=="sawyer" then
        return River.frame(s,b,anim)
    end
    return b.type
end
local function jetty(u,s,t,x,y,z,snow,tint,alpha)
    local id,offset=River.jetty(s,t,snow)
    if id then image(u,id,x+72*offset*z,y+36*offset*z,z,false,tint,alpha) end
end
local function art(s,t,anim,snow)
    local b=s.map.build[t.k]
    local id,scale
    if b then
        id=visual(s,b,anim);scale=1
        if b.type=="bridge" and not b.done then id=Bridge.section(s,b,t.k) end
    elseif t.site then id,scale=t.site,1.08
    elseif t.kind=="tree" or t.kind=="sapling" then
        local index=t.alt<.54 and floor(t.flavor*23)%3+1 or (t.flavor>.237 and 4 or 5)
        id=tree[index]
        if not snow and (s.day%96)>=47+t.flavor*12 and index>3 then id=index==4 and "golden" or "russet" end
        scale=(.758+t.flavor*.477)*(t.kind=="sapling" and .426 or 1)
    elseif t.kind=="ore" then id,scale="ironstone",.85+t.flavor*.36
    elseif t.kind=="ridge" and s.roads[t.k] then
        local function links(d) return (s.roads[t.k+d] or s.map.build[t.k+d]) and 1 or 0 end
        id,scale=links(1)+links(-1)>=links(W.N)+links(-W.N) and "passx" or "passy",1
    elseif t.kind=="ridge" then id,scale=ridge(s,t)
    elseif t.kind=="stone" then id,scale="boulder",.92+t.flavor*.41
    elseif t.kind=="ruin" then id,scale="ruin",1.08
    end
    if snow and id and sprites[id.."_snow"] then id=id.."_snow" end
    return id,scale
end
-- Narrow, translucent tracks run up to the doors and the existing path
-- network. A pair of worn tiles shares a single connecting stroke.
local function track(u,s,t,x,y,z,snow)
    local k=t.k
    local f=min(1,s.tracks[k]/W.path_marks)
    local tint=snow and "8D8F97" or "C7A371"
    local width=19+9*f
    local function link(d,dx,dy)
        local n=k+d
        if abs(d)==W.N and s.map.tiles[n] and s.map.tiles[n].wet then return end
        if s.roads[n] or s.map.build[n] or d>0 and (s.tracks[n] or 0)>=W.faint_marks then
            local strength=min(f,((s.tracks[n] or 0)>0 and s.tracks[n] or W.path_marks)/W.path_marks)
            u:box(snow and "tracks_snow" or "tracks",x+dx*z,y+dy*z,90*z,width*z,"FFFFFF",.44+.5*strength,nil,dx*dy<0 and 26.565 or -26.565)
        end
    end
    link(1,36,18);link(-1,-36,-18);link(W.N,-36,18);link(-W.N,36,-18)
    u:box("dirt",x,y,1.8*width*z,width*z,tint,.32+.39*f)
end
-- A whole junction is one sprite at every zoom. Beds and workshops
-- still connect to the lane even when their footprints cover the end.
local function road(u,s,t,x,y,z,snow)
    local k,b,r=t.k,s.map.build,s.roads
    local up,down=b[k-W.N],b[k+W.N]
    local mask=((b[k+1] or r[k+1]) and 1 or 0)+((b[k-1] or r[k-1]) and 2 or 0)
        +((down and down.type~="bridge" or r[k+W.N]) and 4 or 0)
        +((up and up.type~="bridge" or r[k-W.N]) and 8 or 0)
    local id=s.tech.roads and "cobbles" or "lane"
    u:box((snow and "frost_" or "")..id..mask,x,y,144*z,72*z,nil,.98)
end
local function valid(s,id,t)
    local m=s.map
    if id=="survey" then
        return (not t.wet or m.bridges[t.k]) and (not t.far or m.far) and
            (t.kind~="ridge" or s.tech.roads) and t.kind~="ruin" and t.kind~="sapling"
    end
    if m.build[t.k] or m.queue[t.k] or t.far and not m.far or abs(t.x)>=W.R or abs(t.y)>=W.R then return false end
    if id=="bridge" then return t.wet end
    if id=="road" and s.roads[t.k] then return true end
    if t.wet or t.kind and t.kind~="tree" and t.kind~="sapling" then return false end
    local d=D.building[id]
    if t.site or d and d.site then return d and d.site==t.site end
    if id=="road" then return not t.kind end
    if id=="hamlet" then return W.survey(s,t.k,id)>0 end
    if d.ward and not V.spaced(s,t.k,W) then return false end
    if d.terrain=="bank" then return t.bank end
    if d.terrain=="far" then return t.far end
    if d.terrain=="stone" or d.terrain=="ore" then return W.survey(s,t.k,id)>0 end
    return true
end
local doors={cabin=true,house=true,fish=true,gather=true,hunt=true,hall=true,tavern=true}
local chimneys={cabin={-30,-75},house={-32,-94},healer={-33,-74},forester={-59,-68},smoke={-8,-82},smith={-21,-89},bakery={-29,-84},clinic={-29,-90},bath={-28,-85},kiln={0,-59}}
local function smoke(a,u,x,y,z,b,winter,alpha)
    local pair=chimneys[b.type]
    if pair and (b.staff>0 and not b.wait or b.residents and b.residents>0 and a.s.warm>.18 and (winter or a.s.temp<15)) then
        local adv=a.ambient*.42+b.k*.39
        local wind=a.s.weather==7 and 42 or 17
        for i=1,4 do
            local t=(adv+i*.25)%1
            local r=13+25*t
            u:box("glow",x+(pair[1]+sin(t*4)*3+t*wind)*z,y+(pair[2]-47*t)*z,r*z,r*1.29*z,"FCF3DB",.52*(1-t)*alpha)
        end
    end
end
local function people(a,s,rows,u)
    local c=a.camera
    local z=c.z
    local focus
    for _,p in ipairs(s.people) do if not p.away then
        local x,y,dx,dy,travel=steps(a,s,p)
        local sx,sy=F.view(a,x,y)
        if sx>=-60 and sy>=-60 and sx<u.w+60 and sy<u.h+70 then
            local back=dy+dx<0 and "1" or "0"
            local step=travel and not a.settings.still and floor(((a.scenery or 0)*10+p.id)%8) or 2
            local id="walker"..p.outfit..back..step
            local rz=z*(C.adult(s,p) and .9 or .702)
            local key=x+y
            local row=floor(key+.062)
            if rows[row] then
                local list=rows[row]
                local entry={sx,sy,id,rz,dx-dy<0,p.load,key}
                if p.id==a.follow then focus={sx,sy,row,p.k,entry}
                else list[#list+1]=entry end
            end
        end
    end end
    if focus then
        local list=rows[focus[3]]
        list[#list+1]=focus[5]
        return focus
    end
end
local function wagons(a,s,rows,u)
    local watched
    for _,b in ipairs(s.map.hamlets) do
        local x,y,dx,dy,k,pos=G.hamlets.track(s,b,min(1,a.part or 0))
        if x then
            local sx,sy=F.view(a,x,y)
            local i=floor(x+y+.29)
            local row=rows[i]
            if row and sx>=-135 and sy>=-90 and sx<=u.w+135 and sy<=u.h+142 then
                local back=dx+dy<0 and "1" or "0"
                local frame=a.settings.still and 2 or floor(pos*24)%8
                local q=s.map.tiles[k].kind=="ridge" and 8 or 0
                row[#row+1]={sx,sy-q*a.camera.z,"wagon"..back..frame,a.camera.z*.96,dx-dy<0,false,x+y,79}
                if a.tracking==b.k then watched={sx,sy,i,k} end
            end
        end
    end
    return watched
end
local function sign_for(s,b)
    if b.staff>0 or D.building[b.type].jobs==0 then return end
    if b.want==0 then return "pause" end
    if not b.wait then return "people" end
    if b.wait=="Rock exhausted" or b.wait=="Needs neighbours" then return "alert" end
    if b.wait:find("Needs") then
        local _,missing=E.block(s,b)
        if missing then return missing,true end
    end
end
local function live(a,s,u,c)
    local z=c.z
    local snow=(s.snowpack or 0)>=.42
    local comparing=a.page=="address"
    local street=a.cutaway or comparing
    local lite=street or u.w*u.h/(z*z)>1170000
    local marked=comparing and a.topic.list[a.index].home.k or a.sel
    local radius=a.radius
    if comparing then
        radius=nil
        if a.topic.skill then radius=a.topic.path==1 and G.keepsakes.homeRadius or G.keepsakes.workRadius end
    end
    local mode=a.tool
    local harvest=mode=="mark" and a.touch and a.touch.harvest
    local low=max(-2*W.R,floor((c.y-u.h*.5/z-67)/36))
    local high=min(2*W.R,ceil((c.y+u.h*.5/z+255)/36))
    local left=floor((c.x-u.w*.5/z-145)/72)
    local right=ceil((c.x+u.w*.5/z+145)/72)
    -- A deck and both its aprons are ground for foot and wagon traffic.
    -- Sorting them as buildings hides people as they step onto each tile.
    local decks={}
    local objects,rows={[low-1]=decks},{[low-1]={}}
    local hilites={}
    a.signs=hilites
    local m=s.map
    local selected=m.build[marked]
    local woodland=radius and marked and D.building[mode] and D.building[mode].terrain=="wood" and m.tiles[marked]
    local workTiles
    if woodland and mode=="forester" then
        local trees,empty=W.tree_options(s,marked,a.methods.forester)
        workTiles={}
        for _,key in ipairs(a.methods.forester==2 and empty or trees) do workTiles[key]=true end
    end
    local span=selected and selected.type=="bridge"
    local drawn={}
    a.hulls=drawn
    for i=low,high do
        objects[i]={};rows[i]={}
        for j=left+(i-left)%2,right,2 do
            local x,y=(i+j)*.5,(i-j)*.5
            local k=W.key(x,y)
            local t=m.tiles[k]
            if t then
                local sx,sy=u.w*.5+(j*72-c.x)*z,u.h*.5+(i*36-c.y)*z
                local b=m.build[k]
                local inReach=radius and marked and not t.wet and W.within(marked,k,radius)
                    and (not woodland or t.far==woodland.far)
                local timber=workTiles and workTiles[k] or not workTiles and woodland and inReach and t.kind=="tree" and k~=marked and not m.queue[k] and not b
                local faded=woodland and not timber and t.kind=="tree"
                local id,scale=art(s,t,a.scenery or 0,snow)
                if not b and id and t.kind~="ridge" and not t.site then
                    sx=sx+z*(t.flavor-.5)*28;sy=sy+z*(t.alt-.5)*17
                end
                if b and not t.wet then
                    if street then
                        u:box("lozenge",sx,sy,138*z,68*z,b.done and "284139" or "964C2F",.87)
                    else
                        if not lite then u:box("dirt",sx,sy+2*z,158*z,83*z,snow and "908873" or "8C603A",.58) end
                        u:box("dirt",sx,sy,132*z,65*z,snow and "D0CCBC" or "C89660",.73)
                    end
                elseif s.roads[k] then
                    road(u,s,t,sx,sy,z,snow)
                    if not lite then
                        local post=Light.onroad(s,t)
                        if post~=nil then
                            local row=rows[i]
                            row[#row+1]={sx-6*z,sy-19*z,k,post=post}
                        end
                    end
                elseif (s.tracks[k] or 0)>=W.faint_marks and not lite then
                    track(u,s,t,sx,sy,z,snow)
                elseif not t.wet and t.kind~="ridge" then
                    if not lite and t.kind=="tree" and not faded then
                        u:box("dirt",sx,sy+6*z,180*z,83*z,snow and "81A4BB" or "355D38",.32)
                    end
                    if not lite and not snow and (t.alt>.68 or t.bank) and z>.65 then
                        local sid=t.bank and (t.alt>.42 and "reeds" or "pebble") or (t.flavor>.55 and "flowers" or (t.alt>.942 and "bush" or "pebble"))
                        local jitter=t.bank and ((t.far and -1 or 1)*t.shore*62) or ((t.flavor-.5)*64)
                        image(u,sid,sx+jitter*z,sy+(t.bank and jitter*.5 or 19*(t.alt-.5))*z,z*(.39+t.flavor*.589),t.alt>.5,nil,.91)
                    end
                end
                local grade=u.daylight
                u.daylight=nil
                if mode and mode~="mark" and sy>0 and sy<u.h+36*z and sx>0 and sx<u.w+72*z then
                    local ok=valid(s,mode,t)
                    local clr=ok and "FFF5C7" or "A35638"
                    local stroke=mode=="road" and a.touch and a.touch.stroke
                    local change=stroke and stroke.cells[k]
                    if change then
                        clr=change==1 and "70FFC4" or change==-1 and "FF9F86" or "BA544B"
                        u:box("lozenge",sx,sy,142*z,71*z,clr,change==0 and .22 or .6)
                    elseif (mode=="survey" or mode=="road") and G.paths.kept(s,k) then
                        clr="FADA88";ok=true
                        u:box("lozenge",sx,sy,136*z,68*z,"32402D",.89)
                        hilites[#hilites+1]={sx,sy,0,"leaf",k}
                    elseif ok and (mode=="bridge" or mode=="fish" or mode=="sawyer" or mode=="mine" or mode=="quarry" or mode=="hamlet" or t.site) then
                        u:box("lozenge",sx,sy,141*z,70*z,"5AFFBC",.47)
                    end
                    u:box("tileline",sx,sy,144*z,72*z,clr,ok and .64 or .145)
                end
                local gathering=harvest and harvest.cells[k]
                if gathering then
                    local clr=gathering==1 and "70FFC4" or gathering==-1 and "FF9F86" or "BA544B"
                    u:box("lozenge",sx,sy,146*z,73*z,clr,.6)
                    u:box("tileline",sx,sy,150*z,75*z,clr)
                elseif (k==marked and mode~="bridge") or span and b==selected or mode=="mark" and m.queue[k] then
                    u:box("lozenge",sx,sy,146*z,73*z,"FFDA79",.59)
                    u:box("tileline",sx,sy,150*z,75*z,"FFECB0")
                    u:box("tileline",sx,sy,155*z,77*z,"FFECB0",.62)
                elseif inReach then
                    u:box("lozenge",sx,sy,144*z,72*z,"85DC9C",timber and .56 or workTiles and .08 or .21)
                end
                u.daylight=grade
                if id then
                    local sz=scale*z
                    if not t.wet and not lite and not faded then
                        if b then
                            u:box("dirt",sx+16*z,sy-8*z,151*z,64*z,"14282A",.41,nil,13)
                            shadow(u,sx,sy,b.type=="well" and 69 or 131,z,.47)
                        else
                            local wd=t.kind=="ridge" and 116 or (t.kind=="tree" and 71 or 64)
                            u:box("dirt",sx+28*sz,sy-9*sz,wd*1.46*sz,wd*.53*sz,"12292A",.32,nil,17)
                            shadow(u,sx,sy,wd,sz,.4)
                        end
                    end
                    if lite and not street and not t.wet and not b and not faded then shadow(u,sx,sy,87,sz,.49) end
                    local row=m.bridges[k] and decks or objects[i]
                    local alpha=1
                    if not b and (mode and mode~="mark" or a.thin) and t.kind=="tree" then
                        alpha=timber and .93 or woodland and .25 or .39
                    end
                    if street then
                        if b and b.type~="bridge" or t.site then
                            local dim=sprites[id]
                            sz=sz*min(83/dim[1],63/dim[2])
                            sx=sx-dim[3]*sz;sy=sy-dim[4]*sz-4*z
                        elseif t.kind=="tree" or t.kind=="sapling" or t.kind=="ridge" then sz=sz*.57;alpha=.4 end
                    end
                    row[#row+1]={id,sx,sy,sz,alpha,b,k,t}
                end
            end
        end
    end
    local watched
    if not street then
        Wildlife.draw(a,rows,F.view)
        watched=wagons(a,s,rows,u)
        watched=people(a,s,rows,u) or watched
        if not watched and a.peek and not span then
            local x,y=W.xy(a.peek.k)
            local sx,sy=F.view(a,x,y)
            watched={sx,sy-12*z,x+y,fade=a.peek.f}
        end
    end
    for i=low-1,high do
        for _,v in ipairs(objects[i]) do
            local id,x,y,sz,alpha,b,k,t=unpack(v,1,8)
            local tint=(a.place==k and mode and "C8DAA5" or nil)
            local dim=sprites[id]
            if watched and not t.wet and (i>watched[3] or k==watched[4]) then
                local dx=abs(watched[1]-x-dim[3]*sz)-.5*dim[1]*sz
                local dy=abs(watched[2]-17*z-y-dim[4]*sz)-.5*dim[2]*sz
                -- Reveal a traveller or an inspected workshop under the
                -- foreground roofs. Adjacent streets keep their full colour.
                local obscures=min(1,((a.follow and 28 or 53)-dx/z)/25,((watched.fade and 38 or 26)-dy/z)/24)
                if obscures>0 then alpha=alpha*(1-(watched.fade and .85*watched.fade or .81)*obscures) end
            end
            if b and b.type=="bridge" then
                Bridge.apron(u,s,k,x,y,sz,snow,image)
            elseif b and b.done and b.type=="fish" and not street then
                jetty(u,s,t,x,y,sz,snow,tint,alpha)
            end
            image(u,id,x,y,sz,false,tint,alpha)
            if not b and t.kind=="tree" then Air.leaves(a,u,id,x,y,sz,t) end
            if b or t.site or m.queue[k] or t.kind and t.kind~="ridge" then
                local top=dim[4]-.5*dim[2]
                local w=dim[1]*sz
                local gathering=harvest and harvest.cells[k]
                drawn[#drawn+1]={k=b and b.k or k,x=x+dim[3]*sz,y=y+dim[4]*sz,
                    w=w,h=dim[2]*sz,mask=masks[id],building=b~=nil,faded=alpha<.5}
                if b and b.done then
                    if not street then Light.panes(a,u,image,b,id,x,y,sz,alpha,lite) end
                    if not lite and not a.settings.still then smoke(a,u,x,y,sz,b,snow,alpha) end
                    if not lite and doors[b.type] and snow and s.warm>.7 and (b.residents or b.staff)>0 then
                        u:box("glow",x-17*z,y-8*z,62*z,38*z,"FFB348",.32*alpha)
                    end
                    if not street then
                        local icon,short=sign_for(s,b)
                        if icon then hilites[#hilites+1]={x,y+top*sz-6,0,icon,b.k,short=short} end
                    end
                elseif b and not street then
                    if b.type~="bridge" or id=="bridgeworks" or id=="bridgeworks_snow" then
                        hilites[#hilites+1]={x,y+top*sz-10,1,1-b.remaining/b.work,b.k,half=lite and 10 or 22}
                    end
                elseif gathering==1 or m.queue[k] and gathering~=-1 then
                    local paving=m.queue[k] and m.queue[k].pave
                    hilites[#hilites+1]={x,y-24*sz,0,paving and "path" or "axe",k}
                elseif t.kind=="ruin" then hilites[#hilites+1]={x,y+top*sz-3,0,"compass",k}
                elseif t.site then hilites[#hilites+1]={x,y+top*sz-11,0,W.land.sites[t.site].icon,k} end
            end
        end
        for _,v in ipairs(rows[i]) do
            if v.post~=nil then
                Light.post(a,u,image,v[1],v[2],z,v[3],v.post,snow)
            else
                local x,y,id,sz,flip,load=unpack(v,1,6)
                if v[9] then
                    if not lite then Wildlife.wake(u,x,y,sz,v[8],v[9],v[10]) end
                elseif not lite then shadow(u,x-1*sz,y,v[8] or 23,sz,.47) end
                image(u,id,x,y,sz,flip,nil,v[10])
                if not lite and load and next(load) then u:icon(next(load),x+(flip and 6 or -6)*sz,y-20*sz,14*sz) end
            end
        end
    end
    local grade=u.daylight
    u.daylight=nil
    Air.front(a,u,grade)
    if comparing then return end
    for _,r in ipairs(hilites) do
        local x,y=r[1],r[2]
        if r.short then
            local size=lite and 35 or 44
            u:box("coinback",x,y,size,size,"F5C177")
            u:box("coinback",x,y,size-4,size-4,"742D1E")
            u:icon(r[4],x,y,size-10)
        elseif r[4]=="leaf" then
            -- A nearby roof can cover the protected tile and its outline.
            local size=min(44,43*z)
            u:box("coinback",x,y,size,size,"26422D")
            u:icon("leaf",x,y,size*.78,"FFE6A3")
        elseif r[4]=="path" then
            -- Even at low zoom, show why an unfinished lane has a gap.
            u:box("coinback",x,y,36,36,"523317",.96)
            u:icon("path",x,y,24,"FFDA79")
        elseif lite and r[3]==0 then
            u:icon(r[4],x,y,21,"FFCE69")
        elseif lite then
            u:rect(x,y,36,5,"FFCF75",.44+.56*r[4],4)
        elseif r[3]==1 then
            u:rect(x,y,65,12,"162F34",.91,4)
            u:rect(x-(1-r[4])*29,y,58*r[4],6,"FFCF75",1,4)
        else
            u:box("coinback",x,y,36,36,"13292A",.88)
            u:icon(r[4],x,y,25,"FFD380")
        end
    end
end
function F.sign(a,x,y,only)
    -- Signs sit in front of the roofs. Pick the closest one in their
    -- small overlap, leaving drag gestures and terrain brushes alone.
    local sign,nearest,marker=nil,22*22
    for i=#a.signs,1,-1 do
        local r=a.signs[i]
        local dx,dy=abs(x-r[1]),abs(y-r[2])
        if r[3]==1 then dx=max(0,dx-r.half);dy=dy*1.6 end
        local d=dx*dx+dy*dy
        if d<nearest and (not only or r[4]=="axe" or r[4]=="path" or r[4]=="compass") then
            sign,nearest,marker=r[5],d,r
        end
    end
    return sign,marker,nearest
end
function F.pick(a,x,y,only)
    local key=F.tile(a,x,y)
    if a.tool and a.tool~="mark" or a.cutaway then
        local b=a.s.map.build[key]
        return not a.tool and b and b.k or key
    end
    local sign=F.sign(a,x,y,only)
    if sign then return sign end
    -- Reverse the painter's order. A visible roof can be two tiles above its
    -- foundation, and the transparent corners belong to the house behind it.
    local foreground
    for i=#a.hulls,1,-1 do
        local h=a.hulls[i]
        if (not only or not h.building) and abs(x-h.x)<.5*h.w and abs(y-h.y)<.5*h.h then
            local col=floor(((x-h.x)/h.w+.5)*24)
            local row=floor(((y-h.y)/h.h+.5)*32)
            local cell=h.mask and h.mask:byte(1+row*4+floor(col/6))
            if cell and floor((cell-48)/2^(col%6))%2==1 then
                if not h.faded or only then return h.k end
                foreground=foreground or h.k
            end
        end
    end
    return foreground or key
end
function F.draw(a)
    local s,u,c=a.s,a.ui,a.camera
    c.z=max(c.z,.56*math.sqrt(u.w*u.h/1450000))
    land(a,s,u,c)
    live(a,s,u,c)
    if a.tool=="survey" then
        Survey.overlay(a,F.view)
    elseif a.tool=="bridge" and a.sel and W.allowed(s,"bridge",a.sel) then
        Bridge.preview(a,F.view,image)
    elseif a.tool and a.sel and a.tool~="mark" and a.tool~="road" and s.map.tiles[a.sel] then
        local x,y=F.view(a,W.xy(a.sel))
        local ok=W.allowed(s,a.tool,a.sel,a.methods[a.tool])
        local clr=ok and "93FFB1" or "FF8270"
        u:box("lozenge",x,y,144*c.z,72*c.z,clr,.41)
        if ok and a.tool=="fish" then
            jetty(u,s,s.map.tiles[a.sel],x,y,c.z,false,clr,.82)
        end
        image(u,Widgets.source(a.tool,a.methods.field or "roots"),x,y,c.z,false,clr,.82)
        u:box("tileline",x,y,146*c.z,73*c.z,clr,1)
    end
    u:overlay()
    -- Roofs can hide the very rock a player needs to keep for a mine.
    local selected=a.sel and s.map.build[a.sel]
    local works=a.tool or selected and selected.type
    a.coverage=nil
    if (works=="market" or works=="well") and a.sel and not a.page
            and (not a.tool or W.allowed(s,works,a.sel)) then
        local reach=G.life.coverage(s,works,a.sel)
        a.coverage=reach
        local size=min(46,max(29,c.z*40))
        for _,home in ipairs(reach.homes) do
            local x,y=F.view(a,W.xy(home.k))
            y=y-33*c.z
            if x>-size and x<u.w+size and y>-size and y<u.h+size then
                u:box("coinback",x,y,size,size,"F6D792")
                u:box("coinback",x,y,size-4,size-4,home.other and "655442" or "265539")
                local label=(a.tool and not home.other and "+" or "")..home.n
                u:text(label,x,y,size*.5,"FFF2C9","bold")
            end
        end
    end
    if (works=="mine" or works=="quarry") and a.sel and s.map.tiles[a.sel] then
        local size=min(50,max(28,c.z*48))
        W.outcrops(s,a.sel,works,nil,function(t)
            local x,y=F.view(a,t.x,t.y)
            u:box("tileline",x,y,144*c.z,72*c.z,"FFE291")
            u:box("lozenge",x,y-5,size*.52,size*.45,"F5C177")
            y=y-size*.64
            u:box("coinback",x,y,size,size,"F5C177")
            u:box("coinback",x,y,size-5,size-5,"56301A")
            u:icon(works=="mine" and "ore" or "stone",x,y,size*.79)
        end)
    end
    a.destination=nil
    if a.follow and not a.page then
        local p=C.getperson(s,a.follow)
        if p and not p.away then
            a.destination=Stride.trail(a,p,F.view)
            local x,y=F.view(a,steps(a,s,p))
            local py=y-46*c.z-28
            u:box("lozenge",x,py+10,26,23,"4C230E")
            u:box("lozenge",x,py+10,20,17,"FFF1BA")
            u:box("coinback",x,py-7,34,34,"703816")
            u:icon("target",x,py-7,25,"FFF1BA")
        end
    end
    for _,f in ipairs(a.flashes) do
        local x,y=F.view(a,W.xy(f.k))
        local t=f.life
        y=y-49*c.z-(1-t)*47
        local alpha=min(1,t*2.712)
        u:box("shadow",x,y,86,42,"182321",.79*alpha)
        local id=f.id=="ready" and "check" or f.id
        u:icon(id,x-13,y,29,nil,alpha)
        u:text(f.n>0 and "+"..f.n or "",x+11,y,20,"FFF4D4","bold",nil,32,alpha)
    end
end
return F
