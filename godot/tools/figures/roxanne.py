from kit import *
from scipy.ndimage import label
W,H,GX,GY=130,80,44,66; T=math.tau
# sh: shield hand from the far shoulder. The shield hangs from that hand, so it can never leave the grip.
# sd: shield tilt, q: how squarely we see its face (1 = full), n: the count 0..21, crack: degrees each half swings open
BASE=dict(hip=(0,13),lean=-1.5,head=(0,0),tilt=0,hl=(-3,11),two=0,tw=0,sh=(4.6,7.6),sd=3,q=.88,n=2,broken=0,up=0,dn=0,chip=0,fl=(-3.5,0),fr=(3.5,0),hem=0,sk=0,sway=0,eyes=1,jaw=0,hot=0,blast=0,spark=0,dust=0,streaks=0,bits=0)
ARC=[(16.2*math.cos(math.radians(a))**.8,13*math.sin(math.radians(a))) for a in range(80,-81,-20)]
def table(c,o,deg,q,n,hot,bad):
    """The top of the table from that night: she stood at the flat side, so that is where she holds it."""
    G=Frame(o,deg); F=lambda u,v:G(u*q,v)
    rim=[F(0,12.4),F(1.6,13.2)]+[F(*p) for p in ARC]+[F(1.4,-13),F(0,-12),F(-.9,-7),F(.5,-5.6),F(-.6,-3),F(.2,4),F(-.8,7),F(.6,8.6)]
    s=(1-q)*3+1.2; c.group(lambda:c.poly([(x-s*G.c,y-s*G.s+.6) for x,y in rim],R('G01'),smooth=False))      # its thickness
    def top():
        c.poly(rim,R('F1123') if hot>.5 else R('G1234'),smooth=False,bias=.05)
        k=.8; felt=[F(1.9,10.4)]+[F(u*k+.1,v*k) for u,v in ARC]+[F(1.9,-10.4)]
        c.poly(felt,R('N12') if hot>.5 else R('N0011'),smooth=False)
    c.group(top)
    c.seg(F(11.2,5),F(12,0),'G2'); c.seg(F(12,0),F(11.2,-5),'G2')                                    # INSURANCE line, worn away
    if hot<=.5:                                                                                       # burnt corner, and a long split in the felt
        for u,v in((2,-9),(3,-9.6),(3,-8.4),(4,-9.2),(5,-9),(2,-8),(6,-8.4),(3,-7.4)): c.dot(F(u,v),'I0')
        c.seg(F(5,-7),F(8,-6),'I0'); c.seg(F(3.4,9),F(6,7.6),'I0')
    for u,v,a,pip in((4.4,2.8,-8,'R3'),(8.2,-1.6,9,'##')):                                            # the twenty-one she dealt him
        f=Frame(F(u,v),deg+a); w=2.1*max(.45,q); c.group(lambda:c.poly(f.all((-w,-3),(-w,3),(w,3),(w,-3)),R('B234'),smooth=False,bias=.2)); c.dot(f(-.4,.6),pip,1,2)
    for i in range(7):                                                                                # seven lamps, three points each
        a=math.radians(-66+22*i); x=F(14.7*math.cos(a)**.8,11.7*math.sin(a)); on=n>=3*(i+1)-.5; half=n>=3*i+1
        c.dot((x[0]-.5,x[1]-.5),('F1' if bad else 'F4') if on else ('F0' if bad else 'F2') if half else 'G0',2,2)
def shield(c,o,p):
    if not p['broken']: table(c,o,p['sd'],p['q'],p['n'],p['hot'],p['n']>21.5); return
    for up in(1,0):
        t=Canvas(W,H); d=p['sd']+(-p['up'] if up else p['dn']); table(t,o,d,p['q'],p['n'],0,p['n']>21.5); G=Frame(o,d); X,Y=t.X-o[0],t.Y-o[1]; u,v=X*G.c+Y*G.s,X*G.s-Y*G.c
        e=v-(np.abs((u%6)-3)-1.5); e=e if up else -e
        if p['chip'] and up: e=np.minimum(e,np.hypot(u-15*p['q'],v-3.5)-5.4)                             # a bite gone from the rim
        t.a[(e<0)]=-1; t.a[(e>=0)&(e<1.1)&(t.a>=0)]=ID['##']; 
        for _ in range(3): f=np.pad(t.a>=0,1).astype(int); t.a[(t.a==0)&(f[:-2,1:-1]+f[2:,1:-1]+f[1:-1,:-2]+f[1:-1,2:]<2)]=-1       # whiskers and crumbs off the break
        l,k=label(t.a>=0); t.a[l!=1+np.argmax(np.bincount(l.ravel())[1:])]=-1; c.a[t.a>=0]=t.a[t.a>=0]
