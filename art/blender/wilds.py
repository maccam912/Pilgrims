"""Forest, weather, wildlife and settler models based on the same projection."""
from buildings import *
from highlands import MOUNTAINS

def fir(variant):
    # Rough tiers of boughs break up the silhouette even at far zoom.
    colors=[['183C37','1B503E','33614B','4E7951','7A9A4B'],
            ['173D36','194842','1F5B4D','306F57','66936C'],
            ['213F48','284C52','265953','3B7451','729759']][variant]
    h=[6.94,7.65,5.48][variant]
    r=[1.936,1.651,1.773][variant]
    cyl(0,0,h*.433,.22,h*.866,'593A2D',9,.102)
    for k in range(8):
        z=h*(.239+.096*k)
        w=r*(1-.101*k)
        n=11-k//2
        cyl(0,0,z+.46,w*.79,h*.241,colors[min(k//2,4)],9,.03)
        for i in range(n):
            a=i*2*pi/n+k*.81
            rad=w*rand(.46,.63)
            ax,ay=rad*cos(a),rad*sin(a)
            az=z+rand(-.16,.16)
            col=colors[min(max(0,k//2+randint(-1,1)),4)]
            rot=(rand(.71,.96),0,a+pi/2)
            # branches rise toward central trunk
            cyl(ax,ay,az,w*.328,w*1.224,col,6,.114,rot)
            for j in [-1,0,1]:
                px=ax+cos(a+j*.57)*w*.228
                py=ay+sin(a+j*.57)*w*.228
                cyl(px,py,az-.205,w*rand(.163,.244),w*.61,col,5,.019,(.49,0,a+pi/2+j*.54))
            if winter():
                blob(ax,ay,az+w*.207,w*.399,w*.37,w*.219,'E1EFFE',.19)
    cyl(0,0,h*.927,.424,h*.19,SNOW if winter() else colors[-2],7,.028)
def oak(variant,autumn=False):
    colors=(['B14E22','DC752C','E38D31','ED9A29','F4B938','E2791C'] if variant==0 else ['A54721','B4431F','CD5423','BA431A','CF6B22','CC462A']) if autumn else (['45662F','5C8335','78A43B','789833','94B641','B0C456'] if variant==0 else ['265638','497638','447B33','5D8F33','84A941','98BC55'])
    trunk='58382A' if variant==0 else 'C0B99D'
    h=5.51 if variant==0 else 6.28
    pole((0,0,0),(.13,-.08,h*.93),.29,trunk,9,.092)
    for i in range(7):
        a=i*2.4
        pole((.597*cos(a),.61*sin(a),.07),(0,0,.81),.12,trunk,6,.17)
    for k in range(13):
        a=k*2.396
        dx,dy=cos(a),sin(a)
        w=rand(.8,1.19)*(1-.024*k)
        rad=(1.421 if variant==0 else 1.198)*(1-.066*k)
        x,y,z=dx*rad,dy*rad,h*(.486+.041*k)
        pole((0,0,z-1.382),(x,y,z),.135,trunk,6,.054)
        for j in range(8):
            a=j*2.4+k
            c=colors[min(5,max(0,k//3+randint(-1,2)))]
            bx,by=x+w*cos(a)*.582,y+w*sin(a)*.582
            bz=z+rand(-.361,.36)
            blob(bx,by,bz,w*.76,w*.692,w*.72,c,.23,2,rand(0,6))
            if winter(): blob(bx,by,bz+w*.41,w*.724,w*.67,w*.427,SNOW,.168,1,a)
            for b in range(3):
                blob(bx+rand(-.622,.622)*w,by+rand(-.65,.623)*w,bz+rand(-.352,.46)*w,w*.309,w*.36,w*.391,c,.24,1,rand(0,6))
def rocks(ore=False):
    pal=STONE if not ore else ['48434A','564D58','77473E','5E5961','383B46']
    for k in range(21):
        a=k*2.4
        d=rand(.11,1.99)
        x,y=d*cos(a),d*sin(a)
        r=(2.69-d)*rand(.29,.61)
        z=r*rand(.27,.85)
        blob(x,y,z*.704,r,r*.829,z*1.487,choice(pal),.24,1,a)
        if ore and k%2==0:blob(x,y+.13,z*1.41,r*.5,r*.46,z*.86,'B96036',.21,1,a)
        if winter():blob(x,y,z*1.56,r*.879,r*.754,.19,SNOW,.28,1,a)
    for i in [-1,1]:plant(.854*i,-1.68,0,.481)
def flowers(variant):
    for k in range(8):
        a=k*2.4
        d=rand(.15,1.62)
        x,y=d*cos(a),d*sin(a)
        if variant==0:plant(x,y,.031,rand(.22,.53),['F5DE99','F9C04A','B3C1F1'])
        if variant==1:plant(x,y,.031,rand(.49,.96),[RED,'D63A28'])
        if variant==2:blob(x,y,.151,.31,.27,.228,choice(STONE))
        if variant==3:
            for j in range(8):
                h=rand(.41,1.45)
                ax,ay=rand(-.39,.39)+x,rand(-.39,.39)+y
                pole((ax,ay,0),(ax+.18,ay+.139,h),.037,choice(LEAF),4,.013)
                if j%3==0:blob(ax+.15,ay+.13,h,.071,.072,.18,'7D4D1A')
def stag():
    for t in [-1,1]:
        for j in [-1,1]:
            pole((t*.253,j*.57,.04),(t*.241,j*.47,.932),.071,TIMBER,6,.163)
    blob(0,0,1.16,.46,.97,.52,'A86033',.1,2)
    blob(0,.71,1.27,.265,.295,.216,IVORY)
    pole((0,-.61,1.281),(.19,-1.01,2.126),.328,'A75E32',9,.18)
    blob(.223,-1.11,2.121,.259,.38,.294,'8C4D2E',.06,2)
    for i in [-1,1]:
        blob(.29*i+.2,-.99,2.27,.186,.104,.097,TIMBER)
        pole((.19,-1,2.27),(i*.491+.19,-1.18,2.765),.051,IVORY,6,.032)
        for j in range(3):pole((i*j*.141+.19,-1,2.29+j*.14),(i*(j+.37)*.141+.19,-1.18,2.59+j*.18),.04,IVORY,6,.013)
def ruin():
    for x in [-1.26,1.26]:
        for j in range(7 if x<0 else 4):
            box(x,0,j*.531+.266,1.02,1.09,.513,choice(STONE),(0,rand(-.063,.07),rand(-.09,.09)))
    for i in range(14):blob(rand(-2,2),rand(-1.34,1.34),.19,.52,.59,.49,choice(STONE))
    box(-1.23,-.596,2.548,.632,.153,.63,'479684',(0,pi/4,0))
    for k in range(6):plant(rand(-1.71,1.57),rand(-1.42,-1.041),.13,rand(.43,.81))
def steps(axis):
    # The middle landing lines up with passing travellers. Carved risers and a
    # timber rail climb out of the snow on either side of a cleft.
    old=shift(rot=0 if axis==0 else pi/2)
    for side in [-1,1]:
        front=side==(-1 if axis==0 else 1)
        for i in range(11):
            x=rand(-2.22,2.22)
            y=side*rand(1.59,2.33)
            h=(3.29-abs(x))*(rand(.17,.44) if front else rand(.58,1.23))
            r=rand(.49,.907)
            blob(x,y,h*.39,r,r*.84,h*.776,choice(['676362','777678','868777','8E8071','686964']),.17,1,i)
            if winter():blob(x,y,h*.96,r*.78,r*.69,h*.23+.06,SNOW,.2,1,i)
    for i in range(-6,7):
        x=i*.45
        h=.22+(6-abs(i))*.117
        box(x,0,h/2,.432,2.111,h,choice(STONE))
        box(x,0,h+.04,.418,1.97,.09,choice(['E7BD8C','B98960','CAA778','BC8B57']))
        for side in [-1,1]:
            if i%3==0:
                box(x,side*1.06,h+.39,.146,.146,1.031,TIMBER)
                box(x,side*1.06,h+.963,.184,.184,.104,SNOW if winter() else 'D59745')
        if winter():
            box(x,choice([-1,1])*.776,h+.094,.43,.397,.067,SNOW)
    for side in [-1,1]:
        for i in [-1,1]:
            beam((0,1.06*side,1.68),(i*2.7,1.06*side,1),.11,'814A2B')
    x=-2.42 if axis==0 else 2.39
    y=1.39 if axis==0 else -1.39
    pole((x,y,0),(x,y,2.95),.071,TIMBER)
    box(x+.422,y,2.579,.894,.085,.584,'BA4027')
    box(x+.27,y,2.579,.128,.097,.597,IVORY)
    restore(old)
def person(costume,back,step):
    clothes=['AD3225','287E88','E0A338','5A6C2C','5A6C91','914B67']
    cloth=clothes[costume]
    hair=['6D3D22','342526','E8AB54','733F22','452522','8D4C34'][costume]
    skin=['F2B781','BB7447','ECC393','DDA479','9B573B','F0AF7A'][costume]
    # Eight poses divided between the two orthogonal walking axes; left and right limbs alternate.
    old=shift(rot=(pi if back else pi/2))
    a=step*pi/4
    lift=.048*abs(sin(a))
    for i in [-1,1]:
        z=.153+max(0,i*sin(a))*.201
        y=i*.319*cos(a)
        pole((i*.149,0,.87+lift),(i*.149,y,z),.155,'473739',7,.118)
        box(i*.147,y-.052,z-.021,.228,.374,.229,'452E25',(0,0,0))
        pole((i*.293,0,1.281+lift),(i*.372,-y,.876+lift),.156,cloth,7,.12)
        blob(i*.372,-y,.854+lift,.134,.141,.138,skin)
    cyl(0,0,1.02+lift,.399,.74,cloth,9,.279)
    if costume%2==1:cyl(0,0,.66+lift,.477,.41,cloth,10,.326)
    cyl(0,0,.91+lift,.386,.112,'56332B',9)
    box(0,-.387,.923+lift,.13,.061,.121,GOLD)
    box(0,.315,1.169+lift,.517,.269,.686,'875029')
    box(0,.427,1.35+lift,.53,.132,.241,'C38541')
    cyl(0,0,1.375+lift,.357,.113,IVORY)
    blob(0,0,1.736+lift,.412,.388,.45,skin,.02,2)
    blob(0,.141,1.84+lift,.451,.356,.452,hair,.05,2)
    for t in [-1,1]:blob(t*.152,-.355,1.746+lift,.048,.036,.071,DARK)
    blob(0,-.389,1.66+lift,.078,.096,.084,skin)
    if costume%2==0:
        if costume>0:blob(0,-.218,1.52+lift,.326,.231,.209,hair,.084,2)
        cyl(0,0,2.007+lift,.546,.114,'C08C4C' if costume==2 else cloth,11)
        cyl(0,.043,2.17+lift,.427,.288,'DEA24A' if costume==2 else cloth,10,.177)
        cyl(0,0,2.094+lift,.427,.067,TIMBER,11)
    else:
        blob(0,.146,2+lift,.487,.444,.368,IVORY if costume!=5 else cloth,.051,2)
        blob(0,.412,1.775+lift,.243,.245,.326,hair,.05,2)
    restore(old)
def apron():
    # Three boards with the same spacing and edge beams as the bridge.
    for i in (-1,0,1):
        x=i*6/14
        box(x,0,.095,6/14-.016,2.64,.21,choice(WOOD))
        for side in (-1,1):
            box(x,side*1.28,-.089,.456,.22,.246,TIMBER)
            if winter():box(x,side*1.07,.235,.4,rand(.28,.48),.07,SNOW)

def jetty(count):
    # Both ends tie into the fishing shed's 46 cm boardwalk. Alternate
    # lengths keep the timber at the same scale on shallow and deep banks.
    length=count*.38
    for side in (-1,1):
        box(0,side*.754,.23,length,.19,.28,TIMBER)
        for end in (-1,1):
            x=end*(length*.5-.27)
            y=side*.94
            cyl(x,y,.19,.143,1.42,TIMBER)
            for z in (.59,.71):cyl(x,y,z,.159,.081,'DAAD6C')
            cyl(x,y,.94,.151,.095,SNOW if winter() else 'F8CD88')
    for j in range(count):
        x=(j+.5)*.38-length*.5
        box(x,0,.46,.357,rand(1.84,1.94),.2,choice(WOOD))
        if winter():box(x,.32,.583,.35,rand(.77,1.25),.061,SNOW)

WILDS={'apron':apron,'jettyshort':lambda:jetty(6),'jetty':lambda:jetty(10),'jettylong':lambda:jetty(15),
       'fir1':lambda:fir(0),'fir2':lambda:fir(1),'fir3':lambda:fir(2),'oak':lambda:oak(0),'birch':lambda:oak(1),
       'russet':lambda:oak(1,True),'golden':lambda:oak(0,True),'boulder':rocks,'ironstone':lambda:rocks(True),
       'flowers':lambda:flowers(0),'bush':lambda:flowers(1),'pebble':lambda:flowers(2),'reeds':lambda:flowers(3),
       'deer':stag,'ruin':ruin,'passx':lambda:steps(0),'passy':lambda:steps(1)}
WILDS.update(MOUNTAINS)
for c in range(6):
    for back in range(2):
        for t in range(8):
            WILDS[f'walker{c}{back}{t}']=lambda c=c,b=back,t=t:person(c,b,t)
