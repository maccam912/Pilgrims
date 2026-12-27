"""Crafted village architecture. All measurements in metres. Terrain lives at z=0."""
from studio import *

def roof(w,d,z,rise,palette=TILE,x=0,y=0,over=.29):
    # Verge boards, a dark roof backing, offset courses of individually pitched shakes, ridge caps.
    R=w*.5+over
    depth=d+2*over
    length=hypot(R,rise)
    angle=atan2(rise,R)
    count=max(3,round(length/.43))
    for sign in [-1,1]:
        a=sign*angle
        dx=x+sign*R*.5
        box(dx,y,z+rise*.5,R/cos(angle),depth,.17,DARK,(0,a,0))
        box(dx,y-depth/2-.022,z+rise/2-.025,length+.12,.13,.22,TIMBER,(0,a,0))
        box(x+sign*(R-.08),y,z-.04,.16,depth+.13,.22,TIMBER)
        for i in range(count):
            step=length/count
            t=step*(i+.5)
            parts=max(3,round(depth/.42))
            for j in range(parts+i%2):
                start=max(0,j-(i%2)*.5)
                end=min(parts,j+1-(i%2)*.5)
                ctr=(start+end)/2/parts-.5
                box(x+sign*(t*cos(angle)+.09*sin(angle)), y+depth*ctr,z+rise-t*sin(angle)+.146+rand(-.016,.016),
                    step+.085,depth*(end-start)/parts-.012,.11,choice(palette),(0,a-sign*.102,0))
        if winter():
            rng=random.Random(round(1000*R)+sign)
            thickness=.17
            box(dx,y,z+rise*.5+.246,length+.06,depth+.02,thickness,SNOW,(0,a,0))
            for j in range(14):
                sy=y-depth*.48+depth*.96*j/13
                box(x+sign*(R+.01),sy,z+.23,.38,.39,rng.uniform(.09,.24),SNOW,(0,a,0))
    for i in range(max(3,round(depth/.63))):
        seg=depth/max(3,round(depth/.63))
        box(x,y-depth*.5+(i+.5)*seg,z+rise+.17,.29,seg-.012,.25,SNOW if winter() else palette[0],(0,pi/4,0))

def foot(x,y,w,d,z=.38):
    box(x,y,z*.5,w+.12,d+.12,z,'6C6461')
    for h in range(2):
        for length,side in [(w,0),(d,1)]:
            n=max(3,int(length/.66))
            for j in range(n):
                t=length*((j+.5)/n-.5)
                a=length/n-.024
                if side==0:
                    box(x+t,y-d*.5-.045,z*(h+.5)/2,a,.21,z*.52,choice(STONE))
                else:
                    box(x+w*.5+.045,y+t,z*(h+.5)/2,.21,a,z*.52,choice(STONE))
def door(x,y,z=.23,w=1.12,h=1.84,col='98603C',arch=True):
    box(x,y-.09,z+h/2,w+.28,.18,h+.19,DARK)
    for i in range(5):
        box(x+(i-2)*w/5,y-.192,z+h/2,w/5-.025,.065,h,col if i%2==0 else '985A2D')
    for i in [.21,.79]:
        box(x,y-.235,z+i*h,w*.95,.06,.094,STRAP)
    blob(x+w*.27,y-.28,z+h*.48,.085,.094,.09,GOLD)
    box(x,y-.22,z/2,w+.39,.57,z,'A39783')
    if arch: box(x,y-.15,z+h+.105,w+.49,.32,.18,TIMBER)
def window(x,y,z,w=.81,h=.9,side=0,shutters=None):
    old=shift(x,y,z,rot=side*pi/2)
    box(0,-.07,0,w+.18,.14,h+.15,TIMBER)
    box(0,-.16,0,w,.08,h,GLASS)
    box(0,-.21,0,.062,.046,h+.04,DARK)
    box(0,-.21,.08,w+.05,.046,.066,DARK)
    box(0,-.13,-h/2-.06,w+.28,.34,.125, TIMBER)
    if shutters:
        for s in [-1,1]:
            box(s*w*.75,-.09,0,w*.4,.1,h,shutters)
            for v in [-1,1]: box(s*w*.75,-.18,v*h*.32,w*.4,.08,.075,TIMBER)
    restore(old)
def chimney(x,y,h,w=.64):
    box(x,y,h*.5,w,w,h,'8B7970')
    for i in range(7):
        z=h-i*.25
        box(x,y,z,w+.037,w+.028,.23,choice(STONE))
        box(x+w*.5+.02,y+(.15 if i%2 else -.15),z,.06,w*.42,.23,choice(STONE))
    box(x,y,h+.09,w+.16,w+.16,.2,'625955')
    box(x,y,h+.23,w+.24,w+.24,.12,SNOW if winter() else 'A89881')
    box(x,y,h+.3,w*.69,w*.69,.05,'2C2423')
def barrel(x,y,z=0,s=1,fill=None):
    for ht,r,t in [(.24,.35,.425),(.706,.425,.35)]:
        cyl(x,y,z+ht*s,r*s,.47*s,'A76430',12,t*s)
    for i,r in [(.13,.396),(.47,.448),(.81,.396)]: cyl(x,y,z+i*s,r*s,.08*s,STRAP,12)
    cyl(x,y,z+.94*s,.326*s,.042*s,'5C342C' if fill else 'C88C4E',12)
    if fill:
        for i in range(14):
            a=i*pi*.75
            rad=rand(0,.26)*s
            blob(x+sin(a)*rad,y+cos(a)*rad,z+s*(.98+.18*(1-rad/s*3)),.12*s,.12*s,.115*s,choice(fill))
def sack(x,y,z=0,col='E2BE79',s=1):
    blob(x,y,z+.39*s,.34*s,.33*s,.43*s,col,.06,2,rand(0,6))
    cyl(x,y,z+.76*s,.08*s,.2*s,col,7,.21*s)
def crate(x,y,z=0,s=.85,food=None):
    box(x,y,z+.37*s,s,s*.78,.72*s,choice(WOOD))
    for b in [-1,1]:
        for t in (.09,.63):
            box(x,y+b*.385*s,z+t*s,s*1.1,.09*s,.13*s,TIMBER)
            box(x+b*.5*s,y,z+t*s,.095*s,.8*s,.13*s,TIMBER)
    beam((x-.4*s,y-.45*s,z+.1*s),(x+.4*s,y-.45*s,z+.64*s),.107*s,'D09B5C')
    if food:
        for i in range(17):
            blob(x+rand(-.42,.42)*s,y+rand(-.3,.3)*s,z+rand(.74,.96)*s,.15*s,.13*s,.17*s,choice(food))