# Her head is never rotated: each tilt is its own hand-placed drawing. Name: tilt it stands for, then the column and row of the neck joint.
# . empty  # ink  a r R H hair dark to light  I grey  n N M visor  s S F skin  w g eye  l lips  j under the lips (dark when she cries out)
INKS=dict(zip('#arRHInNMsSFwgl',['##','R0','R1','R2','R3','I6','N1','N2','N3','S1','S2','S3','B2','N1','R1']))
UP='''
......#####
.....#rRRRr##
....#rRHRRarr#
...#rRHRarrRRr#
...#RRrarRRFFF#
...#RrarNNMMMNN#
...#rarrrFnnnnnn#
.##rarRIFaaFaa#
#RHrarrIaFFFFF#
#Hra#arIF##F###
#Rrr#rrrFwgFwg#
#rra#rarssFFsS#
.#aa#r##RsFSSs#
..##.r..RFllSs#
....r....#Sjs#
..........###'''
FWD='''
..........####
........##rRRr##
.......#rRHRRarr#
......#rRHRarRRrr#
......#RRrarRFFFr#
..####RRrarNNMFFF#
.#RHR#RrarrFnnMMNN#
#RHrrrRrarIFaannnnn#
#Rarr#rrarIaFFFaa#
#rraa##rrIF##FFFF#
.#aaa#rrrFwgF###
..###.r##RssFFwg#
......r..RsFFFsS#
.....r...RFFllSs#
..........#SjSs#
...........####'''
BOW='''
..........####
........##rRRr##
.......#rRHRRarr#
......#rRHRarRRrr#
..#####RHRrarRRrr#
.#RHR#RRrraNNFFrr#
#RHrrrRrarrFnMMFF#
#Rarr#rrarIFFnnNN#
#rraa#rarIFaaFFnnn#
.#aaa#rarIaFFFaa#
..###rrrrF##FFFF#
.....r##rFwgF###
.....r..RssFFwg#
....r...RsFFFsS#
........#FllSs#
.........#jSs#
..........###'''
LOW='''
..........####
..###...##rRRr#
.#RHR###rRHRRrr#
#RHar#rRHRrarRrr#
#Rarr#RHRrarRRrr#
#rraa#RRrraNFrRr#
.#aaa#RrrarNMFrr#
..###rrarRFnMMFr#
....#rarIFaanMNF#
....rrrIaFFFnnNN#
....r#rF##FFannn#
...r..rswgFFa###
......RssF###
.....#FllFwg#
.....#SjssS#
......#Sss#
.......###'''
# lying: the upright face at rest, brows and lids slack
LIE=UP.replace('FaaFaa#','FssFss#').replace('rIaFFFFF#','rIFFFFFF#').replace('F##F###','FFFFFF#').replace('FwgFwg#','FaaFaa#')
def grid(t): r=t.strip('\n').split('\n'); w=max(map(len,r)); return [q.ljust(w,'.') for q in r]
HEADS=[(-18,grid(UP),10,14),(0,grid(UP),9,14),(15,grid(FWD),10,14),(27,grid(BOW),8,14),(45,grid(LOW),5,13)]
HEADS+=[(80,[''.join(q) for q in zip(*grid(LIE)[::-1])],1,9)]                                       # lying: the upright head turned a clean quarter
def pick(a): return HEADS[0 if a<-8 else 1 if a<8 else 2 if a<20 else 3 if a<35 else 4 if a<52 else 5]
def head(c,at,p,h):
    for y,row in enumerate(h[1]):
        for x,k in enumerate(row):
            if k=='.': continue
            if k=='j': k='#' if p['jaw']>.5 else 's'
            if k in 'wg' and p['eyes']<=.5: k='S'
            c.dot((at[0]+x-h[2],at[1]+y-h[3]),INKS[k])
