-- Real time and the listener's location decide what can be heard. Never draw
-- from the village RNG. A winter can last for only 19.5 seconds on fast-forward.
local W=require("sim.world")
local H=require("sim.hamlets")
local floor,min,max=math.floor,math.min,math.max
local M={}
M.score={"pilgrims","thaw","kiln","ferry","snow","vigil"}
M.titles={pilgrims="The first twelve",snow="Blankets of snow",thaw="Green by the mill",
    kiln="The potter’s wheel",ferry="Last ferry home",vigil="Vigil by candlelight"}
M.layers={"grove","wind","river","rainfall","hearth","carpenter","hooves"}
local workshops={sawyer=true,smith=true,cutter=true,cartwright=true,boatyard=true,gearworks=true,cooper=true}
local levels={.16,.36,.64,1,1.29}
function M.gain(options,id)
    if not options[id] then return 0 end
    return levels[options[id.."_level"]] or 1
end
local function winter(s) return s and (s.day%96>=72 or s.temp<0 or s.snowpack>.42) end
local function soundfield(a,s)
    local c=a.camera
    local u,v=c.x/144,c.y/72
    local X,Y=v+u,v-u
    local x,y=floor(X+.5),floor(Y+.5)
    local river,grove,wood,fire,cart=0,0,0,0,0
    local z=min(1.5,c.z)
    local tiles,build=s.map.tiles,s.map.build
    local busy=a.speed>0 and not a.page
    for j=y-6,y+6 do
        for i=x-6,x+6 do
            local k=W.key(i,j)
            local t=tiles[k]
            if t then
                local d2=(i-X)^2+(j-Y)^2
                if t.wet then river=max(river,1-d2/39)
                elseif t.kind=="tree" then grove=grove+max(0,1-d2/30) end
                local b=build[k]
                if b then
                    if (b.residents or 0)>0 then fire=max(fire,1-d2*z/12) end
                    if busy and (b.staff or 0)>0 and (not b.done or workshops[b.type] and not b.wait) then
                        wood=max(wood,1-d2*z/22)
                    end
                end
            end
        end
    end
    if busy then
        for _,b in ipairs(s.map.hamlets) do
            if b.journey then
                local hx,hy=H.track(s,b,a.part)
                if hx then
                    local dx,dy=hx-X,hy-Y
                    local r2=((dx-dy)*72/a.ui.w)^2+((dx+dy)*36/a.ui.h)^2
                    cart=max(cart,1-r2*4*c.z^2)
                end
            end
        end
    end
    return river,min(1,grove/19),wood*min(1,z),fire*min(1,z*.78)^2,cart*min(1,z)
end
function M.field(a)
    local s=a.s
    if not s then return {hearth=.29} end
    local cold=winter(s)
    local w=s.weather
    local river,trees,work,fire,cart=soundfield(a,s)
    local rain=w==1 or w==7
    local storm=w==7 or w==9 or w==11
    local gust=storm and .48 or cold and .36 or w==4 and .2 or 0
    local volume={wind=gust,grove=cold and 0 or (.105+.18*trees)*(rain and .36 or 1),
        river=river*(cold and .14 or .37),rainfall=rain and (w==7 and .5 or .39) or 0,
        hearth=fire*(s.fuel>0 and s.warm*.52 or .1),carpenter=work*.38,hooves=cart*.48}
    -- Reserve voices for the score and one-shots, and avoid a wall of noise
    -- when a homestead, workshop, muddy lane and landing share the same bank.
    local n=0
    for _,id in ipairs(M.layers) do
        if volume[id]<.039 then volume[id]=nil else n=n+1 end
    end
    for _=5,n do
        local l
        for _,id in ipairs(M.layers) do
            if volume[id] and (not l or volume[id]<volume[l]) then l=id end
        end
        volume[l]=nil
    end
    return volume
end
-- A weighted shuffle with a cooldown and a deadline. Local character affects
-- the order, but even an endless winter will eventually hear the warm pieces.
function M.select(a)
    local s=a.s or a.latest and a.latest.day and a.latest
    local n=(a.cues or 0)+1
    local seed=s and s.seed or 89
    if a.latest then seed=seed+(a.latest.stamp or 0)%100000 end
    local past=a.heard or {}
    local preferred=s and (winter(s) and "snow" or (s.day%96<24 and "thaw" or
        (s.day%96<48 and "kiln" or "ferry"))) or "pilgrims"
    local second=winter(s) and "vigil" or s and s.weather==1 and "ferry" or "pilgrims"
    local score,id=-1
    for i,key in ipairs(M.score) do
        local last=past[key] or 0
        local age=n-last
        if last==0 or age>3 then
            local roll=W.noise(seed,n,s and s.day or 0,937+i)
            local points=roll*(key==preferred and 3.6 or key==second and 2.25 or 1)+.074*age
            if age>=9 then points=age+roll end
            if n==1 and not a.latest and key==preferred then points=20 end
            if points>score then id,score=key,points end
        end
    end
    past[id]=n
    a.heard=past;a.cues=n
    return id
end
return M
