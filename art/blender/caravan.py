"""Three stages of a hamlet, plus its delivery wagon in both directions."""
from buildings import *

def arcade(x,y,w,h,d):
    # Striped wool canopy, jig-sawn edge and paired wrought iron supports.
    for j in [-1,1]:
        pole((x+j*(w*.5-.11),y-d,0),(x+j*(w*.5-.11),y-d,h),.071,TIMBER,8)
        blob(x+j*(w*.5-.11),y-d,h+.043,.087,.087,.097,GOLD)
    for i in range(9):
        a=x+(i-4)*w/9
        col=RED if i%2==0 else IVORY
        box(a,y-d*.52,h+.167,w/9+.014,d*1.12,.105,SNOW if winter() else col,(.336,0,0))
        box(a,y-d,h-.074,w/9,.117,.23,col)
        cyl(a,y-d,h-.22,w/18,.113,col,8,rot=(pi/2,0,0))

def post(rank):
    w=3.54;d=3.37;h=2.52+(rank>=2)*1.71
    base=shift(-.63,.464)
    lodge(w,d,h,1.91,SAGE,PLASTER,True,'90462A')
    for i in [-1,1]:
        window(i*1.15,-d/2,1.517,.482,.83)
        if rank>=2:
            window(i*.979,-d/2,3.214,.81,1.003,0,'923822')
            window(w/2,i*.88,3.214,.66,.87,1,'3A635D')
    if rank>=2:
        box(0,0,2.473,w+.31,d+.27,.221,TIMBER)
        box(0,-1.916,2.416,3.474,.592,.24,'AC6133')
        for i in range(12):box(i*.301-1.626,-2.172,2.81,.118,.097,.688,TIMBER)
        box(0,-2.172,3.12,3.5,.126,.107,'793E27')
    chimney(-.783,.8,h+1.99,.567)
    if rank==3:
        box(0,.204,h+1.76,1.424,1.416,1.4,'965E39')
        belfry(0,.204,h+2.142,1.387,1.271,TILE)
        flag(0,.204,h+4.155,1.398)
    else:
        flag(.669,.451,h+1.367,1.186)
    arcade(0,-1.728,2.232,2.008,.987)
    restore(base)
    # A roofed loading bay, target bell and crates for the next traveller.
    old=shift(1.987,.894,0,pi/2)
    if rank>1:
        scaffold(2.79,1.539,2.196)
        roof(2.73,1.63,2.211,.96,TILE,over=.168)
        for i in range(3):
            crate(i*.79-.837,.199,0,.79)
            barrel(i*.79-.837,.199,.626,.812)
    else:
        for i in range(3):barrel(i-.936,-.158,0,1.21)
        crate(.99,.72,0,.733)
        crate(.18,.72,0,.733)
    restore(old)
    crate(.917,-1.861,0,1.074)
    barrel(2.037,-1.577,0,1.197)
    if rank==3:crate(.917,-1.861,.8,.937)
    for x in (-2.5,2.5):plant(x,-2.337,0,.471,['DF5A24','F3B739','D55124'])
    x,y=2.439,-2.569
    pole((x,y,0),(x,y,2.99),.103,TIMBER)
    box(x-.458,y,2.746,1.193,.154,.187,'61422C')
    for i in (-1,1):pole((x-.584+i*.313,y,2.229),(x-.584+i*.313,y,2.754),.033,STRAP)
    box(x-.584,y,2.151,1.071,.166,.661,TIMBER)
    box(x-.584,y-.1,2.151,.876,.097,.501,'BE7338')
    box(x-.584,y-.16,2.151,.287,.078,.287,IVORY,(0,pi/4,0))

