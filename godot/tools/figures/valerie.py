"""Lady Valerie: honed cards, a gown that was buried with her, four names she sold and then her own."""
from kit import *
W,H,GX,GY=156,92,66,78; T=math.tau
# hr: throwing hand from its shoulder. hl: gloved hand from its shoulder. sit: 0 standing .. 1 sunk to the floor. lie: legs stretched out along it
BASE=dict(hip=(-.4,18.4),lean=-2,head=(0,0),tilt=0,hl=(-1.6,8.6),hr=(8.6,6.4),fl=(-1.6,0),fr=(3.2,0),ph=0.,trail=0,cards=4,bob=1.,off=0.,joker=0,fly=0,jfly=0,ring=None,rs=0.,sit=0,lie=0,eyes=1,glint=-1,drop=0,own=None)
KEY={'h':'B4','a':'S3','b':'S2','c':'S1','d':'S0','k':'##','e':'T2','g':'T1','l':'R3','m':'R2','w':'T3'}
FACES=[
 ["haaaaab","haaaaab","dccaccb","kkkakkb","aegaegc","haaabac","haabcac",".aammb.","..abb.."],
 ["haaaaab","haaaaab","caaaacb","kkkakkk","begabgb","haaabac","haaccbc",".aaml..","..abb.."],
 ["haaaaab","dcaaacb","aacaacb","kkkakkb","begabgc","haaabac","haabcac",".aaml..","..ab..."],
 ["haaaaab","haaaaab","cccaccb","dkkakkb","aagaagc","haaabbc","haaacbc",".aamm..",".aaab.."]]
FACE=3
PIPS=[('R3',('.x.','xxx','.x.')),('##',('.x.','xxx','xxx','.x.')),('R3',('x.x','xxx','.x.')),('##',('.x.','xxx','.x.','xxx')),('B4',('x.x','.x.','x.x'))]   # diamond, spade, heart, club, Joker
# The deck hangs over her open palm; she never holds it. Rows of paper drop out as it thins.
DECK=('...#########','..#PpPqPpPP#','.#PpqqqpPP##','#PPpPqPpP#c#','#BBBBBBBB#b#','#cccccccc#c#','#bbbbbbbb##.','.########...')
DINK=dict(zip('#BcbPpq',('##','B4','B3','B2','V2','V1','V3')))
def deck(c,h,p):
    """h: her palm. bob: how high it floats just now. off: how far it lags behind the hand."""
    x,y=round(h[0]),round(h[1]); rows=list(DECK)
    if p['cards']<4: del rows[5]
    top=y-2-round(p['bob'])-len(rows); x0=x-4+round(p['off'])
    for j,row in enumerate(rows):
        for i,k in enumerate(row):
            if k!='.': c.dot((x0+i,top+j),'V4' if p['joker'] and k in 'Ppq' else DINK[k])
    for i,u in enumerate((-1,1,3)): c.dot((x+u,y-1-(i+round(p['ph']))%2*round(p['bob']>1)),'V3')
def palm(c,h):
    x,y=round(h[0]),round(h[1])
    for i,j,k in((-2,0,'S2'),(-1,0,'S3'),(0,0,'S3'),(1,0,'S3'),(2,0,'S3'),(3,-1,'S3'),(-2,-1,'S3')): c.dot((x+i,y+j),k)
    for i,j in((-1,1),(0,1),(1,1),(2,1),(3,0),(4,-1),(3,-2)): c.dot((x+i,y+j),'##')
JOKER=4
LEAVE,PHASE=(0,1,2,4,3,5),0.6   # special: when each circling card slips in behind her gown, and where the circle starts
def card(c,o,deg,flip=1,suit=0,k=1.,up=0):
    """Plain cream face, one upright pip that stays crisp whatever the card's angle. up: pip nearer the outer end."""
    F=Frame(o,deg); w=2.6*max(.3,abs(flip))*k; v=3.7*k; col,rows=PIPS[suit]
    def f():
        c.poly(F.all((-w,-v),(-w,v),(w,v),(w,-v)),[ID['V2' if suit==JOKER else 'B4']],smooth=False)
        if abs(flip)>.7:
            q=F(-.6 if up else 0,up); x,y=round(q[0])-len(rows[0])//2,round(q[1]-(len(rows)-1)/2); [c.dot((x+i,y+j),col) for j in range(len(rows)) for i in range(len(rows[0])) if rows[j][i]=='x']
    c.group(f)
def spark(c,o,r=2):
    x,y=o; c.seg((x-r,y),(x+r,y),'F4'); c.seg((x,y-r),(x,y+r),'F4'); c.dot(o,'B4')
