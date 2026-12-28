exec(open('tools/glb_lib.py').read())
j,b=load('c.glb');pr=prims(j,b)
def add(arr,ctype,typ,extra={}):
    global b
    while len(b)%4:b+=b'\0'
    raw=arr.astype(T[ctype]).tobytes();j['bufferViews'].append({'buffer':0,'byteOffset':len(b),'byteLength':len(raw)});b+=raw
    j['accessors'].append(dict(bufferView=len(j['bufferViews'])-1,componentType=ctype,count=len(arr),type=typ,**extra));return len(j['accessors'])-1
# shirt: Taubin smoothing + weight smoothing, open edges pinned
o=[p for p in pr if len(p['I'])==9673][0]
key,inv=np.unique(o['P'].round(5),axis=0,return_inverse=True);inv=inv.ravel();n=len(key)
F=inv[o['I']];E=np.sort(np.r_[F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]],axis=1);E,c=np.unique(E,axis=0,return_counts=True)
E=E[E[:,0]!=E[:,1]] if False else E
pin=np.zeros(n,bool);pin[E[c==1].ravel()]=True
deg=np.zeros(n);np.add.at(deg,E.ravel(),1)
def avg(X):
    S=np.zeros_like(X);np.add.at(S,E[:,0],X[E[:,1]]);np.add.at(S,E[:,1],X[E[:,0]]);return S/np.maximum(deg,1)[:,None]
amt=np.clip((key[:,1]-1.02)/.08,0,1)*(~pin);amt=amt[:,None]
P=np.zeros((n,3));P[inv]=o['P'];P0=P.copy()
for i in range(14):
    for l in (.55,-.57):P+=amt*l*(avg(P)-P)
nj=len(j['skins'][0]['joints']);Wd=np.zeros((n,nj))
for k in range(4):np.add.at(Wd,(inv,o['J'][:,k]),o['Wt'][:,k])
Wd/=Wd.sum(1,keepdims=True)
for i in range(10):Wd+=amt*.5*(avg(Wd)-Wd)
top=np.argsort(-Wd,1)[:,:4];tw=np.take_along_axis(Wd,top,1);tw/=tw.sum(1,keepdims=True)
fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]);VN=np.zeros((n,3))
for k in range(3):np.add.at(VN,F[:,k],fn)
VN/=np.linalg.norm(VN,axis=1,keepdims=True)+1e-12
a=o['prim']['attributes'];V=P[inv]
a['POSITION']=add(V,5126,'VEC3',{'min':V.min(0).tolist(),'max':V.max(0).tolist()})
a['NORMAL']=add(VN[inv],5126,'VEC3');a['JOINTS_0']=add(top[inv],5121,'VEC4');a['WEIGHTS_0']=add(tw[inv],5126,'VEC4');a.pop('TANGENT',None)
print('max shirt move mm',np.linalg.norm(P-P0,axis=1).max()*1000)
# ground feet: bake vertical offset into hips translation keys
pr=prims(j,b);shoes=[p for p in pr if len(p['I'])==1268]
hips=[i for i,x in enumerate(j['nodes']) if x.get('name')=='mixamorig:Hips'][0]
par=[i for i,x in enumerate(j['nodes']) if hips in x.get('children',[])][0]
for an in j['animations']:
    ch=[c for c in an['channels'] if c['target']=={'node':hips,'path':'translation'}][0];s=an['samplers'][ch['sampler']]
    ti=acc(j,b,s['input'])[:,0];v=acc(j,b,s['output']).astype(float);A=pose(j,b,None,0)[par][:3,:3];Ai=np.linalg.inv(A)
    mins=np.array([min(V[:,1].min() for V in skin(j,b,shoes,pose(j,b,an['name'],t))) for t in ti])
    lift=np.maximum(-mins,0) if an['name']=='run' else -mins
    new=v+np.outer(lift,Ai@np.array([0,1,0]))
    s['output']=add(new,5126,'VEC3')
    print(an['name'],'keys',len(ti),'lift range',lift.min().round(3),lift.max().round(3))
while len(b)%4:b+=b'\0'
j['buffers'][0]['byteLength']=len(b)
js=json.dumps(j,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
open('c.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(b))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(b),0x004E4942)+b)
