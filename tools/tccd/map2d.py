"""2D maps for the four TCCD windows, drawn from BodyParts3D (CC BY 4.0). Units: mm on the screen, origin top left."""
from anatomy import *
from sections import G, horizontal
import re, math, io, base64, pickle, os
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates
from scipy.spatial import cKDTree
import shapely.geometry as sg, shapely.ops as so
RED,BLU='#ff453a','#0a84ff'
ids=lambda rx,sys=None:[i for i,p in P.items() if (sys is None or p['system']==sys) and re.search(rx,CON.get(p['conceptId'],p['name']),re.I) and p['bounds'][1][1]>1.45 and p['bounds'][1][1]-p['bounds'][0][1]<.75]
MUS=ids(r'rectus|oblique|obliquus|capitis|splenius|trapezius|sternocleido|levator (scap|palp)|scalen|masseter|pterygoid|temporalis|digastric|longus|constrictor|stylo','muscular')+ids(r'pharyng|constrictor','respiratory')
CV=ids(r'^(atlas|axis)$|cervical vertebra','skeletal')
GR=dict(G); GR.update(muscle=MUS,cspine=CV,jaw=ids('^mandible$|tooth|^hyoid','skeletal'),med=['FJ1769','FJ1831'],bone=G['bone']+ids('zygomatic|vomer|lacrimal|nasal concha|palatine')); GR['optic']=[i for i in G['optic'] if 'tract' not in CON[P[i]['conceptId']]]
def hull(w):
    """the head as one filled shape, also where the section of the skin is open (eyelids)"""
    g=so.unary_union([w.L[k] for k in('skin','bone','jaw','cspine','eye','muscle') if k in w.L and not w.L[k].is_empty]).buffer(14)
    g=so.unary_union([sg.Polygon(p.exterior) for p in getattr(g,'geoms',[g])]).buffer(-14); return max(getattr(g,'geoms',[g]),key=lambda q:q.area)
def section(id,p0,r,up,n):
    m=mesh(id); s=m.section(plane_origin=p0,plane_normal=n)
    if s is None: return None
    ps=[]
    for e in s.discrete:
        if len(e)>3:
            q=e-p0; g=sg.Polygon(np.c_[q@r,-(q@up)]).buffer(0)
            if g.area>1: ps.append(g)
    ps.sort(key=lambda g:-g.area); u=sg.Polygon()
    for g in ps: u=u.symmetric_difference(g)
    return u
def plane(p,t,r):
    p,t,r=(np.array(q,float) for q in(p,t,r)); up=(p-t)/np.linalg.norm(p-t); r=r-(r@up)*up; r/=np.linalg.norm(r); return p,r,up,np.cross(r,up)
def cut(name,p,r,up,n):
    f=os.path.join(WORK,f'cut-{name}.pkl')
    if os.path.exists(f): return pickle.load(open(f,'rb'))
    o={}
    for k,l in GR.items():
        u=[s for s in(section(i,p,r,up,n) for i in l) if s is not None and not s.is_empty]
        o[k]=so.unary_union([q.buffer(.05) for q in u]) if u else sg.Polygon()
    pickle.dump(o,open(f,'wb')); return o
def cl(id,st,step=2.5,s=1.0):
    c,r,d=center(mesh(id),step,np.array(st,float)); return gaussian_filter1d(c,s,axis=0,mode='nearest')
OA=np.array([[-12.5,-3.5,13.5],[-14.5,-6,18],[-18.5,-8.5,22.5],[-22.5,-6.5,26.5],[-22,-2.8,30],[-18.5,-2.5,33.5],[-15.3,-5,38],[-14.5,-6.8,43],[-14.5,-7,49],[-15,-6,55],[-16.5,-5,61]])
sm=lambda g,r:g.buffer(r).buffer(-2*r).buffer(r)
def spline(p,ds=1.0):
    p=np.asarray(p,float); q=[p[0]]
    for i in range(1,len(p)):
        if np.linalg.norm(p[i]-q[-1])>1.2: q.append(p[i])
    p=np.array(q); n=len(p); out=[p[0]]
    for i in range(n-1):
        a,b,c,d=p[max(i-1,0)],p[i],p[i+1],p[min(i+2,n-1)]
        for t in np.linspace(0,1,7)[1:]:
            c1,c2=b+(c-a)/6,c-(d-b)/6; out.append((1-t)**3*b+3*(1-t)**2*t*c1+3*(1-t)*t*t*c2+t**3*c)
    return np.array(out)