def logs(x,y,z,n=4,r=.18,length=1.56):
    for row in range(n):
        for i in range(n-row):
            px=x+(i-(n-1-row)*.5)*r*2
            pz=z+r+row*r*1.72
            dy=rand(-.08,.08)
            pole((px,y-length/2+dy,pz),(px,y+length/2+dy,pz),r,choice(BARK))
            cyl(px,y-length/2+dy-.008,pz,r*.84,.026,choice(THATCH),8,rot=(pi/2,0,0))
def plant(x,y,z=0,rad=.36,flower=None):
    for i in range(6):
        ax=x+rand(-.6,.6)*rad
        ay=y+rand(-.6,.6)*rad
        blob(ax,ay,z+.45*rad,rad*.59,rad*.53,rad*rand(.45,1.),choice(LEAF),.15)
        if flower: blob(ax,ay,z+rad*rand(.82,1.3),.099,.098,.123,choice(flower))
    if winter(): blob(x,y,z+rad*.85,rad*.9,rad*.8,.15,SNOW)
def flag(x,y,z,length=1.23,col=RED):
    pole((x,y,z),(x,y,z+1.8),.053,TIMBER)
    blob(x,y,z+1.84,.105,.105,.1,GOLD)
    for i in range(7):
        a=i/6
        box(x+length*a*.81,y+length*a*.59+.11*sin(6*a),z+1.42+.095*sin(6*a),length*.18,.079,.69-.31*a,col,(0,.02,atan2(.59*length+.66*cos(6*a),.81*length)))
def lodge(w=3.7,d=3.6,h=2.65,rise=1.89,tiles=TILE,wall=PLASTER,windows=True,shutter=None,entrance=True,beams=True):
    foot(0,0,w,d)
    box(0,0,h*.5+.17,w,d,h-.32,wall)
    gable(0,0,h-.04,w,d,rise,wall)
    if beams:
        for i in [-1,1]:
            for j in [-1,1]:
                box(i*w*.5,j*d*.5,h*.5+.14,.225,.22,h-.23,TIMBER)
            beam((i*w*.5,-d/2-.07,h-.79),(i*(w*.5-.8),-d/2-.07,h),.121,TIMBER)
        for z in [.49,h-.13]:
            box(0,0,z,w+.19,d+.19,.18,TIMBER)
        box(0,-d/2-.08,h+rise*.41,.16,.16,rise*.9,TIMBER)
    if entrance: door(0,-d/2)
    if windows:
        for yy in (-d*.239,d*.239):
            window(w/2,yy,1.56,.79,.9,1,shutter)
        if rise>1.7:
            window(0,-d/2,h+.61,.63,.7)
    roof(w,d,h,rise,tiles)
def cabin():
    h=2.45
    for i in range(9):
        z=.27+i*.244
        for s in [-1,1]:
            box(0,s*1.71,z,3.94 if i%2 else 3.54,.25,.23,choice(WOOD))
            box(s*1.74,0,z,.25,3.9 if not i%2 else 3.44,.23,choice(WOOD))
    lodge(3.44,3.32,h,1.95,TILE,'A8663B')
    chimney(-.81,.66,4.99)
    logs(1.07,-2.28,0,4,.162,1.02)
    barrel(-1.31,-2.15,0,.9)
    plant(2.23,1.48,0,.57,['D44C28','F1C659'])
def house():
    lodge(4.34,3.96,4.25,1.82,SLATE,PLASTER,True,'417269')
    for s in [-1,1]:
        for z in [1.52,3.28]:
            window(s*1.26,-1.98,z,.68,.89)
        window(2.17,s*.95,3.28,.85,.96,1,'447F7A')
    window(0,-1.98,3.28,.74,.96)
    box(0,0,2.38,4.62,4.24,.22,TIMBER)
    chimney(-1,.71,6.14,.78)
    for s in [-1,1]:plant(s*1.55,-2.43,.02,.45,[RED,'FAD07D'])
def belfry(x,y,z,w=1.53,h=1.57,col=TILE,bell=True):
    box(x,y,z,w+.27,w+.27,.24,TIMBER)
    for i in (-1,1):
        for j in (-1,1):box(x+i*w*.43,y+j*w*.43,z+h*.5,.143,.145,h,TIMBER)
    if bell:
        cyl(x,y,z+h*.57,w*.278,h*.58,'BC793A',12,w*.139)
        cyl(x,y,z+h*.29,w*.33,h*.105,GOLD,12)
        blob(x,y,z+h*.21,.115,.115,.16,'D79732')
    for j in range(5):
        cyl(x,y,z+h+w*.134*j,w*(.96-.178*j),.16*w,SNOW if winter() else col[j%len(col)],4,w*(.72-.178*j),off=pi/4)
def hall():
    lodge(4.85,4.37,3.6,1.94,TILE,PLASTER,True,RED,False)
    for i in [-1,1]:
        window(i*1.64,-2.18,1.8,.67,1.16)
        box(i*1.08,-2.21,1.93,.17,.2,3.45,TIMBER)
        box(2.51,i*1.7,2.47,.17,.48,1.65,RED)
        box(2.612,i*1.7,2.47,.06,.25,.25,IVORY,(pi/4,0,0))
    door(0,-2.18,.42,1.54,2.19)
    box(0,-2.65,.12,2.37,.64,.23,'AC9B88')
    roof(1.72,.48,2.5,.72,SLATE,0,-2.41,.15)
    box(0,.28,5.26,1.58,1.58,1.58,'B87746')
    belfry(0,.28,5.91,1.69,1.16,SLATE)
    flag(0,.28,7.84,1.62)
    crate(2.12,-2.56,0,.74)
    barrel(-2,-2.5,0,.84)

BUILDINGS={'cabin':cabin,'house':house,'hall':hall}

def scaffold(w=4,d=3.2,h=2.43,back=True):
    for i in [-1,1]:
        for j in [-1,1]:
            x=i*w/2; y=j*d/2
            box(x,y,h*.5,.214,.214,h+.15,TIMBER)
            box(x,y,.21,.339,.339,.42,choice(STONE))
            beam((x,y,h-.81),(x-.78*i,y,h),.144,TIMBER)
            beam((x,y,h-.81),(x,y-.78*j,h),.144,TIMBER)
        box(i*w/2,0,h,.24,d+.3,.245,TIMBER)
        box(0,i*d/2,h,w+.3,.24,.245,TIMBER)
    if back:
        for j in range(8):box(0,d/2,(j+.5)*h/8,w-.16,.15,h/8-.016,choice(WOOD))
