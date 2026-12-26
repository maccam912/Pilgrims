-- Each patron buys fresh output of two local works. The return load is
-- barter. Silver is paid on arrival, never on signing or on dispatch.
local function offer(title,text,first,n,maker,good,amount,gift,lesson,bonus,extra)
    return {
        title=title,text=text,needs={{id=first,n=n},{id=good,n=amount,maker=maker}},
        gift=gift,lesson=lesson,bonus=bonus,extra=extra
    }
end
return {
    claybank={
        offer("The stove builders","A widow on the fell has drawn a flue that warms two rooms on one fire.","clay",6,"brickworks","brick",21,
            {coin=101,log=39,coal=12},"Brick ovens","bread",4),
        offer("The blue table","Ferry cooks want pots that will survive a hard landing. They fire each rim twice.","clay",6,"pottery","jar",15,
            {coin=92,honey=12,herbs=9},"Sealed crocks","pickles",5)
    },
    brine={
        offer("The pass kitchens","The mule trains leave in the dark. A jar of hot pickles goes to the last driver.","salt",5,"preserve","pickles",39,
            {coin=135,wool=18,hide=12},"Winter salt","smoked",3),
        offer("The lamplight fleet","These night pilots know every shoal by touch. They sleep above the salt barrels.","salt",5,"preserve","salted",32,
            {coin=125,plank=13,flax=15},"Braided casting nets","fish",2)
    },
    coppervein={
        offer("The chain ferries","A new winch hauls loaded wagons across the strait, even in a headwind.","copper",8,"gearworks","gear",6,
            {coin=141,ore=23,coal=12},"Trip hammers","tools",1),
        offer("The wick keepers","Each shepherd in the high folds needs a lantern to bring the ewes home.","copper",8,"lanternwright","lantern",6,
            {coin=161,coat=6,wool=19},"Winter lambing","wool",1)
    },
    crystal={
        offer("The frost houses","Across the pass, market gardens grow behind a double skin of glass.","quartz",10,"glassworks","glass",12,
            {coin=118,herbs=18,roots=78},"Glazed hives","honey",2),
        offer("The horizon school","Apprentices learn to take their bearings from the stars between snow squalls.","quartz",10,"optic","lens",6,
            {coin=171,paper=18,ink=7},"Sight lines","chart",1)
    },
    crocus={
        offer("The red dispensary","Pack medicine in the cool of the morning. The mine doctor pays in tools and copper.","saffron",6,"apothecary","tonic",8,
            {coin=217,tools=8,copper=10},"Seed selection","herbs",2),
        offer("The summer dyers","A wedding coat here is stitched with gold thread for each winter the couple has known.","saffron",6,"weave","cloth",15,
            {coin=180,canvas=5,glass=4},"Lined seams","coat",1)
    },
    hotspring={
        offer("January fair","Bring the first warm apples for the ice fair. In the evening the traders set a table on the lake.","apple",48,"brewery","ale",20,
            {coin=131,barrel=6,grain=41},"Fruit cellar","ale",2),
        offer("The hospital train","The doctors send a covered wagon for soup roots and fresh bread. It returns with clean linen.","roots",54,"bakery","bread",39,
            {coin=106,cloth=11,tonic=2},"Clean dressings","tonic",2)
    }
}