pd=lambda p:'M'+' '.join('%.2f,%.2f'%tuple(q) for q in p)

class Win: pass
def temporal():
    w=Win(); w.n='temporal'; w.W,w.H=160,137; w.apex=(66,5.5); w.half=.76; w.R=150; x0=76
    f=lambda q:np.c_[75-np.asarray(q)[:,1],np.asarray(q)[:,0]+x0]
    R=horizontal(); T=lambda g:so.transform(lambda x,z:(75-np.asarray(z),np.asarray(x)+x0),g)
    w.L={k:T(R[0,k]) for k in('bone','brain','white','mid','cereb','skin','optic')}
    ey=[sg.Polygon(p.exterior) for p in getattr(R[-14,'eye'],'geoms',[R[-14,'eye']]) if p.area>20]; w.L['eye']=T(so.unary_union(ey)); w.L['lens']=T(R[-14,'lens'])
    pr=lambda c:np.asarray(c)[:,[0,2]] if np.asarray(c).shape[1]==3 else np.asarray(c)
    m1=pr(cl('FJ1692',(-13,2,9))); ins=pr(cl('FJ1694',(-43,15,8))); a1=pr(cl('FJ1654',(-14,2,10))); p1=pr(cl('FJ1723',(0,-3,-4),2,.5)); p2=pr(cl('FJ1714',(-8,-2,-3))); pc=pr(cl('FJ1713',(-12,0,10))); po=pr(cl('FJ1691',(-8,5,-38)))
    k=int(np.argmax(-m1[:,0]>37)); j=int(np.argmax(ins[:,1]<-20)); a=int(np.argmax(a1[:,1]>13.5)); bif=np.array([-14.,11.5])
    S=[('A3',None,1.8,[[-3.2,30.5],[-3,36],[-4,41]],(-9.5,41)),('M3',None,2,ins[j:j+12],(-50,-33)),('P3',None,2,np.vstack([p2[-1],po[2:9]]),(-14,-50)),('PCom',None,1.9,np.vstack([[-12,8.5],pc[1:-1],p2[0]]),(-14.2,.2)),
     ('P2','pcaP2',3.3,p2,(-21,-22)),('P1','pcaP1',3.5,np.vstack([[-.5,-4.6],p1[1:],p2[0]]),(-9.5,-8.6)),('A2','acaA2',3,[[-3.4,14],[-3.2,19],[-3.2,25],[-3.2,30.5]],(-8.8,26)),('A1','aca',3.5,np.vstack([bif,a1[1:a],[-3.4,14]]),(-10.5,18.2)),
     ('M2','mcaM2',3.5,np.vstack([m1[k:k+2],[-43,4],ins[2:j+1]]),(-51.5,-9)),('ICA','icaTerminal',5,[[-11,7.5],[-12.3,9],bif],(-20.3,5.2)),('M1','mca',4.4,np.vstack([bif,m1[1:k+1]]),(-31,5.8))]
    fl=dict(mca='r',mcaM2='rb',aca='b',acaA2='b',pcaP1='r',pcaP2='rb',icaTerminal='r'); w.S=[]
    for sd in('far','near'):
        for lab,v,wd,pts,at in S:
            q=f(pts); L=f([at])[0]; c=fl.get(v)
            if sd=='far':
                q[:,1]=2*x0-q[:,1]; L=np.array([L[0],2*x0-L[1]])
                c=None if v in('acaA2','icaTerminal') else c and c.translate(str.maketrans('rb','br'))
            w.S.append(dict(label=lab,v=v,side=sd,w=wd,p=spline(q),at=L,c=c))
    ac=f([[-3.4,14],[3.4,14]]); w.extra=[dict(label='ACom',v=None,side='mid',w=1.7,p=ac,at=None,c=None)]; w.dot=(*f([[0,-4.2]])[0],2.4)
    return w
def oblique(name,p,t,r,W,top,half,R_,cx=.5):
    w=Win(); w.n=name; w.W=W; w.H=W*137/160; w.half=half; w.R=R_; p,r,up,n=plane(p,t,r); w.fr=(p,r,up,n)
    cen=np.array([W*cx,top]); w.apex=tuple(cen); w.f=lambda q:np.c_[(np.asarray(q,float)-p)@r,-((np.asarray(q,float)-p)@up)]+cen
    c=cut(name,p,r,up,n); w.L={k:so.transform(lambda x,y:(np.asarray(x)+cen[0],np.asarray(y)+cen[1]),g) for k,g in c.items()}
    w.extra=[]; w.dot=None; return w