def shed():
    scaffold()
    roof(4,3.2,2.48,1.19,BARK)
    logs(-.81,-.48,.05,6,.196,2.62)
    for j in range(2):
        for i in range(2):crate(1.2,i-1,j*.94,1.24)
    barrel(2.32,-1.23,0,1.29)
    barrel(2.25,-.17,0,1.04)
    crate(-1.69,-2.06)
    sack(-.78,-2.08)
def cutter():
    old=shift(-.45,.68)
    scaffold(3.8,2.54,2.04)
    roof(3.8,2.54,2.16,1.3,TILE)
    for x in [-.87,.87]:logs(x,.1,0,6,.144,2.25)
    restore(old)
    cyl(.36,-1.78,.48,.6,.97,'633720',10,.53)
    cyl(.36,-1.78,.97,.51,.069,'DDA763',10)
    pole((.43,-1.7,1.11),(1.61,-1.63,2.19),.08,'C89249')
    box(.46,-1.76,1.33,.26,.35,.63,STRAP,(0,.22,0))
    box(.409,-1.76,1.08,.15,.51,.227,'B5B1A3',(0,.22,0))
    logs(-1.52,-1.69,0,4,.16,1.25)
    for j in range(6):
        box(2.06,.46,.134+j*.202,.79,3.84,.17,choice(THATCH),(0,0,rand(-.11,.11)))
def barn():
    lodge(4.67,4.42,3.53,2.05,SLATE,'942F20',False,None,False)
    for i in range(21):
        box(2.38,(i-10)*.2,1.9,.088,.154,2.72,choice(['A13124','942F20','B84024']))
    for z in [1.3,2.58]:box(2.46,0,z,.13,4.38,.18,TIMBER)
    for x in [-.77,.77]:
        box(x,-2.344,1.55,1.5,.26,2.84,choice(WOOD))
        for s in [-1,1]:
            beam((x-s*.694,-2.523,.26),(x+s*.694,-2.523,2.863),.14,IVORY)
    box(0,-2.23,4.08,1.36,.191,1.07,DARK)
    box(0,-2.42,3.887,1.31,.62,.6,THATCH[1])
    for x in [1.72,2.35]:
        beam((x,-2.93,.06),(x,-2.32,3.72),.113,'D88F46')
    for j in range(8):box(2.04,-2.88+j*.073,.31+j*.39,.74,.145,.094,'DB9B55')
    for y in [-1,0,1]:sack(2.67,y,0,s=1.21)
    barrel(-2.14,-2.48,0,1.1)
def pine(x,y,h,rad,seed=0):
    cyl(x,y,h*.31,rad*.143,h*.62,TIMBER,7,rad*.066)
    for k in range(5):
        size=rad*(1-.153*k)
        v=h*(.31+k*.14)
        for a in range(8):
            ang=a*pi/4+k*.84
            bx=x+cos(ang)*size*.39
            by=y+sin(ang)*size*.39
            col=PINE[(k+seed)%len(PINE)] if k>0 else PINE[0]
            tilt=rand(.36,.62)
            cyl(bx,by,v,size*rand(.42,.61),h*.26,col,5,.012,(tilt,0,ang+pi/2))
            if winter():
                cyl(bx,by,v+h*.04,size*.48,h*.2,SNOW,5,.018,(tilt,0,ang+pi/2))
        cyl(x,y,v,size*.87,h*.313,SNOW if winter() else PINE[(k+1+seed)%len(PINE)],9,.021)
def gather():
    old=shift(-.38,.47)
    lodge(3.24,3.23,2.34,1.96,THATCH,'B67B49')
    restore(old)
    for i in range(3):barrel(-1.81+i*.79,-1.986,0,.84,['B11D27','E4372C','7A3E73'])
    for j in range(4):plant(1.99,j*.91-1.85,0,.6,['A971C5','F1CB39'])
    box(1.44,.35,1.17,.52,3.16,.19,TIMBER)
    for j in range(3):plant(1.54,j-1,1.27,.33,['994D85','A871B9'])
def forester():
    old=shift(-.64,.61)
    lodge(3.07,3.09,2.75,2.04,SAGE,'BD905A')
    chimney(-.7,.78,5)
    restore(old)
    pine(1.9,.57,4.53,.96)
    pine(2.2,-1.59,2.87,.66)
    pine(1.23,-2.1,1.7,.41)
    logs(-1.64,-1.88,0,4,.199,1.32)
    beam((.39,-2.17,0),(.98,-1.06,2.66),.12,TIMBER)
def antler(x,y,z):
    for s in [-1,1]:
        pole((x,y,z),(x+s*.91,y-.02,z+.33),.098,IVORY,6,.05)
        for i in range(4):
            t=(i+1)*.22
            pole((x+s*t,y,z+t*.35),(x+s*(t+.09),y-.07,z+t*.35+.47),.062,IVORY,6,.02)
    blob(x,y-.15,z,.21,.16,.38,IVORY)
def hunt():
    lodge(3.65,3.72,2.62,2.29,BARK,'946039',False)
    antler(0,-2,3.17)
    for y,col in zip([-.95,0,.91],['B49A76','70462D','E2D2B2']):
        box(1.99,y,1.9,.11,.76,1.33,col)
        for i in [-1,1]:box(2.01,y+i*.29,1.27,.111,.16,.63,col,(i*.23,0,0))
    box(2.1,0,2.58,.147,3,.21,TIMBER)
    barrel(-1.37,-2.36,0,1)
    for i in range(6):
        pole((-1.39+rand(-.1,.1),-2.31,.83),(-1.47+rand(-.3,.3),-2.36+rand(-.19,.19),rand(1.61,2.23)),.041,GOLD)
    logs(1.7,-2.15,.04,4,.193,1.11)
def fish():
    for k in range(13):box(0,(k-6)*.37,.46,4.78,.346,.2,choice(WOOD))
    for i in [-1,1]:
        for j in [-1,1]:
            cyl(i*2.24,j*2.19,.55,.19,1.3,TIMBER)
            cyl(i*2.24,j*2.19,1.02,.21,.14,'D5B474')
    old=shift(-.55,.535,.54)
    lodge(3.01,3.03,2.14,1.52,SLATE,'618386',False)
    restore(old)
    for j in range(7):
        pole((1.127,-.94+j*.36,2.57),(1.127,-.64+j*.36,1.04),.023,IVORY)
        pole((1.127,-.92,2.54-j*.236),(1.127,1.94,2.2-j*.19),.023,IVORY)
    barrel(-1.59,-1.49,.56,.96)
    pole((1.98,-1.31,.58),(1.89,-1.2,4.41),.046,'8C532B')
    flag(1.95,-1.21,2.85,.92,'D0512D')
    for i in range(5):
        t=i/4
        blob(1.748,-.67+i*.39,.82,.25,.151,.137,'7CA6BB')
