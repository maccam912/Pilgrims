-- Two rotating, independently readable generations per valley. A torn or corrupt
-- write falls back to the previous slot generation. No map or rendering data is saved.
local G=require("sim.game")
local C=G.core
local M={size=3}
local function path(slot,copy)
    return sys.get_save_file("Pilgrims","valley"..slot.."_"..copy..".sav")
end
local function read(file)
    local f=io.open(file,"rb")
    if not f then return end
    local data=f:read("*a")
    f:close()
    if not data or #data<5 or data:sub(1,4)~="PG01" then return end
    local ok,result=pcall(sys.deserialize,data:sub(5))
    if ok and type(result)=="table" and result.stamp and result.state and result.state.schema==G.version and
        result.state.stock and result.state.buildings and result.state.people then return result end
end
local function put(file,t)
    local payload="PG01"..sys.serialize(t)
    local f=assert(io.open(file..".tmp","wb"))
    local ok,err=f:write(payload)
    local closed=f:close()
    assert(ok and closed,err or "Write failed")
    assert(os.rename(file..".tmp",file))
end
local function records(slot)
    local v1,v2=read(path(slot,1)),read(path(slot,2))
    if not v1 or v2 and v2.stamp>v1.stamp then return v2,v1 end
    return v1,v2
end
local function meta(record,slot)
    if not record then return end
    local s=record.state
    return {slot=slot,stamp=record.stamp,name=s.name,date=C.date(s),people=#s.people,mode=s.mode,region=s.region,seed=s.seed,over=s.over}
end
function M.list()
    local slots,latest={},nil
    for i=1,M.size do
        local record=records(i)
        slots[i]=meta(record,i)
        if slots[i] and (not latest or latest.stamp<record.stamp) then latest=slots[i] end
    end
    return slots,latest
end
function M.load(slot)
    local current,fallback=records(slot)
    for _,r in ipairs({current,fallback}) do
        local ok,s=pcall(G.restore,r.state)
        if ok then return s,r.camera,r.stamp end
    end
end
function M.save(slot,s,camera,previous)
    local stamp=math.max(os.time(),(previous or 0)+1)
    local a,b=read(path(slot,1)),read(path(slot,2))
    local copy=(not a or b and a.stamp<b.stamp) and 1 or 2
    if a then stamp=math.max(stamp,a.stamp+1) end
    if b then stamp=math.max(stamp,b.stamp+1) end
    local t={stamp=stamp,state=G.pack(s),camera={x=camera.x,y=camera.y,z=camera.z,dx=0,dy=0}}
    local ok,err=pcall(put,path(slot,copy),t)
    if not ok then print("Village save failed",err);return end
    return meta(t,slot)
end
function M.settings(data)
    local path=sys.get_save_file("Pilgrims","preferences")
    if data then return pcall(sys.save,path,data) end
    local ok,t=pcall(sys.load,path)
    if not ok or type(t)~="table" then t={} end
    if t.music==nil then t.music=true end
    if t.sounds==nil then t.sounds=true end
    if t.still==nil then t.still=false end
    if t.advice==nil then t.advice=true end
    return t
end
return M