def orbital():
    w=oblique('orbital',(-31,-15,68),(-13,-5,6),(1,0,0),104,5.5,.56,80)
    ic=cl('FJ1682',(-30,-99,0),2.5,.8)
    # the two limbs of the siphon lie one behind the other: drawn side by side to show both colours
    tip=w.f([[-12.7,-4,13]])[0]; q=spline([tip+[-6.5,19],tip+[-6.6,10],tip+[-5,3.2],tip+[0,0],tip+[5,3],tip+[6.4,9.5],tip+[5.6,17]])
    o=w.f(OA); o[0]=tip+[-.5,-.5]; w.S=[dict(label='ICA siphon',v='icaSiphon',side='near',w=5,p=q,at=tip+[-22,9],c='rb'),dict(label='OA',v='ophthalmic',side='near',w=2.4,p=spline(o),at=o[4]+[-7.5,2.5],c='r')]
    return w
def suboccipital():
    w=oblique('suboccipital',(0,-76,-86),(0,-6,-6),(1,0,0),150,5.5,.74,128)
    v=cl('FJ1725',(-15,-135,-30),2.5,1.2); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(v,axis=0),axis=1))]; i3=int(np.argmax(L>62)); i4=int(np.argmax(L>104)); b=cl('FJ1672',(0,-30,-16))
    j=np.array([0,*b[0][1:]]); W4=np.vstack([v[i4:-3],j]); b[:,0]=0; w.S=[]
    for sd,s in(('right',1),('left',-1)):
        q=lambda c:w.f(np.asarray(c)*[s,1,1]); t=v[:i3+1][-14:]
        w.S+=[dict(label='V2',v=None,side=sd,w=2.6,p=spline(q(t)),at=None,c=None),dict(label='V3',v='vaV3',side=sd,w=4.2,p=spline(q(v[i3:i4+1])),at=q(v[i3:i4+1]).mean(0)+[-9*s,-1],c='r'),dict(label='V4',v='vaV4',side=sd,w=4.2,p=spline(q(W4)),at=q(W4)[len(W4)//2]+[-8*s,1],c='b')]
    q=w.f(b); w.S.append(dict(label='BA',v='basilar',side='mid',w=4.8,p=spline(q),at=q[len(q)//2]+[7.5,1],c='b')); return w
def submandibular():
    w=oblique('submandibular',(-55,-110,-6),(-26,-54,3),(1,0,0),104,5.5,.56,80)
    ic=cl('FJ1682',(-30,-99,0),2.5,1.2); k=int(np.argmax(ic[:,1]>-46)); q=w.f(ic); w.S=[dict(label='ICA',v=None,side='near',w=2.6,p=spline(q[k:k+6]),at=None,c=None),dict(label='ICA neck',v='icaNeck',side='near',w=5,p=spline(q[:k+1]),at=q[k//2+1]+[15,1],c='b')]; return w
def trim(w):
    """Doppler shows colour only inside the sector: the arteries stop at its edge."""
    for q in w.S:
        if not q['v']: continue
        p=q['p']; p=np.vstack([np.linspace(p[i],p[i+1],8)[:-1] for i in range(len(p)-1)]+[p[-1:]]); d=p-np.array(w.apex); r=np.hypot(*d.T); m=q['w']/2
        ok=(np.abs(np.arctan2(d[:,0],d[:,1]))+m/r<w.half)&(r+m<w.R)
        if ok.all(): continue
        i=np.flatnonzero(ok); q['p']=p[i[0]:i[-1]+1]
        for o in w.S:      # the grey continuation takes over from there
            if not o['v'] and np.hypot(*(o['p'][0]-p[-1]))<2: o['p']=np.vstack([p[i[-1]:],o['p']])
    return w
FS={n:(lambda f=f:trim(f())) for n,f in dict(temporal=temporal,orbital=orbital,suboccipital=suboccipital,submandibular=submandibular).items()}
# ---------- drawing
def poly(g):
    o=''
    for p in getattr(g,'geoms',[g]):
        if p.geom_type!='Polygon' or p.is_empty: continue
        for r in[p.exterior,*p.interiors]:
            c=np.array(r.coords)
            if sg.Polygon(c).area>4: o+='M'+' '.join('%.2f,%.2f'%tuple(q) for q in c)+'Z'
    return o
def sector(w):
    x,y=w.apex; a=[(x+w.R*math.sin(s*w.half),y+w.R*math.cos(s*w.half)) for s in(-1,1)]
    return f'M{x} {y}L{a[0][0]:.1f} {a[0][1]:.1f}A{w.R} {w.R} 0 0 0 {a[1][0]:.1f} {a[1][1]:.1f}Z'
def svg(w,defs,body,bg): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w.W} {w.H}"><defs>{defs}</defs><rect width="{w.W}" height="{w.H}" fill="{bg}"/>{body}</svg>'
def arrow(p,k,at=.5):
    L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; t=L[-1]*at; I=lambda s:np.array([np.interp(s,L,p[:,i]) for i in(0,1)]); q,q2=I(t),I(t+.8*k); an=math.atan2(*(q2-q)[::-1]); f=lambda r,a:(q[0]+k*r*math.cos(an+a),q[1]+k*r*math.sin(an+a))
    return '<path d="M%.2f %.2f L%.2f %.2f L%.2f %.2f" fill="none" stroke="#fff" stroke-width="%.2f" stroke-linecap="round" stroke-linejoin="round"/>'%(*f(1.2,2.45),*f(.9,0),*f(1.2,-2.45),.7*k)
def atlas(w):
    k=w.W/160; e=sg.Polygon(); L=lambda n:w.L.get(n,e); d='<radialGradient id="mb" cx=".5" cy=".5" r=".6"><stop offset="0" stop-color="#f3dcae"/><stop offset="1" stop-color="#d9b679"/></radialGradient><radialGradient id="ey" cx=".4" cy=".35" r=".7"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#c3ced6"/></radialGradient>'
    P_=lambda g,f,s='none',wd=0:f'<path d="{poly(g)}" fill="{f}" fill-rule="evenodd" stroke="{s}" stroke-width="{wd*k:.2f}"/>'
    skin=L('skin'); hd=hull(w) if w.n!='temporal' else sg.Polygon(max(getattr(skin,'geoms',[skin]),key=lambda q:q.area).exterior); bone=sm(so.unary_union([L('bone'),L('cspine'),L('jaw')]),.8 if w.n=='temporal' else .5)
    brain=sm(L('brain').union(L('white')).buffer(1.6).buffer(-1.6),1.2); neural=[bone,brain,L('cereb'),L('pons') if w.n!='temporal' else e,L('mid')]
    b=P_(hd,'#e9c4a8')+P_(hd.buffer(-3),'#d8a48c')+P_(sm(L('muscle'),.5),'#b5645a','#8d443c',.35)
    if w.n!='submandibular': b+=P_(so.unary_union(neural).buffer(4).buffer(-4) if w.n=='temporal' else so.unary_union(neural+[L('med')]).buffer(5).buffer(-5),'#a8736a' if w.n=='temporal' else '#c99a88')
    b+=P_(bone,'#efe3c8','#a8926a',.4)+P_(brain,'#dba79b','#9c625a',.45)+P_(sm(L('white'),.6),'#f0d9c8')+P_(sm(L('cereb'),.6),'#cf9a86','#9c625a',.45)
    ex=L('eye'); ex=so.unary_union([sg.Polygon(q.exterior) for q in getattr(ex,'geoms',[ex]) if q.geom_type=='Polygon' and q.area>20]) if not ex.is_empty else ex
    b+=P_(L('optic'),'#f2d879','#b89a3a',.35)+P_(ex,'url(#ey)','#8a97a0',.4)+P_(L('lens'),'#7f98a8')
    st=so.unary_union([L('mid'),*( [L('pons'),L('med')] if w.n!='temporal' else [])]); b+=P_(sm(st,.6),'url(#mb)','#9b7a3f',.5)
    b+=f'<path d="{sector(w)}" fill="#fff" fill-opacity=".13"/>'
    if w.dot: b+=f'<circle cx="{w.dot[0]}" cy="{w.dot[1]}" r="{w.dot[2]}" fill="#8e8890"/>'
    for n,s in enumerate(w.extra+w.S):
        D=pd(s['p']); wd=s['w']; c=s['c']; col='#8e8890'
        if c and len(c)==1: col=RED if c=='r' else BLU
        elif c:
            a,z=[RED if q=='r' else BLU for q in c]; p=s['p']; col=f'url(#g{n})'; d+=f'<linearGradient id="g{n}" gradientUnits="userSpaceOnUse" x1="{p[0][0]:.1f}" y1="0" x2="{p[-1][0]:.1f}" y2="0"><stop offset="{.25 if w.n=="temporal" else .38}" stop-color="{a}"/><stop offset=".6" stop-color="{z}"/></linearGradient>'
        t='fill="none" stroke-linecap="round" stroke-linejoin="round"'
        b+=f'<path d="{D}" {t} stroke="#1a0f10" stroke-opacity=".35" stroke-width="{wd+1.1*k}" transform="translate({.7*k} {.9*k})"/><path d="{D}" {t} stroke="{col}" stroke-width="{wd}"/><path d="{D}" {t} stroke="#000" stroke-opacity=".28" stroke-width="{wd}"/><path d="{D}" {t} stroke="{col}" stroke-width="{wd*.78}" transform="translate({-.04*wd:.2f} {-.05*wd:.2f})"/><path d="{D}" {t} stroke="#fff" stroke-opacity=".5" stroke-width="{wd*.2}" transform="translate({-wd*.13:.2f} {-wd*.17:.2f})"/>'
    for s in w.S:
        if s['c'] and s['label'] not in('ICA','OA'):
            for at in((.22,.8) if s['label']=='ICA siphon' else (.5,)): b+=arrow(s['p'],k,at)
    return svg(w,d,b,'#101014')
def us(w,PX=1120):
    s=PX/w.W; W,H=PX,round(w.H*s); mm=s; k=s/7.0; rng=np.random.default_rng(3); e0=sg.Polygon(); L=lambda n:w.L.get(n,e0)
    def ras(g):
        im=Image.new('L',(W,H),0); dr=ImageDraw.Draw(im)
        for p in getattr(g,'geoms',[g]):
            if p.geom_type!='Polygon' or p.is_empty: continue
            dr.polygon([(x*s,y*s) for x,y in p.exterior.coords],fill=255)
            for r in p.interiors: dr.polygon([(x*s,y*s) for x,y in r.coords],fill=0)
        return np.asarray(im,float)/255
    b=ras(sm(so.unary_union([L('bone'),L('cspine'),L('jaw')]),.5)); yy,xx=np.mgrid[0:H,0:W]; dx,dy=xx-w.apex[0]*s,yy-w.apex[1]*s; r=np.hypot(dx,dy); th=np.arctan2(dx,dy)
    if w.n=='temporal':
        br,wh,m,c=map(ras,(sm(L('brain').union(L('white')).buffer(1.6).buffer(-1.6),1.2),sm(L('white'),.6),sm(L('mid'),.6),sm(L('cereb'),.6)))
        bb=L('bone').buffer(5); inside=ras(sg.Polygon(max(getattr(bb,'geoms',[bb]),key=lambda q:q.area).exterior).buffer(-6)); e=.36*inside*(1-br)*(1-c)+.17*br+.06*wh+.17*c
        rim=gaussian_filter(m,5*k)-gaussian_filter(m,14*k); e=e*(1-m)+.03*m+np.clip(-rim,0,1)*1.3*(1-m); near=26-9
    else:
        skin=L('skin'); hd=ras(hull(w)); mu=ras(L('muscle')); e={'orbital':.36,'suboccipital':.27,'submandibular':.3}[w.n]*hd; e=e*(1-mu)+.13*mu; near=0
        fib=gaussian_filter(rng.normal(size=(H,W)),(1.2*k,14*k)); fib/=fib.std(); e+=mu*.05*np.clip(fib,-1,2)
        for n,l in(('brain',.17),('white',.2),('cereb',.15),('pons',.09),('med',.08),('mid',.07)):
            a=ras(L(n)); e=e*(1-a)+l*a
            if n in('pons','med','cereb'): q=gaussian_filter(a,3*k)-gaussian_filter(a,8*k); e+=np.clip(-q,0,1)*.55*(1-a)
        if w.n=='suboccipital':
            # cerebrospinal fluid around the medulla in the foramen magnum
            med=so.unary_union([L('med'),L('pons')]); f=ras(med.buffer(7).buffer(-1)); q=(1-ras(med))*(1-b)*f; e=e*(1-q)+.045*q; 
        ex=L('eye'); ex=so.unary_union([sg.Polygon(q.exterior) for q in getattr(ex,'geoms',[ex]) if q.geom_type=='Polygon' and q.area>20]) if not ex.is_empty else ex
        a=ras(ex); ln=ras(L('lens')); on=ras(L('optic')); sh=gaussian_filter(on,3*k)-gaussian_filter(on,9*k); e=e*(1-on)+.07*on+np.clip(-sh,0,1)*.7*(1-on)
        wall=np.clip(gaussian_filter(a,1.5*k)-gaussian_filter(a,5*k),0,None)*a; e=e*(1-a)+a*.02+wall*1.1; le=np.abs(np.gradient(gaussian_filter(ln,2*k),axis=0)); e+=le/(le.max()+1e-9)*.6
    e=e*(1-b)+b*.2; g=gaussian_filter(b,4*k); ed=np.clip((np.gradient(g,axis=0)*np.cos(th)+np.gradient(g,axis=1)*np.sin(th)),0,None); e+=ed/ed.max()
    # gel between probe and skin, and the bright rings of the near field: the sector starts at the probe
    e+=.13*(1-ras(hull(w)))*(r<30*s)
    e+=.75*np.exp(-(r/s/5.5)**2)*(.75+.25*np.cos(r/s*2*np.pi/2.4))
    nr,nt=900,520; n=gaussian_filter(rng.rayleigh(1,(nr,nt)),(1.5,1.7)); n=(n-n.mean())/n.std(); rm=r.max(); pos=[np.clip(r/rm*nr,0,nr-1),np.clip((th/1.6+.5)*nt,0,nt-1)]
    sp=map_coordinates(n,pos,order=1); e=gaussian_filter(e,3.2*k); rr=np.arange(nr)*rm/nr; tt=(np.arange(nt)/nt-.5)*1.6
    pr=map_coordinates(b,[w.apex[1]*s+rr[:,None]*np.cos(tt),w.apex[0]*s+rr[:,None]*np.sin(tt)],order=1); pr[rr<near*s]=0; sd=gaussian_filter(np.exp(-np.cumsum(pr,0)*(rm/nr)/s/7),(2,6)); e*=map_coordinates(sd,pos,order=1)
    img=np.clip(e*(1+.45*sp)+.01*sp,0,1)*np.clip(1.25-.45*r/(w.R*s),.4,1.3); img=np.clip(img,0,1)**.8; img=np.where((np.abs(th)<w.half)&(r>1.5*s)&(r<w.R*s),img,0); rgb=np.stack([img*.93,img*.97,img],-1)
    for q in w.S:
        if not q['c']: continue
        p=q['p']; p=np.vstack([np.linspace(p[i],p[i+1],6) for i in range(len(p)-1)]); Ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; Ln/=Ln[-1]
        x0,y0=np.maximum((p.min(0)-6)*s,0).astype(int); x1,y1=np.minimum((p.max(0)+6)*s,(W,H)).astype(int); gy,gx=np.mgrid[y0:y1,x0:x1]; dd,ii=cKDTree(p*s).query(np.c_[gx.ravel(),gy.ravel()]); dd=dd.reshape(gx.shape); t=Ln[ii].reshape(gx.shape)
        nn=gaussian_filter(rng.normal(size=gx.shape),6*k); nn/=nn.std(); rad=q['w']*s*.56*(1+.1*nn); f=np.clip(1-(dd/rad)**2,0,1); v=np.ones_like(t) if len(q['c'])==1 else np.clip(((.43 if w.n=='temporal' else .5)-t)/.13,-1,1); v=v*(1 if q['c'][0]=='r' else -1); mag=np.abs(v)*(.35+.65*f)
        hot=np.stack([.62+.38*mag,.02+.62*np.clip(mag-.45,0,1)*1.5,.04+.1*mag],-1); cold=np.stack([.02+.45*np.clip(mag-.5,0,1),.12+.75*np.clip(mag-.25,0,1),.62+.38*mag],-1); al=(np.clip(f*5,0,1)*np.clip(np.abs(v)*3,0,1))[...,None]
        rgb[y0:y1,x0:x1]=rgb[y0:y1,x0:x1]*(1-al)+np.where((v>0)[...,None],hot,cold)*al
    return Image.fromarray((np.clip(rgb,0,1)*255).astype('uint8'))