def derrick(x,y,z):
    box(x,y,z+2.24,.38,.4,4.52,TIMBER)
    beam((x,y,z+4.3),(x+3.4,y,z+5),.24,'A86235')
    beam((x,y,z+1.46),(x+2.72,y,z+4.81),.27,'855234')
    for i in [0,.17,.34]:
        box(x,y,z+4.16-i,.49,.495,.105,'CF9B61')
    pole((x+3.18,y,z+4.94),(x+3.18,y,z+2.68),.056,'D5A45D')
    for s in [-1,1]:beam((x+3.18,y,z+2.7),(x+3.18+s*.56,y,z+1.914),.076,TIMBER)
    box(x+3.18,y,z+1.92,1.16,.945,.79,'B3AD9E')
    for s in [-1,1]:box(x+3.18+s*.43,y,z+1.91,.1,1,.865,TIMBER)
def quarry():
    for i in range(34):
        x,y=rand(-2,2),rand(.26,1.91)
        h=rand(.69,1.79)+y*.55
        blob(x,y,h*.45,rand(.55,1.3),rand(.55,.83),h*.69,choice(STONE),.19,1,rand(0,6))
    derrick(-1.95,-1.076,0)
    for j in range(3):
        for i in range(3-j):
            box(-1.12+i*1.07,-2.129,.298+j*.597,1.02,1.143,.57,choice(STONE))
    if winter():
        for i in range(7):blob(rand(-2,2),1.66,2.89,.8,.75,.41,SNOW)
def mine():
    for i in range(43):
        x,y=rand(-2.15,2.15),rand(-.9,1.72)
        h=rand(1.72,3.9)+y*.61
        blob(x,y,h*.38,.98,.939,h*.727,choice(['646069','393B43','555056','6F6868','938D8D']),.19,1,rand(0,6))
    if winter():
        for i in range(8):blob(rand(-2,2),1,3.52,.85,.919,.709,SNOW)
    box(0,-1.49,1.23,2.36,.55,2.46,'191922')
    for i in [-1,1]:
        box(i*1.12,-1.82,1.21,.33,.421,2.71,'955932')
        beam((i*1.12,-2.061,1.42),(i*.389,-2.059,2.49),.2,TIMBER)
        box(i*.47,-2.27,.149,.099,1.34,.19,STRAP)
        box(i*1.16,-2.104,1.55,.24,.207,.33,GLASS)
    box(0,-1.88,2.62,3.05,.55,.38,'995E35')
    crate(.12,-2.29,.31,1.19,['747477','393942','B06236'])
    for i in [-1,1]:cyl(.13+i*.53,-2.39,.28,.26,.36,STRAP,9,rot=(0,pi/2,0))
    barrel(2.01,-1.79)
def well():
    for j in range(4):
        for i in range(12):
            a=i*pi/6+(j%2)*.26
            box(sin(a),cos(a),.162+j*.318,.51,.36,.307,SNOW if winter() and j==3 else choice(STONE),(0,0,-a))
    cyl(0,0,.94,.84,.061,'26607A')
    for s in [-1,1]:box(s,0,1.96,.23,.24,2.12,TIMBER)
    old=shift(rot=pi/2)
    roof(1.51,2.05,3,1.11)
    restore(old)
    pole((-1.29,0,2.177),(1.48,0,2.177),.14,'A37042')
    for i in range(8):cyl(i*.074-.23,0,2.177,.226,.063,'E8BE72',9,rot=(0,pi/2,0))
    pole((0,-.202,2.199),(0,-.202,.746),.065,'D09355')
    box(1.544,0,2.015,.14,.13,.57,'734431')
    pole((1.51,0,1.79),(1.89,0,1.79),.061,'B9874A')
    barrel(1.36,-.91,0,.74)
    plant(-.97,-.85,.01,.48,['F1B94B'])
def site():
    for x in [-1.88,1.88]:
        for y in [-1.8,1.8]:box(x,y,1.01,.208,.216,2.28,TIMBER)
        for z in [.35,1.69]:
            box(x,0,z,.154,4,.133,choice(WOOD))
            box(0,x,z,4,.154,.133,choice(WOOD))
        beam((x,-1.77,.06),(x,1.77,1.77),.21,'B68B58')
    for j in range(5):box(.43,-1.63,.137+j*.204,3.64,.51,.182,choice(THATCH))
    crate(-1.48,-2.31)
    flag(1.86,1.79,2.03,1.18,THATCH[1])
    logs(.08,.06,0,5,.22,2.4)
def bridge():
    for t in range(14):
        x=(t-6.5)*6/14
        z=.29-.025*x*x
        box(x,0,z,6/14-.016,2.64,.21,choice(WOOD))
        for i in [-1,1]:
            box(x,i*1.28,z-.193,.49,.22,.25,TIMBER)
    for y in [-1.22,1.22]:
        for i in range(5):
            x=(i-2)*1.48
            box(x,y,.47-.025*x*x,.17,.16,1.321,TIMBER)
            box(x,y,1.17-.025*x*x,.26,.26,.136,SNOW if winter() else 'CD995E')
            if i<4:
                beam((x,y,1.05-.025*x*x),(x+1.48,y,1.05-.025*(x+1.48)**2),.13,SNOW if winter() else 'A0713F')
def trestle():
    # Pairs of driven piles and a rope handrail mark the entire work line.
    for x in (-2.24,2.24):
        for y in (-1.17,1.17):
            cyl(x,y,.11,.176,1.58,TIMBER)
            cyl(x,y,.93,.18,.06,SNOW if winter() else 'E9BD7C')
            for h in (.49,.60):cyl(x,y,h,.195,.078,'C89A5B')
        box(x,0,.08,.31,2.98,.27,choice(WOOD))
    for y in (-1.17,1.17):
        beam((-3,y,.05),(3,y,.05),.21,choice(WOOD))
        for a,b in [(-2.24,0),(0,2.24)]:
            pole((a,y,.36 if a==0 else .58),(b,y,.36 if b==0 else .58),.052,'F3BA6D')
    for x in (-2.54,-2.07):
        box(x,0,.27,.44,2.63,.17,SNOW if winter() else 'CD995E')

def bridgeworks():
    trestle()
    for i in range(6):
        box(-1.62+.45*i,0,.28,.43,2.65,.16,choice(WOOD))
    for i in range(4):
        box(-1.06,-.69,.45+i*.18,2.96,.67,.165,SNOW if winter() and i==3 else choice(THATCH))
    crate(-1.06,.46,.38,.84)
    flag(-2.22,1.17,.93,1.41,'E64921')
