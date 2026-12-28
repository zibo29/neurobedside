"""Writes the 2D drawings (Assets.xcassets) and TCCDMapData.swift."""
import warnings; warnings.filterwarnings('ignore')
from map2d import *
import subprocess
A=os.path.join(REPO,'NeuroBedside/Resources/Assets.xcassets','')
def rdp(p,e=.18):
    if len(p)<3: return p
    a,b=p[0],p[-1]; d=b-a; L=np.linalg.norm(d); q=np.abs(d[0]*(p-a)[:,1]-d[1]*(p-a)[:,0])/L if L>1e-6 else np.linalg.norm(p-a,axis=1); i=int(np.argmax(q))
    return np.vstack([rdp(p[:i+1],e)[:-1],rdp(p[i:],e)]) if q[i]>e else np.array([a,b])
o='''import Foundation

// Generated from the BodyParts3D model (The Database Center for Life Science, CC BY 4.0): see docs/TCCD_MODEL.md.
// Do not edit by hand: the drawings in Assets.xcassets come from the same script and must match these lines.

extension TCCD {
    /// One artery on the 2D map, in mm on the screen, origin at the top left. Points run along the normal flow.
    public struct MapSegment: Sendable {
        /// Temporal: `near` is the side of the probe. One-sided windows only have `near`. Suboccipital: `right`, `left`, `middle`.
        public enum Place: Sendable { case near, far, right, left, middle }
        public let label: String
        /// nil: drawn for orientation only.
        public let vessel: Vessel?
        public let place: Place
        public let width: Double
        public let labelAt: [Double]
        public let points: [[Double]]
    }

    public struct MapFrame: Sendable {
        public let width: Double
        public let height: Double
        /// Centre of the probe surface.
        public let probe: [Double]
        /// Half angle of the sector, radians.
        public let halfAngle: Double
        public let segments: [MapSegment]
    }

    public static func mapFrame(_ window: Window) -> MapFrame {
        switch window {
'''
data=''
for n,f in FS.items():
    w=f()
    for st in('Ultrasound','Anatomy'):
        nm=f'TCCD{st}{n.capitalize()}'; d=A+nm+'.imageset/'; os.makedirs(d,exist_ok=True)
        if st=='Ultrasound': us(w).save(d+nm+'.jpg',quality=82)
        else: open(os.path.join(WORK,nm+'.svg'),'w').write(atlas(w))
        json.dump({"images":[{"filename":nm+'.jpg',"idiom":"universal"}],"info":{"author":"xcode","version":1}},open(d+'Contents.json','w'),indent=2)
    o+=f'        case .{n}: return {n}Map\n'
    data+=f'''
    private static let {n}Map = MapFrame(width: {w.W}, height: {round(w.H,2)}, probe: [{w.apex[0]}, {w.apex[1]}], halfAngle: {w.half}, segments: [
'''
    L=[]
    for s in w.S:
        if s['at'] is None: continue
        pl={'mid':'middle'}.get(s['side'],s['side']); p=rdp(np.asarray(s['p']))
        L.append(f'''        MapSegment(label: "{s['label']}", vessel: {'.'+s['v'] if s['v'] else 'nil'}, place: .{pl}, width: {s['w']}, labelAt: [{s['at'][0]:.1f}, {s['at'][1]:.1f}],
                   points: [{', '.join('[%.1f, %.1f]'%tuple(q) for q in p)}])''')
    data+=',\n'.join(L)+'\n    ])\n'
o+='        }\n    }\n'+data+'}\n'
open(os.path.join(REPO,'Packages/NeuroCore/Sources/NeuroCore/TCCDMapData.swift'),'w').write(o)
open(os.path.join(WORK,'svg2jpg.js'),'w').write('''const{chromium}=require('playwright');const fs=require('fs');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:560,height:480},deviceScaleFactor:2});
for(const w of['Temporal','Orbital','Suboccipital','Submandibular']){const n='TCCDAnatomy'+w;await p.setContent('<body style="margin:0;background:#101014">'+fs.readFileSync(__dirname+'/'+n+'.svg','utf8').replace('<svg ','<svg style="display:block;width:560px;height:479.5px" preserveAspectRatio="none" '));await p.screenshot({path:`'''+A+'''${n}.imageset/${n}.jpg`,type:'jpeg',quality:88,clip:{x:0,y:0,width:560,height:479.5}})}await b.close()})()''')
subprocess.run(['node',os.path.join(WORK,'svg2jpg.js')],check=True)
