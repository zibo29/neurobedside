"""Writes TCCDModel.json, the anatomy of the 3D view: meshes in 1/100 mm, artery segments, flow directions, centre lines."""
from anatomy import *
from sections import G
import re, base64, fast_simplification as fs
from scipy.ndimage import gaussian_filter1d
OUT={}
def enc(name,v,f,**att):
    q=np.round(v*100).astype('<i2'); f=np.asarray(f); it='<u2' if len(v)<65536 else '<u4'
    o=dict(v=base64.b64encode(q.tobytes()).decode(),i=base64.b64encode(f.astype(it).tobytes()).decode(),w=2 if it=='<u2' else 4)
    for k,a in att.items(): o[k]=base64.b64encode(a.tobytes()).decode()
    OUT[name]=o; print(name,len(v),len(f))
def cat(ids,target=None,cut=None):
    V=[];F=[];n=0
    for i in ids:
        m=mesh(i)
        if cut is not None:
            m=cut(m)
            if m is None: continue
        V.append(m.vertices);F.append(m.faces+n);n+=len(m.vertices)
    v=np.vstack(V);f=np.vstack(F)
    if target and len(f)>target: v,f=fs.simplify(v.astype('f4'),f.astype('u4'),1-target/len(f))
    return v,f
# --- main arteries (patient's right), each vertex with its segment and the direction of flow
S=['icaNeck','icaPetrous','icaSiphon','icaTerminal','mca','mcaM2','aca','acaA2','a3','pcaP1','pcaP2','p3','pcom','acom','ophthalmic','v2','vaV3','vaV4','basilar']
main=[('FJ1682',(-30,-99,0)),('FJ1692',(-13,2,9)),('FJ1660',(-43,12,9)),('FJ1718',(-41,14,8)),('FJ1694',(-43,15,8)),('FJ1654',(-14,2,10)),('FJ1699',(-2,14,21)),('FJ1723',(0,-3,-4)),('FJ1714',(-8,-2,-3)),('FJ1713',(-12,0,10)),('FJ1725',(-15,-135,-30))]
def site(id,k,c,sarc):
    x,y,z=c
    if id=='FJ1682': return 'icaNeck' if y<-46 else 'icaPetrous' if (y<-27) else 'icaTerminal' if (y>-.5) else 'icaSiphon'
    if id=='FJ1692': return 'mca' if x>-37 else 'mcaM2'
    if id in('FJ1660','FJ1718','FJ1694'): return 'mcaM2' if sarc<40 else 'm3'
    if id=='FJ1654': return 'aca' if z<13.2 else 'acaA2'
    if id=='FJ1699': return 'acaA2' if sarc<20 else 'a3'
    if id=='FJ1723': return 'pcaP1'
    if id=='FJ1714': return 'pcaP2'
    if id=='FJ1713': return 'pcom'
    if id=='FJ1695': return 'ophthalmic'
    if id=='FJ1725': return 'v2' if (sarc<66) else 'vaV3' if (sarc<106) else 'vaV4'
S.append('m3')
def oa():
    from map2d import OA,spline
    p=spline(OA); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; n=46; q=np.array([np.interp(np.linspace(0,L[-1],n),L,p[:,i]) for i in range(3)]).T
    t=np.gradient(q,axis=0); t/=np.linalg.norm(t,axis=1)[:,None]; K=12; V=[]; F=[]; u=np.cross(t[0],[0,1,0]); 
    for i in range(n):
        u=u-(u@t[i])*t[i]; u/=np.linalg.norm(u); w=np.cross(t[i],u); r=1.05-.35*i/n; a=np.arange(K)*2*np.pi/K; V+=[q[i]+r*(np.cos(x)*u+np.sin(x)*w) for x in a]
    for i in range(n-1):
        for k in range(K): a,b=i*K+k,i*K+(k+1)%K; F+=[[a,b,a+K],[b,b+K,a+K]]
    V+=[q[0],q[-1]]; c=n*K; F+=[[c,(k+1)%K,k] for k in range(K)]+[[c+1,(n-1)*K+k,(n-1)*K+(k+1)%K] for k in range(K)]
    T=np.vstack([np.repeat(t,K,0),t[:1],t[-1:]]); m=trimesh.Trimesh(np.array(V),np.array(F),process=False)
    if m.volume<0: m.invert()
    return m.vertices,m.faces,np.full(len(V),S.index('ophthalmic'),'u1'),np.round(T*127).astype('i1'),[np.round(x,1).tolist() for x in q[::3]]