def draw(p):
    c=Canvas(W,H); g=p['hem']; ly=min(1,max(0,p['sk']/70)); low=p['hip'][1]+2*(1-ly); hip=(GX+p['hip'][0],GY-low); low=lerp(low,16.5,ly); B=Frame(hip,p['lean']); K=Frame(hip,p['sk'])
    ang=p['lean']*.7+p['tilt']; q=B(.9+p['head'][0],15.2+p['head'][1]); hv=pick(ang); at=(round(q[0]),round(q[1])); HD=Frame(at,hv[0]); sl,sr=B(-5.9+p['tw'],11.4),B(5.9,11.2)
    if p['streaks']>0:
        for i,(y,l) in enumerate(((34,13),(25,18),(15,15),(6,10))): x=GX-12-i%2*4+p['hip'][0]*.3; c.seg((x-l*p['streaks'],GY-y),(x,GY-y),'I4' if i%2 else 'I3')
    for f,r,l in((p['fr'],R('G001'),2.6),(p['fl'],R('G0122'),-2.6)):
        e=lerp((GX+f[0],GY-1.8-f[1]),K(f[0],-16.4),ly); a=lerp((e[0]-1,e[1]-5),lerp(e,hip,.4),max(ly,.25))
        c.group(lambda:(c.limb([K(l,-3),a,e],[2.3,2,1.8],R('I01')),c.limb([lerp(e,a,.8),e],[1.9,2],r),c.oval((e[0]+1.4*(1-ly),e[1]+.3),3.1,1.7,r)))
    w=1+max(0,16.5-low)*.03; h=low-3-p.get('lift',0); kn=p.get('knee',0); xs=(p['fl'][0],p['fr'][0]); ff=max(0,max(xs)-3.5)*.55*(1-ly); fb=min(3.2,max(0,-min(xs)-3.5)*.75)*(1-ly)*min(1,max(.25,(low-9)/5))
    def skirt():
        c.poly([K(-4.4,2.4),K(-5.6,-1.5),K(-7*w+g*.4-fb*.4,-h*.6),K(-8.8*w+g-fb,-h),K(-3*w+g*.8-fb*.3,-h-1),K(3*w+g*.6+ff*.3,-h-1),K(8*w+g*.5+ff,-h-.2),K((6.4+kn)*w+g*.2+ff*.6,-h*.6),K(5.4+kn*.4,-1.5),K(4.4,2.4)],R('R0112'),smooth=False,bias=.05)
        c.seg(K(-2,-3),K(-3.6*w+g*.8-fb*.4,-h+.6),'R0'); c.seg(K(2.2+kn*.5,-3.4),K(3*w+g*.6+ff*.5,-h+.6),'R0'); c.seg(K(-4.6,-2.6),K(-6.6*w+g*.9-fb*.8,-h+1),'R2')
    c.group(skirt)
    def arm(s,t,ramp,far=False,bend=1,hide=False):
        e,h=ik(s,t,6.9,6.6,bend); f=lerp(e,h,.68)
        c.group(lambda:c.limb([s,e],[2.8,2.2],ramp) if hide else (c.oval(h,2,2,R('S123')),c.limb([s,e,f],[2.8,2.4,1.9],ramp)))
        m=lerp(s,e,.6); n=(-(e[1]-s[1])/6.9,(e[0]-s[0])/6.9); c.seg((m[0]-n[0]*1.8,m[1]-n[1]*1.8),(m[0]+n[0]*1.8,m[1]+n[1]*1.8),'R1' if far else 'R3'); return h
    # the far arm lies under the waistcoat; the forearm runs behind the shield to a grip on its back, so shield and hand move as one
    _,hh=ik(sr,(sr[0]+p['sh'][0]+1.6*(1-ly),sr[1]+p['sh'][1]+2*(1-ly)),6.9,6.6,1 if ly<.5 else -1); o=Frame(hh,p['sd'])(-6.2*p['q'],-2.4*(1-ly))
    arm((sr[0]-1,sr[1]+.9),hh,R('B0112'),True,1 if ly<.5 else -1,p['broken'])
    c.group(lambda:c.limb([B(.4,11.5),HD(.2,2)],[2,1.8],R('S01')+R('S12')))
    def torso():
        c.poly([B(-6.6,11.4),B(-5,13),B(-1.6,14),B(2.6,14),B(5.4,12.8),B(6.4,11),B(5.4,7),B(4.2,3.4),B(4.6,.6),B(-4.6,.6),B(-4.2,3.4),B(-5.8,7.4)],R('I0123'),smooth=False)
        c.poly([B(-.8,14),B(3.6,13.8),B(2.4,7.6)],R('B234'),smooth=False,bias=.1); c.dot(B(2.2,5.4),'G4'); c.dot(B(2,3),'G4'); c.seg(B(-4.4,.8),B(4.2,.8),'I0')
    c.group(torso)
    c.seg(B(.2,12.6),B(2.8,12.6),'R3'); c.dot(B(1.4,12.6),'R2'); c.dot(B(0,11.8),'R3'); c.dot(B(3,11.8),'R2')
    shield(c,o,p); G=Frame(o,p['sd'])
    a=(sl[0]+p['hl'][0],sl[1]+p['hl'][1]+1.2*(1-ly)); b=G(.8,-3); h2=arm(sl,lerp(a,b,p['two']),R('B1234')); c.dot((h2[0]+.6,h2[1]+.4),'G4')
    head(c,at,p,hv)                                                                                      # last: always in the clear
    m=Frame(o,p['sd'])(15*p['q'],0)
    if p['blast']>0:
        r=p['blast']; m=Frame(o,p['sd'])(6*p['q'],0); th=max(4,8-r*.08)
        for d,ramp in((0,'F234'),(12,'G34')):
            z=r-d
            if z<8: continue
            q0=[(m[0]+z*math.cos(math.radians(a)),m[1]+z*.8*math.sin(math.radians(a))) for a in range(-56,57,8)]; k=lambda a:.6+th*math.cos(math.radians(a*1.5)); q1=[(m[0]+(z-k(a))*math.cos(math.radians(a)),m[1]+(z-k(a))*.8*math.sin(math.radians(a))) for a in range(56,-57,-8)]
            c.group(lambda:c.poly([(min(W-3,x),min(GY,y)) for x,y in q0+q1],R(ramp),smooth=False,bias=.2),ink=None)
        for i in range(4): a=math.radians(-40+20*i); c.seg((m[0]+(r-13)*math.cos(a),m[1]+(r-13)*.8*math.sin(a)),(m[0]+(r-9)*math.cos(a),m[1]+(r-9)*.8*math.sin(a)),'F4') if 26<r<41 else None
    if p['spark']>.5: c.group(lambda:c.poly([(m[0]+2+math.cos(i*T/16)*(7 if i%4==0 else 4.6 if i%2==0 else 2.6),m[1]+math.sin(i*T/16)*(8 if i%4==0 else 5 if i%2==0 else 2.6)) for i in range(16)],R('F234'),smooth=False,bias=.2),ink=None)
    if p['bits']>0:
        for i,(x,y) in enumerate(((3,-7),(6,-3),(5,2),(8,-9),(2,5))): t=p['bits']; X,Y=GX+15+x*min(t,3),min(GY-1,GY-21+y*t+2.6*t*t); c.group(lambda:c.poly([(X-1.2,Y),(X,Y-1.4),(X+1.6,Y+.4),(X,Y+1)],R('N12') if i%2 else R('G23'),smooth=False))
    if p['dust']>0:
        d=p['dust']
        for i in range(4): z=2.3-d*.5+i%2*.4; z>1 and c.group(lambda:c.oval((GX+p.get('dx',-10)-i*3.4*(.6+d*.4),GY-1-i%2*1.6-d),z+.3,z,R('B01')),ink=None)
    return c.image()