def stamp(c,HD,ang,rows,eyes):
    """The face is set pixel by pixel, so it stays sharp; it only turns once she really falls."""
    w,h=len(rows[0]),len(rows)
    def at(i,j):
        ch=rows[j][i]
        if ch=='.': return None
        if eyes<.5: ch={'e':'b','g':'b','w':'b'}.get(ch,ch)
        return KEY[ch]
    if abs(ang)<16:
        ox,oy=HD(-2.8,8.6); ox,oy=round(ox),round(oy)
        for j in range(h):
            for i in range(w):
                q=at(i,j)
                if q: c.dot((ox+i,oy+j),q)
        return
    cx,cy=HD(0,4); r=math.radians(ang); co,si=math.cos(r),math.sin(r)
    for y in range(round(cy)-7,round(cy)+8):
        for x in range(round(cx)-7,round(cx)+8):
            dx,dy=x-cx,y-cy; i,j=round(dx*co+dy*si+2.8),round(-dx*si+dy*co+4.6)
            if 0<=i<w and 0<=j<h and at(i,j): c.dot((x,y),at(i,j))
def draw(p):
    c=Canvas(W,H); hip=(GX+p['hip'][0],GY-p['hip'][1]); B=Frame(hip,p['lean']); tr,ph,sit,lie=p['trail'],p['ph'],p['sit'],p['lie']
    ang=p['lean']*(.5+.5*lie)+p['tilt']; HD=Frame(B(.9+p['head'][0],14+p['head'][1]),ang); x,hy=hip; gy=GY-.5
    def ringcards(front):
        if p['ring'] is None: return
        for k,r in enumerate(p['ring']):
            a=k*T/6+p['rs']; s=math.sin(a)
            if r and (s>=0 and r>40)==front: card(c,(GX+r*math.cos(a),GY-6+r*.25*s),90,suit=k%4)
    ringcards(False)
    if p['drop']>0:   # four names, face up, two either side of her
        for k,(u,d) in enumerate(((-55,0),(-40,.7),(38,2.4),(53,1.0))):
            t=p['drop']-d
            if t<=0: continue
            y=max(0,30-t*11); land=y<=0; card(c,(GX+lerp(9,u,1-y/30)+(0 if land else 2*math.sin(t*3+k)),GY-2.8-y),90 if land else 60*math.sin(t*2.4+k),suit=k)
    # waves down her back
    def wave(root,n,ln,amp,drag,k=0):
        """A lock that hangs from the root, whatever her pose, and rests on the floor."""
        o=[]
        for i in range(n+1):
            f=i/n; o.append((root[0]-drag*f*f+amp*math.sin(f*5.2+k)*min(1,f*2)+math.sin(ph-f*3)*.7*f,min(gy-1,root[1]+ln*f-abs(drag)*f*f*.35)))
        return o
    dg=1.6+tr*1.5+10*lie
    c.group(lambda:c.limb([HD(-1,7.4),HD(-3.2,5)]+wave(HD(-3.6,2.6),6,14-6*lie,1.1,dg),[3,3.4,3.3,3.2,3.2,3,2.6,1.9,.8],R('B0123'),bias=-.1))
    c.group(lambda:c.limb([HD(2.6,8.4),HD(4.4,6),HD(4.7,3),HD(3.7,.2),HD(4.1,-2.2)],[1.5,1.7,1.5,1.3,.7],R('B012')))   # the far side of the parting
    # throwing arm: the far one, so everything she wears lies over its shoulder
    def arm(s,t,ramp,glove=None):
        t=(s[0]+t[0],s[1]+t[1]); side=1 if glove is None else -1
        e,h=max((ik(s,t,5.7,5.5,b) for b in(1,-1)),key=lambda q:q[0][1]*(.6 if lie<.4 else -.6)+side*q[0][0])
        def f():
            c.oval(h,1.4,1.4,glove or R('S23')); c.limb([s,e,lerp(e,h,.85)],[1.6,1.35,1.05],ramp)
            if glove: m=lerp(s,e,.5); c.limb([m,e,lerp(e,h,.85)],[1.6,1.45,1.15],glove)
        return h,f
    hr,armr=arm(B(3.2,9.6),p['hr'],R('S0123'))
    c.group(armr)
    if p['cards']>=.5: palm(c,hr); deck(c,hr,p)
    # gown: a dark back panel, then the legs, then the front, so the slit is only where the leg comes through
    stand=max(0,1-sit*1.6)
    if sit<.6:
        c.group(lambda:c.poly([B(-3,0),B(3.4,0),(x+2.4+p['fr'][0]*.25,gy-6),(x+1.6+p['fr'][0]*.4,gy-.6),(x-7-tr,gy-.6)],R('I0')+R('V0'),smooth=False))
        def leg(u,foot,ramp,sh):
            h=B(u,-.5); f=(GX+foot[0],GY-2.4-foot[1]); k,e=ik(h,f,8,7.85,-1)
            c.group(lambda:c.limb([h,k,e],[2,1.4,.95],ramp))
            c.group(lambda:(c.poly([(e[0]-1.2,e[1]-.6),(e[0]+1,e[1]-.4),(e[0]+3.9,e[1]+1.9),(e[0]+.6,e[1]+1.9)],sh,smooth=False),c.seg((e[0]-1,e[1]),(e[0]-1,e[1]+2),sh and 'I2')))
        leg(-.6,p['fl'],R('S01'),R('I12')); leg(1.4,p['fr'],R('S0123'),R('I234'))
    def neck():
        c.poly([HD(-1.6,2),HD(1.4,1.4),B(1.7,11),B(4.4,9.8),B(3.8,7.6),B(-3.4,7.6),B(-4.2,9.8),B(-1.5,11)],R('S0123'),smooth=False,bias=.15)
    hl,arml=arm(B(-3.2,9.4),p['hl'],R('S123'),R('I1234')); lie<.8 and c.group(arml); c.group(neck)
    def gown():
        up=[B(-2.2,3),B(-2.9,6.4),B(-2.9,8.4),B(-1.3,11.2),B(1.5,11.2),B(3.4,8.4),B(3.3,6.6),B(2.3,3)]
        hem=lambda k:math.sin(ph+k*1.6)*.7
        if sit>=.6:   # sunk to the floor: the cloth spreads, then lies along her legs
            q=(sit-.6)/.4; R0=lerp(9,24,lie); L0=lerp(8+4*q,5,lie); top=lerp(5,3.4,lie)
            low=[B(3.6,0),(x+R0*.45,gy-top),(x+R0*.8,gy-top*.55),(x+R0+2,gy-.4),(x+R0*.6,gy-.1),(x,gy),(x-L0*.6,gy),(x-L0-2,gy-.2),(x-L0*.7,gy-top*.7),B(-3.6,0)]
        else:
            f=p['fr'][0]; low=[B(3.8,-1.4),(x+3.1+f*.08,hy+5),(x+.8+f*.12,lerp(hy,gy,.62)),(x+.9+f*.1,gy-2.4),(x-.8,gy-.4+hem(1)*.3),(x-2.6,gy-2.2),(x-4.6-tr*.3,gy-.2),(x-7-tr*.7,gy-1.8+hem(2)*.4),(x-12-tr*1.7,gy-abs(tr)*.25+hem(3)*.3),(x-6.6-tr*.9,gy-4.6),(x-4.2-tr*.3,lerp(hy,gy,.5)),B(-3.9,-1.6)]
        c.poly(up+low,R('V00123'),smooth=False,bias=-.02)
        if sit<.6: c.seg(B(-1.2,0),(x-5.4-tr*.8,gy-4),'V0'); c.seg(B(-2.8,-2),(x-6-tr*.8,gy-5),'V2')
        else: c.seg(B(1,-.4),(x+lerp(6,15,lie),gy-1.6),'V0')
        c.seg(B(-2,3),B(2.2,3),'G2'); c.dot(B(.8,3),'G4')
    if lie>.3: z=x+lerp(9,24,lie)-1; c.group(lambda:c.poly([(z,gy),(z+1,gy-2.6),(z+3,gy-3.6),(z+4,gy)],R('I234'),smooth=False))
    c.group(gown,inner=ID['V0'])
    if lie>=.8: c.group(arml)   # laid across her
    if sit<.6: [c.dot((B(u,1.4)[0],B(u,1.4)[1]),'B3') for u in(-2.4,-1,1.4,2.6)]   # four bone name tags
    c.group(lambda:c.poly([B(-1.7,11),B(-1.4,12.4),B(1.7,12.4),B(1.9,11)],R('G234'),smooth=False),inner=ID['S0'])
    # head, then the hair that frames it and falls over the near shoulder
    c.group(lambda:stamp(c,HD,ang,FACES[FACE],p['eyes']),inner=ID['S0'])
    def hair():
        c.poly([HD(-4.4,1),HD(-5.2,4.4),HD(-4.8,8),HD(-2.2,10.2),HD(2,10.2),HD(4.2,9),HD(5,6.4),HD(3.4,8),HD(1.2,8.9),HD(-.6,8),HD(-2.4,6),HD(-3,2)],R('B1233'),smooth=False,bias=.2)
        c.limb([HD(-4,5.2),HD(-4.3,2.4)]+wave(HD(-4,.6),5,9-4*lie,1.5,.2+tr*.5+6*lie,2.6),[1.5,1.6,1.7,1.8,1.9,1.8,1.4,.7],R('B1234'),bias=.08)
    c.group(hair,inner=ID['B0'])
    if lie<.5: v=wave(HD(-3.6,1),5,8,1.5,.2+tr*.5,2.6); [c.seg(v[q],v[q+1],'B1') for q in(1,3)]; c.seg(HD(1.2,9.2),HD(-1.8,7.8),'B1'); c.seg(HD(-2.4,7.4),HD(-3.4,4.6),'B1'); c.seg(HD(-1,9.8),HD(-3.8,7.6),'B4'); c.seg(HD(2.4,9.8),HD(4,8.4),'B4')
    f=HD(-4.2,5); c.dot((f[0]-1,f[1]),'R3',2,1); c.dot((f[0],f[1]-1),'R4',1,1); c.dot((f[0],f[1]+1),'R2')
    ringcards(True)
    if p['glint']>=0: spark(c,(round(hr[0])+6,round(hr[1])-10-round(p['bob'])),1+int(p['glint']))
    if p['fly']>0:
        u=GX+35+p['fly']*8.5; y=GY-28; card(c,(u,y),90+p['fly']*50,flip=.9+.1*math.cos(p['fly']*2),suit=3)
    if p['jfly']>0:
        for k in range(5):
            late=abs(k-2); a=(k-2)*.42; r=33+(p['jfly']-1-late)*10
            if p['jfly']>late: card(c,(GX+9+r*math.cos(a),GY-28+r*math.sin(a)),90+math.degrees(a),suit=JOKER if k==2 else (0,1,0,2,3)[k])
    if p['own'] is not None: card(c,(GX+p['own'][0],GY-p['own'][1]),p['own'][2],suit=JOKER,k=1.1)
    return c.image()
