# input: c.glb from 0.1.3  ->  output: c.glb for 0.1.4 (run from project root)
import json,struct,numpy as np
exec(open('tools/glb_lib.py').read())
j,b=load('c.glb')
def add(arr,typ,extra={}):
    global b
    while len(b)%4:b+=b'\0'
    raw=np.asarray(arr,np.float32).tobytes();j['bufferViews'].append({'buffer':0,'byteOffset':len(b),'byteLength':len(raw)});b+=raw
    j['accessors'].append(dict(bufferView=len(j['bufferViews'])-1,componentType=5126,count=len(arr),type=typ,**extra));return len(j['accessors'])-1
ix={n.get('name','').replace('mixamorig:',''):i for i,n in enumerate(j['nodes'])}
par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])}
def rot(M):
    u,_,v=np.linalg.svd(M[:3,:3]);return u@v
def m2q(R):
    K=np.array([[R[0,0]-R[1,1]-R[2,2],0,0,0],[R[0,1]+R[1,0],R[1,1]-R[0,0]-R[2,2],0,0],[R[0,2]+R[2,0],R[1,2]+R[2,1],R[2,2]-R[0,0]-R[1,1],0],[R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1],R[0,0]+R[1,1]+R[2,2]]])/3
    w,v=np.linalg.eigh(K);return v[:,-1]
def slerp(a,c,t):
    d=a@c
    if d<0:c,d=-c,-d
    if d>.9995:q=a+(c-a)*t
    else:
        th=np.arccos(d);q=(np.sin((1-t)*th)*a+np.sin(t*th)*c)/np.sin(th)
    return q/np.linalg.norm(q)
B={k:rot(v) for k,v in pose(j,b,None,0).items()}
ARMS=['LeftShoulder','LeftArm','RightShoulder','RightArm']
RELAXED=('unarmed_jump','fall','land')
def times(an,fps):
    du=max(acc(j,b,s['input'])[-1,0] for s in an['samplers']);return np.linspace(0,du,int(round(du*fps))+1)
def put(an,node,path,t,v):
    s={'input':add(t[:,None],'SCALAR',{'min':[float(t[0])],'max':[float(t[-1])]}),'output':add(v,'VEC4' if path=='rotation' else 'VEC3'),'interpolation':'LINEAR'}
    an['samplers'].append(s)
    for c in an['channels']:
        if c['target']=={'node':node,'path':path}: c['sampler']=len(an['samplers'])-1;return
    an['channels'].append({'sampler':len(an['samplers'])-1,'target':{'node':node,'path':path}})
idle_local={}
for an in sorted(j['animations'],key=lambda a:a['name']!='idle'):
    t=times(an,30);out={k:[] for k in ['Spine1']+ARMS}
    for x in t:
        W={k:rot(v) for k,v in pose(j,b,an['name'],x).items()}
        D=lambda n:m2q(W[ix[n]]@B[ix[n]].T)
        new={}
        # 1) spine kink: Spine1 halfway between Spine and Spine2
        new['Spine1']=qm(slerp(D('Spine'),D('Spine2'),.5))@B[ix['Spine1']]
        # 2) clavicles: keep 30% of their rotation relative to Spine2; arm direction unchanged
        chest=qm(D('Spine2'))
        for side in ('Left','Right'):
            n=side+'Shoulder';rel=m2q(chest.T@qm(D(n)))
            new[n]=chest@qm(slerp(np.array([0,0,0,1.]),rel,.3))@B[ix[n]]
            new[side+'Arm']=W[ix[side+'Arm']]
        world=lambda i:new.get(j['nodes'][i].get('name','').replace('mixamorig:',''),W[i])
        for n in out:
            q=m2q(world(par[ix[n]]).T@new[n])
            if an['name'] in RELAXED and n in ARMS: q=slerp(q,idle_local[n],.7)
            if out[n] and q@out[n][-1]<0:q=-q
            out[n].append(q)
    if an['name']=='idle': idle_local={n:out[n][0] for n in ARMS}
    for n in out: put(an,ix[n],'rotation',t,np.array(out[n]))
# 3) feet: hips height resampled at 120 Hz from the final pose
shoes=[p for p in prims(j,b) if len(p['I'])==1268]
A=np.linalg.inv(pose(j,b,None,0)[par[ix['Hips']]][:3,:3])
for an in j['animations']:
    t=times(an,120);v=[];
    for x in t:
        W=pose(j,b,an['name'],x);low=min(V[:,1].min() for V in skin(j,b,shoes,W))
        lift=max(-low,0) if an['name']=='run' else -low
        cur=(np.linalg.inv(W[par[ix['Hips']]])@W[ix['Hips']])[:3,3]
        v.append(cur+A@np.array([0,lift,0]))
    put(an,ix['Hips'],'translation',t,np.array(v))
while len(b)%4:b+=b'\0'
j['buffers'][0]['byteLength']=len(b)
js=json.dumps(j,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
open('c.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(b))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(b),0x004E4942)+b)
