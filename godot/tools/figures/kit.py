"""Tiny pixel renderer: every frame is drawn from a skeleton, so limbs are one shape from shoulder to hand and cannot come apart."""
import math
import numpy as np
from PIL import Image
from art import P,INK
COL=[tuple(INK)]+[tuple(c) for r in P.values() for c in r]; ID={k+str(i):1+j for j,(k,i) in enumerate((k,i) for k,r in P.items() for i in range(len(r)))}; ID['##']=0
R=lambda s:[ID[s[0]+c] for c in s[1:]]           # 'I234' -> dark to light ids
def lerp(a,b,t): return tuple(lerp(x,y,t) for x,y in zip(a,b)) if isinstance(a,tuple) else a+(b-a)*t
def ik(a,t,l1,l2,bend):
    """Joint and hand for a two-bone limb. A target out of reach is pulled in, never left floating."""
    dx,dy=t[0]-a[0],t[1]-a[1]; d=math.hypot(dx,dy) or .01; m=min(max(d,abs(l1-l2)+.5),l1+l2-.05); u=(dx/d,dy/d); e=(a[0]+u[0]*m,a[1]+u[1]*m)
    k=(l1*l1-l2*l2+m*m)/(2*m); h=math.sqrt(max(0,l1*l1-k*k))*bend
    return (a[0]+u[0]*k-u[1]*h,a[1]+u[1]*k+u[0]*h),e
class Frame:
    """Local frame: u forward, v up, turned clockwise by deg."""
    def __init__(s,o,deg): s.o=o; r=math.radians(deg); s.c,s.s=math.cos(r),math.sin(r)
    def __call__(s,u,v): return (s.o[0]+u*s.c+v*s.s,s.o[1]+u*s.s-v*s.c)
    def all(s,*p): return [s(*q) for q in p]
def spline(p,n=6):
    o=[]; m=len(p)
    for i in range(m):
        a,b,c,d=(p[(i+j)%m] for j in(-1,0,1,2))
        for k in range(n):
            t=k/n; o.append(tuple(.5*(2*b[z]+(c[z]-a[z])*t+(2*a[z]-5*b[z]+4*c[z]-d[z])*t*t+(3*b[z]-a[z]-3*c[z]+d[z])*t**3) for z in(0,1)))
    return o
class Canvas:
    L=(-.55,-.83)
    def __init__(s,w,h): s.w,s.h=w,h; s.a=np.full((h,w),-1); s.Y,s.X=np.mgrid[0:h,0:w].astype(float); s.g=None
    def _put(s,m,c):
        t=s.a if s.g is None else s.g; t[m]=c[m] if isinstance(c,np.ndarray) else c
    def _tone(s,ramp,v): n=len(ramp); return np.array(ramp)[np.clip(((v+.85)/1.7*n).astype(int),0,n-1)]
    def group(s,fn,ink=0,inner=None):
        """Draw fn as one form and put a single contour round all of it. inner: softer contour where it lies over the figure."""
        old,s.g=s.g,np.full((s.h,s.w),-1); fn(); g,s.g=s.g,old; m=g>=0; d=m.copy(); d[1:]|=m[:-1]; d[:-1]|=m[1:]; d[:,1:]|=m[:,:-1]; d[:,:-1]|=m[:,1:]; e=d&~m
        t=s.a if s.g is None else s.g
        if ink is not None:
            if inner is not None: over=e&(t>0); t[over]=inner; e&=~over
            t[e]=ink
        t[m]=g[m]
    def limb(s,pts,w,ramp,bias=0):
        best=np.full((s.h,s.w),9.); val=np.zeros((s.h,s.w))
        for i in range(len(pts)-1):
            a,b=pts[i],pts[i+1]; dx,dy=b[0]-a[0],b[1]-a[1]; q=dx*dx+dy*dy or 1e-6; t=np.clip(((s.X-a[0])*dx+(s.Y-a[1])*dy)/q,0,1); r=w[i]+(w[i+1]-w[i])*t
            ox,oy=(s.X-a[0]-t*dx)/r,(s.Y-a[1]-t*dy)/r; d=np.hypot(ox,oy); k=d<best; best[k]=d[k]; val[k]=(ox*s.L[0]+oy*s.L[1])[k]
        s._put(best<=1,s._tone(ramp,val+bias))
    def mask(s,p):
        m=np.zeros((s.h,s.w),bool)
        for i in range(len(p)):
            (x1,y1),(x2,y2)=p[i],p[i-1]; c=(y1>s.Y)!=(y2>s.Y)
            if y1!=y2: m^=c&(s.X<(x2-x1)*(s.Y-y1)/(y2-y1)+x1)
        return m
    def poly(s,p,ramp,bias=0,smooth=True,box=None):
        if smooth: p=spline(p)
        xs,ys=[q[0] for q in p],[q[1] for q in p]; x0,x1,y0,y1=box or (min(xs),max(xs),min(ys),max(ys)); m=s.mask(p)
        s._put(m,s._tone(ramp,((s.X-(x0+x1)/2)/max(x1-x0,1)*2*s.L[0]+(s.Y-(y0+y1)/2)/max(y1-y0,1)*2*s.L[1])*.9+bias)); return m
    def oval(s,c,rx,ry,ramp,deg=0,bias=0):
        r=math.radians(deg); X,Y=s.X-c[0],s.Y-c[1]; u,v=(X*math.cos(r)+Y*math.sin(r))/rx,(-X*math.sin(r)+Y*math.cos(r))/ry; s._put(u*u+v*v<=1,s._tone(ramp,X/max(rx,ry)*s.L[0]+Y/max(rx,ry)*s.L[1]*(max(rx,ry)/ry if ry<rx else 1)+bias))
    def dot(s,p,c,w=1,h=1):
        x,y=int(math.floor(p[0]+.5)),int(math.floor(p[1]+.5)); t=s.a if s.g is None else s.g
        t[max(0,y):max(0,y+h),max(0,x):max(0,x+w)]=ID[c]
    def seg(s,a,b,c):
        n=int(max(abs(b[0]-a[0]),abs(b[1]-a[1]))+1)
        for i in range(n+1): s.dot(lerp(a,b,i/n),c)
    def image(s):
        lut=np.array([(0,0,0,0)]+[(*c,255) for c in COL],np.uint8); return Image.fromarray(lut[s.a+1],'RGBA')
def keys(base,track,n):
    """In-between poses from key poses [(frame, changes)], eased; each key adds to the one before."""
    full=[]; cur=dict(base)
    for f,ch in track: cur={**cur,**ch}; full.append((f,cur))
    out=[]
    for i in range(n):
        j=max(k for k,(f,_) in enumerate(full) if f<=i); a=full[j]; b=full[min(j+1,len(full)-1)]; t=0 if a is b else (i-a[0])/(b[0]-a[0]); t=t*t*(3-2*t)
        out.append({k:(lerp(v,b[1][k],t) if not isinstance(v,(str,bool,type(None))) else v) for k,v in a[1].items()})
    return out
def step(t,stride,lift):
    """Foot path: on the ground 60% of the loop at even speed, then a lifted swing."""
    t%=1
    if t<.6: return stride*(1-t/.3),0
    q=(t-.6)/.4; e=q*q*(3-2*q); return stride*(2*e-1),lift*math.sin(math.pi*q)
