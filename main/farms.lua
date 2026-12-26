local G=require("sim.game")
local F=G.crops
local M={commands={farms=true,plot=true,schedule=true,cycle_crop=true,plant=true,stagger=true,all_plots=true}}
local function choose(a,k)
    local s=a.s
    local plots=F.plots(s,a.topic)
    for i,r in ipairs(plots) do
        if (k and k==r.k) or (not k and r.site and F.risk(s,r.site)) then
            a.focus=r.k;a.index=math.ceil(i/5)
            return
        end
    end
    a.index=1;a.focus=plots[1] and plots[1].k
end
function M.act(a,action,n,arg)
    local s=a.s
    if action=="farms" then
        a:open("farms")
        a.topic=n;choose(a,arg)
    elseif action=="all_plots" then
        a.topic=nil;choose(a,a.focus)
    elseif action=="plot" then
        a.focus=n
    elseif action=="schedule" then
        local b=s.map.build[n]
        a:open("schedule");a.focus=n
        a.topic=F.prepare(s,b)
    elseif action=="cycle_crop" then
        local before=a.topic[n]
        local after=before=="grain" and "flax" or before=="flax" and "roots" or "grain"
        if s.tech.rotation then a.topic[n]=after else a.topic={after,after,after} end
    elseif action=="plant" then
        if a:result(F.set(s,s.map.build[a.focus],a.topic)) then a:back();a:changed() end
    elseif action=="stagger" then
        local plan,anchor=a.topic,a.focus
        local count=G.world.count(s,"field")
        a:ask("Stagger "..count.." fields?", "Replace their planting plans with this repeating sequence. Neighbouring entries start one year apart. Crops already sown stay in place.", "Set all fields","field",function()
            local ok,note=F.stagger(s,plan,anchor)
            a:back()
            if a:result(ok,note) then a:back();a:changed() end
        end)
        a.confirm.positive=true
    end
end
return M
