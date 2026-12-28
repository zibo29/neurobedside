"""Loads the BodyParts3D meshes from the npm package @dagno/anatomy-model (CC BY 4.0). Units: mm; x to the patient's left, y up, z forward."""
import json,gzip,os,numpy as np
D=os.path.join(os.environ['ANATOMY_MODEL'],'model','')                       # folder of the unpacked package
REPO=os.path.abspath(os.path.join(os.path.dirname(__file__),'..','..'))
WORK=os.environ.get('TCCD_WORK','/tmp/tccd'); os.makedirs(WORK,exist_ok=True)   # cached sections
A=json.load(open(D+'atlas.json')); CON={c['id']:c['name'] for c in A['concepts']}
_c={}
def part(p):
    c=p['chunk']
    if c not in _c: _c[c]=gzip.open(D+A['chunks'][c]['gzip']).read()
    b=_c[c]
    v=np.frombuffer(b,'<f4',p['vertexCount']*3,p['positions']).reshape(-1,3).astype(float)
    # index type from the bytes available
    it='<u4'
    i=np.frombuffer(b,it,p['indexCount'],p['indices']).astype(int).reshape(-1,3)
    v=(v-[-0.0005,1.6116,0.0])*1000   # mm, origin at midline, level of the circle
    return v,i
P={p['id']:p for p in A['parts']}
import trimesh, networkx as nx
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
def mesh(id):
    v,f=part(P[id]); m=trimesh.Trimesh(v,f,process=False); m.merge_vertices(merge_norm=True,merge_tex=True); return m
def center(m,step=2.0,start=None):
    """centreline of a tube: geodesic distance from one end, binned"""
    e=m.edges_unique; l=m.edges_unique_length; n=len(m.vertices)
    g=coo_matrix((np.r_[l,l],(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n)).tocsr()
    d0=dijkstra(g,indices=0); a=int(np.argmax(np.where(np.isfinite(d0),d0,-1)))
    if start is not None: a=int(np.argmin(np.linalg.norm(m.vertices-start,axis=1)))
    d=dijkstra(g,indices=a); d[~np.isfinite(d)]=0
    k=max(2,int(d.max()/step)); b=np.minimum((d/d.max()*k).astype(int),k-1)
    c=np.array([m.vertices[b==i].mean(0) for i in range(k) if (b==i).any()])
    r=np.array([np.linalg.norm(m.vertices[b==i]-m.vertices[b==i].mean(0),axis=1).mean() for i in range(k) if (b==i).any()])
    return c,r,d
