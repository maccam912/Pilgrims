-- The current town and the shared itinerary are one commit. Unchanged towns
-- are immutable references to independent files. A two-generation manifest
-- can name two different copies, so a third bank is available while saving.
local G=require("sim.game")
local C=G.core
local M={size=3}
local references=setmetatable({},{__mode="k"})
local cache={}
local function path(slot,copy)
    return sys.get_save_file("Pilgrims","valley"..slot.."_"..copy..".sav")
end
local function bankpath(slot,id,bank)
    return sys.get_save_file("Pilgrims","road"..slot.."_"..id.."_"..bank..".town")
end
local function read(file,bytes)
    local f=io.open(file,"rb")
    if not f then return end
    local data=f:read("*a")
    f:close()
    if not data or #data<5 or bytes and #data~=bytes or data:sub(1,4)~="PG01" then return nil,true end
    local ok,result=pcall(sys.deserialize,data:sub(5))
    if ok and type(result)=="table" and type(result.stamp)=="number" and type(result.state)=="table" and
        result.state.schema==G.version and type(result.state.stock)=="table" and type(result.state.buildings)=="table"
        and type(result.state.people)=="table" and (not result.links or type(result.links)=="table") then return result end
    return nil,true
end
local function put(file,t)
    local payload="PG01"..sys.serialize(t)
    local f=assert(io.open(file..".tmp","wb"))
    local ok,err=f:write(payload)
    local closed=f:close()
    assert(ok and closed,err or "Write failed")
    assert(os.rename(file..".tmp",file))
    return #payload
end
local function header(r)
    return r and {stamp=r.stamp,links=r.links or {}} or nil
end
local function scan(slot)
    local v1,bad1=read(path(slot,1))
    local v2,bad2=read(path(slot,2))
    cache[slot]={[1]=header(v1),[2]=header(v2)}
    if v1 then v1.copy=1 end
    if v2 then v2.copy=2 end
    if not v1 or v2 and v2.stamp>v1.stamp then return v2,v1,bad1 or bad2 end
    return v1,v2,bad1 or bad2
end
local function meta(record,slot)
    if not record then return end
    local s=record.state
    local town={}
    for _,b in ipairs(s.buildings) do
        if b.done then town[b.type]=true end
    end
    local monument=G.data.monuments[s.province or 1]
    local silhouette=town[monument] and monument or town.clocktower and "clocktower" or
        town.chapel and "chapel" or town.school and "school" or "cabin"
    local quay=town.trade and "trade" or town.market and "market" or town.barn and "barn" or "shed"
    return {display={silhouette,quay},slot=slot,stamp=record.stamp,name=s.name,date=C.date(s),people=#s.people,mode=s.mode,region=s.region,seed=s.seed,
        day=s.day,temp=s.temp,weather=s.weather,snowpack=s.snowpack or 0,
        over=s.over,towns=s.realm and s.realm.founded or 1}
end
function M.list()
    local slots,latest={},nil
    for i=1,M.size do
        local record=scan(i)
        slots[i]=meta(record,i)
        if slots[i] and (not latest or latest.stamp<record.stamp) then latest=slots[i] end
    end
    return slots,latest
end
local function town(slot,id,ref)
    if ref.slot~=slot then return end
    local a=read(bankpath(slot,id,ref.bank),ref.bytes)
    if a and a.stamp==ref.stamp and a.snapshot==ref.snapshot and a.state.province==id and not a.state.realm then
        return a.state
    end
end
local function assemble(slot,r,backup)
    local s=r.state
    local repaired=false
    if r.links then
        s.archives={}
        for id,ref in pairs(r.links) do
            assert(ref.slot==slot and id~=s.province and G.regions.lands[id])
            local state=town(slot,id,ref)
            local copy=r.copy
            if not state then
                -- A different visit can change a town without advancing its
                -- clock. Only borrow a proven mirror of this frozen state.
                local mirror=backup and backup.links and backup.links[id]
                assert(mirror and type(ref.snapshot)=="number" and ref.snapshot==mirror.snapshot
                    and ref.bank~=mirror.bank,"Missing town")
                state=assert(town(slot,id,mirror),"Damaged mirror")
                ref,copy,repaired=mirror,backup.copy,true
            end
            s.archives[id]=state;references[state]={[copy]=ref}
        end
    end
    local n=1
    for _ in pairs(s.archives or {}) do n=n+1 end
    assert(not s.realm or s.realm.founded==n,"Incomplete road")
    return G.restore(s),repaired
