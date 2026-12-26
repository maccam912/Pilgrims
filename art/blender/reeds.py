"""Articulated woodland and river animals, clinker skiff and harbour barge."""
from studio import *

def deer(buck,back,pose):
    # The toe is planted during the backward sweep. On recovery the lower
    # joint folds while the two pairs of legs pass under the belly in turn.
    old=shift(rot=pi if back else pi/2)
    phase=pose*pi/4
    graze=max(0,pose-7)/4
    sway=0 if graze else cos(phase*2)*.036
    coat='99502A' if buck else 'CA753B'
    dark='613A2D'
    blob(0,0,1.208+sway,.417,1.052,.517,coat,.027,2)
    blob(0,0,1.004+sway,.35,.81,.363,'F3CA91',.046,2)
    blob(0,.88,1.351+sway,.239,.192,.272,'F7DCA0',.054,2)
    for side in (-1,1):
        for front in (-1,1):
            hip=Vector((.219*side,front*.593,1.216+sway))
            blob(*hip,.218,.31,.388,coat,.053,2)
            a=phase+(.68*pi if front>0 else 0)+(pi if side==1 else 0)
            toe=Vector((side*.223,front*.66+(.353*cos(a) if not graze else .08*side),.077+(.21*max(0,sin(a)) if not graze else 0)))
            knee=hip.lerp(toe,.554)+Vector((0,front*(.169 if front==1 else .092),0))
            pole(hip,knee,.159,coat,7,.087)
            pole(knee,toe,.082,dark,6,.048)
            blob(*toe,.084,.131,.076,'402527')
    base=Vector((0,-.63,1.314+sway))
    angle=1.111-2.066*graze
    head=base+Vector((0,-cos(angle),sin(angle)))*1.035
    pole(base,head,.331,coat,9,.184)
    blob(*head,.247,.371,.285,coat,.04,2)
    n=.071+.91*graze
    nose=head+Vector((0,-.438*cos(n),-.428*sin(n)-.091))
    pole(head,nose,.208,'AA6134',8,.113)
    blob(*nose,.118,.133,.109,'302322',.057,2)
    for side in (-1,1):
        eye=head+Vector((side*.207,-.148,.049))
        ear=head+Vector((side*.12,.096,.16))
        blob(*eye,.067,.069,.079,'2A1717',.033,2)
        pole(ear,ear+Vector((.232*side,.09,.241)),.131,dark,6,.047)
        if buck:
            root=head+Vector((.112*side,0,.189))
            start=root
            for i in range(3):
                end=start+Vector((side*(.173-i*.061),.151+graze*.111,.244))
                pole(start,end,.061-.009*i,'DEBF86',6,.041-.01*i)
                mid=start.lerp(end,.56)
                pole(mid,mid+Vector((side*.104,-.175,.206)),.053,'F9DFAC',6,.022)
                start=end
    restore(old)

def hull():
    # Mirrored strakes, copper rivets, floorboards and sheer line.
    ys=[-2.55,-1.89,-1.1,0,1.1,1.89,2.55]
    widths=[.046,.632,.82,.882,.813,.61,.152]
    for i in range(6):
        y=(ys[i]+ys[i+1])*.5
        box(0,y,.131,(widths[i]+widths[i+1])*.698,ys[i+1]-ys[i],.21,TIMBER)
        for side in (-1,1):
            def point(j,k):
                return (side*widths[j]*(.756+k*.091),ys[j],.083+k*.163+abs(ys[j]*.382)**3*.41)
            for k,col in enumerate(['542C22','9A5129','C2773A','E5B058']):
                a,b=point(i,k),point(i+1,k)
                beam(a,b,.137,col,.205)
            blob(*point(i,3),.062,.062,.057,'FADF9E')
    for y in (-1,0,1):box(0,y,.542,1.55,.331,.143,'D28E53')
def sailor(y,phase):
    sinx=sin(phase)
    front=y+.125*sinx
    box(0,y,.733,.62,.48,.311,STRAP)
    pole((0,y,.736),(0,front,1.36),.301,'267D73',9,.264)
    blob(0,front,1.612,.292,.297,.31,'BC7448',.03,2)
    blob(0,front+.045,1.542,.298,.291,.193,'60372A',.029,2)
    cyl(0,front,1.829,.429,.137,'E4AD4D',11)
    cyl(0,front,1.983,.297,.276,'DA8A25',11,.18)
    cyl(0,front,1.914,.319,.077,'AF3123',11,.291)
    for i in (-1,1):
        handle=(i*.245,y+.383-.327*sinx,1.023+.106*cos(phase))
        end=(i*2.182,y+.314+.756*sinx,.217-.233*cos(phase))
        pole((i*.25,front,1.279),handle,.125,'DC7150',7,.093)
        pole(handle,end,.061,TIMBER,6,.044)
        beam(Vector(handle).lerp(Vector(end),.73),end,.201,'BD703C',.097)
def skiff(pose,cargo=False):
    hull()
    sailor(0,pose*pi/4)
    if cargo:
        for i in [-1,1]:
            box(.056,i*1.252,.789,1.12,.968,.784,'A4582A')
            for j in [-1,1]:
                box(j*.36,i*1.252,.803,.107,.993,.791,'F3BC77')
        pole((0,-.94,.34),(0,-.94,3.754),.062,TIMBER)
        box(.3,-.94,3.421,.613,.09,.482,'AD3321')
        for i in range(6):
            dx=.079*sin(i*pi/5)
            box(dx,-.96+dx,1.46+i*.286,2.209-i*.079,.107,.288,IVORY if i!=4 else 'B4412B',(0,0,.443))
    else:
        for j in [-1,1]:
            cyl(j*.29,-1.177,.856,.299,.509,'9D5B32',10,.251)
            cyl(j*.29,-1.177,.927,.3,.061,'DAA34A',10)
            for i in range(4):
                blob(j*.29+rand(-.141,.121),-1.18,1.074,.093,.173,.121,'B4CECD')
        box(0,1.254,.79,1.042,.859,.588,'994B1E')
        box(0,1.251,1.117,1.093,.89,.129,'E5A446')
    for j in [-1,1]:
        pole((j*.28,2.238,.79),(j*.196,2.219,1.314),.05,TIMBER)
    box(0,2.218,1.167,.39,.265,.354,GLASS)
    box(0,2.219,1.403,.453,.346,.108,'482F2C')

def duck(bird):
    feather=['3E4544','96562E','E6B142'][bird]
    throat=['184735','8F4B24','FCBF55'][bird]
    blob(0,0,.21,.281,.516,.28,'DED8C0' if bird==0 else feather,.06,2)
    blob(0,.108,.275,.267,.53,.215,feather,.036,2)
    pole((0,-.29,.199),(0,-.341,.49),.175,'ECDEC1')
    blob(0,-.344,.613,.219,.24,.251,throat,.031,2)
    blob(0,-.584,.523,.136,.19,.077,'EF982C')
    for side in (-1,1):
        blob(.19*side,-.439,.659,.045,.042,.048,'362627')
        blob(.161*side,.184,.321,.134,.36,.149,'6A7168' if bird==0 else feather)

CREATURES={}
for sex in range(2):
    for axis in range(2):
        for i in range(12):
            CREATURES[f'herd{sex}{axis}{i}']=lambda f=sex,b=axis,t=i:deer(f,b,t)
for i in range(8):CREATURES[f'skiff{i}']=lambda t=i:skiff(t)
for i in range(3):CREATURES[f'duck{i}']=lambda t=i:duck(t)
CREATURES['lighter']=lambda:skiff(3,True)
