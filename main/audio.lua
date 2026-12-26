-- Sound is presentation only. Its clocks and variation never consume the saved
-- simulation's RNG stream or change the outcome of a day.
local M=require("main.acoustics")
local Audio={}
local volume={tick=.34,mallet=.49,purse=.48,turn=.38,chime=.57}
local gate={tick=.052,mallet=.4,purse=.38,turn=.26,chime=2}
function Audio.effect(a,id)
    if not a.settings.sounds or not volume[id] then return end
    a.gates=a.gates or {}
    if (a.gates[id] or 0)>a.time then return end
    a.gates[id]=a.time+gate[id]
    local pitch=1+(id=="chime" and 0 or .055)*math.sin(a.time*53)
    sound.play("#"..id,{gain=volume[id]*M.gain(a.settings,"sounds"),speed=pitch})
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
local function bed(a,id,target,delta)
    if delta<=0 then return end
    local prev=a.layers[id] or 0
    if prev==0 and target>0 then
        sound.set_gain("#"..id,0)
        sound.play("#"..id)
    end
    local gain=math.min(prev+delta,math.max(prev-delta,target))
    if prev~=gain then sound.set_gain("#"..id,gain) end
    if gain==0 and prev>0 then sound.stop("#"..id) end
    a.layers[id]=gain
end
function Audio.skip(a)
    local old=a.song
    a.song=nil;a.next_music=a.time
    if old then sound.stop("#"..old) end
end
function Audio.update(a,dt)
    local opt=a.settings
    a.layers=a.layers or {}
    if not opt.ambience then a.field=nil
    elseif not a.field or a.time>=a.sample or a.page~=a.listen_page or a.speed~=a.listen_speed then
        a.field=M.field(a);a.sample=a.time+.14
        a.listen_page=a.page;a.listen_speed=a.speed
    end
    local gain=M.gain(opt,"ambience")*(a.page and a.page~="settings" and .54 or 1)
    for _,id in ipairs(M.layers) do
        local delta=math.min(.25,dt)*(id=="hooves" and 1.22 or .24)
        bed(a,id,gain*(a.field and a.field[id] or 0),gain==0 and 1 or delta)
    end
    if not opt.music then
        if a.song then Audio.skip(a) end
        return
    end
    local music=M.gain(opt,"music")*.5
    if a.song then
        if music~=a.song_gain then
            sound.set_gain("#"..a.song,music)
            a.song_gain=music
        end
    elseif (a.next_music or 0)<=a.time then
        local id=M.select(a)
        local cue=a.cues
        a.song=id;a.song_gain=music
        sound.set_gain("#"..id,music)
        sound.play("#"..id,{},function()
            if a.song==id and a.cues==cue then
                a.song=nil
                a.next_music=a.time+68+29*math.sin(a.time*.73)
            end
        end)
    end
end
return Audio
