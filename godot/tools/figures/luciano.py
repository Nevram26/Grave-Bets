from kit import *
W,H,GX,GY=88,64,38,56; T=math.tau
BASE=dict(hip=(0,10),lean=0,head=(0,0),tilt=0,hl=(-2.5,10.5),hr=(8.3,1.6),fl=(-3,0),fr=(3,0),hem=0,sk=0,scarf=0,wind=0,gun=True,ga=0,drop=None,hat=(0,0),hr_=0,eyes=1,flash=0,smoke=0,pool=0)
def pistol(c,h,a):
    G=Frame(h,a); c.group(lambda:(c.limb([G(0,-1.2),G(1.6,.8)],[1.1,1.1],R('B01')),c.limb([G(1,1.6),G(5,1.8)],[1.5,1.5],R('I456')),c.limb([G(5,2),G(11.5,2)],[.8,.8],R('I56')),c.dot(G(3,1.6),'G4')))
def outward(s,t):
    """Gun arm: the elbow points down and away from the body, never in across the belly."""
    return max((ik(s,t,5.6,5.4,b) for b in(1,-1)),key=lambda q:min(0,q[0][0]-s[0])*3+q[0][1]*.5)
def gun_arm(c,s,t,a,gun=True):
    e,h=outward(s,(s[0]+t[0],s[1]+t[1])); fx=lerp(e,h,.62)
    if gun: pistol(c,h,a)
    c.group(lambda:(c.oval(h,2.2,2.2,R('S123')),c.limb([s,e,fx],[2.7,2.4,2.2],R('I1345'))))
    return h
def raised(c,h,a):
    """Raised past the brim, the gun is nearer than the hat."""
    if a<-20: pistol(c,h,a); c.group(lambda:c.oval(h,2.2,2.2,R('S123')))
def reach(a):
    """Hand from shoulder when aiming a degrees below level. Player.reach() in player.gd is the same sum."""
    q=math.radians(a); return 2.6+6.4*math.cos(q)+4.4*max(0,-math.sin(q))**3,1.6+(9.2 if a<0 else 7.6)*math.sin(q)