BUILDINGS.update({f.__name__:f for f in [shed,cutter,barn,gather,forester,hunt,fish,quarry,mine,well,site,bridge,trestle,bridgeworks]})

def fence(w=5,d=5,h=.86,gap=True):
    for angle in [0,pi/2,pi,-pi/2]:
        old=shift(rot=angle)
        width=w if angle%pi==0 else d
        depth=d if angle%pi==0 else w
        for i in range(5):
            x=(i-2)*width/4
            if gap and i==2 and angle==0:continue
            box(x,-depth/2,h/2,.161,.167,h,choice(WOOD))
            for hh in [h*.32,h*.81]:
                if i!=4 and (not gap or angle!=0 or i not in [1,2]):
                    box(x+width/8,-depth/2,hh,width/4+.05,.087,.11,SNOW if winter() and hh>h*.6 else 'AC7843')
        restore(old)
def field(crop='grain',stage=1):
    fence(5.52,5.52,.59,False)
    box(0,0,.017,5.49,5.49,.099,SNOW if winter() else '755337')
    for j in range(8):
        for i in range(12):
            x,y=(j-3.5)*.67,(i-5.5)*.43
            blob(x,y,.074,.36,.39,.114,SNOW if winter() else choice(['805938','895F3F','765238']),.17,1,rand(-.14,.14))
            if winter() or stage==0:continue
            if crop=='roots':
                blob(x,y,.25,.24,.225,.23,'DA8734')
                for k in range(6):
                    a=k*pi/3
                    blob(x+sin(a)*.129,y+cos(a)*.12,.47,.174,.16,rand(.184,.36),choice(LEAF))
            elif crop=='flax':
                for k in range(4):
                    ax=x+rand(-.19,.19)
                    ay=y+rand(-.135,.155)
                    h=rand(.56,.89)
                    cyl(ax,ay,h*.61,.083,h,choice(LEAF),5,.044)
                    blob(ax,ay,h*1.11,.097,.109,.145,choice(['6488D1','AAA0FB','7DAEF7']))
            else:
                for k in range(6):
                    ax=x+rand(-.18,.18)
                    ay=y+rand(-.179,.17)
                    h=rand(.717,1.03)*stage
                    a=rand(-.24,.12)
                    pole((ax,ay,.166),(ax+a,ay,h),.033,choice(THATCH if stage==1 else LEAF),5)
                    blob(ax+a,ay,h,.079,.069,.224*stage,choice(['D9992F','FFDE63','EDB246','FCCA50'] if stage==1 else LEAF))
def fruit(x,y,scale):
    old=shift(x,y,0,rot=rand(0,6.28),scale=scale)
    cyl(0,0,1.2,.178,2.41,'603833',8,.11)
    for k in range(8):
        a=k*2.4
        dx,dy=sin(a)*.55,cos(a)*.55
        z=1.61+k*.159
        pole((0,0,z-1.04),(dx,dy,z),.088,TIMBER,6,.041)
        blob(dx,dy,z,.64,.61,.569,choice(LEAF),.23,2,k*.62)
        if winter():
            blob(dx,dy,z+.376,.61,.591,.317,SNOW)
        else:
            for i in range(3):
                a2=a+rand(-1,1)
                blob(dx+sin(a2)*.591,dy+cos(a2)*.591,z+rand(-.19,.254),.139,.143,.16,choice([RED,'EE3E21']))
    restore(old)
def orchard():
    for i in [-1,1]:
        for j in [-1,1]:fruit(i*1.27,j*1.12+.36,rand(1.01,1.31))
    fence(5.32,5.32,.72)
    crate(.09,-2.19,0,1,[RED,'D35119'])
    for x in [1.16,1.61]:beam((x,-2.2,.05),(x,-1.24,3),.087,'A46736')
    for i in range(8):box(1.38,-2.1+i*.11,.31+i*.34,.54,.132,.071,GOLD)
def sheep(x,y,a,s=1):
    old=shift(x,y,0,a,s)
    for t in [-1,1]:
        for j in [-1,1]:
            cyl(t*.21,j*.273,.24,.068,.48,'342529',6)
    for j in range(9):
        t=j*2.4
        blob(sin(t)*.183,cos(t)*.34,.546,.274,.315,.371,'F2EBCC',.14,2)
    blob(0,-.54,.69,.27,.31,.32,'49332A',.07,2)
    for i in [-1,1]:
        blob(.22*i,-.48,.77,.178,.071,.095,'563829')
        blob(.126*i,-.801,.769,.046,.046,.044,'FFECD2')
    restore(old)
def fold():
    old=shift(-1.09,1.38)
    scaffold(2.59,1.93,1.76)
    roof(2.6,2.01,1.88,.951,THATCH)
    restore(old)
    fence(5.26,5.33,.877)
    sheep(.31,-1.46,-.12,1.11)
    sheep(1.61,.51,1,1.22)
    sheep(-1.39,-.69,.74)
    barrel(-.44,1.02,0,.84)
def hives():
    for y in [.11,1.71]:
        for x in [-1.76,0,1.76]:
            box(x,y,.29,1.49,1.3,.58,TIMBER)
            for j in range(8):
                cyl(x,y,.631+j*.159,.704-j*j*.008,.153,choice(THATCH),12)
            blob(x,y,1.84,.394,.394,.145,SNOW if winter() else GOLD)
            box(x,y-.68,.92,.237,.226,.19,DARK)
    for i in range(11):
        plant(i*.47-2.39,rand(-1.97,-1.3),0,rand(.4,.78),['FFE071','C182CE','EABEFC'])
def mill(step=0):
    for k in range(13):
        r=1.93-k*.041
        cyl(0,0,k*.39+.195,r,.388,PLASTER if k>1 else choice(STONE),12,r-.041,off=pi/12)
    for i in [1,4,11]:cyl(0,0,(i+1)*.39,1.94-i*.041,.127,TIMBER,12,off=pi/12)
    for j in range(6):
        cyl(0,0,5+j*.284,1.92-.285*j,.318,SNOW if winter() else TILE[j],12,1.7-.285*j,off=pi/12)
    window(1.564,0,2.82,.71,.95,1)
    window(0,-1.82,1.32,.69,.77)
    old=shift(rot=pi/2)
    door(0,-1.78,.11,1.006,1.61)
    restore(old)
    ladder_blue='3D6472'
    pole((0,-1.16,4.5),(0,-2.18,4.5),.331,TIMBER)
    cyl(0,-2.19,4.5,.31,.17,GOLD,10,rot=(pi/2,0,0))
    for i in range(4):
        a=i*pi/2+.63+step*pi/24
        def pt(r,b,y=-2.05):
            return (cos(a)*r-sin(a)*b,y,4.5+sin(a)*r+cos(a)*b)
        beam(pt(0,0),pt(3.367,0),.139,TIMBER)
        box(*pt(2.11,.357,-1.99),2.36,.072,.702,IVORY,(0,-a,0))
        for j in range(6):
            beam(pt(.96+j*.46,0),pt(.96+j*.46,.74),.056,'935F32')
        beam(pt(.961,.707),pt(3.311,.707),.055,ladder_blue)
    sack(1.9,1.27,0,s=1.27)
    sack(1.44,1.93,.01,s=1)
