-- Weather is illustrated in three places. The stream receives raindrops in
-- the land shader, leaves pass behind roofs, and the nearest flakes fall in
-- front. No effect owns a worker, changes a site or draws from the town RNG.
local M={}
local min,max,sin,cos,floor=math.min,math.max,math.sin,math.cos,math.floor
local function fade(current,target,dt)
    if not current then return target end
    return min(current+dt,max(current-dt,target))
end
function M.advance(a,dt)
    local s=a.s
    if a.settings.still then a.air=nil;return end
    local w=s.weather
    local q=a.air
    if not q or q.seed~=s.seed or q.province~=s.province then
        q={seed=s.seed,province=s.province}
        a.air=q
    end
    q.rain=fade(q.rain,w==1 and .72 or w==7 and 1 or 0,dt*.86)
    q.snow=fade(q.snow,w==8 and .62 or w==9 and 1 or 0,dt*.72)
    q.gale=fade(q.gale,(w==9 or w==7) and 1 or 0,dt*.73)
    q.ash=fade(q.ash,w==11 and 1 or 0,dt*.74)
    q.mist=fade(q.mist,w==5 and 1 or 0,dt*.53)
    q.breeze=fade(q.breeze,w==4 and 1 or 0,dt*.48)
    -- Integrate the wind. A change of speed should never teleport a cloud.
    q.wind=(q.wind or 0)+dt*(19+68*q.gale+16*q.breeze)
end
function M.leaves(a,u,id,x,y,z,t)
    local q=a.air
    if not q or a.cutaway or a.tool or t.flavor<.34 or z<.77 then return end
    local spring=id=="birch" and a.s.day%96<20 and a.s.temp>5
    if not (spring or id=="russet" or id=="golden") then return end
    local f=(a.ambient*(.161+t.alt*.081)+t.k*.3791)%1
    if f>.82 then return end
    local size=8+4*t.alt
    local bright=sin(f*3.83)^.38
    local px=7+f*(42+34*q.breeze)+sin(f*14+t.k)*15
    local py=-81+98*f+4*sin(f*17+t.alt)
    local col=spring and "FFF2C2" or id=="russet" and "FF7732" or "FFDB46"
    u:box("drift",x+px*z,y+py*z,z*size*(.77+.3*cos(f*27)),size*.79*z,col,bright,nil,360*f+t.alt*140)
end
local function bank(a,u,q,shade)
    local c=a.camera
    local w,h=u.w,u.h
    local z=min(1.32,c.z)
    local t=a.ambient
    local veil=max(q.mist*.38,q.gale*.183,q.ash*.19,q.snow*.126)
    local color=q.ash>.28 and "EBC29F" or shade>.55 and "89ADD7" or "F0F7F7"
    local cover=(.053+.074*q.breeze+.121*q.rain)*(1-.71*shade)
    if veil>.05 then cover=cover*(1-q.mist) end
    for i=1,9 do
        local r=.94+.31*sin(i*14.162)
        if cover>.018 then
            local x=(i*838.97+q.wind*z*.73-c.x*z*.71)%(w+1180)-590
            local y=(i*524.6-t*z*7-c.y*z*.71)%(h+712)-356
            u:box("vapour",x,y,1080*r,504*r,"182644",cover,nil,13)
        end
        if veil>.012 then
            local x=(i*861.61+q.wind*z-c.x*z*.81)%(w+1272)-636
            local y=(i*476.69+43*sin(t*.16+i)-c.y*z*.81)%(h+416)-208
            u:box("vapour",x,y,986*r,(298-104*q.mist)*r,color,veil,nil,6)
        end
    end
end
function M.front(a,u,light)
    local q=a.air
    if not q or a.cutaway then return end
    local t=a.ambient
    local power=a.tool and .42 or 1
    local night=light.shade
    local w,h=u.w,u.h
    local rain,snow,ash=q.rain,q.snow,q.ash
    if light.amber>.03 then
        u:box("glow",w*.12,-h*.12,w*1.67,h*1.87,"FFAD4B",.16*light.amber*power)
    elseif night>.79 then
        u:box("glow",w*.03,-h*.16,w*1.7,h*2.27,"A5BCEE",.077*night*power)
    end
    if not a.tool then
        if q.mist>.01 then u:rect(w/2,h/2,w,h,night>.55 and "80A5CD" or "CBDEDD",.09*q.mist) end
        bank(a,u,q,night)
    end
    if rain>.01 then
        u:rect(w/2,h/2,w,h,"153354",rain*.149*power)
        for i=1,floor(147*rain) do
            local depth=(i*.28167)%1
            local px=(i*397.31+126*sin(i*8.76)-q.wind*(7+depth*3))%(w+88)-44
            local py=(i*261.817+t*(562+depth*391))%(h+104)-52
            u:box("beam",px,py,16+depth*16,1.74+depth,night>.67 and "91BFDF" or "CDEBFF",
                (.26+depth*.25)*min(1,rain*2)*power,nil,78-q.gale*25)
        end
    end
    local fall=max(snow,ash)
    if fall>.01 then
        local dark=ash>snow
        local color=dark and "5B4135" or "FBFEFF"
        u:rect(w/2,h/2,w,h,dark and "BF693A" or night>.55 and "6F97C7" or "BCDBE9",.088*fall*power)
        for i=1,floor((dark and 98 or 164)*fall) do
            local depth=(i*.56817)%1
            local px=(i*123.56+q.wind*(1.16+depth*.69)+sin(t*1.31+i)*16)%(w+80)-40
            local py=(i*290.89+t*(46+depth*45)+11*cos(t+i*27.7))%(h+38)-19
            local r=(2.25+depth*5.7)*(dark and .76 or 1)
            local alpha=(.44+depth*.44)*min(1,fall*2)*power
            u:box("flake",px,py,r,r*(.77+.28*sin(i+t*2.2)),color,alpha,nil,(i*41+t*39)%360)
        end
    end
end
return M
