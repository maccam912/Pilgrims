"""Civic landmarks of the Lantern Roads, in the same six-unit ground grid."""
from districts import *

VERDIGRIS=['146B69','367D70','63AAA2','3C867D','6AB0A1']
LIMESTONE='DABC8E'
CHALK='EEE3CE'

def drum(x,y,z,r,h,col,sides=12):
    cyl(x,y,z+h*.5,r,h,col,sides)
    for level in [0,h*.21,h*.87,h]:
        cyl(x,y,z+level,r+.095,.135,TIMBER if level else choice(STONE),sides)
    for i in range(sides):
        a=2*pi*i/sides
        box(x+r*cos(a),y+r*sin(a),z+h*.54,.118,.141,h*.74,LIMESTONE,(0,0,a))

def dome(x,y,z,r,h,pal,n=12):
    cyl(x,y,z,r*1.04,.21,TIMBER,n)
    for j in range(7):
        lo=j*pi*.5/7;hi=(j+1)*pi*.5/7
        top=r*cos(hi)
        cyl(x,y,z+h*(sin(lo)+sin(hi))*.5,r*cos(lo)+.052,h*(sin(hi)-sin(lo))+.02,
            SNOW if j>2 and winter() else pal[j%len(pal)],n,max(.029,top))
    for i in range(n):
        a=i*pi*2/n
        ps=[(x+r*cos(a)*cos(t),y+r*sin(a)*cos(t),z+h*sin(t)) for t in [j*pi/14 for j in range(8)]]
        for j in range(7):pole(ps[j],ps[j+1],.039,GOLD,6)
    blob(x,y,z+h+.07,.152,.152,.201,GOLD,.021)

def portico(x,y,z,w,h,col,pal,posts=4):
    for i in range(posts):
        xx=x+(i/(posts-1)-.5)*w*.931
        cyl(xx,y,z+h*.5,.147,h,col,8)
        for j in [0,h]:cyl(xx,y,z+j,.228,.199,LIMESTONE,8)
    box(x,y,z+h+.14,w+.486,.568,.295,col)
    roof(w+.355,.656,z+h+.273,w*.311,pal,x,y,.127)

def milehouse():
    foot(0,0,4.973,4.73,.537)
    for j in range(3):
        box(.01,-2.55+j*.19,.097+j*.151,3.282,.977,.185,SNOW if winter() else choice(STONE))
    old=shift(.235,.239,.28)
    lodge(3.947,3.984,4.667,1.749,VERDIGRIS,'F3DBAF',False,DELFT)
    for z in [1.651,3.68]:
        for j in [-1,0,1]:
            window(1.98,j*1.267,z,.67,1.21,1,DELFT)
            if j or z>2:window(j*1.275,-1.981,z,.648,1.049)
    box(.01,.017,2.529,4.198,4.254,.238,'AF6139')
    portico(0,-2.371,.207,3.291,2.332,CHALK,VERDIGRIS)
    restore(old)
    drum(-.087,.257,5.477,1.323,1.979,LIMESTONE,8)
    dial(-.087,-1.079,6.617,.763)
    dome(-.087,.257,7.461,1.494,1.713,VERDIGRIS)
    flag(-.079,.231,9.091,1.752,HEARTH)
    standard(-2.125,-2.098,.498,DELFT)
    post_lantern(2.108,-2.081,2.755,.892)