def kiln():
    for j in range(9):
        r=2.1-.0219*j*j
        cyl(0,0,.222+j*.422,r,.437,'4A4141',16,r-.018*(1+j))
        for i in range(16):
            a=i*pi/8+j*.196
            box(r*sin(a),r*cos(a),.222+j*.404,r*.379,.279,.385,SNOW if winter() and j>6 else choice(['504A46','605750','746962','463F41']),(j*.086,0,-a))
    cyl(0,0,3.73,.92,.545,'574D49',10,.86)
    cyl(0,0,4.014,.677,.058,'201C20',10)
    box(0,-2.06,.59,1.47,.59,1.34,DARK)
    box(0,-2.37,.54,1.061,.081,.95,EMBER)
    for x in [-.4,-.2,0,.2,.4]:box(x,-2.47,.49,.054,.073,.97,STRAP)
    for i in range(18):blob(rand(1.71,2.67),rand(-1.94,.27),rand(.14,.57),.41,.33,.359,'302F35')
def furnace(x,y,s,brick):
    old=shift(x,y,0,0,s)
    cyl(0,0,.644,1.32,1.289,brick,12,1.26)
    blob(0,0,1.23,1.29,1.33,1.268,brick,.049,2)
    for j in range(9):
        t=pi*j/8
        box(cos(t)*.728,-1.12,1.01+sin(t)*.73,.34,.75,.344,choice(STONE),(0,-t,0))
    box(0,-1.285,.83,1.27,.23,1.05,'351B1D')
    for i in range(8):
        blob(rand(-.46,.46),-1.44,rand(.59,.96),.218,.124,rand(.24,.433),choice([GLASS,EMBER]))
    box(0,-1.38,.33,1.92,.63,.349,'544846')
    restore(old)
def smith():
    old=shift(-.576,.36)
    scaffold(3.41,3.32,2.48)
    roof(3.46,3.32,2.55,1.74,SLATE)
    furnace(-.22,-.19,1.14,'65575A')
    chimney(-.34,.49,5.9,1.12)
    restore(old)
    cyl(1.67,-1.64,.41,.534,.84,TIMBER,8)
    box(1.67,-1.64,.99,.626,.625,.43,'485059')
    box(1.67,-1.64,1.29,1.39,.79,.23,'687581')
    pole((2.21,-1.64,1.24),(2.704,-1.64,1.4),.215,'687581',7,.032)
    barrel(2.1,.51,0,1.27,['3A3B3D','485059'])
    barrel(1.86,1.56,.03,1.09)
def bakery():
    old=shift(-.76,.86)
    lodge(3.06,3.32,2.71,1.96,TILE,PLASTER)
    chimney(.47,.81,5.22)
    restore(old)
    furnace(1.62,.09,.937,'AE5642')
    box(1.63,-.87,1.91,.87,.11,.19,'482720')
    for i in range(2):
        crate(-1.98+i*1.205,-2.14,0,1.19)
        for j in range(4):blob(-2.43+i*1.206+j*.299,-2.14,.94,.159,.45,.155,choice(THATCH),.08,2)
    sack(.554,-2.04)
    sack(1.19,-2.24)
def smoke():
    lodge(3.03,3.21,3.36,1.678,BARK,'78432B',False)
    chimney(0,.51,5.8,.963)
    for x in [2.41]:
        for y in [-1.81,1.71]:box(x,y,1.43,.121,.132,2.87,TIMBER)
        for z in [1.42,2.72]:
            box(x,0,z,.144,3.77,.131,TIMBER)
            for j in range(7):
                y=j*.449-1.39
                pole((x,y,z),(x,y,z-.376),.031,'A97948')
                blob(x,y,z-.69,.17,.166,.483,choice(['B65333','B46239','882F22'] if z<2 else ['698391','9AACA3']),.11,2)
    box(0,-1.89,.49,.914,.099,.41,EMBER)
    barrel(-1.58,-2.21)
    logs(1.08,-2.3,.02,4,.154,1.08)
BUILDINGS.update({f.__name__:f for f in [field,orchard,fold,hives,mill,kiln,smith,bakery,smoke]})
BUILDINGS.update({'rootsplot':lambda:field('roots'),'flaxplot':lambda:field('flax'),'furrows':lambda:field(stage=0),'greenplot':lambda:field(stage=.47)})
for step in range(1,12):BUILDINGS['mill%02d'%step]=lambda t=step:mill(t)

def wheel(x,y,z,r,steps=12,width=.56,plank=True,angle=0):
    pole((x-width*.89,y,z),(x+width*.89,y,z),r*.12,TIMBER,12)
    for i in range(steps):
        a=i*2*pi/steps+angle
        yy=y+cos(a)*r
        zz=z+sin(a)*r
        if i%2==1:beam((x,y,z),(x,yy,zz),r*.115,'A06534')
        for s in [-1,1]:box(x+s*width*.44,yy,zz,.11,r*2.1*sin(pi/steps),r*.14,'60331E',(a+pi/2,0,0))
        if plank:box(x,yy,zz,width,.109,r*.31,'AB6635',(a+pi/2,0,0))