def team(phase):
    hide='88422A'
    mane='3F2720'
    step=sin(phase*2)
    dz=.044*step
    blob(0,.017,1.393+dz,.421,1.129,.587,hide,.037,2)
    pole((0,-.673,1.471+dz),(0,-1.039,2.253+dz),.411,hide,8,.248)
    pole((0,-.298,1.804+dz),(0,-.817,2.417+dz),.196,mane,8,.104)
    blob(0,-1.067,2.313+dz,.247,.377,.319,hide,.048,2)
    pole((0,-1.122,2.332+dz),(0,-1.51,1.983+dz),.24,hide,8,.148)
    blob(0,-1.538,1.973+dz,.178,.179,.161,'463234',.06,2)
    box(0,-1.398,2.182+dz,.354,.124,.324,'E2C694',(.796,0,0))
    pole((0,.856,1.699+dz),(.139*sin(phase),1.262,.681+dz),.122,mane,8,.191)
    for side in (-1,1):
        pole((.137*side,-.931,2.432+dz),(.21*side,-.943,2.763+dz),.107,hide,6,.031)
        blob(.219*side,-1.219,2.361+dz,.051,.063,.087,'1D1816')
        beam((side*.241,-1.091,2.49+dz),(side*.191,-1.499,2.001+dz),.055,TIMBER)
        beam((side*.198,-1.431,2.057+dz),(side*.217,1.662,1.81),.027,TIMBER)
        for f in (-1,1):
            a=phase+(pi if side*f>0 else 0)
            hip=Vector((side*.238,.604*f,1.321+dz))
            toe=Vector((side*.237,.697*f+.409*cos(a),.104+max(0,sin(a))*.265))
            knee=hip.lerp(toe,.529)+Vector((0,(.21 if f>0 else -.168),0))
            blob(*hip,.226,.37,.446,hide,.051,2)
            pole(hip,knee,.175,hide,7,.083)
            pole(knee,toe,.098,mane if f==1 else 'E2C59C',7,.061)
            blob(*toe,.11,.158,.098,STRAP,.038)
    for y in [-.41,.44]:
        box(0,y,1.731+dz,.815,.15,.384,'402820')
        box(0,y,1.931+dz,.604,.139,.119,GOLD)
    box(0,0,1.844+dz,.883,.831,.192,RED)

def wagon(back,pose):
    a=pose*pi/4
    old=shift(rot=pi if back else pi/2)
    horse=shift(0,-1.426,0,scale=.943)
    team(a)
    restore(horse)
    for side in [-1,1]:
        beam((side*.535,-1.976,1.25),(side*.517,1.55,.622),.112,'93532A')
        oldwheel=shift(side*1.037,1.694,.716)
        # Roll the spokes at the speed of the hoof beats.
        import studio as st
        st.model.xform=st.model.xform @ Matrix.Rotation(-a*.5,4,'X')
        wheel(0,0,0,.682,12,.137,False)
        restore(oldwheel)
        box(side*.926,1.678,1.259,.138,2.213,.724,'C38143')
        box(side*.932,1.678,1.643,.168,2.313,.102,TIMBER)
    box(0,1.594,.813,1.991,2.521,.271,'6E3B24')
    box(0,2.712,1.244,1.903,.214,.732,'965633')
    for j in [-1,1]:
        crate(j*.423,2.183,1.012,.849)
        sack(j*.474,2.094,1.662,'DAAE6C',.881)
    barrel(.515,1.342,.963,.88)
    box(0,.632,1.118,1.72,.467,.257,'754632')
    for sign in (-1,1):
        pole((sign*.163,.666,1.335),(sign*.172,.39,.829),.136,STRAP)
        pole((sign*.238,.68,1.739),(sign*.31,.218,1.629),.087,'E5D2A2')
    cyl(0,.649,1.574,.362,.659,'245648',9,.283)
    blob(0,.637,2.128,.319,.302,.364,'D48957',.031,2)
    blob(0,.778,2.234,.334,.272,.334,'54311F',.043,2)
    cyl(0,.652,2.41,.453,.081,'8B3026',11)
    cyl(0,.652,2.539,.37,.224,RED,10,.193)
    cyl(0,.643,1.894,.33,.132,RED)
    restore(old)
HALLS={'hamlet':lambda:post(1),'hamlet2':lambda:post(2),'hamlet3':lambda:post(3)}
WAGONS={f'wagon{back}{i}':lambda b=back,p=i:wagon(b,p) for back in range(2) for i in range(8)}