end
function M.load(slot)
    local current,fallback,damaged=scan(slot)
    for _,r in ipairs({current,fallback}) do
        local ok,s,mirrored=pcall(assemble,slot,r,r==current and fallback)
        if ok then
            local notice
            if r==fallback then
                notice="Restored an earlier save of "..s.name
            elseif mirrored then
                cache[slot][r.copy].repair=true
                notice="Recovered a town from its matching backup"
            elseif damaged then
                notice="One save was damaged. Opened the intact copy."
            end
            return s,r.camera,r.stamp,notice
        end
        -- Never let an autosave overwrite our only intact generation.
        cache[slot][r.copy]=nil
    end
end
local function bank(record,id)
    return record and record.links[id] and record.links[id].bank
end
local function saved_ref(slot,id,copies,known,copy)
    local ref=known and known[copy]
    local stored=copies[copy] and copies[copy].links[id]
    if ref and ref.slot==slot and ref.snapshot and stored and stored.snapshot==ref.snapshot
        and stored.bank==ref.bank and stored.stamp==ref.stamp then return ref end
end
local function next_stamp(previous)
    -- Resume compares stamps across journals. A burst of saves can put
    -- one slot ahead of the phone clock, even without a clock change.
    local stamp=math.max(os.time(),(previous or 0)+1)
    for i=1,M.size do
        if not cache[i] then scan(i) end
        for _,copy in pairs(cache[i]) do stamp=math.max(stamp,copy.stamp+1) end
    end
    return stamp
end
local function commit(slot,s,camera,previous)
    local stamp=next_stamp(previous)
    local copies=cache[slot]
    local a,b=copies[1],copies[2]
    local copy=(not a or b and a.stamp<b.stamp) and 1 or 2
    -- Leave the independent backup intact while replacing damaged links.
    if copies[3-copy] and copies[3-copy].repair then copy=3-copy end
    local links={}
    local n=1
    for id,state in pairs(s.archives or {}) do
        local known=references[state]
        local ref=saved_ref(slot,id,copies,known,copy)
        -- Independent mirrors allow recovery even if one town file is damaged.
        -- Both settle after two commits, then only the active file is rewritten.
        if not ref then
            local bankid=1
            while bank(a,id)==bankid or bank(b,id)==bankid do bankid=bankid+1 end
            -- Reuse the first commit's serial only for the same immutable
            -- archive in this slot. A new visit creates a new state table.
            local twin=saved_ref(slot,id,copies,known,3-copy)
            local snapshot=twin and twin.snapshot or stamp
            local bytes=put(bankpath(slot,id,bankid),{stamp=stamp,snapshot=snapshot,state=state})
            ref={slot=slot,bank=bankid,stamp=stamp,snapshot=snapshot,bytes=bytes}
        end
        n=n+1;links[id]=ref
    end
    assert(n==s.realm.founded)
    local state=G.localstate(s);state.realm=s.realm
    local t={stamp=stamp,state=state,camera={x=camera.x,y=camera.y,z=camera.z,dx=0,dy=0,skytime=camera.skytime},links=links}
    put(path(slot,copy),t)
    copies[copy]=header(t)
    for id,v in pairs(s.archives) do
        references[v]=references[v] or {}
        references[v][copy]=links[id]
    end
    return meta(t,slot)
end
function M.save(slot,s,camera,previous)
    local ok,result=pcall(commit,slot,s,camera,previous)
    if not ok then print("Village save failed",result);return end
    return result
end
function M.settings(data)
    local path=sys.get_save_file("Pilgrims","preferences")
    if data then return pcall(sys.save,path,data) end
    local ok,t=pcall(sys.load,path)
    if not ok or type(t)~="table" then t={} end
    if t.music==nil then t.music=true end
    if t.sounds==nil then t.sounds=true end
    -- The original Sounds switch also silenced the weather.
    if t.ambience==nil then t.ambience=t.sounds end
    for _,key in ipairs({"music_level","sounds_level","ambience_level"}) do
        local v=t[key]
        if type(v)~="number" or v%1~=0 or v<1 or v>5 then t[key]=4 end
    end
    if t.still==nil then t.still=false end
    if t.light~=2 and t.light~=3 then t.light=1 end
    if t.advice==nil then t.advice=true end
    return t
end
return M