def sawyer(step=0):
    # Only the wheel and blade move. Keep every shingle and plank in place.
    random.seed("sawyer")
    old=shift(-.64,.511)
    scaffold(3.35,3.03,2.724)
    roof(3.46,3.12,2.741,1.55,BARK)
    logs(0,.42,0,5,.26,1.76)
    restore(old)
    angle=step*pi/32
    wheel(1.771,.58,1.715,1.526,16,.99,angle=angle)
    for i in range(6): box(-.55,-1.842,.14+i*.19,4.131,.747,.177,choice(THATCH),(0,0,rand(-.07,.07)))
    for i in [-1,1]:
        box(-.61+i*.738,-.851,1.31,.165,.158,2.234,TIMBER)
    box(-.61,-.87,1.8-.45*sin(angle*8),.16,.71,1.51,'98AEB7')
    # Masonry millrace. The lower paddles run just below the surface.
    box(1.77,.58,.083,1.56,4.23,.29,'1D727E')
    for side in (-1,1):
        for j in range(6):
            x=1.77+side*.84
            y=.58+(j-2.5)*.719
            box(x,y,.127,.242,.697,.52,choice(['6C7070','827D74','AFA994']))
            if winter():box(x,y,.424,.252,.657,.096,SNOW)
    for j in range(11):
        # Two paddle impacts per eight-frame cycle.
        f=(step/4+j*.37)%1
        x=1.77+.57*cos(j*2.46)
        y=.62+1.94*f
        box(x,y,.244+.043*sin(f*pi),.119,.38-.21*f,.051,'9CE9E6' if j%2 else 'DAFFFF')
        blob(x,y,.27+.31*sin(f*pi),.067,.094,.069,'DBF8EA',.08)
for step in range(1,8):BUILDINGS['sawyer%02d'%step]=lambda t=step:sawyer(t)
def weave():
    old=shift(-.79,.68)
    lodge(3.12,3.42,2.77,1.51,SAGE,IVORY,True,'5D727D')
    restore(old)
    for y in [-1.8,1.07]:box(2.23,y,1.16,.147,.147,2.42,TIMBER)
    for i in range(2):
        box(2.2,-.36,1.31+i, .162,3.19,.15,'AD7740')
    for i in range(14):
        pole((2.24,-1.61+i*.19,.86),(2.24,-1.61+i*.19,2.29),.063,IVORY if i%2 else 'DAA859')
    box(2.29,-.36,.88,.141,2.53,.76,'2C8293')
    box(2.381,-.36,.78,.07,2.55,.135,IVORY)
    barrel(-1.83,-1.97,0,1.07,[IVORY])
    for x in [-.676,.014,.63]:blob(x,-2.047,.43,.41,.49,.49,IVORY,detail=2)
def tailor():
    lodge(3.83,3.62,3.22,1.67,SLATE,'BCD1C6',True,RED)
    for i,color in enumerate([RED,'E2A84F','36877C','406196','8F4262']):
        box(2.311,-.494+i*.46,1.267,.11,.43,1.57,color)
        box(2.39,-.494+i*.46,.735,.061,.43,.09,'F7D09A')
        cyl(2.267,-.494+i*.46,2.045,.202,.47,color,9,rot=(pi/2,0,0))
    for k in range(3):
        cyl(1.09+k*.354,-2.403,.727,.17,1.42,[RED,IVORY,'3D719D'][k])
    box(1.58,-2.41,.353,1.56,.68,.664,TIMBER)
    plant(-1.31,-2.331,0,.531,['DFCBFF','F1A7E0'])
def healer():
    lodge(3.33,3.16,2.6,2.19,SAGE,'E7CD98',True,'5A713F')
    chimney(-.86,.67,4.66,.58)
    for i in range(6):
        plant(2.14,i*.822-2.02,.08,rand(.44,.76),['9F77E6','A777D7','CB81D7'])
    for x in [-1.02,1.02]:
        for i in range(3):
            cyl(x+i*.225-.22,-1.837,1.744,.213,.99,choice(LEAF),6,.04)
            blob(x+i*.225-.22,-1.85,1.181,.148,.15,.287,'A076CC')
    barrel(1.29,-2.39,0,.77,LEAF)
    barrel(-1.29,-2.39,0,.77,LEAF)
def brewery():
    old=shift(-.717,.47)
    lodge(3.24,3.56,2.82,1.94,TILE,'DCB788',False)
    restore(old)
    cyl(1.879,.748,1.439,.926,2.88,'BE602F',16)
    cyl(1.879,.748,3.199,.926,.648,'D57C3C',16,.31)
    cyl(1.879,.748,3.953,.218,.877,'C48144')
    for z in [.39,2.66]:cyl(1.879,.748,z,.954,.152,STRAP,16)
    pole((1.879,.748,4.41),(0,.748,4.39),.154,'EF9F50')
    for i in range(3):barrel(.132+i*.988,-1.887,0,1.154)
    barrel(1.61,-.927,0,1.447)
def tavern():
    lodge(4.21,4.13,3.66,2.432,TILE,'ECD89F',True,'9F3632')
    chimney(-1,.969,5.812,.81)
    window(1.38,-2.08,1.71,.74,1.21)
    box(0,0,2.724,4.526,4.41,.21,TIMBER)
    for y in [-1.04,.96]:window(2.11,y,3.19,.763,.59,1)
    box(-1.46,-2.66,2.71,.129,1.41,.148,TIMBER)
    for j in [0,1]:box(-1.46,-2.91+j*.61,2.47,.077,.08,.57,STRAP)
    box(-1.46,-2.85,1.989,.19,1.02,.846,RED)
    box(-1.34,-2.858,1.99,.076,.46,.52,GOLD)
    box(-1.34,-2.858,2.259,.091,.47,.11,IVORY)
    for y in [-1.71,.581]:barrel(2.64,y,0,.976)
    flag(.02,-.63,6.137,1.07,RED)
def awning(w,d,h,colors):
    for x in [-w*.46,w*.46]:
        for y in [-d*.436,d*.431]:box(x,y,h*.5,.147,.142,h,TIMBER)
    for i in range(9):
        x=w*((i+.5)/9-.5)
        col=colors[i%len(colors)]
        for s in [-1,1]:
            box(x,s*d*.241,h+.411,w/9+.01,d*.56,.116,col,(-s*.436,0,0))
            box(x,s*d*.482,h-.162,w/9+.008,.094,.42,col)
            blob(x,s*d*.482,h-.36,w/18,.056,.155,col,.02)
def market():
    awning(4.584,3.732,2.544,[RED,IVORY])
    for x in range(5):
        crate(-1.81+x*.9,-1.738,0,.87,[[RED,'EC7124'],THATCH,LEAF,['EBA24C','E86311'],['744676','CB6A9D']][x])
    for y in [-.771,.157,1.27]:barrel(2.29,y,.02,1.034,choice([LEAF,THATCH,[RED]]))
    box(0,.287,.641,3.88,.734,1.26,WOOD[2])
    for x in range(9):sack(-1.64+x*.404,.211,1.27,choice([IVORY,'E9C380','AC6743']),.71)
def school():
    lodge(4.29,3.89,3.24,2.211,SAGE,'F1CE8D',True,'4E6179')
    belfry(0,.147,5.39,1.37,1.021,TILE)
    for x in [-1.396,1.396]:window(x,-1.948,1.623,.716,1.282)
    box(1.816,-2.422,.83,1.51,.148,1.6,TIMBER)
    box(1.816,-2.512,.91,1.32,.09,1.143,'264946')
    for k in range(3):box(1.707,-2.581,1.284-k*.23,.619+k*.122,.028,.066,IVORY)
    plant(-1.79,-2.49,0,.484,['FFC660'])
