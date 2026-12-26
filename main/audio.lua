-- Sound is presentation only. Its clocks and variation never consume the saved
-- simulation's RNG stream or change the outcome of a day.
local Audio={}
local volume={tick=.34,mallet=.49,purse=.48,turn=.38,chime=.57}
local gate={tick=.052,mallet=.4,purse=.38,turn=.26,chime=2}
function Audio.effect(a,id)
    if not a.settings.sounds or not volume[id] then return end
    a.gates=a.gates or {}
    if (a.gates[id] or 0)>a.time then return end
    a.gates[id]=a.time+gate[id]
    local pitch=1+(id=="chime" and 0 or .055)*math.sin(a.time*53)
    sound.play("#"..id,{gain=volume[id],speed=pitch})
end
function Audio.touch(a,key,before)
    if key=="noop" then return end
    if key=="place" and (not a.tool or not a.sel) then return Audio.effect(a,"mallet") end
    if key:match("^buy:") or key:match("^sell:") or key:match("^fulfill:") then
        if not a.bad then return Audio.effect(a,"purse") end
    end
    if key=="next" or key=="prev" or before~=a.page and a.page then Audio.effect(a,"turn")
    else Audio.effect(a,"tick") end
end
local function bed(a,id,target,dt)
    local prev=a[id] or 0
    if prev==0 and target>0 then
        sound.set_gain("#"..id,0)
        sound.play("#"..id)
    end
    local delta=math.min(.25,dt)*.22
    local next_gain=math.min(prev+delta,math.max(prev-delta,target))
    if prev~=next_gain then sound.set_gain("#"..id,next_gain) end
    if next_gain==0 and prev>0 then sound.stop("#"..id) end
    a[id]=next_gain
end
function Audio.update(a,dt)
    local s=a.s
    local cold=s and (s.day%96>=69 or s.temp<0)
    local on=s and a.settings.sounds
    bed(a,"grove",on and not cold and .29 or 0,dt)
    bed(a,"wind",on and (cold and .41 or s.weather==7 and .27 or .04) or 0,dt)
    if not a.settings.music then
        if a.song then
            local old=a.song;a.song=nil
            sound.stop("#"..old)
        end
        a.next_music=a.time
        return
    end
    if a.song or (a.next_music or 0)>a.time then return end
    local id=(cold or a.last_music=="pilgrims") and "snow" or "pilgrims"
    if id==a.last_music then id="pilgrims" end
    a.song=id;a.last_music=id
    sound.play("#"..id,{gain=.51},function()
        if a.song==id then
            a.song=nil
            a.next_music=a.time+72+35*math.sin(a.time*.73)
        end
    end)
end
return Audio