def draw(p,layers=None):
    """One whole picture, or with a list: appends what lies behind the gun arm, the arm, what lies over it, and the raised gun."""
    def cut():
        if layers is not None: layers.append(c.image()); c.a[:]=-1
    c=Canvas(W,H); hip=(GX+p['hip'][0],GY-p['hip'][1]); B=Frame(hip,p['lean']); K=Frame(hip,p['sk']); lag=p['hem']
    if p['pool']>0: c.oval((GX+p['pool']*.9,GY+.5),p['pool'],1.6,R('R12'))
    HD=Frame(B(1+p['head'][0],14.5+p['head'][1]),p['lean']+p['tilt']); sl,sr=B(-5.6,10.6),B(5.4,10.4)
    # scarf tail, one ribbon that starts under the knot
    a=B(-4,13.5); tail=[a]
    for i in range(1,6): f=i/5; tail.append((a[0]-(1.2+p['wind']*1.0)*i, a[1]+(2.1-p['wind']*1.5)*i+math.sin(p['scarf']-i*1.0)*1.5*f))
    c.group(lambda:c.limb(tail,[1.6,1.7,1.7,1.6,1.4,.8],R('R12')+R('F01')))
    # back of the coat hangs behind the legs
    c.group(lambda:c.poly([K(-6,2),K(-8.5+lag*.6,-4),K(-9+lag,-8.5),K(-2+lag*.7,-7.5),K(4+lag*.5,-6),K(6,2)],R('I01'),smooth=False))
    def leg(hx,foot,ramp,bt):
        h=B(hx,.5); f=(GX+foot[0],GY-1.6-foot[1]); k,e=ik(h,f,5.4,5.4,-1)
        c.group(lambda:c.limb([h,k,e],[2.6,2.3,1.9],ramp)); c.group(lambda:(c.limb([lerp(k,e,.55),e],[2.1,2.1],bt),c.oval((e[0]+1.2,e[1]+.4),3.3,1.8,bt)))
    leg(2.4,p['fr'],R('I01'),R('G012')); leg(-2.4,p['fl'],R('I012'),R('G123'))
    def torso():
        top=[B(-7,10.5),B(-5.5,12.5),B(0,14),B(5.5,12.5),B(7,10.5),B(5.8,4),K(6,.5)]
        c.poly(top+[K(6.8+lag*.2,-3),K(7.4+lag*.5,-5.8),K(4.6+lag*.45,-5),K(2.2,-.5),K(-.8+lag*.4,-4.8),K(-4.5+lag*.8,-7),K(-8.6+lag,-7.4),K(-7+lag*.4,-3),K(-6,.5),B(-5.8,4)],R('I1234'),smooth=False,bias=-.05)
        c.poly([B(-.6,13),B(4.4,12.5),B(4,1),B(.6,.5)],R('B01'),smooth=False); c.seg(B(-1.2,12),B(.2,.8),'I1'); c.seg(B(5,11.5),B(4.6,1),'I1')
        c.seg(B(-5.6,2),B(5.4,2),'G0'); c.dot(B(2,2),'G4',2,1); c.dot(B(2.2,9),'G3'); c.dot(B(2.2,6),'G3')
        c.seg(K(-4.6+lag*.3,-1.5),K(-5.4+lag*.8,-6),'I1')
    c.group(torso)
    # arms go on over the coat, then head, scarf and hat over the shoulders
    def arm(s,t,ramp):
        e,h=ik(s,(s[0]+t[0],s[1]+t[1]),5.6,5.4,1); fx=lerp(e,h,.62)
        c.group(lambda:(c.oval(h,2.2,2.2,R('S123')),c.limb([s,e,fx],[2.7,2.4,2.2],ramp)))
    if p['drop']: pistol(c,(GX+p['drop'][0],GY-p['drop'][1]),p['drop'][2])
    arm(sl,p['hl'],R('I2456')); cut()
    h=gun_arm(c,sr,p['hr'],p['ga'],p['gun']); cut()
    def head():
        c.oval(HD(.4,4),5.4,5,R('S0123'),bias=-.1); c.oval(HD(-3.4,4),2.4,3.6,R('I01'))
        c.poly([HD(-5,6.6),HD(-4.4,9.4),HD(4.4,9.4),HD(5.4,6.6)],R('I01'),smooth=False)
        q=('F3','F2') if p['eyes']>.5 else ('S0','S0'); c.dot(HD(0,4),q[0],2,1); c.dot(HD(3.9,4),q[1],2,1); c.dot(HD(0,3),'S1',2,1); c.dot(HD(3.9,3),'S1',2,1); c.dot(HD(2.4,2.4),'S0')
    c.group(head)
    c.group(lambda:c.poly([B(-6.4,12.2),B(-5.4,14.8),B(0,15.4),B(5.8,14.8),B(6.6,12.6),B(3,11.2),B(-2.4,11)],R('R12')+R('F011')))
    c.seg(B(-3.5,13.6),B(1,12.6),'R2')
    N=Frame(HD(p['hat'][0],8+p['hat'][1]),p['lean']+p['tilt']+p['hr_'])
    def hat():
        c.poly([N(-5.8,0),N(-5.4,5),N(-4,7.2),N(-.5,6.4),N(3.6,7.2),N(5.2,5),N(5.8,0)],R('I2345'),smooth=False); c.poly([N(-5.9,.8),N(-5.7,3),N(5.7,3),N(5.9,.8)],R('R12')+R('F0'),smooth=False,bias=-.1)
        c.poly([N(-13,1.6),N(-8,1.3),N(0,.9),N(8,1.3),N(12.6,1.2),N(8,-1.7),N(0,-1.9),N(-8,-1.5)],R('I1245'))
    c.group(hat)
    cut()
    if p['gun']: raised(c,h,p['ga'])
    if p['gun']:
        G=Frame(h,p['ga'])
        if p['flash']>.5: m=G(15.5,2); c.group(lambda:(c.poly([(m[0]+math.cos(i*T/16)*(5.6 if i%4==0 else 4 if i%2==0 else 2.4),m[1]+math.sin(i*T/16)*(4.8 if i%4==0 else 3.6 if i%2==0 else 2)) for i in range(16)],R('F1'),smooth=False),c.oval(m,2.8,2.4,R('F3')),c.oval(m,1.5,1.4,R('F4'))),ink=None)
        if p['smoke']>0:
            for i,(x,y) in enumerate(((13,3),(15,5),(14,7.5))): c.group(lambda:c.oval((G(13,2)[0]+i*1.4,G(13,2)[1]-p['smoke']*2.4-i*2),2.6-i*.5-p['smoke']*.3,2.2-i*.4-p['smoke']*.25,R('I45')),ink=None)
    cut()
    return c.image()