def chapel():
    old=shift(0,.584)
    lodge(3.77,4.03,3.859,2.36,SLATE,'DDCCAC',False,None,False,False)
    for y in [-1.41,-.09,1.195]:
        window(1.896,y,2.217,.59,1.961,1)
        box(2.016,y,2.433,.095,.483,.319,'!48BCC9')
    restore(old)
    box(0,-1.909,2.94,1.88,1.39,5.88,'D0BDA3')
    door(0,-2.608,.21,1.16,2.237)
    window(0,-2.608,3.836,.51,1.241)
    belfry(0,-1.906,5.812,1.849,1.49,SLATE)
    cyl(0,-1.906,8.535,1.181,1.882,SNOW if winter() else '375266',4,.06,off=pi/4)
    blob(0,-1.906,9.66,.182,.182,.239,GOLD)
def trade():
    old=shift(-.794,.62)
    lodge(3.12,3.69,2.886,1.851,BARK,'C59063',False)
    flag(0,0,4.896,1.63,'286979')
    restore(old)
    box(1.713,-.32,1.14,1.471,3.546,.633,WOOD[4])
    for y in [-1.459,.941]:
        for x in [.88,2.51]:wheel(x,y,.78,.72,12,.19,False)
    for i in range(9):
        a=i*pi/8
        box(1.713+.779*cos(a),-.32,1.56+.923*sin(a),.155,3.42,.38,IVORY,(0,-a,0))
        for y in [-1.47,1.01]:box(1.713+.823*cos(a),y,1.56+.97*sin(a),.149,.133,.41,TIMBER,(0,-a,0))
    for i in [-.82,-1.86]:crate(i,-2.066,0,1.093)
    barrel(-1.26,-2.08,.856)
def watch():
    for i in [-1,1]:
        for j in [-1,1]:
            box(i*1.235,j*1.235,2.56,.342,.344,5.12,TIMBER)
            box(i*1.235,j*1.235,.377,.65,.66,.754,choice(STONE))
        for z in [0,2.29]:
            beam((1.229,i*1.238,z+.331),(1.229,-i*1.238,z+2.724),.219,'9E6237')
            beam((i*1.238,-1.229,z+.331),(-i*1.238,-1.229,z+2.724),.219,'9E6237')
    for z in [2.486,4.89]:box(0,0,z,3.083,3.083,.29,'874E2D')
    belfry(0,0,5,3.293,1.819,TILE)
    flag(0,0,8.7,1.45)
    for i in [-1,1]:
        for z in [5.37,5.529,5.723]:
            box(i*1.56,0,z,.156,3.241,.171,choice(WOOD))
            box(0,i*1.56,z,3.241,.156,.171,choice(WOOD))
def clinic():
    lodge(4.213,4.18,3.037,2.49,SLATE,IVORY,True,'547157')
    chimney(-1.16,.58,5.596)
    box(0,-2.288,3.671,1.144,.188,1.237,'427364')
    box(0,-2.399,3.694,.242,.142,.841,IVORY)
    box(0,-2.414,3.694,.854,.14,.228,IVORY)
    for x in [-1.421,1.421]:
        window(x,-2.093,1.849,.749,1)
        plant(x,-2.521,0,.63,['F2D6FF','9E5CAC'])
def bath():
    old=shift(-.837,.4)
    lodge(2.879,3.599,2.861,1.941,BARK,'AD653A',False)
    chimney(-.47,.61,5.367)
    restore(old)
    for i in range(15):
        y=.224*i-1.209
        box(1.809,y,.81,2.071,.206,1.52,choice(WOOD))
    box(1.805,.365,1.598,1.814,3.013,.094,'53ABB5')
    for z in [.36,1.24]:box(1.817,.378,z,2.18,3.421,.148,STRAP)
    barrel(1.69,-1.886)
    barrel(.63,-1.998,0,1.116)
def camp():
    for i in [-1,1]:
        box(1.139*i,.39,1.624,3.93,4.303,.117,'BD4931',(0,i*.997,0))
        box(1.931*i,-1.767,.544,.621,.086,1.643,RED,(0,i*.571,0))
        box(1.139*i,-1.747,1.624,3.944,.128,.131,IVORY,(0,i*.997,0))
        pole((0,-1.8,3.26),(i*2.518,-2.49,.104),.036,'C7A365')
    gable(0,2.429,0,4.473,.053,3.191,RED)
    pole((0,-1.8,0),(0,-1.8,3.52),.081,TIMBER)
    flag(0,-1.63,3.321,1.347,'D89B3D')
    crate(-1.35,-1.952)
    sack(-.61,-1.92)
    for x,y in [(.81,-1.61),(1.63,-2.619),(1.84,-1.571)]:pole((x,y,0),(1.41,-2,1.68),.066,TIMBER)
    pole((.73,-1.82,1.34),(2.32,-2.39,2.298),.132,GOLD,12,.284)
def beacon():
    for j in range(6):box(0,0,j*.354+.177,4.732-.348*j,4.69-.348*j,.354,choice(STONE))
    cyl(0,0,3.576,1.908,3.001,'C3B5A0',8,1.386,off=pi/8)
    for z in [2.377,4.748,5.13]:
        cyl(0,0,z,1.838,.225,'936840',8,off=pi/8)
    cyl(0,0,5.841,1.495,1.216,'5F4140',10,2.121)
    cyl(0,0,6.397,2.224,.239,GOLD,10)
    for i in range(18):
        a=i*2.4
        h=rand(1.062,2.14)
        cyl(sin(a)*1.29,cos(a)*1.29,6.441+h*.39,rand(.28,.59),h,choice([EMBER,GLASS,'!FC3811']),6,.022,(rand(-.34,.34),.28,a))
    cyl(0,0,7.523,1.14,3.447,GLASS,7,.028)
    for i in [-1,1]:
        box(i*1.989,-1.61,3.021,.546,.21,2.414,RED)
        box(i*1.989,-1.758,3.09,.309,.066,.302,GOLD,(0,pi/4,0))
        pole((i*1.989,-1.61,1.21),(i*1.989,-1.61,4.52),.079,TIMBER)
        blob(i*1.989,-1.61,4.6,.161,.164,.251,GOLD)
BUILDINGS.update({f.__name__:f for f in [sawyer,weave,tailor,healer,brewery,tavern,market,school,chapel,trade,watch,clinic,bath,camp,beacon]})