def tubes(lst):
    V=[];F=[];SI=[];T=[];n=0;LAB={}
    for id,st in lst:
        m=mesh(id); m=trimesh.Trimesh(*trimesh.remesh.subdivide_loop(m.vertices,m.faces,1),process=False)
        c,r,d=center(m,2.0,np.array(st,float)); k=len(c); c=gaussian_filter1d(c,.9,axis=0,mode='nearest'); t=np.gradient(c,axis=0); t/=np.linalg.norm(t,axis=1)[:,None]
        L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))]; b=np.minimum((d/d.max()*k).astype(int),k-1)
        ss=[site(id,i,c[i],L[i]) if id!='FJ1672' else 'basilar' for i in range(k)]
        for i in range(k): LAB.setdefault(ss[i],[]).append(np.round(c[i],1).tolist())
        V.append(m.vertices);F.append(m.faces+n);n+=len(m.vertices); SI.append(np.array([S.index(q) for q in ss],'u1')[b]); T.append(np.round(t[b]*127).astype('i1'))
    return np.vstack(V),np.vstack(F),np.concatenate(SI),np.vstack(T),LAB
v,f,s,t,L=tubes(main); ov,of,os_,ot,ol=oa(); f=np.vstack([f,of+len(v)]); v=np.vstack([v,ov]); s=np.concatenate([s,os_]); t=np.vstack([t,ot]); L['ophthalmic']=ol; enc('main',v,f,s=s,t=t)
v,f,s,t,L2=tubes([('FJ1672',(0,-30,-16))]); enc('mid',v,f,s=s,t=t)
v,f=cat(['FJ1655']); enc('acom',v,f)
used={i for i,_ in main}|{'FJ1672','FJ1844','FJ1655'}
br=[i for i,p in P.items() if p['system']=='arterial' and p['bounds'][1][1]>1.565 and p['bounds'][0][1]>1.54 and not i.endswith('M') and i not in used and (p['bounds'][0][0]<-.012 or 'ight' in p['name'] or 'ight' in CON[p['conceptId']]) and p['bounds'][1][0]<.004]
print(len(br)); v,f=cat(br,26000); enc('branches',v,f)
v,f=cat(G['mid']+G['pons']+['FJ1769','FJ1831'],9000); enc('stem',v,f)
v,f=cat(G['cereb'],5000); enc('cereb',v,f)
v,f=cat([i for i in G['optic'] if 'tract' not in CON[P[i]['conceptId']]],2500); enc('optic',v,f)
def rt(m):
    m.update_faces(m.triangles_center[:,0]<0); m.remove_unreferenced_vertices(); return m
v,f=cat([i for i in P if P[i]['system']=='sensory' and re.search('right (sclera|cornea)',(P[i]['name']+CON.get(P[i]['conceptId'],'')).lower())],2600,rt); enc('eye',v,f)
v,f=cat([i for i,p in P.items() if p['system']=='skeletal' and p['bounds'][1][1]>1.6 and re.search('bone|ethmoid|maxilla',CON[p['conceptId']])]+[i for i,p in P.items() if re.search('^(atlas|axis)$|mandible',CON.get(p['conceptId'],''))],26000); enc('skull',v,f)
hemi=[i for i in G['brain'] if P[i]['bounds'][0][0]<-.004 and P[i]['bounds'][1][0]<.002]; print(len(hemi)); v,f=cat(hemi,16000); enc('brain',v,f)
def head(m):
    return m.slice_plane([0,-128,0],[0,1,0])
v,f=cat(['FJ2810'],None,head); v,f=fs.simplify(v.astype('f4'),f.astype('u4'),max(0,1-9000/len(f))); enc('skin',v,f)
line={}
for k,l in {**L,**L2}.items():
    b=[];c=[]
    for p in l:
        if c and np.linalg.norm(np.subtract(p,c[-1]))>7: b.append(c);c=[]
        c.append(p)
    b.append(c); line[k]=[q for q in b if len(q)>1]
for m in OUT.values(): m.setdefault('s',None); m.setdefault('t',None)
json.dump(dict(sites=S,line=line,mesh=OUT),open(os.path.join(REPO,'NeuroBedside/Resources/TCCDModel.json'),'w'),separators=(',',':'))
