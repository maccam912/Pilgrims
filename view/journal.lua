-- The book and ornaments are real geometry in art/Journal.blend. Place the
-- moving models in the same space using its 30-degree orthographic projection.
local D=require("view.draw")
local B=require("view.widgets")
local M={}
local min,max,floor,sin,cos,abs=math.min,math.max,math.floor,math.sin,math.cos,math.abs
local function seal(a,key,id,x,y,width)
    local u=a.ui
    local hold=B.down(a,key)
    local r=width*(hold and .945 or 1)
    u:box("coinback",x+1,y+r*.078,r*1.073,r*1.073,"1E0904",.7)
    u:stamp("seal_"..id,x,y+(hold and 2 or 0),r)
    u:hit(key,x,y,width*1.09,width*1.09)
end
local function town(a,u,cx,cy,z,active,t)
    local function point(x,y,h)
        return cx+x*z,cy-z*(y*.5+((h or 5.12)-3)*.8660254)
    end
    local function glowing(x,y,h,size,colour,opacity)
        local px,py=point(x,y,h)
        u:box("glow",px,py,size*z,size*z,colour,opacity)
    end
    local function model(id,x,y,h,scale,flip)
        local dim=D.sprites[id]
        local px,py=point(x,y,h)
        local size=scale*z/16.97
        u:box(id,px+dim[3]*size,py+dim[4]*size,dim[1]*size*(flip and -1 or 1),dim[2]*size)
    end
    local function patch(id,x,y,size)
        local px,py=point(x,y)
        u:box("dirt",px+z*.51,py,8.31*size*z,3.35*size*z,"301F15",.61)
        model(id,x,y,5.12,size)
    end
    local display=active and active.display
    if display then patch(display[1],-14.56,-10.02,.94);patch(display[2],5.33,-6.41,.78)
    else patch("birch",-15.89,-11,.703);patch("fir1",4.79,-7.94,.484) end
    local frame=floor(t*5.12)%12
    model(frame==0 and "mill" or string.format("mill%02d",frame),19.26,1.43,5.05,1.293)
    local people=active and min(11,3+floor(active.people/16)) or 5
    for i=1,people do
        local phase=(t*(.039+.0037*(i%3))+i*.3197)%2
        local x=-21.5+46*(1-abs(phase-1))
        local y=-4+.91*sin(.26*x)
        local h=5.276
        if x>=-9.11 and x<=1.282 then h=5.42+1.04*sin((x+9.11)*.302);y=-4.72 end
        y=y+.31*sin(i*5.27)
        local px,py=point(x,y,h)
        u:box("shadow",px,py,1.76*z,.713*z,"1C190E",.65)
        model("walker"..(i%6).."0"..(floor(t*9+i*.21)%8),x,y,h,1.34,phase>=1)
    end
    local function smoke(x,y,h,index)
        for i=1,6 do
            local f=(t*.238+i/6+index*.235)%1
            local px,py=point(x+f*2.39+.31*sin(i+t*1.51),y,h+f*5.38)
            local d=(1.01+f*2.94)*z
            u:box("glow",px,py,d,d*1.33,"F4E3C4",.48*(1-f))
        end
    end
    smoke(-5.97,4.46,11.3,1);smoke(-21.72,2.173,9.78,2)
    smoke(8.74,1.51,9.316,3);smoke(27.73,1.25,10.12,4)
    for i,pt in ipairs({{-49,17,12.97},{-55,13,9.15},{-49.42,9.26,6.23}}) do
        local f=sin(t*6.575+i*12)+sin(t*8.07+i*44)*.67
        glowing(pt[1],pt[2],pt[3],11.29+.41*f,"FFA43D",.63+.097*f)
        glowing(pt[1],pt[2],pt[3],3.73+.42*f,"FFF39D",.74+.08*f)
    end
    for i=1,22 do
        local y=(i*4.981-t*.713)%30-14
        local x=3.53*sin(y*.203)+1.21*sin(y*.44)+.153*y+1.205*sin(i*5.84)
        if y< -6.8 or y> -2.5 then
            local px,py=point(x,y,4.96)
            local shine=max(0,cos(t*1.13+i*1.8))^4
            u:box("lozenge",px,py,(.73+.67*shine)*z,.197*z,"FFF3C5",.64*shine)
        end
    end
end
function M.title(a)
    local u=a.ui
    local w,h,cx,cy=u.w,u.h,u.w*.5,u.h*.5
    local active=a.latest
    local t=a.settings.still and 0 or a.ambient
    local z=max(w/144,h/72,min(w/95,h/56))
    u:box("journal",cx,cy,z*144,z*72)
    town(a,u,cx,cy,z,active,t)
    u:box("vignette",cx,cy,w,h)
    if not a.settings.still then
        for i=1,45 do
            local y=h-((i*89.3+t*(2.31+i%7))%h)
            local size=6+i%9
            u:box("glow",(i*394+sin(t*.39+i*49)*23+w*.37)%w,y,size,size,"FFE3AE",.214+.207*sin(i*9+t*1.16))
        end
    end
    local width=min(w*.462,z*40.2)
    local y=max(u.top+width*.128,cy-z*20.971)
    for _,side in ipairs({-1,1}) do
        local px=cx+side*width*.38
        u:rect(px,(y-22)*.5,7,y,"351D12",1,2)
        u:rect(px+1,(y-22)*.5,2,y,"AD7438",1,1)
    end
    u:stamp("sign_pilgrims",cx+1,y+8,width*1.02,"170904",.69)
    u:stamp("sign_pilgrims",cx,y,width)
    local by=min(h-u.bottom-83,cy+z*20.637)
    local play=active and 132 or 149
    if active then
        local name=active.name
        local wy=cy+z*14.087
        local span=min(537,31.29*z)
        u:box("panel_oak",cx,wy,span,64,nil,1,20)
        u:text(name,cx,wy-11,28,"FFF0C5","serif",nil,span-37)
        local dateWidth=D.width(active.date,18,"bold")
        local spacing=D.width(tostring(active.people),18,"bold")
        local left=cx-(dateWidth+spacing+46)/2
        u:text(active.date,left,wy+15,18,"EDCF94","bold","left",dateWidth+1)
        u:icon("people",left+dateWidth+24,wy+15,26)
        u:text(active.people,left+dateWidth+43,wy+15,18,"EDCF94","bold","left")
        by=max(by,wy+103)
        seal(a,"slots","saves",cx-151,by-4,86)
        seal(a,"new","new",cx+151,by-4,86)
    end
    u:box("glow",cx,by,play*2.402,play*1.87,"FFAA3E",.53+sin(t*2.15)*.139)
    seal(a,active and "continue" or "new","play",cx,by,play)
    local ty=h-u.bottom-53
    seal(a,"guide","guide",u.pad+57,ty,83)
    seal(a,"settings","options",w-u.pad-57,ty,83)
end
return M