def anims():
    A={}; n=12; S_=lambda v:math.sin(T*v); C_=lambda v:math.cos(T*v)
    A['idle']=([{**BASE,'hip':(-.4+.4*S_(t),18.4-.25-.25*C_(t)),'lean':-2+.6*S_(t-.1),'head':(0,-.3*C_(t-.1)),'hr':(8.6,6.4+.4*C_(t-.2)),'bob':1.5-1.5*C_(t-.1),'ph':T*t,'trail':.25*S_(t-.2),'eyes':0 if i==9 else 1,'glint':{4:0,5:1,6:0}.get(i,-1)} for i in range(n) for t in[i/n]],[110]*n,True)
    w=[]
    for i in range(12):
        t=i/12; w.append({**BASE,'hip':(.4,18.1-.4*math.cos(2*T*(t+.05))),'lean':2,'head':(0,-.25*C_(2*t-.1)),'hl':(-1-2.6*C_(t),9.4-abs(C_(t))*.6),'hr':(8.6+.3*C_(t),6.4+.4*C_(2*t-.2)),'bob':1.4-1.2*C_(2*t-.3),'off':-1,'fl':step(t,4.6,2.2),'fr':step(t+.5,4.6,2.2),'ph':T*t,'trail':2+.5*S_(2*t)})
    A['walk']=(w,[60]*12,True)
    end=dict(hip=(-.4,18.4),lean=-2,tilt=0,hr=(8.6,6.4),hl=(-1.6,8.6),trail=0,fr=(3.2,0),fl=(-1.6,0))
    A['attack']=(keys(BASE,[(0,dict(hip=(-1.2,18),lean=-6,hr=(7.4,-4),trail=-1)),(1,dict(hip=(-1.6,18),lean=-8,hr=(8.4,-5))),(2,dict(hip=(1.4,17.4),lean=7,hr=(10.6,.4),hl=(-5,7),cards=3,fly=.4,trail=2,fr=(5.4,0),fl=(-3.4,0))),(4,dict(hr=(10,1.6),fly=2.4,trail=1.4)),(5,dict(lean=2,hr=(8.4,2),cards=4)),(6,end)],7),[40,50,35,40,45,50,50],False)
    for q in A['attack'][0][5:]: q['fly']=0
    j=keys(BASE,[(0,dict(hip=(-1,18),lean=-5,hr=(8,-3),joker=1)),(2,dict(hip=(-2,17.4),lean=-12,hr=(8.6,-5.6),hl=(-6,6),trail=-1.6)),(4,dict()),(5,dict(hip=(2.6,16),lean=14,hr=(10.8,1),hl=(-8.4,4),cards=0,trail=4,jfly=.3,tilt=-6,fr=(8,0),fl=(-5,0))),(6,dict(cards=2,joker=0)),(8,dict(hr=(9.4,2),cards=4,jfly=2.6,trail=3,ph=2.)),(9,dict(lean=9,hr=(8.6,2),)),(11,{**end,'ph':T})],12)
    for i,q in enumerate(j): q['joker']=int(i<5); q['jfly']=i-4 if 5<=i<=8 else 0; q['glint']=(-1,-1,0,1,2)[i] if i<5 else -1; q['cards']=([4]*5+[3,1,0,2]+[4]*3)[i]
    A['joker']=(j,[60,60,60,60,90,35,45,55,65,60,70,70],False)
    s=keys(BASE,[(0,{}),(3,dict(hip=(0,18.6),lean=-4,hr=(8.4,-5),hl=(-7.6,-4),trail=-.6,ph=2.)),(8,dict(ph=5.,lean=-6,hr=(8.6,-5.6),hl=(-8,-4.6))),(10,dict(hip=(0,17.4),lean=3,hr=(8.6,3),hl=(-3,8),trail=1.4,tilt=-4,ph=7.)),(13,{}),(15,{**end,'ph':2*T})],16)
    for i,q in enumerate(s): q['ring']=None if i<2 or i>12 else [48 if i<7+n else 24 if i==7+n else 0 for n in LEAVE]; q['rs']=PHASE+i*.22; q['glint']={8:0,9:1,10:2,11:1}.get(i,-1)
    A['special']=(s,[70]*8+[60,50,110,80,70,70,80,80],False)
    A['dash']=(keys({**BASE,},[(0,dict(hip=(0,15.6),lean=16,tilt=-6,hl=(-7,5),hr=(8.4,4),fl=(-6,1),fr=(6,.5),trail=4)),(1,dict(hip=(1,14.4),lean=24,tilt=-10,hl=(-9,3),fl=(-9,3),fr=(8.6,1),trail=6,ph=1.4)),(2,dict(hip=(.6,16),lean=12,tilt=-4,hl=(-6,7),fl=(-5,0),fr=(5,0),trail=3.6,ph=2.6))],3),[50]*3,False)
    A['hurt']=(keys(BASE,[(0,dict(hip=(-2.4,17.6),lean=-13,tilt=-4,hl=(-7,4),hr=(9,-2),trail=-2.4,eyes=0,fr=(4,.6))),(1,dict(hip=(-2.6,17.6),lean=-9,trail=-1.4,eyes=1)),(3,end)],4),[70,70,70,80],False)
    d=keys(BASE,[(0,dict(hip=(-2.4,17.6),lean=-13,tilt=-4,hl=(-7,4),hr=(9,-2),trail=-2.4)),(2,dict(hip=(-1.4,17.4),lean=2,tilt=6,hl=(-2,8),hr=(4,6),trail=0)),(4,dict(hip=(-.6,12),lean=6,tilt=8,sit=.5,fl=(-4,0),fr=(5,0))),(6,dict(hip=(0,5.6),lean=5,tilt=8,sit=1,hr=(5,8.6),hl=(-3,9))),(10,dict(hip=(0,5.4),lean=2,tilt=-8)),(12,dict(hip=(.6,5),lean=-20,tilt=-10,hl=(-5,8.6),hr=(7,6),lie=.15)),(14,dict(hip=(1.4,4.4),lean=-48,tilt=-8,lie=.55,hl=(-5,5),hr=(8,6))),(16,dict(hip=(2,3.8),lean=-78,tilt=-4,lie=.95,hl=(6,-1),hr=(6,6))),(17,dict(hip=(2,3.6),lean=-88,tilt=0,lie=1,hl=(8.6,-2.4),hr=(9,5)))],21)
    for i,q in enumerate(d):
        q['drop']=max(0,i-1)*.62; q['cards']=1 if i<2 else 0; q['eyes']=0 if i==0 or i>=12 else 1
        if i>=9: f=min(1,(i-9)/9); q['own']=(13-16*f+4*math.sin(i*.9)*(1-f),40-29*f*f,84 if f>=1 else 50*math.sin(i*1.1))
    A['death']=(d,[70,80,80,70,70,80,90,80,90,110,90,80,70,60,60,60,70,90,100,140,800],False)
    return A
