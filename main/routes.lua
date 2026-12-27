local G=require("sim.game")
local R=G.realm
local Relay=require("main.relay")
local Valley=require("view.valley")
local M={}
local function change(a,fn)
    local s=a.s
    local c=a.camera
    local key=s.province
    local view={x=c.x,y=c.y,z=c.z,dx=0,dy=0,skytime=c.skytime}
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
    if key=="projects" or key=="charter" and not G.story.chapter(s) then
        local previous=a.stack[#a.stack]
        if previous and previous.page=="projects" then a:back();return true end
        a:open("projects");a.tab=math.min(6,s.chapterwork.stage+1)
    elseif action=="objective" then
        a.objective={n=a.tab,i=n}
        a:open("objective")
    elseif key=="sites" then a:open("map");a.tab=2
    elseif key=="landmark" then a:open("landmark")
    elseif key=="raise_landmark" then
        a.plan=G.data.monuments[s.province];a.anchor=nil;a:action("prepare")
    elseif key=="ratify" then
        local p=G.projects
        local number=a.tab
        local ok,why=p.ready(s,number)
        if not ok then a:toast(why,true);return true end
        local t=p.chapter(s,number)
        local charge=G.core.items(t.goods,", ")..", "..p.grants[number].." silver"
        if p.ideas[number]>0 then charge=charge.." and "..p.ideas[number].." knowledge" end
        a:ask(t.name,"Spend "..charge.."? "..p.reward[number],"Sign the grant",t.icon,function()
            a:back()
            if a:result(p.complete(s,number)) then
                a:changed();a:save(false)
                a.tab=math.min(6,number+1)
            end
        end)
        a.confirm.positive=true
    elseif key=="roads" then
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
    else return Relay.press(a,key,action,val,n) end
    return true
end
return M
