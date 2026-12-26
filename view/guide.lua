local B=require("view.widgets")
local M={}
local topics={
    {"First spring","hall","Your first settlement",{
        "Twelve people begin with eight beds. Tap Build, choose a log cabin, tap clear land and confirm. A crew walks out with the materials.",
        "Add a fishing pier on the highlighted bank. Tap it and use + for a second fisher. Place a hunting lodge beside the woods.",
        "Build a woodcutter and a forester. Gatherers stop in winter. Have spare food, logs and firewood before snow arrives."}},
    {"Controls","compass","Move and inspect",{
        "Drag the land to pan. Pinch or use + and − to zoom. The eye reveals footprints on crowded streets. The house finds the hall. Map jumps anywhere.",
        "Tap a building for staffing and recipes. Select the star for priority. Select Gather to tap or brush trees, rocks and ruins. Tap a marked resource again to unmark it.",
        "The clock pauses inside menus. Use the top right controls to pause or cycle 1×, 3× and 8×. Swipe across long lists for the next page."}},
    {"Workers","people","Hands and hauling",{
        "Available adults build and gather. Priority jobs fill first, then reserved work crews, then regular jobs. A spare worker can help at a site.",
        "Workers walk every load to a store. Paths shorten the trip. Add a storehouse, market or granary near distant producers.",
        "Jobs release workers while inputs are missing, the season is wrong or stocks are full. Tap a good in Stores to change its target."}},
    {"Winter","cutter","Before the first frost",{
        "The food basket shows days of meals and a heat forecast. Households eat fresh fish, meat and fruit first. Smoke the surplus. Cold reduces spoilage.",
        "Woodcutters split two logs into ten firewood. Stone houses, tile stoves and coats cut demand. Keep a fuel reserve in Council policies.",
        "Sick settlers use herbs. Wells help nearby homes and reduce fire risk. If hunger or cold lasts, people lose health and can die."}},
    {"Farming","field","Planting and harvest",{
        "Fields are sown before the middle of summer. Choose roots, grain or flax on the field. A crop change after sowing applies next spring.",
        "Farmers take other work during growth. Keep a hand free as ripening nears. Winter kills standing crops. Hives, fertile ground and crop rotation improve yields.",
        "Grain goes to a windmill, then flour and firewood go to a bakery. A granary protects a large harvest. Sheep yield wool and meat but eat grain in winter."}},
    {"Production","smith","Interlocking workshops",{
        "Leave one grey outcrop near a quarry and an iron outcrop near a mine. Smiths turn ore and logs into tools. Steel uses charcoal and gives twice the tools.",
        "Hunters bring hides for coats. You can also weave wool or flax into cloth. Switch a tailor to woven coats to use cloth.",
        "Use the exchange if a resource runs out. Caravan stocks and requests refresh each season. A trading post improves prices and opens more goods."}},
    {"Growth","school","A place to call home",{
        "Learn discoveries at the Council. A season brings one knowledge. Teachers, completed requests, ruins and charter goals add more.",
        "Visitors need spare beds. Healthy households can raise children when morale and supplies allow. At twelve, children can join the workforce.",
        "Tap the heart to see what affects morale. Despair drives people away. Adjust meals, warmth and shifts or invest in baths, markets and a tavern."}},
    {"Beyond","camp","Beyond the river",{
        "Saw planks on the bank. Choose a bridge and tap any river tile to span the channel. The new crossing serves both workers and settlers.",
        "A trail camp sends two healthy adults out of the valley. Take care not to send the last farmers at harvest. Returning parties bring silver, goods and discoveries.",
        "Follow the charter to raise a beacon on the far bank. The valley continues after the beacon is lit. Keep a balance of homes, food and newcomers."}}
}
function M.guide(a)
    local u=a.ui
    local x,y,w,h,cx=B.start(a,"Field guide",1090,675,"book","PILGRIMS")
    for i,v in ipairs(topics) do
        local yy=y+119+(i-1)*71.8
        B.button(a,"topic:"..i,x+166,yy,275,63,v[1],v[2],i==a.tab and "select" or "plain")
    end
    u:rect(x+329,y+h*.56,1.42,h-125,B.edge)
    local t=topics[a.tab]
    local tx=x+374; local width=w-424
    u:text(t[3],tx,y+131,32,B.light,"serif","left",width)
    local yy=y+204
    for i,paragraph in ipairs(t[4]) do
        u:box("lozenge",tx-14,yy,10,10,B.gold)
        yy=u:wrap(paragraph,tx+7,yy,width,22,B.text,"regular","left",5,27)+28
    end
    B.done(a)
end
return M
