local G=require("sim.game")
local R=G.realm
local Valley=require("view.valley")
local M={}
local function change(a,fn)
    local s=a.s
    local c=a.camera
    local key=s.province
    local view={x=c.x,y=c.y,z=c.z,dx=0,dy=0}
    local ok,note=fn()
    if not ok then
        if a.page=="confirm" then a:back() end
        a:toast(note,true)
        return
    end
    local cameras=s.realm.cameras or {}
    cameras[key]=view
    s.realm.cameras=cameras
    a:start(s,a.slot,cameras[s.province] or Valley.origin(),a.savedAt)
    if a:save(false) then a:toast(note) end
end
function M.press(a,key,action,val,n)
    local s=a.s
    if key=="roads" then
        a:open("roads")
        a.placeId=s.province
        if s.over then
            for i=1,#R.lands do
                if s.archives[i] and not s.archives[i].over then a.placeId=i; break end
            end
        end
    elseif action=="land" or action=="logland" then a.placeId=n;a.tab=1;a.index=1
    elseif key=="roadguide" then a:open("roadguide")
    elseif key=="party" then a:open("party");a.pack=1
    elseif key=="visit" then
        if a:save(false) then change(a,function() return R.visit(s,a.placeId) end) end
    elseif action=="kit" then a.pack=n
    elseif key=="depart" then
        local id,kit=a.placeId,a.pack
        local ok,why=R.can_found(s,id,kit)
        if not ok then a:toast(why,true);return end
        a:ask("Take the pass?", "Ten volunteers will leave "..s.name.." with their supplies. You can return to either town from the Lantern Roads.", "Set out", "chart", function()
            if not a:save(false) then return end
            change(a,function() return R.found(s,id,kit) end)
        end)
        a.confirm.positive=true
    elseif key=="wagon" then
        a:open("wagon")
        a.cargo="firewood";a.freightQty=20
    elseif action=="cargo" then a.cargo=val
    elseif action=="load" then a.freightQty=n
    elseif key=="dispatch" then
        if a:result(R.send(s,a.placeId,a.cargo,a.freightQty)) then
            a:changed();a:back();a.tab=2;a.index=1
        end
    else return false end
    return true
end
return M