def greentower():

    cyl(0,0,3.73,.864,7.474,'734129',10,.475)
    for i in range(11):
        a=i*2*pi/11
        beam((1.415*cos(a),1.415*sin(a),.23),(.719*cos(a),.719*sin(a),2.721),.369,'804431')
        pole((.67*cos(a),.67*sin(a),3.279),(1.693*cos(a),1.693*sin(a),5.415+i%3*.754),.212,choice(BARK),7,.127)
    for i in range(22):
        a=2*pi*i/11;r=1.732-i//11*.56
        x,y=r*cos(a),r*sin(a)
        z=6.619+(i//11)*1.192+rand(-.413,.425)
        blob(x,y,z,1.153,1.122,.986,choice(LEAF),.214,2)
        if winter():blob(x,y,z+.512,1.14,1.104,.722,SNOW,.133,2)
    blob(0,0,8.455,1.823,1.727,1.322,SNOW if winter() else '93AD43',.131,2)
    for j,r in [(2.343,2.012),(5.492,1.855)]:
        cyl(0,0,j,r,.221,choice(WOOD),12)
        for i in range(12):
            a=2*pi*i/12
            box(r*cos(a),r*sin(a),j+.492,.108,.107,.81,TIMBER)
            box(r*cos(a),r*sin(a),j+.846,.139,r*.535,.144,SNOW if winter() else TIMBER,(0,0,a))
    for i in range(24):
        a=pi/6-i*pi/9
        box(1.774*cos(a),1.774*sin(a),.155+i*.236,.936,.687,.175,SNOW if winter() else choice(WOOD),(0,0,a))
    old=shift(.53,-.693,2.473,scale=.781)
    lodge(2.251,2,2.65,1.16,SAGE,'D09C5D',False)
    restore(old)
    post_lantern(2.252,-1.539,2.985,.865)
    standard(-1.611,-1.718,.034,YEW,4.416)
    plant(1.477,2.14,.087,.753,[OAT,IVORY])
    logs(.285,-2.134,.01,4,.193,1.239)

def boiler():
    foot(.078,.027,4.943,4.617,.546)
    for k,(x,y,r,h) in enumerate([(-.465,.678,1.507,6.334),(1.508,-.315,1.131,4.132),(-.926,-1.413,.954,3.385)]):
        drum(x,y,.516,r,h,'AD4D2D' if k==0 else 'C07439')
        for zz in range(1,int(h)):cyl(x,y,.436+zz,r+.041,.092,STRAP,14)
        dome(x,y,h+.545,r,r*1.031,CLAY)
        cyl(x,y,h+r+.778,.202,.843,'B96B30',10)
        cyl(x,y,h+r+1.228,.339,.146,GOLD)
        for i in range(3):
            t=-pi/2+i*.628
            px,py=x+r*cos(t),y+r*sin(t)
            pole((px,py,1.866),(px+.135*cos(t),py+.135*sin(t),1.866),.28,STRAP,10)
            pole((px,py,1.866),(px+.147*cos(t),py+.147*sin(t),1.866),.204,GLASS,10)
    for x in [-.396,.281]:
        for a,b in [((x,.444,6.263),(x,-2.07,6.263)),((x,-2.07,6.263),(x,-2.07,1))]:
            pole(a,b,.215,'478977',12)
        for z in [1.5,3.335,5.858]:cyl(x,-2.07,z,.29,.181,STRAP)
    gear(1.692,-1.566,2.537,.973,-pi/2)
    standard(-2.227,-2.326,.14,RUST,3.322)

def watergate():
    for j in range(12):
        box(0,-2.625+j*.475,.218,5.343,.454,.212,SNOW if winter() else choice(WOOD))
    box(.049,.063,.401,2.304,5.709,.107,'449A9D')
    for i in [-1,1]:
        x=i*1.798
        drum(x,.527,.366,1.087,4.898,'B9AE94',8)
        belfry(x,.527,5.259,1.688,1.393,OCEAN,False)
        flag(x,.527,7.666,1.082,DELFT)
        window(x,-.541,3.145,.687,1.26)
        box(x,-1.671,1.033,1.231,2.166,1.195,LIMESTONE)
        box(x,-1.611,1.668,1.401,2.386,.171,SNOW if winter() else '5F5758')
    for i in range(9):
        box(.22*(i-4),-.345,1.69,.199,.271,2.533,choice(WOOD))
    for z in [1.117,2.164,3.543]:box(0,-.47,z,2.237,.196,.195,TIMBER)
    box(0,.46,4.328,4.793,1.28,.527,'B6663E')
    for i in range(9):
        box((i-4)*.44,-.109,5,.103,.101,.915,STRAP)
    box(0,-.109,5.459,4.482,.136,.15,GOLD)
    wheel(2.447,-1.137,1.552,1.372)
    hull(-.039,-1.614,.369,.458,False)
    for x in [-1.776,1.776]:post_lantern(x,-2.29,2.869,.72)

LANDMARKS={f.__name__:f for f in (milehouse,greentower,boiler,watergate)}

def skep(x,y,z,r,h):
    straw=['CA7929','E5A531','FABF50','EBAC52']
    for j in range(12):
        a=j*pi/24
        cyl(x,y,z+(sin(a)+sin(a+pi/24))*h*.5,r*cos(a)+.1,h*(sin(a+pi/24)-sin(a))+.061,
            SNOW if winter() and j>5 else straw[j%4],16,max(.127,r*cos(a+pi/24)))
        if j in [1,5,9]:
            cyl(x,y,z+sin(a)*h,r*cos(a)+.136,.089,TIMBER,16)
    box(x,y-r-.049,z+.203*r,r*.497,.214,.449*r,TIMBER)

def waxhall():
    for i in range(3):
        cyl(0,0,.162+i*.241,2.897-i*.127,.295,choice(STONE),12)
    drum(-.263,.179,.754,2.247,3.428,'D9964B')
    for k in range(12):
        a=pi*k/6
        old=shift(-.263+2.226*sin(a),.179-2.226*cos(a),rot=a)
        if k==0:
            door(0,0,.754,1.202,2.196,YEW)
        else:
            for d,r,c in [(.016,.588,TIMBER),(.146,.484,GOLD),(.275,.388,'307279')]:
                pole((0,-d,2.555),(0,-d-.13,2.555),r,c,6)
            box(0,-.437,2.555,.082,.068,.662,GOLD)
        restore(old)
    skep(-.263,.179,4.189,2.281,3.499)
    for k in [0,1,2]:
        x,y=[(1.727,-1.524),(2.218,-.355),(2.338,.814)][k]
        box(x,y,.973,1.181,1.112,.588,YEW)
        skep(x,y,1.281,.571,1.247)
    standard(-1.724,-1.709,.067,OAT,4.741)
    flag(-.263,.179,7.681,1.633,YEW)
    for i in range(4):plant(-2.194,-1.276+i*.863,.354,.499,[IVORY,OAT])

def greatanvil():
    foot(.027,.017,4.922,4.342,.606)
    for i in range(5):
        x=-2.025+i*.905
        h=8.925-abs(2-i)*.861
        drum(x,1.54,.536,.431,h,choice(CLAY),8)
        for z in [h-.539,h+.27]:
            cyl(x,1.54,z,.473,.24,GOLD)
        cyl(x,1.54,h+.561,.326,.107,'262132')
    for x in [-1.533,.067,1.659]:
        furnace(x,-.11,.959,'A14D31')
    for k in range(3):
        x=-1.63+1.62*k
        box(x,-1.264,2.006,1.527,.753,2.853,choice(KILN))
        for z in [.885,2.975]:box(x,-1.431,z,1.647,.787,.128,STRAP)
        box(x,-1.656,2,1.091,.046,1.266,'583329')
        for j in range(5):
            blob(x+(j-2)*.176,-1.761,1.703,.221,.109,rand(.211,.609),choice([GOLD,GLASS,'EF6135']))
        for j in range(4):box(x+(j-1.5)*.236,-1.927,1.971,.088,.125,1.336,STRAP)
    box(0,-.35,3.57,5.22,3.463,.441,'51464B')
    for j,r in enumerate([1.71,1.392,.955,.882,1.243]):
        box(0,-.653,3.946+j*.339,r*1.96,r*.947+.239,.469,choice(['75626A','5A555F','493F44']))
    box(-.317,-.671,5.77,3.754,1.762,.536,'9A9294')
    box(-.317,-.671,6.145,3.886,1.949,.225,SNOW if winter() else 'B4C4C0')
    pole((1.493,-.652,5.768),(3.118,-.638,6.131),.543,'817B7E',8,.114)
    gear(.058,-1.622,4.549,.743,-pi/2)
    ingots(2.228,-2.269,.041,4,STONE,.719)
    standard(-2.377,-2.172,.04,RUST,4.664)

def dyehouse():
    foot(0,.065,5.121,4.789,.544)
    for i in range(2):
        x=-1.271+i*2.487
        old=shift(x,.725,.473)
        lodge(2.28,3.218,4.522+i*.426,1.81,PURPLE,'F4C284',True,YEW)
        restore(old)
    for z in [2.932,5.166]:
        box(0,-1.073,z,5.227,2.336,.262,'A26238')
        for j in range(7):box((j-3)*.816,-2.123,z-.031,.193,.197,1.787,TIMBER)
    for j in range(5):
        x=(j-2)*.976
        cyl(x,-2.104,2.811,.12,4.527,'DEAF7B')
        for z in [.69,4.443]:
            cyl(x,-2.104,z,.213,.329,TIMBER)
    dyes=['A42846','386397','CD6424','277367','BC355D']
    for i,col in enumerate(dyes):
        x=(i-2)*.987
        for j in range(15):
            box(x,-2.432-.28*sin(.429*j+i*.12),5.258-j*.218,.883,.117,.273,
                IVORY if j in [2,12] else (GOLD if j==13 else col),(cos(.429*j+i*.12)*.42,0,0))
        for j in range(6):
            box(x+(j-2.5)*.137,-2.384,1.936,.062,.067,.385,col)
    for k in range(4):
        x,y=2.399,k*.978-1.691
        barrel(x,y,.542,.945,[dyes[k]])
        if k%2==0:vase(x+.419,y-.147,.51,.703,GLAZE)
    for i in [-1,1]:flag(i*1.247,.395,6.928,1.509,dyes[2+i])
    post_lantern(-2.294,-2.514,3.483,.841)

LANDMARKS.update({f.__name__:f for f in (waxhall,greatanvil,dyehouse)})

def starscope():
    foot(.042,.015,4.347,4.311,.732)
    drum(-.317,.42,.69,2.179,3.291,'8D98A4')
    for k in range(11):
        a=k*pi/6
        old=shift(-.317+2.196*sin(a),.42-2.196*cos(a),rot=a)
        if k==0:door(0,0,.604,1.22,1.839,DELFT)
        else:window(0,0,2.261,.562,1.096)
        restore(old)
    cyl(-.317,.42,4.117,2.699,.296,DELFT,16)
    for k in range(18):
        a=k*pi/9
        x,y=-.317+2.611*cos(a),.42+2.611*sin(a)
        cyl(x,y,4.686,.044,.893,GOLD)
        box(x,y,5.083,.125,.946,.135,GOLD,(0,0,a))
    drum(-.317,.42,4.257,1.813,1.721,'36436B')
    dome(-.317,.42,5.919,1.863,1.681,['334772','344873','3B5287','213957','376191'])
    old=shift(-.24,.338,6.127,.273)
    for k,(x,L,r,col) in enumerate([(0,2.473,.762,'22455E'),(2.437,1.056,.647,DELFT),(3.465,.821,.709,'79574D')]):
        pole((x,0,x*.511),(x+L,0,(x+L)*.511),r,col,16,r-.087)
        pole((x+L-.133,0,(x+L-.133)*.511),(x+L+.176,0,(x+L+.176)*.511),r+.141,GOLD,16)
    pole((4.375,0,2.233),(4.51,0,2.311),.661,'97F6ED',16)
    restore(old)
    post_lantern(2.3,-1.918,3.815,1.108)
    standard(-2.156,-1.474,.067,DELFT,3.570)
    for i in range(4):box(-.32,-2.437+i*.184,.106+i*.168,1.931,.471,.211,choice(STONE))

def floodmill():
    for i in range(13):
        y=(i-6)*.461
        box(-.649,y,.737,3.768,.438,.175,SNOW if winter() else choice(WOOD))
        box(2.12,y,.167,1.711,.45,.131,choice(['368D99','5FA5B1','337784']))
    for y in [-2.506,-1.267,1.289,2.511]:
        for x in [-2.414,.982]:
            cyl(x,y,.556,.192,1.137,TIMBER)
            cyl(x,y,1.104,.206,.12,STRAP)
            if winter():cyl(x,y,1.203,.212,.122,SNOW)
    old=shift(-.722,.253,.796)
    lodge(3.139,3.937,4.967,1.913,OCEAN,'ECE1C2',True,DELFT)
    for x in [-.971,0,.971]:window(x,-1.972,3.703,.661,1.192)
    box(0,0,2.798,3.418,4.136,.196,'B86A38')
    restore(old)
    wheel(1.974,-.079,2.914,2.549,22,1.188)
    gear(2.772,-.079,2.908,1.235)
    pole((.687,-.079,2.913),(2.831,-.079,2.913),.231,TIMBER)
    sail(-.707,-.749,7.114,1.987,1.683,'F9E0A3')
    for x in [-1.973,.511]:
        barrel(x,-2.082,.821,1.097,['A0D0CD','758F95','4F8295'])
    post_lantern(-1.987,-2.592,2.98,.879)
    flag(-.693,.465,7.566,1.419,DELFT)

def scriptorium():
    foot(0,0,4.525,4.731,.41)
    box(0,.129,3.147,3.61,3.634,5.516,'F2D7A5')
    for i in [-1,1]:
        roundwing(i*1.78,.979,.948,5.71+.606*i,CHALK,PURPLE)
        for z in [1.975,4.127]:
            window(i*1.78,.05,z,.528,1.287)
            window(i*1.78+.948,.979,z,.499,1.316,1)
    roof(3.991,3.254,5.903,2.46,PURPLE,.022,.064)
    for z in [.52,2.74,5.811]:box(0,0,z,3.861,3.914,.228,TIMBER)
    portico(0,-2.123,.452,3.41,2.069,LIMESTONE,PURPLE)
    for x in [-1.421,-.756,0,.756,1.421]:
        window(x,-1.696,4.383,.39,1.560,0)
    door(0,-1.726,.451,1.511,2.21,INK)
    box(1.883,-.898,3.304,.311,1.554,4.935,TIMBER)
    for i in range(7):
        y=-1.548+i*.211
        for j in range(4):
            h=rand(.689,.904)
            box(2.073,y,1.377+j*1.063+h*.5,.297,.194,h,choice([HEARTH,YEW,DELFT,'D58B4D']))
            box(2.236,y,1.568+j*1.063,.036,.193,.056,GOLD)
    for j in range(5):box(2.104,-.923,1.324+j*1.063,.454,1.641,.16,TIMBER)
    for x in [-2.139,2.145]:
        post_lantern(x,-2.108,3.126,.838)
    books(1.357,-2.397,.425,1.201,5)
    paper(-1.524,-2.326,.34,1.104)
    old=shift(-.414,-1.668,6.682,.22,1.62)
    pen(0,0,0)
    restore(old)
    flag(.025,.201,8.232,1.433,INK)

LANDMARKS.update({f.__name__:f for f in (starscope,floodmill,scriptorium)})

def windwall():
    for i in range(6):
        x=-1.998+.823*i
        box(x,.114,2.823,.831,1.577,5.681,'B79379')
        box(x,.114,5.748,.876,1.802,.448,'6F7074')
        box(x,.111,6.144,.521,1.678,.47,SNOW if winter() else 'AEA7A2')
        for j in range(5):
            box(x,-.693,.589+j*1.051,.764,.121,.947,choice(['C4A48D','D0BFAB','C1A493']))
    for x in [-1.898,1.898]:
        roundwing(x,.08,1.074,6.71,'DAC4A7',VERDIGRIS)
        for z in [1.853,4.482,5.832]:
            if z!=1.853:window(x,-1.002,z,.511,.984)
            window(x+1.06,.08,z,.574,.929,1)
        flag(x,.074,8.321,1.111,HEARTH)
    old=shift(0,-1.31)
    lodge(2.962,2.135,2.761,1.342,VERDIGRIS,'CF8554',True,HEARTH)
    restore(old)
    for j in range(3):
        x=(j-1)*.594
        box(x,-.916,4.871,.516,.148,1.763,HEARTH)
        box(x,-1.036,5.244,.259,.062,.275,GOLD,(0,pi/4,0))
    for x in [-1.92,1.92]:
        post_lantern(x,-1.666,2.854,.896)
        pine(x,-2.122,2.389,.786)
    for x in [-1.764,.033,1.885]:pine(x,1.481,3.443,1.137)

def oranges(x,y,z):
    cyl(x,y,z+.396,.372,.815,'AB6429',9)
    for j in range(4):
        a=pi*.5*j
        blob(x+.354*cos(a),y+.354*sin(a),z+.941,.569,.536,.577,choice(LEAF),.146)
    for j in range(10):
        a=pi*.2*j
        blob(x+.768*cos(a),y+.768*sin(a),z+.944+.178*sin(j*1.75),.145,.145,.143,choice([GOLD,'F47A22']),.031)
    if winter():blob(x,y,z+1.269,.782,.784,.298,SNOW,.126)

def vaultedspring():
    foot(0,0,5.173,5.116,.48)
    for i in range(3):
        x,y,r,h=[(-.611,.649,1.88,5.366),(-.761,-1.321,1.231,3.422),(1.45,.071,1.087,3.12)][i]
        drum(x,y,.379,r,h,'4A725B')
        for k in range(12):
            a=k*pi/6
            old=shift(x+r*sin(a),y-r*cos(a),rot=a)
            if i==1 and k==0:
                door(0,0,.46,1.074,2.29,YEW)
                restore(old)
                continue
            for j in range(1+int(i==0)):
                pane(0,0,h*.284*(1+2*j)+.474 if i==0 else 2.149,r*.405,h*.362 if i==0 else 1.999)
            restore(old)
        dome(x,y,h+.476,r*1.105,r*1.314,['80BFBA','69BEB3','A3D8DF','86D7CD'])
        cyl(x,y,h+r*1.313+.648,.257,.482,YEW)
        cyl(x,y,h+r*1.313+.988,.405,.179,GOLD)
    oranges(1.294,-1.927,.52)
    oranges(2.073,1.566,.432)
    post_lantern(-2.19,-2.216,3.481,1.022)
    plant(-2.073,-1.151,.41,.672,[GOLD,IVORY])

def reflector(x,y,z,r,turn):
    old=shift(x,y,z,rot=turn)
    pole((0,0,-z+.326),(0,0,.613),.136,TIMBER)
    for j,col in enumerate([GOLD,'EAFAEF','A4D1E3']):
        pole((0,-.087*j,.04*j),(0,-.102-.087*j,.049+.04*j),r*(1-.103*j),col,12)
    for k in range(4):
        a=pi*k/4
        beam((-.841*r*sin(a),-.279-.374*r*cos(a),-.841*r*cos(a)),
             (.841*r*sin(a),-.279+.374*r*cos(a),.841*r*cos(a)),.046,GOLD)
    restore(old)

def sundial():
    for i in range(5):
        cyl(0,0,.163+i*.292,2.974-.157*i,.318,SNOW if winter() else '8BAAAD',16)
    drum(-.682,.623,1.395,1.248,3.882,'EEDAB0')
    cyl(-.682,.623,5.981,1.12,2.485,'F5C675',12,.413)
    for j in range(12):
        a=j*pi/6
        o=shift(-.682+1.166*sin(a),.623-1.166*cos(a),rot=a)
        pane(0,0,3.314,.426,2.186)
        restore(o)
    o=shift(-.682,.623,7.538,pi*.24)
    for j in range(20):
        a=j*pi/10
        R=2.639 if j%2 else 2.099
        pole((sin(a)*.995,0,cos(a)*.995),(sin(a)*R,0,cos(a)*R),.284,GOLD,5,.023)
    for k,(c,r) in enumerate([(GOLD,1.52),('8D422C',1.316),('F9AA20',1.16),('!FFE09A',.944)]):
        pole((0,-.121*k,0),(0,-.121*k-.133,0),r,c,20)
    restore(o)
    for j in range(6):
        a=-.813+j*.614
        reflector(.208+2.414*sin(a),-.093-2.418*cos(a),2.46+.247*abs(j-2.5),.742,.81+a*.264)
    door(-.621,-.827,1.461,1.039,1.735,DELFT)
    for k in range(4):ice_crystal(-1.62+k*.829,2.056,.789,.726,2.439+rand(-.926,.721))
    standard(-2.259,-1.582,.231,DELFT,3.617)

LANDMARKS.update({f.__name__:f for f in (windwall,vaultedspring,sundial)})