def anims():
    A={}; n=10
    A['idle']=([{**BASE,'hip':(.5*math.sin(T*t),10-.55-.55*math.cos(T*t)),'head':(0,-.5-.5*math.cos(T*(t-.12))),'hl':(-2.5+.4*math.sin(T*(t-.2)),10.5),'hr':(8.3,1.7+.5*math.cos(T*(t-.2))),'ga':2+2*math.sin(T*(t-.25)),'hem':.7*math.sin(T*(t-.2)),'scarf':T*t,'wind':.35+.12*math.sin(T*t),'eyes':0 if i==7 else 1} for i in range(n) for t in[i/n]],[110]*n,True)
    w=[]
    for i in range(n):
        t=i/n; s=math.sin(T*(t+.1)); b=math.cos(2*T*(t+.05)); w.append({**BASE,'hip':(.3,9.9-.8*b),'lean':5,'head':(.3,-.35*math.cos(2*T*(t-.03))),'tilt':-3,'hl':(-1.5-5*math.cos(T*t),9.9-abs(math.cos(T*t))*1.0),'hr':(8.2+.5*math.cos(T*t),1.7+.7*math.cos(2*T*(t-.1))),'ga':1+3*math.cos(2*T*(t-.15)),'fl':step(t,5.5,3.4),'fr':step(t+.5,5.5,3.4),'hem':-1.8+1.3*math.sin(2*T*(t-.12)),'scarf':T*t*2,'wind':1.0,'hat':(0,.35-.35*math.cos(2*T*(t-.1)))})
    A['walk']=(w,[75]*n,True)
    # the game fires every 0.22 s, so the shot is instant: flash, kick, settle
    A['attack']=(keys({**BASE,'wind':.35},[(0,dict(hr=(9.4,1),flash=1,hip=(-.4,9.6))),(1,dict(flash=0,smoke=.3,hip=(-1.6,9.3),lean=-7,head=(-.5,0),hr=(6.6,-3),ga=-32,hem=1.8,scarf=1.4,wind=.8,hat=(-.3,.7))),(3,dict(smoke=1.7,hip=(-.6,9.7),lean=-2,head=(0,0),hr=(7.8,.4),ga=-8,hem=-.5,wind=.5,hat=(0,0),scarf=2.4)),(5,dict(smoke=2.6,hip=(0,10),lean=0,hr=(8.3,1.6),ga=0,hem=0,wind=.35,scarf=3))],6),[40,40,35,35,35,35],False)
    m=16; up=lambda a:dict(hr=(2.6+6.4*math.cos(a),1.6+7.6*math.sin(a)-(1.6 if a<0 else 0)*-math.sin(a)),ga=math.degrees(a),lean=-5*math.sin(-a) if a<0 else 3*math.sin(a),tilt=7*math.sin(a),head=(0,.5*math.sin(-a)))
    A['aim']=([{**BASE,**up(math.radians(68)*math.sin(T*i/m)),'scarf':T*i/m,'wind':.4} for i in range(m)],[80]*m,True)
    A['hurt']=(keys({**BASE,'wind':.35},[(0,dict(hip=(-2.5,9),lean=-15,head=(-1,0),tilt=-8,hl=(-6,4),hr=(6.4,-3),ga=-40,hem=2.6,wind=.1,hat=(-.6,1.6),fr=(4,1))),(1,dict(hip=(-3,8.6),lean=-11,hl=(-6,6),hr=(7,0),ga=-15,hem=1,fr=(3,0))),(3,dict(hip=(0,10),lean=0,head=(0,0),tilt=0,hl=(-2.5,10.5),hr=(8.3,1.6),ga=0,hem=-.4,wind=.35,hat=(0,0)))],4),[70,70,70,80],False)
    A['death']=(keys({**BASE,'wind':.35},[(0,dict(hip=(-2,9.2),lean=-14,head=(-1,0),tilt=-8,hl=(-6,4),hr=(6.4,-3),ga=-40,hem=2.6,hat=(-.5,1.8))),(2,dict(hip=(-1,8.6),lean=8,tilt=8,hl=(4,7),hr=(7,5),ga=50,hem=-1,hat=(0,0),pool=0)),(4,dict(hip=(-1,4.6),lean=10,tilt=14,fl=(-6,0),fr=(3,0),hl=(5,6),hr=(5.6,6.6),ga=62,hat=(1,1),hr_=10,sk=0,hem=-1)),(6,dict(hip=(-2,4.2),lean=22,tilt=18,hat=(4,3),hr_=35,gun=None,wind=.2,pool=2)),(8,dict(hip=(-4,4.6),lean=62,sk=30,tilt=8,hl=(6,5),hr=(6,4),fl=(-13,0),fr=(-9,0),hat=(9,3),hr_=40,wind=.1,eyes=1,pool=5)),(9,dict(hip=(-5,6.8),lean=88,sk=86,tilt=0,hl=(7,3),hr=(8,-.6),fl=(-15.5,5),fr=(-14,1),hem=0,hat=(1.5,8),hr_=-90,eyes=0,pool=8)),(10,dict(hip=(-5,7.6),hat=(2,8))),(11,dict(hip=(-5,6.8),hat=(1.5,8),pool=11)),(12,dict(pool=14))],13),[70,70,80,80,110,90,80,60,50,60,70,120,700],False)
    for i,p in enumerate(A['death'][0]):   # the revolver slips out of his hand and lies there
        if i>=6: f=min(1,(i-6)/2); p['drop']=(12+7*f,9-7.6*f*f,80-80*f)
    # in the game only: a dive toward the side he faces, and a hop away from it
    A['dash']=(keys({**BASE,'wind':1.1},[(0,dict(hip=(0,8.6),lean=20,tilt=-8,hl=(-7,6),fl=(-7,1.5),fr=(5,.5),hem=-2.5,scarf=0)),(1,dict(hip=(1,7.6),lean=30,tilt=-14,hl=(-9,4),fl=(-10,3.5),fr=(7,1.5),hem=-4,scarf=1.2,hat=(-.4,.5))),(2,dict(hip=(0,8.4),lean=16,tilt=-6,hl=(-6,7),fl=(-7,0),fr=(5,0),hem=-2,scarf=2.4,hat=(0,0)))],3),[50]*3,False)
    A['dodge']=(keys({**BASE,'wind':.1},[(0,dict(hip=(0,8.8),lean=-10,tilt=6,hl=(-5,8),fl=(-5,0),fr=(5,1.5),hem=1.5)),(1,dict(hip=(-1,9),lean=-18,tilt=10,hl=(-7,5),fl=(-6,1.5),fr=(7,4),hem=3,hat=(.4,.8))),(2,dict(hip=(0,8.6),lean=-8,tilt=4,hl=(-4,9),fl=(-5,0),fr=(4,0),hem=1,hat=(0,0)))],3),[50]*3,False)
    return A