def anims():
    A={}; n=10; S=math.sin; C=math.cos
    A['idle']=([{**BASE,'hip':(.4*S(T*t),12.8-.5*C(T*t)),'head':(0,-.5*C(T*(t-.12))),'tilt':1.5*S(T*(t-.2)),'hl':(-3+.4*S(T*(t-.2)),11-.4*C(T*t)),'sh':(4.6,7.6+.6*C(T*(t-.25))),'sd':3+1.2*S(T*(t-.25)),'hem':.6*S(T*(t-.2)),'n':1 if i%5 else 0,'eyes':0 if i==7 else 1} for i in range(n) for t in[i/n]],[120]*n,True)
    w=[]
    for i in range(12):
        t=i/12; b=C(2*T*(t+.05)); w.append({**BASE,'hip':(.4,12.6-.7*b),'lean':2.5,'head':(.3,-.4*C(2*T*(t-.05))),'tilt':-1,'hl':(-1.5-4*C(T*t),10.6-abs(C(T*t))),'sh':(4.8+.5*C(T*t),6.8+.7*C(2*T*(t-.12))),'sd':2+2*S(2*T*(t-.15)),'n':2,'fl':(lambda a:(a[0]-1,a[1]))(step(t,6.5,3.2)),'fr':(lambda a:(a[0]+1,a[1]))(step(t+.5,6.5,3.2)),'hem':-1.2+2.6*S(T*(t-.12)),'sway':.8,'knee':1.6*max(0,S(T*(t+.35)))+1.2*max(0,S(T*(t+.85))),'lift':1.3})
    A['walk']=(w,[70]*12,True)
    brace=dict(hip=(-.6,10.6),lean=11,tilt=-6,sh=(4.6,6.4),sd=-3,two=1,tw=4.4,fl=(-7,0),fr=(5,0),q=.8)
    A['block']=(keys(BASE,[(0,{}),(2,dict(brace,n=3)),(3,dict(hip=(-2.4,10),lean=6,sd=-9,n=6,spark=1)),(4,dict(spark=0,hip=(-2.8,10.2),sd=-7)),(5,dict(brace,n=9)),(6,dict(brace)),(7,dict(hip=(-2.6,9.8),lean=5,sd=-10,n=13,spark=1)),(8,dict(spark=0,sd=-7)),(9,dict(brace,n=17)),(10,dict(brace)),(11,dict(hip=(-2.4,9.8),lean=5,sd=-9,n=18,spark=1)),(12,dict(spark=0,sd=-7)),(13,dict(brace,n=18)),(15,{**BASE,'n':18})],16),[70,60,60,50,60,80,90,50,60,80,90,50,60,110,90,90],False)
    A['attack']=(keys({**BASE,'n':6},[(0,{}),(2,dict(hip=(-4,11),lean=-9,tilt=4,sh=(2,8),sd=-12,q=1,hem=1.5,fl=(-7,0),hl=(-7,8))),(3,dict(hip=(-4.6,10.8),lean=-11)),(4,dict(hip=(9,11.4),lean=18,tilt=-9,sh=(9.4,4),sd=8,q=.62,hem=-4,fl=(-7,0),fr=(13,0),hl=(-9,5),streaks=.6)),(5,dict(hip=(11,10.8),lean=20,spark=1,n=9,streaks=0,q=.55)),(6,dict(spark=0,hip=(9,11),lean=15,sh=(7,5.6),sd=2,hem=2)),(7,dict(hip=(7.4,11.2),lean=11)),(10,{**BASE,'n':9})],11),[70,70,80,120,40,90,60,80,70,70,80],False)
    A['special']=(keys({**BASE,'n':12},[(0,{}),(2,dict(hip=(-3,9.6),lean=4,tilt=3,sh=(4,7),sd=-10,two=1,tw=4.6,q=.95,fl=(-7,0),fr=(5,0),n=15)),(4,dict(n=18)),(6,dict(hip=(-3.4,9.2),n=21,sd=-13)),(7,dict(hot=1,hip=(-2,12.6),lean=-2,sh=(5,5.4),sd=-8,q=1)),(8,dict(hip=(2,11),lean=15,tilt=-9,sh=(8,5),sd=2,blast=16,jaw=1,fr=(8,0),hem=-4,dust=.5)),(9,dict(blast=27,hem=-5,dust=1.2)),(10,dict(blast=38,dust=2)),(11,dict(blast=48,dust=3)),(12,dict(blast=0,hot=0,n=0,jaw=0,dust=0,hip=(1.6,10.8),hem=1)),(13,dict(hip=(1.4,10.8))),(16,{**BASE,'n':0})],17),[70,80,80,80,80,80,140,90,40,45,50,60,80,140,80,80,90],False)
    for i in(9,10,11,12,13,14,15,16): A['special'][0][i]['blast']={9:27,10:38,11:48}.get(i,0)
    for i,p in enumerate(A['special'][0]): p['hot']=1 if 7<=i<=11 else 0; p['jaw']=1 if 8<=i<=11 else 0; p['dust']=p['dust'] if 8<=i<=11 else 0; p['blast']=p['blast'] if i>=8 else 0
    A['bust']=(keys({**BASE,**brace,'n':18},[(0,{}),(1,dict(n=21)),(2,dict(n=22,sd=-6)),
        (3,dict(up=9,dn=9,spark=1,bits=.5,hip=(-3,11.6),lean=-12,tilt=-10,sh=(5,6.4),two=0,tw=0,hl=(-9,1),jaw=1,hem=2,fl=(-6,0),fr=(3,1))),
        (4,dict(spark=0,up=20,dn=18,bits=1.1,hip=(-6,11.4),lean=-17,fl=(-11,0),fr=(-1,0),eyes=0)),(5,dict(up=17,bits=1.8)),(6,dict(up=19,bits=2.4,hip=(-8,11),lean=-8,sh=(5,7),sd=8,hl=(-8,6),eyes=1)),
        (8,dict(up=21,dn=16,bits=0,hip=(-7,9.6),lean=12,tilt=8,sh=(4.6,7.6),sd=10,hl=(-2,11),jaw=0,n=12,hem=0,fl=(-10,0),fr=(-2,0))),(11,dict(hip=(-6.6,9.2),lean=14,n=6,up=22)),(14,dict(hip=(-6.6,9.6),lean=13,n=3)),
        (15,dict(up=8,hl=(4,8))),(16,dict(up=0,sd=6)),(18,dict(up=0,dn=15,hip=(-6,10))),(19,dict(dn=0,sd=9,hip=(-6,9.6))),(21,dict(hip=(-5,10.4),lean=9)),(22,dict(hip=(-4,11),lean=7,hl=(0,10),n=0)),(25,{**BASE,'n':0})],26),
        [80,100,120,50,60,60,60,70,90,120,120,120,120,120,130,50,130,90,90,140,90,90,120,80,80,90],False)
    for i,p in enumerate(A['bust'][0]): p['bits']={3:.5,4:1.1,5:1.8,6:2.6,7:3.6,8:4.6,19:3.2,20:1.8,21:.7}.get(i,6 if 8<i<19 else 0); p['broken']=3<=i<=22; p['chip']=3<=i<=21; p['spark']=1 if i==3 else 0
    A['dash']=(keys({**BASE,'n':2},[(0,dict(hip=(-2,10.4),lean=6,sh=(4,7),two=1,tw=4.4,sd=-4,q=.8)),(1,dict(hip=(2,10.6),lean=25,tilt=-14,sh=(6,5.4),sd=6,q=.68,hem=-5.5,fl=(-9,2),fr=(7,0),streaks=.7,dust=.4)),(3,dict(hip=(3,10.2),lean=28,hem=-6.5,streaks=1,fl=(-11,3),fr=(8,1),dust=1.8)),(4,dict(hip=(2,10.6),lean=14,tilt=-7,hem=-1,streaks=0,fl=(-6,0),fr=(6,0),dust=0)),(5,{**BASE})],6),[40,40,45,45,50,70],False)
    A['dash'][0][4]['dust']=0; A['dash'][0][3]['dust']=1.8
    hit=dict(hip=(-3,11.8),lean=-13,tilt=-9,head=(-.6,0),sh=(5.4,6.6),sd=-14,hl=(-7,4),hem=2.4,jaw=1,fr=(4.5,1))
    A['hurt']=(keys(BASE,[(0,hit),(1,dict(hip=(-3.4,11.4),lean=-10,hem=1.4,fr=(4,0))),(3,{**BASE})],4),[70,70,70,80],False)
    d=keys({**BASE,'n':9,'dx':34},[(0,hit),(2,dict(hip=(-2,11),lean=5,tilt=8,jaw=0,sh=(4.8,7.6),sd=6,hl=(1,9),hem=0,fr=(3.5,0))),(4,dict(hip=(-2,6.6),lean=4,tilt=12,sh=(4.8,4),sd=0,n=9)),(6,dict(hip=(-2,6.4),lean=9,tilt=12,n=6)),(8,dict(n=2,lean=13,tilt=16,eyes=0)),(9,dict(n=0)),
        (11,dict(hip=(-2.4,6.4),lean=26,sk=10,tilt=14,sh=(6,4),sd=16,q=.72,hl=(6,9))),(13,dict(hip=(-3.4,6),lean=46,sk=32,tilt=9,sh=(7.6,3.6),sd=44,q=.5,hl=(8,8))),(15,dict(hip=(-5.2,6),lean=66,sk=62,tilt=3,sh=(8.6,1),sd=72,q=.36,hl=(8,5),fl=(-2.5,0),fr=(2.5,0))),
        (17,dict(hip=(-6,4.8),lean=81,sk=84,tilt=0,sh=(9,-.5),sd=88,q=.3,hl=(7,4))),(18,dict(hip=(-6,5.4),lean=78)),(19,dict(hip=(-6,4.8),lean=81)),(21,{})],22)
    for i,p in enumerate(d): p['dust']={17:.5,18:1.4,19:2.3,20:3}.get(i,0)
    A['death']=(d,[70,80,100,80,100,130,130,130,170,170,90,80,70,60,50,45,40,60,70,80,90,800],False)
    return A
