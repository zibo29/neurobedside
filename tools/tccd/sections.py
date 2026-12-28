"""Horizontal sections of the meshes, and the groups of parts used for the drawings."""
from anatomy import *
import shapely.geometry as sg, shapely.ops as so, pickle
def sec(id,y,ny=(0,1,0)):
    m=mesh(id); s=m.section(plane_origin=[0,y,0],plane_normal=ny)
    if s is None: return None
    polys=[]
    for e in s.discrete:
        if len(e)>3:
            p=sg.Polygon(e[:,[0,2]]).buffer(0)
            if p.area>1: polys.append(p)
    polys.sort(key=lambda p:-p.area); u=sg.Polygon()
    for p in polys: u=u.symmetric_difference(p)
    return u
def ids(sys,rx,ylo=-60):
    import re
    return [i for i,p in P.items() if p['system'] in sys and re.search(rx,CON.get(p['conceptId'],p['name']),re.I) and p['bounds'][1][1]>1.6116+ylo/1000 and p['bounds'][1][1]-p['bounds'][0][1]<.6]
G={
 'bone':ids(['skeletal'],r'bone|ethmoid|sphenoid|maxilla'),
 'brain':ids(['nervous'],r'gyrus|lobe|insula|lobule|fusiform|orbital|hippocamp'),
 'white':ids(['nervous'],r'white matter'),
 'deep':ids(['nervous'],r'thalamus|putamen|pallidus|caudate|capsule|hypothal|cinereum'),
 'mid':['FJ1770','FJ1817','FJ1774','FJ1821'],
 'cereb':['FJ1781','FJ1830'],
 'pons':['FJ1775','FJ1822'],
 'eye':ids(['sensory'],r'sclera|cornea'),
 'lens':ids(['sensory'],r'^(left|right) lens'),
 'optic':ids(['nervous'],r'optic (nerve|chiasm|tract)'),
 'skin':['FJ2810'],
 'tent':ids(['nervous'],'tentorium'),
}
def horizontal():
    """Sections for the temporal window, cached: {(height in mm, group): shape}."""
    f=os.path.join(WORK,'sections.pkl')
    if os.path.exists(f): return pickle.load(open(f,'rb'))
    R={}
    for y in (-14,-4,0,4,8,12):
        for k,l in G.items():
            u=[s for s in (sec(i,y) for i in l) if s is not None and not s.is_empty]
            R[y,k]=so.unary_union([q.buffer(.05) for q in u]) if u else sg.Polygon()
    pickle.dump(R,open(f,'wb')); return R
