import struct,json,math,hashlib
from PIL import Image
D='skins/tavern/models/'
def palette(name):
    global texture,W,H,px,cache
    texture=name; img=Image.open(D+name).convert('RGB'); W,H=img.size; px=img.load(); cache={}
palette('dungeon_texture.png')
def uv(h):
    t=[int(h[i:i+2],16) for i in (0,2,4)]
    d,x,y=min((sum((a-b)**2 for a,b in zip(px[x,y],t)),x,y) for x in range(0,W,3) for y in range(0,H,3))
    if d>200: print('color lejos',h,px[x,y])
    return ((x+.5)/W,(y+.5)/H)
class M:
    def __init__(s): s.v=[];s.n=[];s.t=[];s.i=[]
    def face(s,pts,c,center,up=False):
        if c not in cache: cache[c]=uv(c)
        a,b,d=pts[0],pts[1],pts[2]
        u=[b[k]-a[k] for k in range(3)]; w=[d[k]-a[k] for k in range(3)]
        n=[u[1]*w[2]-u[2]*w[1],u[2]*w[0]-u[0]*w[2],u[0]*w[1]-u[1]*w[0]]
        L=math.sqrt(sum(x*x for x in n)) or 1; n=[x/L for x in n]
        m=[sum(p[k] for p in pts)/len(pts)-center[k] for k in range(3)]
        if sum(x*y for x,y in zip(n,m))<0: pts=pts[::-1]; n=[-x for x in n]
        o=len(s.v); s.v+=pts; s.n+=[(0,1,0) if up else tuple(n)]*len(pts); s.t+=[cache[c]]*len(pts)
        for k in range(1,len(pts)-1): s.i+=[o,o+k,o+k+1]
    def box(s,c,size,col,b=.03,rot=None):
        h=[x/2 for x in size]; b=min(b,min(h)*.6)
        def P(sg,ax):
            p=[sg[k]*(h[k]-(0 if k==ax else b)) for k in range(3)]
            if rot: p=rot(p)
            return tuple(p[k]+c[k] for k in range(3))
        S=(-1,1)
        for ax in range(3):
            o=[k for k in range(3) if k!=ax]
            for sg in S:
                q=[]
                for x,y in((-1,-1),(1,-1),(1,1),(-1,1)):
                    g=[0]*3; g[ax]=sg; g[o[0]]=x; g[o[1]]=y; q.append(P(g,ax))
                s.face(q,col,c)
            for x in S:
                for y in S:
                    g=[0]*3; g[o[0]]=x; g[o[1]]=y; g1=g[:]; g2=g[:]; g1[ax]=-1; g2[ax]=1
                    s.face([P(g1,o[0]),P(g2,o[0]),P(g2,o[1]),P(g1,o[1])],col,c)
        for x in S:
            for y in S:
                for z in S: s.face([P((x,y,z),k) for k in range(3)],col,c)
    def rod(s,a,b,r,col,end,n=7):
        d=[b[k]-a[k] for k in range(3)]; L=math.sqrt(sum(x*x for x in d)); d=[x/L for x in d]
        u=(0,1,0) if abs(d[1])<.9 else (1,0,0)
        e=[d[1]*u[2]-d[2]*u[1],d[2]*u[0]-d[0]*u[2],d[0]*u[1]-d[1]*u[0]]; l=math.sqrt(sum(x*x for x in e)); e=[x/l for x in e]
        f=[d[1]*e[2]-d[2]*e[1],d[2]*e[0]-d[0]*e[2],d[0]*e[1]-d[1]*e[0]]
        R=lambda p:[tuple(p[k]+r*(math.cos(i*math.tau/n)*e[k]+math.sin(i*math.tau/n)*f[k]) for k in range(3)) for i in range(n)]
        A,B=R(a),R(b); m=[(a[k]+b[k])/2 for k in range(3)]
        for i in range(n): s.face([A[i],A[(i+1)%n],B[(i+1)%n],B[i]],col,m)
        s.face(A,end,m); s.face(B,end,m)
    def flame(s,x,z,r,h,col,lean=(0,0),y=.05,n=6):
        R=lambda rr,yy,k:[(x+lean[0]*k+rr*math.cos(i*math.tau/n+.3),yy,z+lean[1]*k+rr*math.sin(i*math.tau/n+.3)) for i in range(n)]
        a,b,c=R(r*.6,y,0),R(r,y+h*.28,.1),R(r*.55,y+h*.62,.5); tip=(x+lean[0],y+h,z+lean[1]); m=(x,y+h*.35,z)
        for i in range(n):
            j=(i+1)%n
            s.face([a[i],a[j],b[j],b[i]],col,m,True); s.face([b[i],b[j],c[j],c[i]],col,m,True); s.face([c[i],c[j],tip],col,m,True)
    def save(s,name):
        f=lambda a:b''.join(struct.pack('<%df'%len(x),*x) for x in a)
        n=len(s.v); ix=struct.pack('<%dH'%len(s.i),*s.i); ix+=b'\0'*(-len(ix)%4)
        parts=[f(s.v),f(s.n),f(s.t),ix]; views=[];o=0
        for p,t in zip(parts,(34962,)*3+(34963,)): views.append({'buffer':0,'byteOffset':o,'byteLength':len(p),'target':t}); o+=len(p)
        open(D+name+'.bin','wb').write(b''.join(parts))
        g={'asset':{'version':'2.0','generator':'TabernaGame','extras':{'bin':hashlib.md5(b''.join(parts)).hexdigest()}},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0,'name':name}],
        'meshes':[{'name':name,'primitives':[{'attributes':{'POSITION':0,'NORMAL':1,'TEXCOORD_0':2},'indices':3,'material':0}]}],
        'materials':[{'name':'texture','pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicFactor':0,'roughnessFactor':1}}],
        'textures':[{'source':0}],'images':[{'uri':texture}],'buffers':[{'uri':name+'.bin','byteLength':o}],'bufferViews':views,
        'accessors':[{'bufferView':0,'componentType':5126,'count':n,'type':'VEC3','min':[min(p[k] for p in s.v) for k in range(3)],'max':[max(p[k] for p in s.v) for k in range(3)]},
        {'bufferView':1,'componentType':5126,'count':n,'type':'VEC3'},{'bufferView':2,'componentType':5126,'count':n,'type':'VEC2'},{'bufferView':3,'componentType':5123,'count':len(s.i),'type':'SCALAR'}]}
        json.dump(g,open(D+name+'.gltf','w',newline='\n'),indent=1); print(name,len(s.i)//3,'triangulos')
DARK,BODY,PALE,MID='4c5256','879297','aab8be','6c7479'
# Hogar: tres lados de piedra, abierto por delante (+z)
m=M(); cols=[BODY,MID,'929ea3',BODY,'7e888d']; k=0
m.box((0,.03,0),(1.5,.06,1.6),DARK)
for row in range(2):
    y=.06+.17+row*.34
    for side in(-1,1):
        zs=[(-.55,.62),(.1,.62),(.62,.36)] if row==0 else [(-.62,.48),(-.05,.6),(.53,.52)]
        for z,l in zs: m.box((side*.68,y,z),(.34,.33,l),cols[k%5],.05); k+=1
    for x,l in ([(-.27,.5),(.25,.5)] if row==0 else [(0,.62),(-.42,.2),(.42,.2)]): m.box((x,y,-.68),(l,.33,.34),cols[k%5],.05); k+=1
m.save('hearth')
# Fuego: troncos y llamas, hacia +z
m=M(); W1,W2='7d3d2c','d3a26f'
m.rod((-.3,.1,-.35),(-.2,.1,.5),.1,W1,W2); m.rod((.3,.1,-.35),(.22,.1,.52),.1,'8b4a38',W2); m.rod((-.05,.1,-.3),(.02,.1,.58),.1,W1,W2); m.rod((-.42,.26,.0),(.42,.26,.12),.09,'8b4a38',W2)
m.flame(-.24,.12,.16,.5,'f06521',(-.04,0)); m.flame(.24,.1,.17,.55,'f06521',(.05,0)); m.flame(0,.02,.2,.66,'f27427',(.02,0))
m.flame(-.1,.3,.12,.42,'f89f35',(.02,0),.1); m.flame(.13,.32,.11,.36,'ffd35a',(.02,0),.1)
m.save('fire')
# Muro bajo: maciza, con la misma tapa que las paredes altas
m=M()
m.box((0,.42,0),(4,.84,.4),BODY,.001); m.box((0,.07,0),(4,.14,.5),DARK,.02)
for x,l in((-1.35,1.3),(0,1.4),(1.35,1.3)): m.box((x,.89,0),(l,.18,.56),DARK,.035)
for s in(-1,1):
    for x,y,l in((-1.5,.6,.36),(-1.2,.44,.32),(.0,.32,.4),(1.2,.56,.36)): m.box((x*s,y,s*.2),(l,.13,.07),PALE,.03)
m.save('wall_low')
m=M(); m.box((0,.45,0),(.6,.9,.6),MID,.04); m.box((0,.07,0),(.68,.14,.68),DARK,.03); m.box((0,.97,0),(.72,.18,.72),DARK,.05); m.save('wall_low_corner')
# Estanterias de la despensa: a lo largo de z
def rack(name,length,bays):
    m=M(); L=length-.06; A,B,C='9f5e47','894836','ab694e'
    for i in range(bays+1):
        z=-L/2+.05+i*(L-.1)/bays
        for x in(-.43,.43): m.box((x,.68,z),(.1,1.36,.1),B,.02)
        m.box((0,1.3,z),(.8,.08,.07),B,.02)
    for y in(.2,1.06):
        for j,x in enumerate((-.3,0,.3)): m.box((x,y,0),(.28,.07,L-.02),(A,C,A)[j],.015)
        for x in(-.48,.48): m.box((x,y-.02,0),(.05,.14,L),B,.015)
    m.save(name)
rack('rack_long',6,4); rack('rack_medium',2,2); rack('rack_small',1,1)
# Barra: los clientes, en +x; quien sirve, en -x. Encaja consigo misma a lo largo de z
m=M(); POST,RAIL,IN,A,B,C='7d3d2c','894836','7d3d2c','9f5e47','9b5a45','a9674d'
m.box((-.02,.44,0),(1.16,.84,4),IN,.001)
m.box((.0,.07,0),(1.34,.14,4),POST,.02)
for z in(-1.9,0,1.9): m.box((.6,.48,z),(.18,.82,.22),RAIL,.03)
for z in(-.95,.95):
    for k in range(5): m.box((.57,.48,z+(k-2)*.34),(.1+.02*(k%2),.7,.32),(A,B,C,B,A)[k],.03)
    m.box((.63,.72,z),(.08,.12,1.7),RAIL,.025)
# Tablones del tablero, de largos distintos como los de las mesas
for x,w,cut,c in((-.56,.46,.7,C),(-.08,.48,-.5,A),(.41,.48,.9,C),(.81,.3,-.9,B)):
    m.box((x,.93,(-2+cut)/2),(w,.14,2+cut),c,.035); m.box((x,.93,(2+cut)/2),(w,.14,2-cut),c,.035)
m.save('bar')
# Dibujo de Terreno: una tabla en relieve, casi de cara a la cámara, con una casa y cuatro flechas hacia fuera
palette('village_texture.png')
GRASS,WOOD,WOOD2,POST,ARROW,EDGE='668c43','6f4a33','80563b','573628','c0953f','a87c30'
def slab(m,pts,lo,hi,P,top,side):
    n=len(pts); c=P(sum(a for a,b in pts)/n,sum(b for a,b in pts)/n,(lo+hi)/2)
    m.face([P(a,b,hi) for a,b in pts],top,c)
    for i in range(n): (a,b),(a2,b2)=pts[i],pts[(i+1)%n]; m.face([P(a,b,lo),P(a2,b2,lo),P(a2,b2,hi),P(a,b,hi)],side,c)
yaw,pit=math.radians(38),math.radians(-26)
class T(M):
    def face(s,pts,c,center,up=False):
        def r(p):
            x,y,z=p; y,z=y*math.cos(pit)-z*math.sin(pit),y*math.sin(pit)+z*math.cos(pit); return (x*math.cos(yaw)+z*math.sin(yaw),y,-x*math.sin(yaw)+z*math.cos(yaw))
        M.face(s,[r(p) for p in pts],c,r(center),up)
m=T(); m.box((0,0,0),(2.3,2.3,.12),GRASS,.001)
for s in(-1,1): m.box((s*1.2,0,.04),(.28,2.5,.3),WOOD,.04)
for s in(-1,1): m.box((0,s*1.2,.06),(2.78,.28,.34),WOOD2,.05)
for x in(-1,1):
    for y in(-1,1): m.box((x*1.2,y*1.2,.24),(.11,.11,.08),'4a4f55',.03)
for k in range(4):
    a=math.radians(45+90*k); ca,sa=math.cos(a),math.sin(a); P=lambda u,v,z:(ca*u-sa*v,sa*u+ca*v,z)
    slab(m,[(.3,-.12),(.95,-.12),(.95,.12),(.3,.12)],.05,.2,P,ARROW,EDGE); slab(m,[(.9,-.34),(1.38,0),(.9,.34)],.05,.2,P,ARROW,EDGE)
I=lambda a,b,z:(a,b,z)
m.box((0,-.2,.24),(.74,.56,.4),'c2b49c',.04); m.box((0,-.28,.45),(.26,.38,.05),POST,.02); m.box((.27,.42,.2),(.15,.4,.2),'879297',.03)
slab(m,[(-.6,.04),(.6,.04),(0,.62)],.05,.56,I,'a8503a','78342a')
m.save('land')
# ---- Puestos de la cocina. El frente es +z
palette('dungeon_texture.png')
STONES=[BODY,MID,'929ea3',BODY,'7e888d']; A,B,C,POST='9f5e47','9b5a45','a9674d','7d3d2c'
def top(m,w,d,y):
    for i,c in enumerate((C,A,B)): m.box((0,y,(i-1)*d/3),(w,.12,d/3-.015),c,.025)
# Encimera de piedra a los lados del caldero. Con "logs", hueca y con leña
def side(name,logs):
    m=M(); w,d=1.04,1.62; k=0
    m.box((0,.03,0),(w,.06,d),DARK)
    for row in range(2):
        y=.06+.2+row*.4
        for s in(-1,1):
            for z,l in([(-.5,.58),(.14,.66),(.64,.3)] if row else [(-.62,.34),(-.1,.66),(.52,.54)]): m.box((s*(w/2-.1),y,z),(.2,.38,l),STONES[k%5],.04); k+=1
        for x,l in([(-.14,.3),(.16,.28)] if row else [(0,.6)]):
            m.box((x,y,-d/2+.12),(l,.38,.2),STONES[k%5],.04); k+=1
            if not logs: m.box((x,y,d/2-.12),(l,.38,.2),STONES[(k+2)%5],.04)
    if logs:
        m.box((0,.4,-.3),(.64,.68,.04),DARK)
        for x,y in((-.2,.16),(.02,.16),(.22,.17),(-.1,.34),(.13,.35),(.0,.52),(-.22,.5)): m.rod((x,y,-.2),(x+.01,y,d/2-.08-.08*(x>0)),.105,'8b4a38' if y<.3 else POST,'d3a26f')
    top(m,1.12,1.72,.91); m.save(name)
side('stove_logs',True); side('stove_stone',False)
# El colgador de detrás: dos postes y un travesaño con cucharones y una ristra
m=M(); TALL=2.25; z=-.78
for s in(-1,1): m.box((s*1.88,TALL/2,z),(.13,TALL,.13),POST,.02); q=-s*.72; m.box((s*1.68,TALL-.22,z),(.07,.5,.07),A,.01,lambda p:(p[0]*math.cos(q)+p[1]*math.sin(q),p[1]*math.cos(q)-p[0]*math.sin(q),p[2]))
m.box((0,TALL,z),(4.0,.13,.15),A,.02)
def ladle(x,l):
    m.rod((x,TALL-.05,z+.1),(x,TALL-l,z+.1),.022,'6c7479','6c7479',5); m.rod((x,TALL-l-.13,z+.13),(x,TALL-l+.02,z+.13),.11,'879297',DARK,8)
ladle(-1.25,.5); ladle(-.98,.4)
for i in range(6): a=i*2.4; m.rod((1.12+.05*math.cos(a),TALL-.18-i*.085,z+.1+.05*math.sin(a)),(1.12+.05*math.cos(a),TALL-.06-i*.085,z+.1+.05*math.sin(a)),.085,'d3a26f' if i%2 else 'f0dcc0','d3a26f',7)
m.save('stove_rail')
# Soporte de la hidromiel: dos barriles tumbados abajo y una balda encima
m=M(); w,d=1.94,.94
for s in(-1,1):
    for t in(-1,1): m.box((s*(w/2-.06),.74,t*(d/2-.06)),(.12,1.48,.12),POST,.02)
    m.box((s*(w/2-.06),.3,0),(.1,.12,d-.2),A,.02)
for t in(-1,1): m.box((0,.3,t*.28),(w-.1,.14,.16),B,.03)
for s in(-1,1):
    for t in(-1,1): m.box((s*.46+t*.3,.41,0),(.14,.14,.7),A,.03)
for i,c in enumerate((C,A,C)): m.box((0,1.53,(i-1)*.325),(2.0,.1,.315),c,.025)
m.save('keg_stand')
# Colmena de paja: de ella sale la miel
m=M()
def ring(y,r,h,c,n=12):
    P=lambda rr,yy:[(rr*math.cos(i*math.tau/n),yy,rr*math.sin(i*math.tau/n)) for i in range(n)]
    a,b,e=P(r*.93,y),P(r,y+h/2),P(r*.93,y+h)
    for i in range(n):
        j=(i+1)%n; m.face([a[i],a[j],b[j],b[i]],c,(0,y+h/2,0)); m.face([b[i],b[j],e[j],e[i]],c,(0,y+h/2,0))
    m.face(e,c,(0,y,0))
m.box((0,.03,0),(.8,.06,.74),A,.02)
for i,r in enumerate((.33,.345,.33,.295,.235,.15)): ring(.06+i*.095,r,.1,('e8b04a','d99a3c')[i%2])
m.rod((0,.6,0),(0,.7,0),.05,'d99a3c','e8b04a',6); m.rod((0,.14,.25),(0,.14,.352),.085,'4b2a20','4b2a20',8)
m.save('skep')
# Botellero: un armazón con casillas y las botellas, aparte, tumbadas con el cuello hacia delante
m=M(); COLS_,ROWS_=5,3; cw,ch=.37,.4
for i in range(COLS_+1): m.box(((i-COLS_/2)*cw,.69,0),(.06,1.3,.84),POST if i in(0,COLS_) else B,.012)
for j in range(ROWS_+1): m.box((0,.08+j*ch,0),(COLS_*cw+.1,.07,.88),A,.015)
m.box((0,.69,-.43),(COLS_*cw,1.24,.04),POST,.005)
for i,c in enumerate((C,A,C)): m.box((0,1.36,(i-1)*.325),(2.0,.1,.315),c,.025)
m.save('wine_rack')
m=M()
for i in range(COLS_):
    for j in range(ROWS_):
        x,y=(i-(COLS_-1)/2)*cw,.08+j*ch+.035+.14; g=('2f9c7c','24876c')[(i+j)%2]
        m.rod((x,y,-.38),(x,y,.2),.135,g,g,8); m.rod((x,y,.2),(x,y,.44),.062,g,g,7); m.rod((x,y,.42),(x,y,.52),.05,'f0b27a','f6c592',7); m.rod((x,y,.3),(x,y,.35),.078,'1f7860','1f7860',7)
m.save('wine_bottles')
# Racimo de uvas
m=M()
for k,(x,y,z) in enumerate([(0,.07,0),(.11,.07,.03),(-.1,.07,.05),(.03,.07,.12),(.05,.07,-.1),(-.07,.07,-.07),(.2,.07,-.02),(-.02,.17,.02),(.08,.17,.06),(.07,.17,-.05),(.17,.15,.04),(.02,.25,0),(-.2,.06,0)]): m.box((x,y,z),(.14,.14,.14),('602888','701848')[k%2],.045)
m.rod((.02,.28,0),(.08,.38,0),.018,'7d3d2c','7d3d2c',5); m.box((-.06,.31,.02),(.18,.02,.14),'109048',.008)
m.save('grapes')
