"""wall.gltf con un hueco de verdad para una ventana pequeña en arco. python wallhole.py"""
import sys,os,json,hashlib,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from wallread import load,parts
w,y0,ys,top=.72,1.72,2.45,2.98; Z=.25
g,P,N,T,I=load('skins/tavern/models/wall'); c=parts(P,I); keep=[]
for k in np.unique(c):
    v=P[I[c==k].ravel()]; lo,hi=v.min(0),v.max(0)
    if hi[0]-lo[0]<3.5 and hi[0]>-w-.34 and lo[0]<w+.34 and hi[1]>y0-.2 and lo[1]<top+.2: continue
    for t in I[c==k]:
        flat=abs(abs(P[t][:,2])-Z).max()<.01 and np.ptp(P[t][:,1])>2
        if not flat: keep.append(t)
keep=np.array(keep); V=[P[keep.ravel()]]; M=[N[keep.ravel()]]; U=[T[keep.ravel()]]
def tri(a,b,d,n,uv):
    a,b,d=map(np.array,(a,b,d))
    if np.dot(np.cross(b-a,d-a),n)<0: b,d=d,b; uv=[uv[0],uv[2],uv[1]] if isinstance(uv,list) else uv
    V.append(np.array([a,b,d],float)); M.append(np.array([n]*3,float)); U.append(np.array(uv if isinstance(uv,list) else [uv]*3,float))
def quad(p,n,uv=None):
    q=uv or [(.172+.012*a[0],.151-(a[1]-.5)/2.7*.032) for a in p]
    tri(p[0],p[1],p[2],n,[q[0],q[1],q[2]]); tri(p[0],p[2],p[3],n,[q[0],q[2],q[3]])
n=10; xs=[-w*np.cos(i*np.pi/n) for i in range(n+1)]; arch=[(x,ys+(top-ys)*np.sqrt(max(0,1-(x/w)**2))) for x in xs]
for z,s in ((Z,1),(-Z,-1)):
    nn=(0,0,s)
    for a,b in ((-2,-w),(w,2)):
        for l,h in ((.5,y0),(y0,ys),(ys,3.2)): quad([(a,l,z),(b,l,z),(b,h,z),(a,h,z)],nn)
    for (xa,ya),(xb,yb) in zip(arch,arch[1:]): quad([(xa,.5,z),(xb,.5,z),(xb,y0,z),(xa,y0,z)],nn); quad([(xa,ya,z),(xb,yb,z),(xb,3.2,z),(xa,3.2,z)],nn)
# El grueso del muro, que se ve por dentro del hueco.
ring=[(-w,y0)]+arch+[(w,y0)]
for (xa,ya),(xb,yb) in zip(ring,ring[1:]+ring[:1]):
    m=np.array((-(yb-ya),xb-xa)); m=m/np.linalg.norm(m); mid=np.array(((xa+xb)/2,(ya+yb)/2)); m=m if np.dot(m,np.array((0,2.4))-mid)>0 else -m
    quad([(xa,ya,-Z),(xb,yb,-Z),(xb,yb,Z),(xa,ya,Z)],(m[0],m[1],0),[(.172,.149)]*4)
# Piedras iguales a las demás del muro: el alféizar y unas pocas alrededor.
def stone(poly,out):
    cx,cy=np.mean(poly,0); k=len(poly)
    for s in (1,-1):
        f=[((x-cx)*.86+cx,(y-cy)*.8+cy,s*out) for x,y in poly]; b=[(x,y,s*(Z-.02)) for x,y in poly]; yl=min(y for _,y in poly); yh=max(y for _,y in poly); uv=lambda y:(.172,.085+.05*(yh-y)/(yh-yl))
        for i in range(1,k-1): tri(f[0],f[i],f[i+1],(0,0,s),[uv(f[0][1]),uv(f[i][1]),uv(f[i+1][1])])
        for i in range(k):
            j=(i+1)%k; e=np.array(poly[j])-np.array(poly[i]); m=np.array((e[1],-e[0])); m=m/np.linalg.norm(m); m=m if np.dot(m,(np.array(poly[i])+np.array(poly[j]))/2-(cx,cy))>0 else -m
            nn=np.array((m[0],m[1],s*.5)); nn/=np.linalg.norm(nn); quad([b[i],b[j],f[j],f[i]],nn,[uv(b[i][1]),uv(b[j][1]),uv(f[j][1]),uv(f[i][1])])
R=lambda x0,y_0,x1,y1:[(x0,y_0),(x1,y_0),(x1,y1),(x0,y1)]
stone(R(-w-.22,y0-.2,w+.22,y0),.36)
for s in (-1,1):
    for x0,x1,a,b in ((.0,.34,0,.27),(.0,.2,.3,.57)): stone(R(s*(w+x0),y0+.04+a,s*(w+x1),y0+.04+b),.33)
def wedge(a0,a1,d):
    q=lambda a,r:(np.sin(a)*(w+r),ys+np.cos(a)*(top-ys+r)); return [q(a0,0),q((a0+a1)/2,0),q(a1,0),q(a1,d),q(a0,d)]
for a0,a1,d in ((-.2,.2,.22),(.55,.95,.19),(-.95,-.55,.19)): stone(wedge(a0,a1,d),.33)
V,M,U=(np.concatenate(x).astype('<f4') for x in (V,M,U)); A,inv=np.unique(np.concatenate([V,M,U],1).round(5),axis=0,return_inverse=True); inv=inv.ravel().astype('<u2')
ps=[A[:,:3].astype('<f4').tobytes(),A[:,3:6].astype('<f4').tobytes(),A[:,6:].astype('<f4').tobytes(),inv.tobytes()+b'\0'*(-len(inv)*2%4)]; views=[];o=0
for p,t in zip(ps,(34962,)*3+(34963,)): views.append({'buffer':0,'byteOffset':o,'byteLength':len(p),'target':t}); o+=len(p)
raw=b''.join(ps); out='skins/tavern/models/wall_window'; open(out+'.bin','wb').write(raw); ac=lambda i,n,t,c=5126,**k:{'bufferView':i,'componentType':c,'count':n,'type':t,**k}
json.dump({'asset':{'version':'2.0','generator':'TabernaGame, a partir de wall.gltf de KayKit','extras':{'bin':hashlib.md5(raw).hexdigest()}},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0,'name':'wall_window'}],
 'meshes':[{'name':'wall_window','primitives':[{'attributes':{'POSITION':0,'NORMAL':1,'TEXCOORD_0':2},'indices':3,'material':0}]}],'materials':g['materials'],'textures':g['textures'],'images':g['images'],'samplers':g['samplers'],
 'buffers':[{'uri':'wall_window.bin','byteLength':o}],'bufferViews':views,'accessors':[ac(0,len(A),'VEC3',min=A[:,:3].min(0).tolist(),max=A[:,:3].max(0).tolist()),ac(1,len(A),'VEC3'),ac(2,len(A),'VEC2'),ac(3,len(inv),'SCALAR',5123)]},open(out+'.gltf','w',newline='\n'),indent=1); print('triángulos',len(inv)//3)
